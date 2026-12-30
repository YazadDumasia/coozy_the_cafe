abstract class SyncChunkRequest {
  const SyncChunkRequest({
    required this.cafeId,
    required this.deviceId,
    required this.batchSessionId,
    required this.chunkIndex,
    required this.totalChunks,
    this.batchSize = 20,
    required this.isLastBatch,
    required this.mutationIds,
  });

  final String cafeId;
  final String deviceId;
  final String batchSessionId;
  final int chunkIndex;
  final int totalChunks;
  final int batchSize;
  final bool isLastBatch;
  final List<int> mutationIds;

  String get payloadKey;
  List<Map<String, dynamic>> get records;

  Map<String, dynamic> toJson() {
    return {
      'cafeId': cafeId,
      'deviceId': deviceId,
      'batchSessionId': batchSessionId,
      'chunkIndex': chunkIndex,
      'totalChunks': totalChunks,
      'batchSize': batchSize,
      'isLastBatch': isLastBatch,
      'mutationIds': mutationIds,
      payloadKey: records,
    };
  }
}

class SyncChunkedOrdersRequest extends SyncChunkRequest {
  final List<Map<String, dynamic>> orders;

  const SyncChunkedOrdersRequest({
    required super.cafeId,
    required super.deviceId,
    required super.batchSessionId,
    required super.chunkIndex,
    required super.totalChunks,
    super.batchSize = 20,
    required super.isLastBatch,
    required super.mutationIds,
    required this.orders,
  });

  @override
  String get payloadKey => 'orders';

  @override
  List<Map<String, dynamic>> get records => orders;
}

class SyncChunkedInvoicesRequest extends SyncChunkRequest {
  final List<Map<String, dynamic>> invoices;

  const SyncChunkedInvoicesRequest({
    required super.cafeId,
    required super.deviceId,
    required super.batchSessionId,
    required super.chunkIndex,
    required super.totalChunks,
    super.batchSize = 20,
    required super.isLastBatch,
    required super.mutationIds,
    required this.invoices,
  });

  @override
  String get payloadKey => 'invoices';

  @override
  List<Map<String, dynamic>> get records => invoices;
}

class SyncChunkedActivityLogsRequest extends SyncChunkRequest {
  final List<Map<String, dynamic>> activityLogs;

  const SyncChunkedActivityLogsRequest({
    required super.cafeId,
    required super.deviceId,
    required super.batchSessionId,
    required super.chunkIndex,
    required super.totalChunks,
    super.batchSize = 20,
    required super.isLastBatch,
    required super.mutationIds,
    required this.activityLogs,
  });

  @override
  String get payloadKey => 'activityLogs';

  @override
  List<Map<String, dynamic>> get records => activityLogs;
}
