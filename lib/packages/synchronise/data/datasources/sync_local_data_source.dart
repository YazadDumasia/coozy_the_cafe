import 'dart:convert';

import 'package:drift/drift.dart' as drift;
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

  /// Marks user_activity_logs rows clean after chunked push acknowledgment.
  Future<void> markActivityLogsSyncedByHashIds(List<String> hashIds) {
    return db.userActivityLogsDao.markSyncedByHashIds(hashIds);
  }

  /// Applies one delta pull chunk of user_activity_logs items & tombstones.
  Future<int> ingestActivityDeltaChunk({
    required List<dynamic> items,
    required List<dynamic> tombstones,
    bool includeOwnerTier = true,
    bool canViewActivity = true,
  }) async {
    int applied = 0;

    for (final rawTombstone in tombstones) {
      if (rawTombstone is! Map) continue;
      final t = Map<String, dynamic>.from(rawTombstone);
      final entityType =
          (t['entity_type'] ?? t['entityType'])?.toString() ?? '';
      if (entityType != 'user_activity_logs') continue;
      final hashId =
          (t['record_hash_id'] ?? t['recordHashId'])?.toString().trim() ?? '';
      if (hashId.isEmpty) continue;
      if (await db.userActivityLogsDao.deleteByHashId(hashId)) {
        applied++;
      }
    }

    if (!canViewActivity || items.isEmpty) {
      return applied;
    }

    await db.warmUp();
    final usersRows = await db
        .customSelect('SELECT id, hash_id, username FROM user_logins')
        .get();
    final idByHash = <String, int>{};
    final idByUsername = <String, int>{};
    for (final row in usersRows) {
      final id = row.read<int>('id');
      final hash = row.read<String>('hash_id').trim();
      final uname = row.read<String>('username').trim().toLowerCase();
      if (hash.isNotEmpty) idByHash[hash] = id;
      if (uname.isNotEmpty) idByUsername[uname] = id;
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    for (final rawEntry in items) {
      if (rawEntry is! Map) continue;
      final entry = Map<String, dynamic>.from(rawEntry);
      final wrapperType = (entry['entity_type'] ?? entry['entityType'])
          ?.toString();
      if (wrapperType != null &&
          wrapperType.isNotEmpty &&
          wrapperType != 'user_activity_logs' &&
          entry['payload'] is Map) {
        continue;
      }

      final payload = entry['payload'] is Map
          ? Map<String, dynamic>.from(entry['payload'] as Map)
          : entry;
      final hashId =
          (payload['hashId'] ??
                  payload['hash_id'] ??
                  entry['record_hash_id'] ??
                  entry['recordHashId'])
              ?.toString()
              .trim() ??
          '';
      if (hashId.isEmpty) continue;

      final actorTier =
          ((payload['actorTier'] ?? payload['actor_tier']) as num?)?.toInt() ??
          3;
      final targetTier =
          ((payload['targetTier'] ?? payload['target_tier']) as num?)?.toInt();
      if (!includeOwnerTier &&
          (actorTier <= 1 || (targetTier != null && targetTier <= 1))) {
        continue;
      }

      final actorUserHashId =
          (payload['actorUserHashId'] ?? payload['actor_user_hash_id'])
              ?.toString();
      final actorUsername =
          (payload['actorUsername'] ?? payload['actor_username'])?.toString() ??
          'system';
      final actorDisplayName =
          (payload['actorDisplayName'] ?? payload['actor_display_name'])
              ?.toString() ??
          actorUsername;
      final actorRoleName =
          (payload['actorRoleName'] ?? payload['actor_role_name'])
              ?.toString() ??
          'staff';
      final targetUserHashId =
          (payload['targetUserHashId'] ?? payload['target_user_hash_id'])
              ?.toString();
      final targetUsername =
          (payload['targetUsername'] ?? payload['target_username'])?.toString();

      final mappedActorId =
          (actorUserHashId != null ? idByHash[actorUserHashId] : null) ??
          idByUsername[actorUsername.trim().toLowerCase()] ??
          ((payload['actorUserId'] ?? payload['actor_user_id']) as num?)
              ?.toInt();
      final mappedTargetId =
          (targetUserHashId != null ? idByHash[targetUserHashId] : null) ??
          (targetUsername != null
              ? idByUsername[targetUsername.trim().toLowerCase()]
              : null) ??
          ((payload['targetUserId'] ?? payload['target_user_id']) as num?)
              ?.toInt();

      final createdMs =
          ((payload['createdAtMs'] ?? payload['created_at_ms']) as num?)
              ?.toInt() ??
          DateTime.now().toUtc().millisecondsSinceEpoch;
      final createdAtDt =
          DateTime.tryParse(
            (payload['createdAt'] ?? payload['created_at'])?.toString() ?? '',
          )?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(createdMs, isUtc: true);
      final dayKey =
          (payload['dayKey'] ?? payload['day_key'])?.toString() ??
          '${createdAtDt.year.toString().padLeft(4, '0')}-${createdAtDt.month.toString().padLeft(2, '0')}-${createdAtDt.day.toString().padLeft(2, '0')}';

      final safeDiffJson = _redactDiffPayload(
        payload['beforeAfter'] ??
            payload['before_after'] ??
            payload['beforeAfterJson'],
      );

      await db.userActivityLogsDao.upsertSyncedLog(
        UserActivityLogsTableCompanion(
          hashId: drift.Value(hashId),
          actorUserId: drift.Value(mappedActorId),
          actorUserHashId: drift.Value(actorUserHashId),
          actorUsername: drift.Value(actorUsername),
          actorDisplayName: drift.Value(actorDisplayName),
          actorRoleName: drift.Value(actorRoleName),
          actorTier: drift.Value(actorTier.clamp(1, 3)),
          targetUserId: drift.Value(mappedTargetId),
          targetUserHashId: drift.Value(targetUserHashId),
          targetUsername: drift.Value(targetUsername),
          targetTier: drift.Value(targetTier?.clamp(1, 3)),
          operationType: drift.Value(
            (payload['operationType'] ?? payload['operation_type'])
                    ?.toString() ??
                'update',
          ),
          module: drift.Value(payload['module']?.toString() ?? 'settings'),
          entityType: drift.Value(
            (payload['entityType'] ?? payload['entity_type'])?.toString() ??
                'record',
          ),
          entityId: drift.Value(
            (payload['entityId'] ?? payload['entity_id'])?.toString(),
          ),
          title: drift.Value(payload['title']?.toString() ?? ''),
          summary: drift.Value(payload['summary']?.toString() ?? ''),
          beforeAfterJson: drift.Value(safeDiffJson),
          dayKey: drift.Value(dayKey),
          createdAtMs: drift.Value(createdMs),
          createdAt: drift.Value(createdAtDt.toIso8601String()),
          updatedAt: drift.Value(nowIso),
          isDirty: const drift.Value(false),
          lastSyncedAt: drift.Value(nowIso),
        ),
      );
      applied++;
    }

    return applied;
  }

  static final RegExp _sensitiveFieldRegex = RegExp(
    r'(password|passwd|secret|token|hash|salt|api_key|apikey|pin|otp|authorization|cookie|credential)',
    caseSensitive: false,
  );

  String _redactDiffPayload(dynamic rawDiff) {
    List<dynamic> list = const [];
    if (rawDiff is List) {
      list = rawDiff;
    } else if (rawDiff is String && rawDiff.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawDiff);
        if (decoded is List) list = decoded;
      } catch (_) {}
    }
    if (list.isEmpty) return '[]';

    final sanitized = <Map<String, dynamic>>[];
    for (final item in list) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final field = map['field']?.toString() ?? '';
      if (field.isEmpty) continue;
      if (_sensitiveFieldRegex.hasMatch(field)) {
        sanitized.add({
          'field': field,
          if (map['before'] != null) 'before': '[REDACTED]',
          if (map['after'] != null) 'after': '[REDACTED]',
        });
      } else {
        sanitized.add({
          'field': field,
          if (map['before'] != null) 'before': map['before'].toString(),
          if (map['after'] != null) 'after': map['after'].toString(),
        });
      }
    }
    return jsonEncode(sanitized);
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
