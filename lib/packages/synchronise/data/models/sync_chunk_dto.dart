class SyncChunkedOrdersRequest {
  final String cafeId;
  final String deviceId;
  final String batchSessionId;
  final int chunkIndex;
  final int totalChunks;
  final int batchSize;
  final bool isLastBatch;
  final List<int> mutationIds;
  final List<Map<String, dynamic>> orders;

  const SyncChunkedOrdersRequest({
    required this.cafeId,
    required this.deviceId,
    required this.batchSessionId,
    required this.chunkIndex,
    required this.totalChunks,
    this.batchSize = 20,
    required this.isLastBatch,
    required this.mutationIds,
    required this.orders,
  });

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
      'orders': orders,
    };
  }
}

class SyncChunkedInvoicesRequest {
  final String cafeId;
  final String deviceId;
  final String batchSessionId;
  final int chunkIndex;
  final int totalChunks;
  final int batchSize;
  final bool isLastBatch;
  final List<int> mutationIds;
  final List<Map<String, dynamic>> invoices;

  const SyncChunkedInvoicesRequest({
    required this.cafeId,
    required this.deviceId,
    required this.batchSessionId,
    required this.chunkIndex,
    required this.totalChunks,
    this.batchSize = 20,
    required this.isLastBatch,
    required this.mutationIds,
    required this.invoices,
  });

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
      'invoices': invoices,
    };
  }
}
