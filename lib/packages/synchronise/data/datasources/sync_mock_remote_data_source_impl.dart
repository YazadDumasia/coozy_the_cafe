import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/sync_batch_dto.dart';
import '../../data/models/sync_chunk_dto.dart';
import 'sync_remote_data_source.dart';

/// Staging & Mock Implementation of the Sync Remote Data Source.
/// Provides realistic response delays and returns 200 OK acknowledgments,
/// enabling complete end-to-end testing without waiting for live backend deployment.
class SyncMockRemoteDataSourceImpl implements SyncRemoteDataSource {
  final Map<String, dynamic>? mockSnapshotData;

  SyncMockRemoteDataSourceImpl({this.mockSnapshotData});

  @override
  Future<Map<String, dynamic>> fetchSnapshot() async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 600));

    debugPrint('SyncMockRemoteDataSource: fetchSnapshot called.');
    if (mockSnapshotData != null) {
      return mockSnapshotData!;
    }

    // Default clean baseline snapshot for new installations
    return {
      'snapshotVersion': '1.0.0',
      'serverTimestamp': DateTime.now().toUtc().toIso8601String(),
      'cafeId': 'coozy_cafe_main',
      'table_info': <Map<String, dynamic>>[],
      'categories': <Map<String, dynamic>>[],
      'subcategories': <Map<String, dynamic>>[],
      'menu_items': <Map<String, dynamic>>[],
      'combos': <Map<String, dynamic>>[],
      'reservations': <Map<String, dynamic>>[],
    };
  }

  @override
  Future<Map<String, dynamic>> fetchDelta({
    String? cursor,
    int? cursorId,
    String? entityType,
    String? entityTypes,
    int? limit,
    String? deviceId,
  }) async {
    await Future.delayed(const Duration(milliseconds: 300));

    final serverTime = DateTime.now().toUtc().toIso8601String();
    debugPrint(
      'SyncMockRemoteDataSource: fetchDelta called '
      '(cursor: $cursor, cursorId: $cursorId, entityType: $entityType, entityTypes: $entityTypes, limit: $limit).',
    );

    return {
      'cursor': serverTime,
      'next_cursor_id': 0,
      'has_more': false,
      'server_time': serverTime,
      'items': <Map<String, dynamic>>[],
      'tombstones': <Map<String, dynamic>>[],
      'changes': <Map<String, dynamic>>[],
    };
  }

  @override
  Future<SyncBatchMutationsResponse> pushBatchMutations(
    SyncBatchMutationsRequest request,
  ) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final processedIds = request.mutations
        .map((m) => (m['mutationId'] as num?)?.toInt() ?? 0)
        .where((id) => id > 0)
        .toList();

    debugPrint(
      'SyncMockRemoteDataSource: pushBatchMutations received ${request.mutations.length} items. Acknowledging: $processedIds',
    );

    return SyncBatchMutationsResponse(
      success: true,
      statusCode: 200,
      batchId: request.batchId,
      totalCount: request.mutations.length,
      successCount: request.mutations.length,
      failureCount: 0,
      processedMutationIds: processedIds,
      failures: const [],
    );
  }

  @override
  Future<Map<String, dynamic>> pushOrdersChunk(
    SyncChunkedOrdersRequest request,
  ) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final orderHashIds = request.orders
        .map((o) => o['hashId'] as String? ?? '')
        .where((h) => h.isNotEmpty)
        .toList();

    debugPrint(
      'SyncMockRemoteDataSource: pushOrdersChunk [${request.chunkIndex}/${request.totalChunks}] with ${request.orders.length} orders acknowledged.',
    );

    return {
      'success': true,
      'statusCode': 200,
      'batchSessionId': request.batchSessionId,
      'chunkIndex': request.chunkIndex,
      'committedCount': request.orders.length,
      'processedOrderHashIds': orderHashIds,
    };
  }

  @override
  Future<Map<String, dynamic>> pushInvoicesChunk(
    SyncChunkedInvoicesRequest request,
  ) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final invoiceHashIds = request.invoices
        .map((inv) => inv['hashId'] as String? ?? '')
        .where((h) => h.isNotEmpty)
        .toList();

    debugPrint(
      'SyncMockRemoteDataSource: pushInvoicesChunk [${request.chunkIndex}/${request.totalChunks}] with ${request.invoices.length} invoices acknowledged.',
    );

    return {
      'success': true,
      'statusCode': 200,
      'batchSessionId': request.batchSessionId,
      'chunkIndex': request.chunkIndex,
      'committedCount': request.invoices.length,
      'processedInvoiceHashIds': invoiceHashIds,
    };
  }

  @override
  Future<Map<String, dynamic>> pushActivityLogsChunk(
    SyncChunkedActivityLogsRequest request,
  ) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final logHashIds = request.activityLogs
        .map(
          (entry) =>
              entry['hashId'] as String? ?? entry['hash_id'] as String? ?? '',
        )
        .where((h) => h.isNotEmpty)
        .toList();

    debugPrint(
      'SyncMockRemoteDataSource: pushActivityLogsChunk [${request.chunkIndex}/${request.totalChunks}] with ${request.activityLogs.length} activity logs acknowledged.',
    );

    return {
      'success': true,
      'statusCode': 200,
      'batchSessionId': request.batchSessionId,
      'chunkIndex': request.chunkIndex,
      'committedCount': request.activityLogs.length,
      'processedActivityLogHashIds': logHashIds,
    };
  }
}
