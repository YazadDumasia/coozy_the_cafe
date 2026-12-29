import 'dart:async';
import 'dart:convert';

import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:http/http.dart' as http;
import 'package:mcp_dart/mcp_dart.dart' as mcp;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:uuid/uuid.dart';

/// Diagnostic outcome when testing connectivity against the backend MCP server.
class McpConnectionTestResult {
  const McpConnectionTestResult({
    required this.success,
    required this.isFlagDisabled,
    required this.message,
    this.serverName,
    this.serverVersion,
    this.toolNames = const [],
  });

  final bool success;
  final bool isFlagDisabled;
  final String message;
  final String? serverName;
  final String? serverVersion;
  final List<String> toolNames;
}

/// Feature-flagged Streamable HTTP MCP client talking to `coozy_backend` `/api/v1/mcp`.
///
/// Strictly refuses live assistant calls while [FeatureFlags.isOnlineMcpEnabled]
/// is `false` or while runtime URL/credentials remain unconfigured.
class McpBackendDataSource {
  McpBackendDataSource({
    required this._connectionService,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client() {
    _connectionService.configNotifier.addListener(_onConfigChanged);
  }

  static const Duration _requestTimeout = Duration(seconds: 15);

  final BackendConnectionService _connectionService;
  final http.Client _httpClient;

  mcp.McpClient? _client;
  mcp.StreamableHttpClientTransport? _transport;
  Future<mcp.McpClient>? _connectFuture;
  String? _connectedSignature;

  bool get isAvailable => _connectionService.isMcpReady;

  void _onConfigChanged() {
    unawaited(resetClient());
  }

  String _currentSignature() {
    final cfg = _connectionService.currentConfig;
    final auth = _connectionService.buildAuthHeaders();
    final authDigest = auth.entries.map((e) => '${e.key}:${e.value}').join('|');
    return '${cfg.normalizedBaseUrl}|${cfg.normalizedMcpPath}|${cfg.authMode.name}|${cfg.allowLocalHttp}|$authDigest';
  }

  Future<mcp.McpClient> _ensureConnected({bool bypassFeatureFlag = false}) async {
    if (!bypassFeatureFlag && !FeatureFlags.isOnlineMcpEnabled) {
      throw StateError(
        'Online MCP services are disabled by FeatureFlags.isOnlineMcpEnabled.',
      );
    }

    final cfg = _connectionService.currentConfig;
    final endpoint = cfg.mcpEndpointUri;
    if (endpoint == null) {
      throw StateError(
        'Backend server URL is not configured or fails HTTPS/loopback validation.',
      );
    }
    if (!_connectionService.hasCredential) {
      throw StateError(
        'Backend authentication token or API key is not configured.',
      );
    }

    final sig = _currentSignature();
    if (_client != null && _connectedSignature == sig) {
      return _client!;
    }
    if (_connectFuture != null && _connectedSignature == sig) {
      return _connectFuture!;
    }

    await resetClient();
    _connectedSignature = sig;

    final future = _connectInternal(endpoint);
    _connectFuture = future;
    try {
      final client = await future;
      _client = client;
      return client;
    } catch (_) {
      await resetClient();
      rethrow;
    } finally {
      if (identical(_connectFuture, future)) {
        _connectFuture = null;
      }
    }
  }

  Future<mcp.McpClient> _connectInternal(Uri endpoint) async {
    var appVersion = '1.0.0';
    try {
      final pkg = await PackageInfo.fromPlatform();
      if (pkg.version.trim().isNotEmpty) {
        appVersion = pkg.version.trim();
      }
    } catch (_) {}

    final headers = <String, String>{
      ..._connectionService.buildAuthHeaders(),
      'X-Transaction-ID': const Uuid().v4(),
    };

    final transport = mcp.StreamableHttpClientTransport(
      endpoint,
      opts: mcp.StreamableHttpClientTransportOptions(
        requestInit: {'headers': headers},
      ),
    );

    final client = mcp.McpClient(
      mcp.Implementation(name: 'coozy-the-cafe-flutter', version: appVersion),
      options: const mcp.McpClientOptions(
        protocol: mcp.McpProtocol.stable,
        useServerDiscover: false,
      ),
    );

    await client.connect(transport).timeout(_requestTimeout);
    _transport = transport;
    return client;
  }

  /// Tests connectivity & MCP handshake against the configured backend endpoint.
  ///
  /// When [FeatureFlags.isOnlineMcpEnabled] is `false`, this still reports the
  /// feature flag state clearly while letting operators verify local Docker or
  /// staging server reachability.
  Future<McpConnectionTestResult> testConnection() async {
    final cfg = _connectionService.currentConfig;
    if (!cfg.hasValidBaseUrl) {
      return McpConnectionTestResult(
        success: false,
        isFlagDisabled: !FeatureFlags.isOnlineMcpEnabled,
        message: 'Enter a valid HTTPS backend URL (or HTTP for localhost/LAN dev).',
      );
    }
    if (!_connectionService.hasCredential) {
      return McpConnectionTestResult(
        success: false,
        isFlagDisabled: !FeatureFlags.isOnlineMcpEnabled,
        message: 'Enter a Bearer token or X-Api-Key before testing MCP.',
      );
    }

    try {
      // Optional quick healthz probe first for clearer diagnostics.
      final healthUri = Uri.parse('${cfg.normalizedBaseUrl}/healthz');
      final healthRes = await _httpClient
          .get(
            healthUri,
            headers: {'X-Transaction-ID': const Uuid().v4()},
          )
          .timeout(const Duration(seconds: 6));
      if (healthRes.statusCode < 200 || healthRes.statusCode >= 300) {
        return McpConnectionTestResult(
          success: false,
          isFlagDisabled: !FeatureFlags.isOnlineMcpEnabled,
          message:
              'Backend health check returned HTTP ${healthRes.statusCode}.',
        );
      }

      // Connect fresh for diagnostic verification and list tools.
      await resetClient();
      final client = await _ensureConnected(bypassFeatureFlag: true);
      final listResult = await client.listTools().timeout(_requestTimeout);
      final names = listResult.tools.map((t) => t.name).toList();
      final serverInfo = client.getServerVersion();
      if (!FeatureFlags.isOnlineMcpEnabled) {
        await resetClient();
      }
      return McpConnectionTestResult(
        success: true,
        isFlagDisabled: !FeatureFlags.isOnlineMcpEnabled,
        serverName: serverInfo?.name,
        serverVersion: serverInfo?.version,
        toolNames: names,
        message: FeatureFlags.isOnlineMcpEnabled
            ? 'Connected (${names.length} MCP tools active).'
            : 'Reachable (${names.length} MCP tools found). Live AI Assistant MCP calls remain OFF while FeatureFlags.isOnlineMcpEnabled is false.',
      );
    } catch (e) {
      await resetClient();
      return McpConnectionTestResult(
        success: false,
        isFlagDisabled: !FeatureFlags.isOnlineMcpEnabled,
        message: 'MCP test failed: $e',
      );
    }
  }

  Future<List<mcp.Tool>> listTools() async {
    if (!isAvailable) {
      return const [];
    }
    try {
      final client = await _ensureConnected();
      final result = await client.listTools().timeout(_requestTimeout);
      return result.tools;
    } catch (_) {
      await resetClient();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> callTool(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    if (!isAvailable) {
      throw StateError(
        'Online MCP services are disabled or backend settings are incomplete.',
      );
    }
    try {
      final client = await _ensureConnected();
      final result = await client
          .callTool(
            mcp.CallToolRequest(name: toolName, arguments: arguments),
          )
          .timeout(_requestTimeout);

      final parsed = _extractResultPayload(result);
      if (result.isError) {
        final errText =
            parsed['error']?.toString() ??
            parsed['text']?.toString() ??
            'Backend MCP tool $toolName failed.';
        throw StateError(errText);
      }
      return parsed;
    } catch (_) {
      await resetClient();
      rethrow;
    }
  }

  Map<String, dynamic> _extractResultPayload(mcp.CallToolResult result) {
    final structured = result.structuredContent;
    if (structured != null && structured.isNotEmpty) {
      return Map<String, dynamic>.from(structured);
    }
    for (final block in result.content) {
      if (block is mcp.TextContent && block.text.trim().isNotEmpty) {
        final raw = block.text.trim();
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            return decoded;
          }
          return {'data': decoded};
        } catch (_) {
          return {'text': raw};
        }
      }
    }
    return const {};
  }

  Future<void> resetClient() async {
    final client = _client;
    final transport = _transport;
    _client = null;
    _transport = null;
    _connectFuture = null;
    _connectedSignature = null;
    if (client != null) {
      try {
        await client.close();
      } catch (_) {}
    }
    if (transport != null) {
      try {
        await transport.close();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    _connectionService.configNotifier.removeListener(_onConfigChanged);
    await resetClient();
  }
}
