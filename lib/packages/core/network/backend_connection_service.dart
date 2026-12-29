import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/feature_flags.dart';
import 'backend_connection_config.dart';

/// Persists non-hardcoded backend endpoint settings and secure auth credentials.
///
/// Nothing is hardcoded: defaults are empty unless explicitly configured by the
/// user in Settings or supplied via optional build-time `--dart-define` flags.
class BackendConnectionService {
  BackendConnectionService({
    required SharedPreferences sharedPreferences,
    FlutterSecureStorage? secureStorage,
  }) : _prefs = sharedPreferences,
       _secureStorage =
           secureStorage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(resetOnError: false),
             iOptions: IOSOptions(
               accessibility: KeychainAccessibility.unlocked_this_device,
             ),
             mOptions: MacOsOptions(
               accessibility: KeychainAccessibility.unlocked_this_device,
             ),
           );

  static const String _prefBaseUrlKey = 'coozy_backend_base_url';
  static const String _prefMcpPathKey = 'coozy_backend_mcp_path';
  static const String _prefAuthModeKey = 'coozy_backend_auth_mode';
  static const String _prefOnlineSyncKey = 'coozy_backend_online_sync_enabled';
  static const String _prefAllowLocalHttpKey = 'coozy_backend_allow_local_http';

  static const String _secBearerTokenKey = 'coozy_backend_bearer_token';
  static const String _secApiKeyKey = 'coozy_backend_api_key';

  // Optional build-time overrides; empty when not supplied.
  static const String _envBaseUrl = String.fromEnvironment('COOZY_BACKEND_URL');
  static const String _envMcpPath = String.fromEnvironment('COOZY_MCP_PATH');

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage;

  final ValueNotifier<BackendConnectionConfig> configNotifier = ValueNotifier(
    const BackendConnectionConfig(),
  );

  String? _cachedBearerToken;
  String? _cachedApiKey;
  bool _initialized = false;

  BackendConnectionConfig get currentConfig => configNotifier.value;

  String? get cachedBearerToken => _cachedBearerToken;

  String? get cachedApiKey => _cachedApiKey;

  bool get hasCredential {
    return switch (currentConfig.authMode) {
      BackendAuthMode.bearerToken =>
        _cachedBearerToken != null && _cachedBearerToken!.trim().isNotEmpty,
      BackendAuthMode.apiKey =>
        _cachedApiKey != null && _cachedApiKey!.trim().isNotEmpty,
    };
  }

  /// True only when the global feature flag is enabled AND valid runtime
  /// endpoint + credential settings exist.
  bool get isMcpReady =>
      FeatureFlags.isOnlineMcpEnabled &&
      currentConfig.hasValidBaseUrl &&
      hasCredential;

  /// True when online sync is enabled (via feature flag or user toggle) and
  /// valid runtime endpoint + credential settings exist.
  bool get isRemoteSyncReady =>
      (FeatureFlags.isOnlineMcpEnabled || currentConfig.onlineSyncEnabled) &&
      currentConfig.hasValidBaseUrl &&
      hasCredential;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final savedUrl = _prefs.getString(_prefBaseUrlKey);
    final savedPath = _prefs.getString(_prefMcpPathKey);
    final savedAuthMode = _prefs.getString(_prefAuthModeKey);
    final savedOnlineSync = _prefs.getBool(_prefOnlineSyncKey) ?? false;
    final savedAllowLocalHttp = _prefs.getBool(_prefAllowLocalHttpKey) ?? false;

    final resolvedUrl = (savedUrl != null && savedUrl.trim().isNotEmpty)
        ? savedUrl.trim()
        : _envBaseUrl.trim();
    final resolvedPath = (savedPath != null && savedPath.trim().isNotEmpty)
        ? savedPath.trim()
        : (_envMcpPath.trim().isNotEmpty ? _envMcpPath.trim() : '/api/v1/mcp');

    try {
      _cachedBearerToken = await _secureStorage.read(key: _secBearerTokenKey);
      _cachedApiKey = await _secureStorage.read(key: _secApiKeyKey);
    } catch (_) {
      _cachedBearerToken = null;
      _cachedApiKey = null;
    }

    configNotifier.value = BackendConnectionConfig(
      baseUrl: resolvedUrl,
      mcpPath: resolvedPath,
      authMode: BackendAuthMode.fromStorage(savedAuthMode),
      onlineSyncEnabled: savedOnlineSync,
      allowLocalHttp: savedAllowLocalHttp,
    );
  }

  Future<void> saveSettings({
    required BackendConnectionConfig config,
    String? credentialSecret,
    bool updateCredential = false,
  }) async {
    final normalized = config.copyWith(
      baseUrl: config.normalizedBaseUrl,
      mcpPath: config.normalizedMcpPath,
    );

    await Future.wait([
      _prefs.setString(_prefBaseUrlKey, normalized.baseUrl),
      _prefs.setString(_prefMcpPathKey, normalized.mcpPath),
      _prefs.setString(_prefAuthModeKey, normalized.authMode.name),
      _prefs.setBool(_prefOnlineSyncKey, normalized.onlineSyncEnabled),
      _prefs.setBool(_prefAllowLocalHttpKey, normalized.allowLocalHttp),
    ]);

    if (updateCredential) {
      final trimmedSecret = credentialSecret?.trim() ?? '';
      switch (normalized.authMode) {
        case BackendAuthMode.bearerToken:
          _cachedBearerToken = trimmedSecret.isEmpty ? null : trimmedSecret;
          if (trimmedSecret.isEmpty) {
            await _secureStorage.delete(key: _secBearerTokenKey);
          } else {
            await _secureStorage.write(
              key: _secBearerTokenKey,
              value: trimmedSecret,
            );
          }
        case BackendAuthMode.apiKey:
          _cachedApiKey = trimmedSecret.isEmpty ? null : trimmedSecret;
          if (trimmedSecret.isEmpty) {
            await _secureStorage.delete(key: _secApiKeyKey);
          } else {
            await _secureStorage.write(
              key: _secApiKeyKey,
              value: trimmedSecret,
            );
          }
      }
    }

    configNotifier.value = normalized;
  }

  Future<void> clearAll() async {
    _cachedBearerToken = null;
    _cachedApiKey = null;
    await Future.wait([
      _prefs.remove(_prefBaseUrlKey),
      _prefs.remove(_prefMcpPathKey),
      _prefs.remove(_prefAuthModeKey),
      _prefs.remove(_prefOnlineSyncKey),
      _prefs.remove(_prefAllowLocalHttpKey),
      _secureStorage.delete(key: _secBearerTokenKey),
      _secureStorage.delete(key: _secApiKeyKey),
    ]);
    configNotifier.value = const BackendConnectionConfig();
  }

  Map<String, String> buildAuthHeaders() {
    switch (currentConfig.authMode) {
      case BackendAuthMode.bearerToken:
        final token = _cachedBearerToken?.trim();
        if (token != null && token.isNotEmpty) {
          return {'Authorization': 'Bearer $token'};
        }
      case BackendAuthMode.apiKey:
        final apiKey = _cachedApiKey?.trim();
        if (apiKey != null && apiKey.isNotEmpty) {
          return {'X-Api-Key': apiKey};
        }
    }
    return const {};
  }

  void dispose() {
    configNotifier.dispose();
  }
}
