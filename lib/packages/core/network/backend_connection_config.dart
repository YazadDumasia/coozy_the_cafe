import 'package:equatable/equatable.dart';

/// Authentication credential mode used when talking to the configured backend.
enum BackendAuthMode {
  bearerToken,
  apiKey;

  static BackendAuthMode fromStorage(String? raw) {
    for (final mode in BackendAuthMode.values) {
      if (mode.name == raw) return mode;
    }
    return BackendAuthMode.bearerToken;
  }
}

/// Runtime-configured backend connection parameters (no hardcoded hosts or secrets).
class BackendConnectionConfig extends Equatable {
  const BackendConnectionConfig({
    this.baseUrl = '',
    this.mcpPath = '/api/v1/mcp',
    this.authMode = BackendAuthMode.bearerToken,
    this.onlineSyncEnabled = false,
    this.allowLocalHttp = false,
  });

  final String baseUrl;
  final String mcpPath;
  final BackendAuthMode authMode;
  final bool onlineSyncEnabled;
  final bool allowLocalHttp;

  String get normalizedBaseUrl {
    var trimmed = baseUrl.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  String get normalizedMcpPath {
    final trimmed = mcpPath.trim();
    if (trimmed.isEmpty) return '/api/v1/mcp';
    return trimmed.startsWith('/') ? trimmed : '/$trimmed';
  }

  bool get hasValidBaseUrl => isAllowedBackendUrl(
    normalizedBaseUrl,
    allowLocalHttp: allowLocalHttp,
  );

  Uri? get mcpEndpointUri {
    if (!hasValidBaseUrl) return null;
    final parsed = Uri.tryParse('$normalizedBaseUrl$normalizedMcpPath');
    return parsed;
  }

  /// Validates that [rawUrl] is an absolute HTTPS URL, or HTTP for loopback /
  /// explicitly allowed local-network development targets.
  static bool isAllowedBackendUrl(
    String rawUrl, {
    bool allowLocalHttp = false,
  }) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.trim().isEmpty) {
      return false;
    }
    if (uri.scheme == 'https') return true;
    if (uri.scheme != 'http') return false;

    final host = uri.host.toLowerCase();
    final isLoopback =
        host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1' ||
        host == '10.0.2.2';
    return isLoopback || allowLocalHttp;
  }

  BackendConnectionConfig copyWith({
    String? baseUrl,
    String? mcpPath,
    BackendAuthMode? authMode,
    bool? onlineSyncEnabled,
    bool? allowLocalHttp,
  }) {
    return BackendConnectionConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      mcpPath: mcpPath ?? this.mcpPath,
      authMode: authMode ?? this.authMode,
      onlineSyncEnabled: onlineSyncEnabled ?? this.onlineSyncEnabled,
      allowLocalHttp: allowLocalHttp ?? this.allowLocalHttp,
    );
  }

  @override
  List<Object?> get props => [
    baseUrl,
    mcpPath,
    authMode,
    onlineSyncEnabled,
    allowLocalHttp,
  ];
}
