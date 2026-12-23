import 'dart:convert';

import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'sync_queue_dao.g.dart';

@DriftAccessor(tables: [SyncQueueTable])
class SyncQueueDao extends DatabaseAccessor<CoozyDatabase>
    with _$SyncQueueDaoMixin {
  SyncQueueDao(super.db);

  /// Enqueues a new sync mutation (CREATE, UPDATE, DELETE, REORDER)
  Future<int> enqueueMutation({
    required String entityType,
    required String operation,
    String? recordHashId,
    required Map<String, dynamic> payload,
  }) async {
    return into(syncQueueTable).insert(
      SyncQueueTableCompanion.insert(
        entityType: entityType,
        operation: operation,
        recordHashId: Value(recordHashId),
        payload: jsonEncode(payload),
        createdAt: Value(DateTime.now().toUtc().toIso8601String()),
        status: const Value('PENDING'),
      ),
    );
  }

  /// Retrieves up to [limit] pending mutations in chronological order
  Future<List<SyncQueueEntry>> getPendingMutations({int limit = 50}) async {
    final query = select(syncQueueTable)
      ..where((t) => t.status.equals('PENDING'))
      ..orderBy([(t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc)])
      ..limit(limit);
    return query.get();
  }

  /// Marks a list of mutation IDs as PROCESSING
  Future<void> markMutationsProcessing(List<int> ids) async {
    if (ids.isEmpty) return;
    final now = DateTime.now().toUtc().toIso8601String();
    await (update(syncQueueTable)..where((t) => t.id.isIn(ids))).write(
      SyncQueueTableCompanion(
        status: const Value('PROCESSING'),
        lastAttemptAt: Value(now),
      ),
    );
  }

  /// Marks processed mutation IDs as COMPLETED
  Future<void> markMutationsCompleted(List<int> ids) async {
    if (ids.isEmpty) return;
    await (update(syncQueueTable)..where((t) => t.id.isIn(ids))).write(
      const SyncQueueTableCompanion(status: Value('COMPLETED')),
    );
  }

  /// Marks a mutation as FAILED with error message and increments retryCount
  Future<void> markMutationFailed(int id, String error) async {
    final entry = await (select(
      syncQueueTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    final currentRetries = entry?.retryCount ?? 0;
    await (update(syncQueueTable)..where((t) => t.id.equals(id))).write(
      SyncQueueTableCompanion(
        status: const Value('FAILED'),
        retryCount: Value(currentRetries + 1),
        lastError: Value(error),
        lastAttemptAt: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );
  }

  /// Resets any stale PROCESSING mutations back to PENDING for retry
  Future<int> resetPendingMutations() async {
    return (update(syncQueueTable)..where((t) => t.status.equals('PROCESSING')))
        .write(const SyncQueueTableCompanion(status: Value('PENDING')));
  }

  Future<List<SyncQueueEntry>> getFailedMutations({int limit = 100}) async {
    final query = select(syncQueueTable)
      ..where((t) => t.status.equals('FAILED'))
      ..orderBy([
        (t) =>
            OrderingTerm(expression: t.lastAttemptAt, mode: OrderingMode.desc),
      ])
      ..limit(limit);
    return query.get();
  }

  Future<bool> retryMutation(int id) async {
    final updated =
        await (update(syncQueueTable)
              ..where((t) => t.id.equals(id) & t.status.equals('FAILED')))
            .write(const SyncQueueTableCompanion(status: Value('PENDING')));
    return updated == 1;
  }

  Future<bool> discardMutation(int id) async {
    final deleted =
        await (delete(syncQueueTable)..where(
              (t) =>
                  t.id.equals(id) &
                  t.status.equals('FAILED') &
                  t.entityType.equals('invoices').not(),
            ))
            .go();
    return deleted == 1;
  }

  /// Stream of total pending mutations count
  Stream<int> watchPendingCount() {
    final count = syncQueueTable.id.count();
    final query = selectOnly(syncQueueTable)
      ..addColumns([count])
      ..where(syncQueueTable.status.isIn(['PENDING', 'PROCESSING', 'FAILED']));
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  /// Future count of pending mutations
  Future<int> getPendingCount() async {
    final count = syncQueueTable.id.count();
    final query = selectOnly(syncQueueTable)
      ..addColumns([count])
      ..where(syncQueueTable.status.isIn(['PENDING', 'PROCESSING', 'FAILED']));
    final result = await query.getSingle();
    return result.read(count) ?? 0;
  }

  /// Deletes completed entries older than 7 days to keep database lean
  Future<int> cleanUpCompletedEntries() async {
    final cutoff = DateTime.now()
        .subtract(const Duration(days: 7))
        .toUtc()
        .toIso8601String();
    return (delete(syncQueueTable)..where(
          (t) =>
              t.status.equals('COMPLETED') &
              t.createdAt.isSmallerThanValue(cutoff),
        ))
        .go();
  }
}
