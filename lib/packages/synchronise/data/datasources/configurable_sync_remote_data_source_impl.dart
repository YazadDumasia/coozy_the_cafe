import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:http/http.dart' as http;

import '../models/sync_batch_dto.dart';
import '../models/sync_chunk_dto.dart';
import 'sync_mock_remote_data_source_impl.dart';
import 'sync_remote_data_source.dart';
import 'sync_remote_data_source_impl.dart';

/// Dynamically routes sync calls to the live backend when online sync/MCP is
/// enabled and a non-hardcoded backend configuration is provided; otherwise falls
/// back safely to local mock sync so offline operation never hiccups.
class ConfigurableSyncRemoteDataSource implements SyncRemoteDataSource {
  ConfigurableSyncRemoteDataSource({
    required this.connectionService,
    required this._httpClient,
    SyncRemoteDataSource? fallbackDataSource,
  }) : _fallbackDataSource =
           fallbackDataSource ?? SyncMockRemoteDataSourceImpl();

  final BackendConnectionService connectionService;
  final http.Client _httpClient;
  final SyncRemoteDataSource _fallbackDataSource;

  SyncRemoteDataSource _resolveDelegate() {
    if (!connectionService.isRemoteSyncReady) {
      return _fallbackDataSource;
    }
    final cfg = connectionService.currentConfig;
    return SyncRemoteDataSourceImpl(
      client: _httpClient,
      baseUrl: cfg.normalizedBaseUrl,
      allowLocalHttp: cfg.allowLocalHttp,
      getAuthToken: () => cfg.authMode == BackendAuthMode.bearerToken
          ? connectionService.cachedBearerToken
          : null,
      getApiKey: () => cfg.authMode == BackendAuthMode.apiKey
          ? connectionService.cachedApiKey
          : null,
    );
  }

  @override
  Future<Map<String, dynamic>> fetchSnapshot() =>
      _resolveDelegate().fetchSnapshot();

  @override
  Future<Map<String, dynamic>> fetchDelta({
    String? cursor,
    int? cursorId,
    String? entityType,
    String? entityTypes,
    int? limit,
    String? deviceId,
  }) => _resolveDelegate().fetchDelta(
    cursor: cursor,
    cursorId: cursorId,
    entityType: entityType,
    entityTypes: entityTypes,
    limit: limit,
    deviceId: deviceId,
  );

  @override
  Future<SyncBatchMutationsResponse> pushBatchMutations(
    SyncBatchMutationsRequest request,
  ) => _resolveDelegate().pushBatchMutations(request);

  @override
  Future<Map<String, dynamic>> pushOrdersChunk(
    SyncChunkedOrdersRequest request,
  ) => _resolveDelegate().pushOrdersChunk(request);

  @override
  Future<Map<String, dynamic>> pushInvoicesChunk(
    SyncChunkedInvoicesRequest request,
  ) => _resolveDelegate().pushInvoicesChunk(request);

  @override
  Future<Map<String, dynamic>> pushActivityLogsChunk(
    SyncChunkedActivityLogsRequest request,
  ) => _resolveDelegate().pushActivityLogsChunk(request);
}
