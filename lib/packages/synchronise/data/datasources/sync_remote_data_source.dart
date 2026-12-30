import '../../data/models/sync_batch_dto.dart';
import '../../data/models/sync_chunk_dto.dart';

abstract class SyncRemoteDataSource {
  /// Fetches the latest global cafe database snapshot from the backend
  Future<Map<String, dynamic>> fetchSnapshot();

  /// Fetches server changes after an optional ISO-8601 cursor and page size.
  Future<Map<String, dynamic>> fetchDelta({
    String? cursor,
    int? cursorId,
    String? entityType,
    String? entityTypes,
    int? limit,
    String? deviceId,
  });

  /// Pushes a batch of queued mutations to the backend
  Future<SyncBatchMutationsResponse> pushBatchMutations(
    SyncBatchMutationsRequest request,
  );

  /// Pushes a chunk of up to 20 orders with items
  Future<Map<String, dynamic>> pushOrdersChunk(
    SyncChunkedOrdersRequest request,
  );

  /// Pushes a chunk of up to 20 invoices with items/transactions
  Future<Map<String, dynamic>> pushInvoicesChunk(
    SyncChunkedInvoicesRequest request,
  );

  /// Pushes a chunk of up to 20 user activity audit logs
  Future<Map<String, dynamic>> pushActivityLogsChunk(
    SyncChunkedActivityLogsRequest request,
  );
}
