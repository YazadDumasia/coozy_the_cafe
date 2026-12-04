class SyncBatchMutationsRequest {
  final String cafeId;
  final String deviceId;
  final String batchId;
  final String clientTimestamp;
  final List<Map<String, dynamic>> mutations;

  const SyncBatchMutationsRequest({
    required this.cafeId,
    required this.deviceId,
    required this.batchId,
    required this.clientTimestamp,
    required this.mutations,
  });

  Map<String, dynamic> toJson() {
    return {
      'cafeId': cafeId,
      'deviceId': deviceId,
      'batchId': batchId,
      'clientTimestamp': clientTimestamp,
      'mutations': mutations,
    };
  }
}

class SyncBatchMutationsResponse {
  final bool success;
  final int statusCode;
  final String batchId;
  final int totalCount;
  final int successCount;
  final int failureCount;
  final List<int> processedMutationIds;
  final List<Map<String, dynamic>> failures;

  const SyncBatchMutationsResponse({
    required this.success,
    required this.statusCode,
    required this.batchId,
    required this.totalCount,
    required this.successCount,
    required this.failureCount,
    required this.processedMutationIds,
    required this.failures,
  });

  factory SyncBatchMutationsResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    final processed =
        (data['processedMutationIds'] as List<dynamic>?)
            ?.map((e) => (e as num).toInt())
            .toList() ??
        [];
    final failList =
        (data['failures'] as List<dynamic>?)
            ?.map((e) => e as Map<String, dynamic>)
            .toList() ??
        [];

    return SyncBatchMutationsResponse(
      success: json['success'] as bool? ?? true,
      statusCode: json['statusCode'] as int? ?? 200,
      batchId: data['batchId'] as String? ?? '',
      totalCount: (data['totalCount'] as num?)?.toInt() ?? processed.length,
      successCount: (data['successCount'] as num?)?.toInt() ?? processed.length,
      failureCount: (data['failureCount'] as num?)?.toInt() ?? failList.length,
      processedMutationIds: processed,
      failures: failList,
    );
  }
}
