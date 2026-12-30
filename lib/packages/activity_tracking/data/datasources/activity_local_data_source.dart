import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';
import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/activity_tracking_models.dart';
import '../../domain/services/activity_actor_resolver.dart';
import '../../domain/services/activity_tracker.dart';

abstract class ActivityLocalDataSource {
  Stream<int> watchTicker();

  Future<List<ActivityUserProfileSummary>> getSelectableUsers({
    required ActivityActorContext viewer,
  });

  Future<List<UserActivityLogEntity>> getLogsPaged({
    required bool includeOwnerTier,
    required ActivityFilter filter,
    required int limit,
    required int offset,
  });

  Future<ActivityKpiSummary> getKpiSummary({
    required bool includeOwnerTier,
    required ActivityFilter filter,
  });

  Future<UserActivityLogEntity> insertActivity({
    required ActivityActorContext actor,
    required RecordActivityInput input,
  });

  Future<void> upsertRemoteLogs({
    required List<UserActivityLogEntity> logs,
    required bool includeOwnerTier,
  });

  Future<String?> deleteLogLocal({required int id});

  Future<List<String>> purgeLogsLocal({
    String? beforeDayKey,
    String? fromDayKey,
    String? toDayKey,
  });

  Future<List<UserActivityLogEntity>> getDirtyLogs({int limit = 200});

  Future<void> markSyncedByHashIds(List<String> hashIds);
}

class ActivityLocalDataSourceImpl implements ActivityLocalDataSource {
  ActivityLocalDataSourceImpl({
    required this.database,
    required this.activityLogsDao,
  });

  final CoozyDatabase database;
  final UserActivityLogsDao activityLogsDao;
  static const Uuid _uuid = Uuid();

  @override
  Stream<int> watchTicker() => activityLogsDao.watchChangeTicker();

  @override
  Future<List<ActivityUserProfileSummary>> getSelectableUsers({
    required ActivityActorContext viewer,
  }) async {
    await database.warmUp();

    final userRows = await database.customSelect('''
      SELECT u.id, u.hash_id, u.first_name, u.last_name, u.username, u.email,
             u.role_id, COALESCE(u.is_active, 1) AS is_active, u.last_login_at
      FROM user_logins u
      ORDER BY u.first_name ASC, u.last_name ASC, u.id ASC
    ''').get();

    final roleRows = await database
        .customSelect('SELECT id, name FROM roles')
        .get();
    final roleNameById = <int, String>{
      for (final row in roleRows)
        row.read<int>('id'): row.read<String>('name').trim().toLowerCase(),
    };

    final userRoleRows = await database.customSelect('''
      SELECT ur.user_id, r.name AS role_name
      FROM user_roles ur
      JOIN roles r ON r.id = ur.role_id
      ORDER BY ur.rowid
    ''').get();
    final rolesByUserId = <int, List<String>>{};
    for (final row in userRoleRows) {
      final name = row.read<String>('role_name').trim().toLowerCase();
      if (name.isEmpty) continue;
      rolesByUserId
          .putIfAbsent(row.read<int>('user_id'), () => <String>[])
          .add(name);
    }

    final permCountRow = await database.customSelect('''
      SELECT COUNT(*) AS cnt
      FROM permissions
      WHERE name NOT IN ('api_keys:manage', 'system:admin')
    ''').getSingle();
    final totalPermCount = permCountRow.read<int>('cnt');

    final rolePermRows = await database.customSelect('''
      SELECT rp.role_id, p.name AS perm_name
      FROM role_permissions rp
      JOIN permissions p ON p.id = rp.permission_id
    ''').get();
    final roleIdByName = <String, int>{
      for (final entry in roleNameById.entries) entry.value: entry.key,
    };
    final permsByRoleId = <int, Set<String>>{};
    for (final row in rolePermRows) {
      final p = row.read<String>('perm_name').trim();
      if (p.isEmpty ||
          ActivityActorResolver.excludedPermissionNames.contains(p)) {
        continue;
      }
      permsByRoleId
          .putIfAbsent(row.read<int>('role_id'), () => <String>{})
          .add(p);
    }

    final directPermRows = await database.customSelect('''
      SELECT up.user_id, p.name AS perm_name
      FROM user_permissions up
      JOIN permissions p ON p.id = up.permission_id
    ''').get();
    final directPermsByUserId = <int, Set<String>>{};
    for (final row in directPermRows) {
      final p = row.read<String>('perm_name').trim();
      if (p.isEmpty ||
          ActivityActorResolver.excludedPermissionNames.contains(p)) {
        continue;
      }
      directPermsByUserId
          .putIfAbsent(row.read<int>('user_id'), () => <String>{})
          .add(p);
    }

    final activityCounts = await activityLogsDao.getVisibleCountsByUser(
      includeOwnerTier: viewer.includeOwnerTier,
    );

    final result = <ActivityUserProfileSummary>[];
    for (final row in userRows) {
      final userId = row.read<int>('id');
      final assignedRoles = List<String>.from(
        rolesByUserId[userId] ?? const <String>[],
      );
      final fallbackRoleId = row.read<int?>('role_id');
      if (assignedRoles.isEmpty && fallbackRoleId != null) {
        final fallbackName = roleNameById[fallbackRoleId];
        if (fallbackName != null && fallbackName.isNotEmpty) {
          assignedRoles.add(fallbackName);
        }
      }
      final primaryRole = assignedRoles.isNotEmpty
          ? assignedRoles.first
          : 'staff';
      final tier = ActivityActorResolver.minTierForRoles(
        assignedRoles,
        fallbackRole: primaryRole,
      );

      // Strictly hide Tier 1 users from Tier 2 viewers.
      if (!viewer.includeOwnerTier && tier <= 1) {
        continue;
      }

      final effectivePerms = <String>{...?directPermsByUserId[userId]};
      for (final rn in assignedRoles) {
        final rid = roleIdByName[rn];
        if (rid != null) {
          effectivePerms.addAll(permsByRoleId[rid] ?? const <String>{});
        }
      }
      final sortedPerms = effectivePerms.toList()..sort();

      final first = row.read<String>('first_name').trim();
      final last = row.read<String>('last_name').trim();
      final fullName = '$first $last'.trim();
      final username = row.read<String>('username').trim();
      final email = row.read<String>('email').trim();

      result.add(
        ActivityUserProfileSummary(
          userId: userId,
          userHashId: row.read<String>('hash_id'),
          username: username.isNotEmpty ? username : email,
          email: email,
          displayName: fullName.isNotEmpty
              ? fullName
              : (username.isNotEmpty ? username : email),
          primaryRoleName: primaryRole,
          roles: assignedRoles,
          authorityTier: tier,
          isActive: row.read<int>('is_active') == 1,
          lastLoginAt: DateTime.tryParse(
            row.read<String?>('last_login_at') ?? '',
          ),
          effectivePermissions: sortedPerms,
          totalPermissionCount: totalPermCount,
          activityCount: activityCounts[userId] ?? 0,
        ),
      );
    }
    return result;
  }

  @override
  Future<List<UserActivityLogEntity>> getLogsPaged({
    required bool includeOwnerTier,
    required ActivityFilter filter,
    required int limit,
    required int offset,
  }) async {
    await database.warmUp();
    final opParam = filter.operationType == ActivityOperationType.all
        ? null
        : filter.operationType.dbKey;
    final moduleParam = filter.module == ActivityModule.all
        ? null
        : filter.module.dbKey;
    final rows = await activityLogsDao.getLogsPaged(
      includeOwnerTier: includeOwnerTier,
      personUserId: filter.personUserId,
      personUsername: filter.personUsername,
      direction: filter.direction.dbKey,
      operationType: opParam,
      module: moduleParam,
      fromDayKey: filter.fromDayKey,
      toDayKey: filter.toDayKey,
      searchQuery: filter.searchQuery,
      limit: limit,
      offset: offset,
    );
    return rows.map(_mapRow).toList(growable: false);
  }

  @override
  Future<ActivityKpiSummary> getKpiSummary({
    required bool includeOwnerTier,
    required ActivityFilter filter,
  }) async {
    await database.warmUp();
    final opParam = filter.operationType == ActivityOperationType.all
        ? null
        : filter.operationType.dbKey;
    final moduleParam = filter.module == ActivityModule.all
        ? null
        : filter.module.dbKey;
    final agg = await activityLogsDao.getKpiSummary(
      includeOwnerTier: includeOwnerTier,
      personUserId: filter.personUserId,
      personUsername: filter.personUsername,
      direction: filter.direction.dbKey,
      operationType: opParam,
      module: moduleParam,
      fromDayKey: filter.fromDayKey,
      toDayKey: filter.toDayKey,
      searchQuery: filter.searchQuery,
    );
    return ActivityKpiSummary(
      totalCount: agg.totalCount,
      editCount: agg.editCount,
      criticalCount: agg.criticalCount,
      latestCreatedAtMs: agg.latestCreatedAtMs,
    );
  }

  @override
  Future<UserActivityLogEntity> insertActivity({
    required ActivityActorContext actor,
    required RecordActivityInput input,
  }) async {
    await database.warmUp();
    final effectiveActor = input.actorOverride ?? actor;
    final nowUtc = (input.createdAt ?? DateTime.now()).toUtc();
    final nowLocal = nowUtc.toLocal();
    final dayKey = DateFormat(core.DateUtil.dateFormat7).format(nowLocal);
    final createdAtMs = nowUtc.millisecondsSinceEpoch;
    final createdAtIso = nowUtc.toIso8601String();
    final hashId = _uuid.v4();

    final safeDiffs = ActivityTracker.redactDiffItems(input.diffItems);
    final diffJson = ActivityDiffItem.encodeList(safeDiffs);

    final companion = UserActivityLogsTableCompanion(
      hashId: Value(hashId),
      actorUserId: Value(effectiveActor.actorUserId),
      actorUserHashId: Value(effectiveActor.actorUserHashId),
      actorUsername: Value(effectiveActor.actorUsername),
      actorDisplayName: Value(effectiveActor.actorDisplayName),
      actorRoleName: Value(effectiveActor.actorRoleName),
      actorTier: Value(effectiveActor.actorTier.clamp(1, 3)),
      targetUserId: Value(input.targetUserId),
      targetUserHashId: Value(input.targetUserHashId),
      targetUsername: Value(input.targetUsername),
      targetTier: Value(input.targetTier?.clamp(1, 3)),
      operationType: Value(input.operationType.dbKey),
      module: Value(input.module.trim()),
      entityType: Value(input.entityType.trim()),
      entityId: Value(input.entityId?.trim()),
      title: Value(input.title.trim()),
      summary: Value(input.summary.trim()),
      beforeAfterJson: Value(diffJson),
      dayKey: Value(dayKey),
      createdAtMs: Value(createdAtMs),
      createdAt: Value(createdAtIso),
      updatedAt: Value(createdAtIso),
      isDirty: const Value(true),
    );

    final insertedId = await activityLogsDao.insertLog(companion);

    // Enqueue sync mutation best-effort without breaking offline mutations.
    try {
      if (core.sl.isRegistered<EnqueueMutationUseCase>()) {
        await SyncDispatcher.dispatch(
          entityType: SyncEntityType.userActivityLogs.key,
          operation: SyncOperationType.create,
          recordHashId: hashId,
          payload: <String, dynamic>{
            'hashId': hashId,
            'actorUserHashId': effectiveActor.actorUserHashId,
            'actorUsername': effectiveActor.actorUsername,
            'actorDisplayName': effectiveActor.actorDisplayName,
            'actorRoleName': effectiveActor.actorRoleName,
            'actorTier': effectiveActor.actorTier.clamp(1, 3),
            'targetUserHashId': input.targetUserHashId,
            'targetUsername': input.targetUsername,
            'targetTier': input.targetTier?.clamp(1, 3),
            'operationType': input.operationType.dbKey,
            'module': input.module.trim(),
            'entityType': input.entityType.trim(),
            'entityId': input.entityId?.trim(),
            'title': input.title.trim(),
            'summary': input.summary.trim(),
            'beforeAfter': safeDiffs.map((e) => e.toJson()).toList(),
            'dayKey': dayKey,
            'createdAtMs': createdAtMs,
            'createdAt': createdAtIso,
          },
        );
      }
    } catch (_) {
      // Sync queue may be unavailable in isolated environments.
    }

    return UserActivityLogEntity(
      id: insertedId,
      hashId: hashId,
      actorUserId: effectiveActor.actorUserId,
      actorUserHashId: effectiveActor.actorUserHashId,
      actorUsername: effectiveActor.actorUsername,
      actorDisplayName: effectiveActor.actorDisplayName,
      actorRoleName: effectiveActor.actorRoleName,
      actorTier: effectiveActor.actorTier.clamp(1, 3),
      targetUserId: input.targetUserId,
      targetUserHashId: input.targetUserHashId,
      targetUsername: input.targetUsername,
      targetTier: input.targetTier?.clamp(1, 3),
      operationType: input.operationType,
      moduleKey: input.module.trim(),
      entityType: input.entityType.trim(),
      entityId: input.entityId?.trim(),
      title: input.title.trim(),
      summary: input.summary.trim(),
      diffItems: safeDiffs,
      dayKey: dayKey,
      createdAtMs: createdAtMs,
      createdAt: nowUtc,
      isDirty: true,
    );
  }

  @override
  Future<void> upsertRemoteLogs({
    required List<UserActivityLogEntity> logs,
    required bool includeOwnerTier,
  }) async {
    if (logs.isEmpty) return;
    await database.warmUp();

    final usersRows = await database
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
    for (final log in logs) {
      if (!includeOwnerTier &&
          (log.actorTier <= 1 ||
              (log.targetTier != null && log.targetTier! <= 1))) {
        continue;
      }
      final mappedActorId =
          (log.actorUserHashId != null
              ? idByHash[log.actorUserHashId!]
              : null) ??
          idByUsername[log.actorUsername.trim().toLowerCase()] ??
          log.actorUserId;
      final mappedTargetId =
          (log.targetUserHashId != null
              ? idByHash[log.targetUserHashId!]
              : null) ??
          (log.targetUsername != null
              ? idByUsername[log.targetUsername!.trim().toLowerCase()]
              : null) ??
          log.targetUserId;
      final safeDiffs = ActivityTracker.redactDiffItems(log.diffItems);

      await activityLogsDao.upsertSyncedLog(
        UserActivityLogsTableCompanion(
          hashId: Value(log.hashId),
          actorUserId: Value(mappedActorId),
          actorUserHashId: Value(log.actorUserHashId),
          actorUsername: Value(log.actorUsername),
          actorDisplayName: Value(log.actorDisplayName),
          actorRoleName: Value(log.actorRoleName),
          actorTier: Value(log.actorTier),
          targetUserId: Value(mappedTargetId),
          targetUserHashId: Value(log.targetUserHashId),
          targetUsername: Value(log.targetUsername),
          targetTier: Value(log.targetTier),
          operationType: Value(log.operationType.dbKey),
          module: Value(log.moduleKey),
          entityType: Value(log.entityType),
          entityId: Value(log.entityId),
          title: Value(log.title),
          summary: Value(log.summary),
          beforeAfterJson: Value(ActivityDiffItem.encodeList(safeDiffs)),
          dayKey: Value(log.dayKey),
          createdAtMs: Value(log.createdAtMs),
          createdAt: Value(log.createdAt.toUtc().toIso8601String()),
          updatedAt: Value(nowIso),
          isDirty: const Value(false),
          lastSyncedAt: Value(nowIso),
        ),
      );
    }
  }

  @override
  Future<String?> deleteLogLocal({required int id}) async {
    await database.warmUp();
    final deletedHash = await activityLogsDao.deleteLogById(id);
    if (deletedHash != null) {
      try {
        if (core.sl.isRegistered<EnqueueMutationUseCase>()) {
          await SyncDispatcher.dispatch(
            entityType: SyncEntityType.userActivityLogs.key,
            operation: SyncOperationType.delete,
            recordHashId: deletedHash,
            payload: <String, dynamic>{'hashId': deletedHash},
          );
        }
      } catch (_) {}
    }
    return deletedHash;
  }

  @override
  Future<List<String>> purgeLogsLocal({
    String? beforeDayKey,
    String? fromDayKey,
    String? toDayKey,
  }) async {
    await database.warmUp();
    final deletedHashes = await activityLogsDao.purgeLogs(
      beforeDayKey: beforeDayKey,
      fromDayKey: fromDayKey,
      toDayKey: toDayKey,
    );
    if (deletedHashes.isNotEmpty) {
      try {
        if (core.sl.isRegistered<EnqueueMutationUseCase>()) {
          for (final hash in deletedHashes) {
            await SyncDispatcher.dispatch(
              entityType: SyncEntityType.userActivityLogs.key,
              operation: SyncOperationType.delete,
              recordHashId: hash,
              payload: <String, dynamic>{'hashId': hash},
            );
          }
        }
      } catch (_) {}
    }
    return deletedHashes;
  }

  @override
  Future<List<UserActivityLogEntity>> getDirtyLogs({int limit = 200}) async {
    await database.warmUp();
    final rows =
        await (database.select(database.userActivityLogsTable)
              ..where((t) => t.isDirty.equals(true))
              ..orderBy([(t) => OrderingTerm.asc(t.createdAtMs)])
              ..limit(limit))
            .get();
    return rows.map(_mapRow).toList(growable: false);
  }

  @override
  Future<void> markSyncedByHashIds(List<String> hashIds) {
    return activityLogsDao.markSyncedByHashIds(hashIds);
  }

  UserActivityLogEntity _mapRow(UserActivityLogData row) {
    final created =
        DateTime.tryParse(row.createdAt) ??
        DateTime.fromMillisecondsSinceEpoch(row.createdAtMs, isUtc: true);
    return UserActivityLogEntity(
      id: row.id,
      hashId: row.hashId,
      actorUserId: row.actorUserId,
      actorUserHashId: row.actorUserHashId,
      actorUsername: row.actorUsername,
      actorDisplayName: row.actorDisplayName,
      actorRoleName: row.actorRoleName,
      actorTier: row.actorTier,
      targetUserId: row.targetUserId,
      targetUserHashId: row.targetUserHashId,
      targetUsername: row.targetUsername,
      targetTier: row.targetTier,
      operationType: ActivityOperationType.fromDbKey(row.operationType),
      moduleKey: row.module,
      entityType: row.entityType,
      entityId: row.entityId,
      title: row.title,
      summary: row.summary,
      diffItems: ActivityDiffItem.parseList(row.beforeAfterJson),
      dayKey: row.dayKey,
      createdAtMs: row.createdAtMs,
      createdAt: created,
      isDirty: row.isDirty,
    );
  }
}
