import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'user_activity_logs_dao.g.dart';

class ActivityKpiAggregation {
  const ActivityKpiAggregation({
    required this.totalCount,
    required this.editCount,
    required this.criticalCount,
    this.latestCreatedAtMs,
  });

  final int totalCount;
  final int editCount;
  final int criticalCount;
  final int? latestCreatedAtMs;
}

@DriftAccessor(tables: [UserActivityLogsTable, UserLoginsTable])
class UserActivityLogsDao extends DatabaseAccessor<CoozyDatabase>
    with _$UserActivityLogsDaoMixin {
  UserActivityLogsDao(super.db);

  Future<int> insertLog(UserActivityLogsTableCompanion entry) {
    return into(userActivityLogsTable).insert(entry);
  }

  Future<void> upsertSyncedLog(UserActivityLogsTableCompanion entry) {
    return into(userActivityLogsTable).insert(
      entry,
      onConflict: DoUpdate(
        (_) => entry,
        target: [userActivityLogsTable.hashId],
      ),
    );
  }

  Future<UserActivityLogData?> getById(int id) {
    return (select(
      userActivityLogsTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<UserActivityLogData?> getByHashId(String hashId) {
    return (select(
      userActivityLogsTable,
    )..where((t) => t.hashId.equals(hashId))).getSingleOrNull();
  }

  Stream<int> watchChangeTicker() {
    final maxId = userActivityLogsTable.id.max();
    final countAll = userActivityLogsTable.id.count();
    final q = selectOnly(userActivityLogsTable)..addColumns([maxId, countAll]);
    return q.watchSingle().map(
      (row) => ((row.read(maxId) ?? 0) * 100000) + (row.read(countAll) ?? 0),
    );
  }

  ({String whereSql, List<Variable<Object>> variables}) _buildWhereClause({
    required bool includeOwnerTier,
    int? personUserId,
    String? personUsername,
    String direction = 'all',
    String? operationType,
    String? module,
    String? fromDayKey,
    String? toDayKey,
    String? searchQuery,
  }) {
    final clauses = <String>[];
    final vars = <Variable<Object>>[];

    if (!includeOwnerTier) {
      clauses.add(
        'actor_tier > 1 AND (target_tier IS NULL OR target_tier > 1)',
      );
    }

    if (personUserId != null ||
        (personUsername != null && personUsername.trim().isNotEmpty)) {
      final normalizedUsername = personUsername?.trim().toLowerCase();
      if (direction == 'by_user') {
        if (personUserId != null &&
            normalizedUsername != null &&
            normalizedUsername.isNotEmpty) {
          clauses.add('(actor_user_id = ? OR lower(actor_username) = ?)');
          vars.addAll([
            Variable<int>(personUserId),
            Variable<String>(normalizedUsername),
          ]);
        } else if (personUserId != null) {
          clauses.add('actor_user_id = ?');
          vars.add(Variable<int>(personUserId));
        } else {
          clauses.add('lower(actor_username) = ?');
          vars.add(Variable<String>(normalizedUsername!));
        }
      } else if (direction == 'on_user') {
        if (personUserId != null &&
            normalizedUsername != null &&
            normalizedUsername.isNotEmpty) {
          clauses.add('(target_user_id = ? OR lower(target_username) = ?)');
          vars.addAll([
            Variable<int>(personUserId),
            Variable<String>(normalizedUsername),
          ]);
        } else if (personUserId != null) {
          clauses.add('target_user_id = ?');
          vars.add(Variable<int>(personUserId));
        } else {
          clauses.add('lower(target_username) = ?');
          vars.add(Variable<String>(normalizedUsername!));
        }
      } else {
        if (personUserId != null &&
            normalizedUsername != null &&
            normalizedUsername.isNotEmpty) {
          clauses.add(
            '(actor_user_id = ? OR target_user_id = ? OR lower(actor_username) = ? OR lower(target_username) = ?)',
          );
          vars.addAll([
            Variable<int>(personUserId),
            Variable<int>(personUserId),
            Variable<String>(normalizedUsername),
            Variable<String>(normalizedUsername),
          ]);
        } else if (personUserId != null) {
          clauses.add('(actor_user_id = ? OR target_user_id = ?)');
          vars.addAll([
            Variable<int>(personUserId),
            Variable<int>(personUserId),
          ]);
        } else {
          clauses.add(
            '(lower(actor_username) = ? OR lower(target_username) = ?)',
          );
          vars.addAll([
            Variable<String>(normalizedUsername!),
            Variable<String>(normalizedUsername),
          ]);
        }
      }
    }

    if (operationType != null &&
        operationType.trim().isNotEmpty &&
        operationType != 'all') {
      clauses.add('operation_type = ?');
      vars.add(Variable<String>(operationType.trim()));
    }

    if (module != null && module.trim().isNotEmpty && module != 'all') {
      clauses.add('module = ?');
      vars.add(Variable<String>(module.trim()));
    }

    if (fromDayKey != null && fromDayKey.trim().isNotEmpty) {
      clauses.add('day_key >= ?');
      vars.add(Variable<String>(fromDayKey.trim()));
    }

    if (toDayKey != null && toDayKey.trim().isNotEmpty) {
      clauses.add('day_key <= ?');
      vars.add(Variable<String>(toDayKey.trim()));
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final pattern = '%${searchQuery.trim().toLowerCase()}%';
      clauses.add(
        '(lower(title) LIKE ? OR lower(summary) LIKE ? OR lower(actor_username) LIKE ? OR lower(actor_display_name) LIKE ? OR lower(COALESCE(target_username, \'\')) LIKE ? OR lower(COALESCE(entity_type, \'\')) LIKE ? OR lower(COALESCE(entity_id, \'\')) LIKE ?)',
      );
      vars.addAll([
        Variable<String>(pattern),
        Variable<String>(pattern),
        Variable<String>(pattern),
        Variable<String>(pattern),
        Variable<String>(pattern),
        Variable<String>(pattern),
        Variable<String>(pattern),
      ]);
    }

    final whereSql = clauses.isEmpty ? '' : 'WHERE ${clauses.join(' AND ')}';
    return (whereSql: whereSql, variables: vars);
  }

  Future<List<UserActivityLogData>> getLogsPaged({
    required bool includeOwnerTier,
    int? personUserId,
    String? personUsername,
    String direction = 'all',
    String? operationType,
    String? module,
    String? fromDayKey,
    String? toDayKey,
    String? searchQuery,
    int limit = 50,
    int offset = 0,
  }) async {
    final filter = _buildWhereClause(
      includeOwnerTier: includeOwnerTier,
      personUserId: personUserId,
      personUsername: personUsername,
      direction: direction,
      operationType: operationType,
      module: module,
      fromDayKey: fromDayKey,
      toDayKey: toDayKey,
      searchQuery: searchQuery,
    );

    final rows = await customSelect(
      '''
      SELECT *
      FROM user_activity_logs
      ${filter.whereSql}
      ORDER BY created_at_ms DESC, id DESC
      LIMIT ? OFFSET ?
      ''',
      variables: [
        ...filter.variables,
        Variable<int>(limit.clamp(1, 200)),
        Variable<int>(offset < 0 ? 0 : offset),
      ],
      readsFrom: {userActivityLogsTable},
    ).get();

    return rows.map((r) => userActivityLogsTable.map(r.data)).toList();
  }

  Future<ActivityKpiAggregation> getKpiSummary({
    required bool includeOwnerTier,
    int? personUserId,
    String? personUsername,
    String direction = 'all',
    String? operationType,
    String? module,
    String? fromDayKey,
    String? toDayKey,
    String? searchQuery,
  }) async {
    final filter = _buildWhereClause(
      includeOwnerTier: includeOwnerTier,
      personUserId: personUserId,
      personUsername: personUsername,
      direction: direction,
      operationType: operationType,
      module: module,
      fromDayKey: fromDayKey,
      toDayKey: toDayKey,
      searchQuery: searchQuery,
    );

    final row = await customSelect(
      '''
      SELECT
        COUNT(*) AS total_count,
        COALESCE(SUM(CASE WHEN operation_type IN ('update', 'rbac') THEN 1 ELSE 0 END), 0) AS edit_count,
        COALESCE(SUM(CASE WHEN operation_type IN ('delete', 'void_refund') THEN 1 ELSE 0 END), 0) AS critical_count,
        MAX(created_at_ms) AS latest_created_at_ms
      FROM user_activity_logs
      ${filter.whereSql}
      ''',
      variables: filter.variables,
      readsFrom: {userActivityLogsTable},
    ).getSingle();

    return ActivityKpiAggregation(
      totalCount: row.read<int>('total_count'),
      editCount: row.read<int>('edit_count'),
      criticalCount: row.read<int>('critical_count'),
      latestCreatedAtMs: row.readNullable<int>('latest_created_at_ms'),
    );
  }

  Future<Map<int, int>> getVisibleCountsByUser({
    required bool includeOwnerTier,
  }) async {
    final tierClause = includeOwnerTier
        ? ''
        : 'WHERE actor_tier > 1 AND (target_tier IS NULL OR target_tier > 1)';
    final rows = await customSelect(
      '''
      SELECT uid, COUNT(DISTINCT log_id) AS cnt
      FROM (
        SELECT actor_user_id AS uid, id AS log_id
        FROM user_activity_logs
        $tierClause
        UNION ALL
        SELECT target_user_id AS uid, id AS log_id
        FROM user_activity_logs
        ${tierClause.isEmpty ? 'WHERE target_user_id IS NOT NULL' : '$tierClause AND target_user_id IS NOT NULL'}
      )
      WHERE uid IS NOT NULL
      GROUP BY uid
      ''',
      readsFrom: {userActivityLogsTable},
    ).get();

    return {for (final row in rows) row.read<int>('uid'): row.read<int>('cnt')};
  }

  Future<String?> deleteLogById(int id) async {
    final existing = await getById(id);
    if (existing == null) return null;
    await (delete(userActivityLogsTable)..where((t) => t.id.equals(id))).go();
    return existing.hashId;
  }

  Future<bool> deleteByHashId(String hashId) async {
    final deleted = await (delete(
      userActivityLogsTable,
    )..where((t) => t.hashId.equals(hashId))).go();
    return deleted > 0;
  }

  Future<List<String>> purgeLogs({
    String? beforeDayKey,
    String? fromDayKey,
    String? toDayKey,
  }) async {
    final clauses = <String>[];
    final vars = <Variable<Object>>[];
    if (beforeDayKey != null && beforeDayKey.trim().isNotEmpty) {
      clauses.add('day_key < ?');
      vars.add(Variable<String>(beforeDayKey.trim()));
    }
    if (fromDayKey != null && fromDayKey.trim().isNotEmpty) {
      clauses.add('day_key >= ?');
      vars.add(Variable<String>(fromDayKey.trim()));
    }
    if (toDayKey != null && toDayKey.trim().isNotEmpty) {
      clauses.add('day_key <= ?');
      vars.add(Variable<String>(toDayKey.trim()));
    }
    final whereSql = clauses.isEmpty ? '' : 'WHERE ${clauses.join(' AND ')}';
    final hashRows = await customSelect(
      'SELECT hash_id FROM user_activity_logs $whereSql',
      variables: vars,
      readsFrom: {userActivityLogsTable},
    ).get();
    final deletedHashes = hashRows
        .map((r) => r.read<String>('hash_id'))
        .toList();
    if (deletedHashes.isEmpty) return const [];

    await customStatement(
      'DELETE FROM user_activity_logs $whereSql',
      vars.map((v) => v.value).toList(),
    );
    return deletedHashes;
  }

  Future<void> markSyncedByHashIds(List<String> hashIds) async {
    if (hashIds.isEmpty) return;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await (update(
      userActivityLogsTable,
    )..where((t) => t.hashId.isIn(hashIds))).write(
      UserActivityLogsTableCompanion(
        isDirty: const Value(false),
        lastSyncedAt: Value(nowIso),
      ),
    );
  }
}
