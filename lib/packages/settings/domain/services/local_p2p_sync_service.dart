import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/drift.dart' as drift;

import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:coozy_the_cafe/packages/auth/data/services/security_storage_service.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../entities/p2p_sync_config.dart';

/// Local Peer-to-Peer / Offline Multi-Device Sync Service
/// Operates on local Wi-Fi without internet access.
///
/// POS Station:
///  - Listens on WebSocket / HTTP Server (Port 8899).
///  - Broadcasts UDP Beacon on Port 8898 (`COOZY_HUB:<IP>:<PORT>`).
///  - Receives orders/updates from Waiter/KDS tablets and merges them into Drift SQLite.
///  - Broadcasts order mutations to all connected client tablets.
///
/// Waiter / KDS Station:
///  - Listens for UDP Beacon to discover POS Hub IP:Port automatically.
///  - Connects to POS Hub via WebSocket.
///  - Pushes newly placed or modified orders to POS Hub.
///  - Listens for real-time order updates pushed by POS Hub and updates local Drift SQLite.
class LocalP2pSyncService {
  LocalP2pSyncService._();

  static final LocalP2pSyncService instance = LocalP2pSyncService._();

  static const int defaultPort = 8899;
  static const int discoveryPort = 8898;
  static const String beaconPrefix = 'COOZY_HUB';
  static const String pairingTokenHeader = 'x-coozy-sync-token';
  static const String _pairingSecretStorageKey = 'coozy_p2p_pairing_secret_v1';
  static const int maxIncomingPayloadBytes = 256 * 1024;
  static const int maxConnectedClients = 64;
  static const int maxItemsPerOrder = 200;
  static const int maxOutboxEntries = 500;

  static const Set<String> allowedOrderStatuses = <String>{
    'newOrder',
    'pending',
    'preparing',
    'ready',
    'served',
    'completed',
    'cancelled',
  };

  static const Set<String> allowedItemStatuses = <String>{
    'pending',
    'preparing',
    'ready',
    'served',
    'cancelled',
  };

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
    mOptions: MacOsOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  /// Validates that [rawHost] is a private LAN, link-local, or loopback IPv4.
  static bool isValidSyncHost(String rawHost) {
    final trimmed = rawHost.trim();
    if (trimmed.isEmpty) return false;
    final addr = InternetAddress.tryParse(trimmed);
    if (addr == null || addr.type != InternetAddressType.IPv4) return false;
    final octets = addr.rawAddress;
    if (octets.length != 4) return false;
    final a = octets[0];
    final b = octets[1];
    // 10.0.0.0/8
    if (a == 10) return true;
    // 172.16.0.0/12
    if (a == 172 && b >= 16 && b <= 31) return true;
    // 192.168.0.0/16
    if (a == 192 && b == 168) return true;
    // 127.0.0.0/8 (loopback)
    if (a == 127) return true;
    // 169.254.0.0/16 (link-local)
    if (a == 169 && b == 254) return true;
    return false;
  }

  /// Validates unprivileged TCP/UDP port range 1024..65535.
  static bool isValidSyncPort(int port) => port >= 1024 && port <= 65535;

  /// Parses a UDP discovery beacon (`COOZY_HUB:<IP>:<PORT>`) and verifies
  /// host validity, port bounds, and source IP matching when supplied.
  static ({String ip, int port})? parseDiscoveryBeacon(
    String message, {
    String? senderAddress,
  }) {
    final trimmed = message.trim();
    if (trimmed.isEmpty || trimmed.length > 128) return null;
    final parts = trimmed.split(':');
    if (parts.length != 3 || parts[0] != beaconPrefix) return null;
    final hubIp = parts[1].trim();
    final hubPort = int.tryParse(parts[2].trim());
    if (!isValidSyncHost(hubIp) ||
        hubPort == null ||
        !isValidSyncPort(hubPort)) {
      return null;
    }
    if (senderAddress != null &&
        senderAddress.trim().isNotEmpty &&
        senderAddress.trim() != hubIp) {
      return null;
    }
    return (ip: hubIp, port: hubPort);
  }

  /// Constant-time check for pairing token authorization on WebSocket upgrade.
  static bool isAuthorizedUpgradeRequest({
    required String? providedToken,
    required String expectedToken,
  }) {
    final expected = expectedToken.trim();
    final provided = providedToken?.trim() ?? '';
    if (expected.isEmpty || provided.isEmpty) return false;
    return SecurityStorageService.constantTimeStringEquals(provided, expected);
  }

  static String _generatePairingToken() {
    final rng = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static String? _boundedString(dynamic raw, {int maxLength = 256}) {
    if (raw is! String) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.length <= maxLength
        ? trimmed
        : trimmed.substring(0, maxLength);
  }

  static double? _nonNegativeFiniteDouble(dynamic raw) {
    if (raw is! num || !raw.isFinite) return null;
    final v = raw.toDouble();
    return v >= 0 ? v : null;
  }

  /// Validates and normalizes untrusted `PUSH_ORDER` / `ORDER_BROADCAST` JSON.
  static ({Map<String, dynamic> order, List<Map<String, dynamic>> items})?
  validatePushOrderPayload(Map<String, dynamic> rawJson) {
    final rawOrder = rawJson['order'];
    final rawItems = rawJson['items'];
    if (rawOrder is! Map) return null;
    if (rawItems != null && rawItems is! List) return null;

    final orderInput = Map<String, dynamic>.from(rawOrder);
    final hashId = _boundedString(orderInput['hashId'], maxLength: 128);
    if (hashId == null) return null;

    final rawStatus = _boundedString(orderInput['status'], maxLength: 32);
    final status = rawStatus != null && allowedOrderStatuses.contains(rawStatus)
        ? rawStatus
        : 'newOrder';

    final subtotal =
        _nonNegativeFiniteDouble(orderInput['subtotalAmount']) ?? 0.0;
    final grandTotal =
        _nonNegativeFiniteDouble(orderInput['grandTotal']) ?? 0.0;

    final tableInfoIdRaw = orderInput['tableInfoId'];
    int? tableInfoId;
    if (tableInfoIdRaw != null) {
      if (tableInfoIdRaw is! int || tableInfoIdRaw <= 0) return null;
      tableInfoId = tableInfoIdRaw;
    }

    final normalizedOrder = <String, dynamic>{
      'hashId': hashId,
      'tableInfoId': ?tableInfoId,
      'status': status,
      'orderType':
          _boundedString(orderInput['orderType'], maxLength: 32) ?? 'Dine-In',
      'subtotalAmount': subtotal,
      'grandTotal': grandTotal,
    };
    final tableNameText = _boundedString(
      orderInput['tableNameText'],
      maxLength: 64,
    );
    if (tableNameText != null) normalizedOrder['tableNameText'] = tableNameText;
    final customerName = _boundedString(
      orderInput['customerName'],
      maxLength: 120,
    );
    if (customerName != null) normalizedOrder['customerName'] = customerName;
    final phoneNumber = _boundedString(
      orderInput['phoneNumber'],
      maxLength: 32,
    );
    if (phoneNumber != null) normalizedOrder['phoneNumber'] = phoneNumber;
    final creationDate = _boundedString(
      orderInput['creationDate'],
      maxLength: 64,
    );
    if (creationDate != null) normalizedOrder['creationDate'] = creationDate;

    final itemsList = <Map<String, dynamic>>[];
    if (rawItems is List) {
      if (rawItems.length > maxItemsPerOrder) return null;
      for (final rawItem in rawItems) {
        if (rawItem is! Map) return null;
        final itemInput = Map<String, dynamic>.from(rawItem);
        final itemId = itemInput['itemId'];
        if (itemId is! int || itemId <= 0) return null;

        final qtyRaw = itemInput['quantity'] ?? 1;
        if (qtyRaw is! int || qtyRaw <= 0 || qtyRaw > 1000) return null;

        final price =
            _nonNegativeFiniteDouble(itemInput['sellingPrice']) ?? 0.0;
        final itemStatusRaw = _boundedString(
          itemInput['status'],
          maxLength: 32,
        );
        final itemStatus =
            itemStatusRaw != null && allowedItemStatuses.contains(itemStatusRaw)
            ? itemStatusRaw
            : 'pending';

        itemsList.add(<String, dynamic>{
          'itemId': itemId,
          'quantity': qtyRaw,
          'sellingPrice': price,
          'status': itemStatus,
          if (_boundedString(itemInput['remarks'], maxLength: 256) != null)
            'remarks': _boundedString(itemInput['remarks'], maxLength: 256),
        });
      }
    }

    return (order: normalizedOrder, items: itemsList);
  }

  /// Validates and normalizes `UPDATE_ITEM_STATUS` payloads.
  static ({int itemId, String status})? validateUpdateItemStatusPayload(
    Map<String, dynamic> rawJson,
  ) {
    final itemId = rawJson['itemId'];
    final status = _boundedString(rawJson['status'], maxLength: 32);
    if (itemId is! int || itemId <= 0) return null;
    if (status == null || !allowedItemStatuses.contains(status)) return null;
    return (itemId: itemId, status: status);
  }

  void _enqueueOutbox(String payload) {
    if (_offlineOutbox.length >= maxOutboxEntries) {
      _offlineOutbox.removeAt(0);
    }
    _offlineOutbox.add(payload);
    pendingOutboxCountNotifier.value = _offlineOutbox.length;
  }

  HttpServer? _server;
  final List<WebSocket> _connectedClients = [];
  WebSocket? _clientSocket;

  RawDatagramSocket? _udpBeaconSocket;
  RawDatagramSocket? _udpDiscoverySocket;
  Timer? _beaconTimer;
  Timer? _heartbeatTimer;

  // Offline queue for storing mutations while disconnected
  final List<String> _offlineOutbox = [];

  final ValueNotifier<SyncConnectionStatus> statusNotifier =
      ValueNotifier<SyncConnectionStatus>(SyncConnectionStatus.idle);
  final ValueNotifier<int> clientCountNotifier = ValueNotifier<int>(0);
  final ValueNotifier<String> localIpNotifier = ValueNotifier<String>('');
  final ValueNotifier<String?> lastSyncMessageNotifier = ValueNotifier<String?>(
    null,
  );
  final ValueNotifier<int> pendingOutboxCountNotifier = ValueNotifier<int>(0);

  P2pSyncConfig _currentConfig = const P2pSyncConfig();
  CoozyDatabase? _database;

  P2pSyncConfig get currentConfig => _currentConfig;

  void attachDatabase(CoozyDatabase database) {
    _database = database;
  }

  /// Load persisted configuration and start services if enabled
  Future<void> initialize({CoozyDatabase? database}) async {
    if (database != null) {
      _database = database;
    }
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(shared.PreferencesKeys.p2pSyncConfig.name);
    var loadedConfig = (jsonStr != null && jsonStr.isNotEmpty)
        ? P2pSyncConfig.fromJson(jsonStr)
        : const P2pSyncConfig();
    final storedSecret = await _secureStorage.read(
      key: _pairingSecretStorageKey,
    );
    if (storedSecret != null && storedSecret.isNotEmpty) {
      loadedConfig = loadedConfig.copyWith(pairingSecret: storedSecret);
    }
    _currentConfig = loadedConfig;

    if (!kIsWeb && _currentConfig.isEnabled) {
      await startSync();
    }
  }

  /// Save configuration and restart sync if needed
  Future<void> saveConfig(P2pSyncConfig config) async {
    var effectiveConfig = config;
    if (effectiveConfig.role == DeviceSyncRole.posHub &&
        effectiveConfig.pairingSecret.trim().isEmpty) {
      final existing = await _secureStorage.read(key: _pairingSecretStorageKey);
      final token = (existing != null && existing.trim().isNotEmpty)
          ? existing.trim()
          : _generatePairingToken();
      effectiveConfig = effectiveConfig.copyWith(pairingSecret: token);
    }

    if (effectiveConfig.pairingSecret.trim().isNotEmpty) {
      await _secureStorage.write(
        key: _pairingSecretStorageKey,
        value: effectiveConfig.pairingSecret.trim(),
      );
    }

    _currentConfig = effectiveConfig;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      shared.PreferencesKeys.p2pSyncConfig.name,
      effectiveConfig.toJson(),
    );

    await stopSync();
    if (effectiveConfig.isEnabled) {
      await startSync();
    }
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.update,
        module: ActivityModule.settings.dbKey,
        entityType: 'p2p_sync_config',
        title: 'Updated P2P sync settings (${effectiveConfig.role.name})',
        summary:
            'P2P sync ${effectiveConfig.isEnabled ? 'enabled' : 'disabled'} on role ${effectiveConfig.role.name}',
        diffItems: [
          ActivityDiffItem(
            field: 'isEnabled',
            after: '${effectiveConfig.isEnabled}',
          ),
          ActivityDiffItem(field: 'role', after: effectiveConfig.role.name),
          const ActivityDiffItem(field: 'pairingSecret', after: '[REDACTED]'),
        ],
      ),
    );
  }

  /// Detects the device's local Wi-Fi / LAN IP address
  Future<String?> getLocalIpAddress() async {
    if (kIsWeb) return null;
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          if (!addr.isLoopback && addr.address.contains('.')) {
            localIpNotifier.value = addr.address;
            return addr.address;
          }
        }
      }
    } catch (e) {
      core.PlatformUtils.debugLog(
        LocalP2pSyncService,
        'Error retrieving local IP address: $e',
      );
    }
    return null;
  }

  /// Starts sync based on configured role
  Future<void> startSync() async {
    if (kIsWeb) return;
    await stopSync();

    final ip = await getLocalIpAddress();

    if (_currentConfig.role == DeviceSyncRole.posHub) {
      await _startHubServer(ip);
    } else if (_currentConfig.role == DeviceSyncRole.clientTerminal) {
      await _startClientTerminal(ip);
    }
  }

  /// Stops all active servers, client sockets, and UDP beacons
  Future<void> stopSync() async {
    _beaconTimer?.cancel();
    _beaconTimer = null;

    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;

    try {
      _udpBeaconSocket?.close();
      _udpBeaconSocket = null;
    } catch (_) {}

    try {
      _udpDiscoverySocket?.close();
      _udpDiscoverySocket = null;
    } catch (_) {}

    for (final client in _connectedClients) {
      try {
        await client.close();
      } catch (_) {}
    }
    _connectedClients.clear();
    clientCountNotifier.value = 0;

    try {
      await _clientSocket?.close();
      _clientSocket = null;
    } catch (_) {}

    try {
      await _server?.close(force: true);
      _server = null;
    } catch (_) {}

    statusNotifier.value = SyncConnectionStatus.idle;
  }

  // ==========================================
  // POS HUB (SERVER) IMPLEMENTATION
  // ==========================================

  Future<void> _startHubServer(String? ip) async {
    try {
      statusNotifier.value = SyncConnectionStatus.hosting;
      final port = isValidSyncPort(_currentConfig.hubPort)
          ? _currentConfig.hubPort
          : defaultPort;

      if (_currentConfig.pairingSecret.trim().isEmpty) {
        final stored = await _secureStorage.read(key: _pairingSecretStorageKey);
        final token = (stored != null && stored.trim().isNotEmpty)
            ? stored.trim()
            : _generatePairingToken();
        await _secureStorage.write(key: _pairingSecretStorageKey, value: token);
        _currentConfig = _currentConfig.copyWith(pairingSecret: token);
      }

      _server = await HttpServer.bind(
        InternetAddress.anyIPv4,
        port,
        shared: true,
      );

      core.PlatformUtils.debugLog(
        LocalP2pSyncService,
        'POS Hub server running at port $port (Local IP: $ip)',
      );

      _server!.listen(
        (HttpRequest request) async {
          if (WebSocketTransformer.isUpgradeRequest(request)) {
            final providedToken = request.headers.value(pairingTokenHeader);
            if (!isAuthorizedUpgradeRequest(
              providedToken: providedToken,
              expectedToken: _currentConfig.pairingSecret,
            )) {
              request.response
                ..statusCode = HttpStatus.unauthorized
                ..write('Unauthorized');
              await request.response.close();
              return;
            }
            if (_connectedClients.length >= maxConnectedClients) {
              request.response
                ..statusCode = HttpStatus.serviceUnavailable
                ..write('Too many connected clients');
              await request.response.close();
              return;
            }
            final socket = await WebSocketTransformer.upgrade(request);
            _handleClientConnection(socket);
          } else if (request.method == 'GET' && request.uri.path == '/status') {
            request.response
              ..statusCode = HttpStatus.ok
              ..headers.contentType = ContentType.json
              ..write(jsonEncode({'status': 'online', 'authRequired': true}));
            await request.response.close();
          } else {
            request.response
              ..statusCode = HttpStatus.notFound
              ..write('Coozy POS Hub Service');
            await request.response.close();
          }
        },
        onError: (e) {
          core.PlatformUtils.debugLog(
            LocalP2pSyncService,
            'Error on Hub Server: $e',
          );
        },
      );

      // Start UDP Broadcast Beacon
      _startUdpBeacon(ip, port);
    } catch (e) {
      statusNotifier.value = SyncConnectionStatus.error;
      core.PlatformUtils.debugLog(
        LocalP2pSyncService,
        'Failed to start POS Hub Server: $e',
      );
    }
  }

  void _startUdpBeacon(String? ip, int port) async {
    if (ip == null || ip.isEmpty) return;
    try {
      _udpBeaconSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
      );
      _udpBeaconSocket!.broadcastEnabled = true;

      final message = utf8.encode('$beaconPrefix:$ip:$port');
      final target = InternetAddress('255.255.255.255');

      _beaconTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
        try {
          _udpBeaconSocket?.send(message, target, discoveryPort);
        } catch (_) {}
      });
    } catch (e) {
      core.PlatformUtils.debugLog(
        LocalP2pSyncService,
        'Failed to start UDP beacon: $e',
      );
    }
  }

  void _handleClientConnection(WebSocket client) {
    _connectedClients.add(client);
    clientCountNotifier.value = _connectedClients.length;
    lastSyncMessageNotifier.value =
        'Client connected (${_connectedClients.length} online)';

    client.listen(
      (data) {
        _onHubReceivedMessage(data, client);
      },
      onDone: () {
        _connectedClients.remove(client);
        clientCountNotifier.value = _connectedClients.length;
      },
      onError: (_) {
        _connectedClients.remove(client);
        clientCountNotifier.value = _connectedClients.length;
      },
    );
  }

  Future<void> _onHubReceivedMessage(dynamic rawData, WebSocket sender) async {
    try {
      if (rawData is! String ||
          utf8.encode(rawData).length > maxIncomingPayloadBytes) {
        return;
      }
      final decoded = jsonDecode(rawData);
      if (decoded is! Map<String, dynamic>) return;
      final type = decoded['type'] as String?;

      if (type == 'PING') {
        try {
          sender.add(
            jsonEncode({
              'type': 'PONG',
              'timestamp': DateTime.now().millisecondsSinceEpoch,
            }),
          );
        } catch (_) {}
        return;
      }

      if (type == 'PUSH_ORDER' && _database != null) {
        final validated = validatePushOrderPayload(decoded);
        if (validated == null) return;

        await _mergeOrderIntoDatabase(validated.order, validated.items);

        // Relay sanitized order data to all other connected client tablets
        final relayPayload = jsonEncode({
          'type': 'ORDER_BROADCAST',
          'order': validated.order,
          'items': validated.items,
        });

        for (final client in _connectedClients) {
          if (client != sender) {
            try {
              client.add(relayPayload);
            } catch (_) {}
          }
        }
      } else if (type == 'UPDATE_ITEM_STATUS' && _database != null) {
        final validated = validateUpdateItemStatusPayload(decoded);
        if (validated == null) return;

        await _database!.kitchenOrdersDao.updateOrderItemStatus(
          validated.itemId,
          validated.status,
        );

        final relayPayload = jsonEncode({
          'type': 'UPDATE_ITEM_STATUS',
          'itemId': validated.itemId,
          'status': validated.status,
        });

        // Relay sanitized status update to all connected terminals
        for (final client in _connectedClients) {
          if (client != sender) {
            try {
              client.add(relayPayload);
            } catch (_) {}
          }
        }
      }
    } catch (e) {
      core.PlatformUtils.debugLog(
        LocalP2pSyncService,
        'Error handling Hub received message: $e',
      );
    }
  }

  // ==========================================
  // CLIENT TERMINAL (WAITER / KDS) IMPLEMENTATION
  // ==========================================

  Future<void> _startClientTerminal(String? ip) async {
    if (_currentConfig.autoDiscover) {
      _startUdpDiscovery();
    } else if (_currentConfig.hubIpAddress.isNotEmpty) {
      _connectToHub(
        _currentConfig.hubIpAddress,
        _currentConfig.hubPort > 0 ? _currentConfig.hubPort : defaultPort,
      );
    }
  }

  void _startUdpDiscovery() async {
    try {
      statusNotifier.value = SyncConnectionStatus.discovering;
      _udpDiscoverySocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        discoveryPort,
        reuseAddress: true,
        reusePort: false,
      );
      _udpDiscoverySocket!.broadcastEnabled = true;

      _udpDiscoverySocket!.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          final datagram = _udpDiscoverySocket?.receive();
          if (datagram != null && datagram.data.length <= 256) {
            final message = utf8.decode(datagram.data, allowMalformed: false);
            final parsed = parseDiscoveryBeacon(
              message,
              senderAddress: datagram.address.address,
            );
            if (parsed != null) {
              _udpDiscoverySocket?.close();
              _udpDiscoverySocket = null;
              _connectToHub(parsed.ip, parsed.port);
            }
          }
        }
      });
    } catch (e) {
      core.PlatformUtils.debugLog(
        LocalP2pSyncService,
        'Error in UDP discovery: $e',
      );
      // Fallback to configured manual IP if available
      if (_currentConfig.hubIpAddress.isNotEmpty) {
        _connectToHub(_currentConfig.hubIpAddress, _currentConfig.hubPort);
      }
    }
  }

  Future<void> _connectToHub(String hubIp, int hubPort) async {
    try {
      if (!isValidSyncHost(hubIp) || !isValidSyncPort(hubPort)) {
        statusNotifier.value = SyncConnectionStatus.error;
        lastSyncMessageNotifier.value = 'Invalid POS Hub host or port';
        return;
      }
      final token = _currentConfig.pairingSecret.trim().isNotEmpty
          ? _currentConfig.pairingSecret.trim()
          : (await _secureStorage.read(key: _pairingSecretStorageKey) ?? '')
                .trim();
      if (token.isEmpty) {
        statusNotifier.value = SyncConnectionStatus.error;
        lastSyncMessageNotifier.value = 'Pairing secret required for sync';
        return;
      }

      statusNotifier.value = SyncConnectionStatus.connecting;
      final uri = Uri(scheme: 'ws', host: hubIp.trim(), port: hubPort);
      _clientSocket = await WebSocket.connect(
        uri.toString(),
        headers: {pairingTokenHeader: token},
      ).timeout(const Duration(seconds: 5));

      statusNotifier.value = SyncConnectionStatus.connected;
      lastSyncMessageNotifier.value = 'Connected to POS Hub ($hubIp:$hubPort)';

      // Start client heartbeat ping (every 10s)
      _heartbeatTimer?.cancel();
      _heartbeatTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
        if (_clientSocket != null) {
          try {
            _clientSocket!.add(
              jsonEncode({
                'type': 'PING',
                'timestamp': DateTime.now().millisecondsSinceEpoch,
              }),
            );
          } catch (_) {
            _handleClientDisconnect();
          }
        }
      });

      // Flush any queued offline mutations
      _flushOfflineOutbox();

      _clientSocket!.listen(
        (data) {
          _onClientReceivedMessage(data);
        },
        onDone: () {
          _handleClientDisconnect();
        },
        onError: (e) {
          _handleClientDisconnect(isError: true);
        },
      );
    } catch (e) {
      _handleClientDisconnect();
    }
  }

  void _handleClientDisconnect({bool isError = false}) {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    statusNotifier.value = isError
        ? SyncConnectionStatus.error
        : SyncConnectionStatus.disconnected;
    _scheduleReconnect();
  }

  void _flushOfflineOutbox() {
    if (_clientSocket == null || _offlineOutbox.isEmpty) return;
    final toSend = List<String>.from(_offlineOutbox);
    _offlineOutbox.clear();
    pendingOutboxCountNotifier.value = 0;

    for (final payload in toSend) {
      try {
        _clientSocket!.add(payload);
      } catch (e) {
        _offlineOutbox.add(payload);
      }
    }
    pendingOutboxCountNotifier.value = _offlineOutbox.length;
  }

  void _scheduleReconnect() {
    if (_currentConfig.isEnabled &&
        _currentConfig.role == DeviceSyncRole.clientTerminal) {
      Timer(const Duration(seconds: 5), () {
        if (statusNotifier.value != SyncConnectionStatus.connected) {
          startSync();
        }
      });
    }
  }

  Future<void> _onClientReceivedMessage(dynamic rawData) async {
    try {
      if (rawData is! String ||
          utf8.encode(rawData).length > maxIncomingPayloadBytes) {
        return;
      }
      final decoded = jsonDecode(rawData);
      if (decoded is! Map<String, dynamic>) return;
      final type = decoded['type'] as String?;

      if (type == 'ORDER_BROADCAST' && _database != null) {
        final validated = validatePushOrderPayload(decoded);
        if (validated == null) return;
        await _mergeOrderIntoDatabase(validated.order, validated.items);
      } else if (type == 'UPDATE_ITEM_STATUS' && _database != null) {
        final validated = validateUpdateItemStatusPayload(decoded);
        if (validated == null) return;
        await _database!.kitchenOrdersDao.updateOrderItemStatus(
          validated.itemId,
          validated.status,
        );
      }
    } catch (e) {
      core.PlatformUtils.debugLog(
        LocalP2pSyncService,
        'Error on client received message: $e',
      );
    }
  }

  // ==========================================
  // SYNC ACTION DISPATCHERS
  // ==========================================

  /// Broadcast a newly placed or updated order to peers over Wi-Fi
  Future<void> broadcastOrder({
    required Map<String, dynamic> orderMap,
    required List<Map<String, dynamic>> itemsList,
  }) async {
    if (!_currentConfig.isEnabled) return;

    final payload = jsonEncode({
      'type': 'PUSH_ORDER',
      'order': orderMap,
      'items': itemsList,
    });

    if (_currentConfig.role == DeviceSyncRole.posHub) {
      for (final client in _connectedClients) {
        try {
          client.add(payload);
        } catch (_) {}
      }
    } else if (_currentConfig.role == DeviceSyncRole.clientTerminal) {
      if (_clientSocket != null) {
        try {
          _clientSocket!.add(payload);
        } catch (_) {
          _enqueueOutbox(payload);
        }
      } else {
        _enqueueOutbox(payload);
      }
    }
  }

  /// Broadcast an order item status update (e.g. Preparing -> Ready -> Served)
  Future<void> broadcastItemStatusUpdate({
    required int itemId,
    required String status,
  }) async {
    if (!_currentConfig.isEnabled) return;

    final payload = jsonEncode({
      'type': 'UPDATE_ITEM_STATUS',
      'itemId': itemId,
      'status': status,
    });

    if (_currentConfig.role == DeviceSyncRole.posHub) {
      for (final client in _connectedClients) {
        try {
          client.add(payload);
        } catch (_) {}
      }
    } else if (_currentConfig.role == DeviceSyncRole.clientTerminal) {
      if (_clientSocket != null) {
        try {
          _clientSocket!.add(payload);
        } catch (_) {
          _enqueueOutbox(payload);
        }
      } else {
        _enqueueOutbox(payload);
      }
    }
  }

  // ==========================================
  // DATABASE MERGE HELPER
  // ==========================================

  Future<void> _mergeOrderIntoDatabase(
    Map<String, dynamic> orderMap,
    List<Map<String, dynamic>> itemsList,
  ) async {
    if (_database == null) return;

    try {
      final hashId = orderMap['hashId'] as String? ?? '';
      if (hashId.isEmpty) return;

      // Check if order exists by hashId or id
      final existing = await (_database!.select(
        _database!.ordersTable,
      )..where((t) => t.hashId.equals(hashId))).getSingleOrNull();

      final nowUtc = DateTime.now().toUtc().toIso8601String();

      await _database!.transaction(() async {
        int orderId;
        if (existing != null) {
          orderId = existing.id;
          await (_database!.update(
            _database!.ordersTable,
          )..where((t) => t.id.equals(orderId))).write(
            OrdersTableCompanion(
              tableInfoId: drift.Value(orderMap['tableInfoId'] as int?),
              tableNameText: drift.Value(orderMap['tableNameText'] as String?),
              status: drift.Value(orderMap['status'] as String?),
              orderType: drift.Value(orderMap['orderType'] as String?),
              grandTotal: drift.Value(
                (orderMap['grandTotal'] as num?)?.toDouble() ?? 0.0,
              ),
              modificationDate: drift.Value(nowUtc),
            ),
          );
        } else {
          final comp = OrdersTableCompanion(
            hashId: drift.Value(hashId),
            tableInfoId: drift.Value(orderMap['tableInfoId'] as int?),
            tableNameText: drift.Value(orderMap['tableNameText'] as String?),
            status: drift.Value(orderMap['status'] as String? ?? 'newOrder'),
            orderType: drift.Value(
              orderMap['orderType'] as String? ?? 'Dine-In',
            ),
            customerName: drift.Value(orderMap['customerName'] as String?),
            phoneNumber: drift.Value(orderMap['phoneNumber'] as String?),
            subtotalAmount: drift.Value(
              (orderMap['subtotalAmount'] as num?)?.toDouble() ?? 0.0,
            ),
            grandTotal: drift.Value(
              (orderMap['grandTotal'] as num?)?.toDouble() ?? 0.0,
            ),
            creationDate: drift.Value(
              orderMap['creationDate'] as String? ?? nowUtc,
            ),
            placedAt: drift.Value(nowUtc),
          );
          orderId = await _database!.into(_database!.ordersTable).insert(comp);
        }

        // Upsert items
        for (final item in itemsList) {
          final itemId = item['itemId'] as int?;
          if (itemId == null) continue;

          final existingItem =
              await (_database!.select(_database!.orderItemsTable)..where(
                    (t) => t.orderId.equals(orderId) & t.itemId.equals(itemId),
                  ))
                  .getSingleOrNull();

          if (existingItem != null) {
            await (_database!.update(
              _database!.orderItemsTable,
            )..where((t) => t.id.equals(existingItem.id))).write(
              OrderItemsTableCompanion(
                quantity: drift.Value(item['quantity'] as int?),
                status: drift.Value(item['status'] as String?),
                remarks: drift.Value(item['remarks'] as String?),
              ),
            );
          } else {
            await _database!
                .into(_database!.orderItemsTable)
                .insert(
                  OrderItemsTableCompanion(
                    orderId: drift.Value(orderId),
                    itemId: drift.Value(itemId),
                    quantity: drift.Value(item['quantity'] as int? ?? 1),
                    sellingPrice: drift.Value(
                      (item['sellingPrice'] as num?)?.toDouble() ?? 0.0,
                    ),
                    status: drift.Value(item['status'] as String? ?? 'pending'),
                    remarks: drift.Value(item['remarks'] as String?),
                    creationDate: drift.Value(nowUtc),
                    placedAt: drift.Value(nowUtc),
                  ),
                );
          }
        }
      });

      lastSyncMessageNotifier.value =
          'Order synced: Table ${orderMap['tableNameText']}';
    } catch (e) {
      core.PlatformUtils.debugLog(
        LocalP2pSyncService,
        'Error merging synced order: $e',
      );
    }
  }
}
