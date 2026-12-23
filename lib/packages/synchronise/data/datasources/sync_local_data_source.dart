import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';

import '../../data/models/sync_mutation_dto.dart';

/// Encodes large snapshot map in a background isolate to keep UI thread 100% fluid.
String _encodeSnapshotInIsolate(Map<String, dynamic> snapshot) {
  return jsonEncode(snapshot);
}

class SyncLocalDataSource {
  final CoozyDatabase db;

  SyncLocalDataSource(this.db);

  /// Enqueues a mutation into the Drift SyncQueueTable
  Future<int> enqueueMutation({
    required String entityType,
    required String operation,
    String? recordHashId,
    required Map<String, dynamic> payload,
  }) async {
    return db.syncQueueDao.enqueueMutation(
      entityType: entityType,
      operation: operation,
      recordHashId: recordHashId,
      payload: payload,
    );
  }

  /// Gets pending mutations for push
  Future<List<SyncMutationDto>> getPendingMutations({int limit = 50}) async {
    final entries = await db.syncQueueDao.getPendingMutations(limit: limit);
    return entries
        .map(
          (e) => SyncMutationDto(
            id: e.id,
            entityType: e.entityType,
            operation: SyncMutationDto.fromJson(e.toJson()).operation,
            recordHashId: e.recordHashId,
            payload: (jsonDecode(e.payload) as Map<String, dynamic>?) ?? {},
            createdAt: e.createdAt,
            retryCount: e.retryCount,
            status: e.status,
            lastError: e.lastError,
            lastAttemptAt: e.lastAttemptAt,
          ),
        )
        .toList();
  }

  /// Marks a batch of mutation IDs as processing
  Future<void> markMutationsProcessing(List<int> ids) async {
    await db.syncQueueDao.markMutationsProcessing(ids);
  }

  /// Marks a batch of mutation IDs as completed (fail-safe confirmed)
  Future<void> markMutationsCompleted(List<int> ids) async {
    await db.syncQueueDao.markMutationsCompleted(ids);
  }

  /// Marks an individual mutation as failed
  Future<void> markMutationFailed(int id, String error) async {
    await db.syncQueueDao.markMutationFailed(id, error);
  }

  /// Resets stale/failed mutations back to pending
  Future<int> resetPendingMutations() async {
    return db.syncQueueDao.resetPendingMutations();
  }

  Future<List<SyncMutationDto>> getFailedMutations({int limit = 100}) async {
    final entries = await db.syncQueueDao.getFailedMutations(limit: limit);
    return entries
        .map(
          (e) => SyncMutationDto(
            id: e.id,
            entityType: e.entityType,
            operation: SyncMutationDto.fromJson(e.toJson()).operation,
            recordHashId: e.recordHashId,
            payload: (jsonDecode(e.payload) as Map<String, dynamic>?) ?? {},
            createdAt: e.createdAt,
            retryCount: e.retryCount,
            status: e.status,
            lastError: e.lastError,
            lastAttemptAt: e.lastAttemptAt,
          ),
        )
        .toList();
  }

  Future<bool> retryMutation(int id) => db.syncQueueDao.retryMutation(id);

  Future<bool> discardMutation(int id) => db.syncQueueDao.discardMutation(id);

  /// Real-time stream of pending mutation count
  Stream<int> watchPendingCount() {
    return db.syncQueueDao.watchPendingCount();
  }

  /// Immediate count of pending mutations
  Future<int> getPendingCount() async {
    return db.syncQueueDao.getPendingCount();
  }

  /// Ingests a full JSON snapshot map into Drift database using DatabaseJsonExportService
  Future<int> ingestSnapshot(
    Map<String, dynamic> snapshotData, {
    void Function(double progress, String status)? onProgress,
  }) async {
    // Offload heavy JSON string serialization to a background isolate (compute)
    final jsonString = await compute(_encodeSnapshotInIsolate, snapshotData);
    final service = DatabaseJsonExportService(db);
    return service.importFromJsonString(jsonString, onProgress: onProgress);
  }
}
