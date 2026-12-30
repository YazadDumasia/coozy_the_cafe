import 'dart:convert';

import 'package:equatable/equatable.dart';

enum ActivityOperationType {
  all('all'),
  create('create'),
  update('update'),
  delete('delete'),
  voidRefund('void_refund'),
  rbac('rbac'),
  auth('auth');

  const ActivityOperationType(this.dbKey);
  final String dbKey;

  static ActivityOperationType fromDbKey(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    return switch (normalized) {
      'create' => ActivityOperationType.create,
      'update' || 'edit' => ActivityOperationType.update,
      'delete' => ActivityOperationType.delete,
      'void_refund' || 'void' || 'refund' => ActivityOperationType.voidRefund,
      'rbac' => ActivityOperationType.rbac,
      'auth' => ActivityOperationType.auth,
      'all' => ActivityOperationType.all,
      _ => ActivityOperationType.update,
    };
  }
}

enum ActivityModule {
  all('all'),
  auth('auth'),
  rbac('rbac'),
  orders('orders'),
  checkout('checkout'),
  invoices('invoices'),
  voidRefund('void_refund'),
  tables('tables'),
  reservation('reservation'),
  waitlist('waitlist'),
  menu('menu'),
  combos('combos'),
  recipes('recipes'),
  inventory('inventory'),
  purchase('purchase'),
  waste('waste'),
  staff('staff'),
  expenditure('expenditure'),
  customer('customer'),
  settings('settings');

  const ActivityModule(this.dbKey);
  final String dbKey;

  static ActivityModule fromDbKey(String? raw) {
    final normalized = raw?.trim().toLowerCase() ?? '';
    for (final value in ActivityModule.values) {
      if (value.dbKey == normalized) {
        return value;
      }
    }
    return switch (normalized) {
      'walk_in_waitlist' || 'walkin_waitlist' => ActivityModule.waitlist,
      'combo_engine' => ActivityModule.combos,
      'waste_and_shelf' => ActivityModule.waste,
      'sold_out_board' ||
      'menu_category' ||
      'menu_subcategory' ||
      'menu_item' => ActivityModule.menu,
      'business_profile' || 'general' => ActivityModule.settings,
      'kitchen' => ActivityModule.orders,
      'inventory_intelligence' => ActivityModule.inventory,
      'financial' => ActivityModule.checkout,
      _ => ActivityModule.settings,
    };
  }
}

enum ActivityHistoryDirection {
  all('all'),
  byUser('by_user'),
  onUser('on_user');

  const ActivityHistoryDirection(this.dbKey);
  final String dbKey;
}

enum ActivityDatePreset { all, today, yesterday, custom }

class ActivityDiffItem extends Equatable {
  const ActivityDiffItem({required this.field, this.before, this.after});

  final String field;
  final String? before;
  final String? after;

  factory ActivityDiffItem.fromJson(Map<String, dynamic> json) {
    return ActivityDiffItem(
      field: (json['field'] ?? '').toString(),
      before: json['before']?.toString(),
      after: json['after']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'field': field,
    if (before != null) 'before': before,
    if (after != null) 'after': after,
  };

  static List<ActivityDiffItem> parseList(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map(
              (item) =>
                  ActivityDiffItem.fromJson(Map<String, dynamic>.from(item)),
            )
            .where((item) => item.field.trim().isNotEmpty)
            .toList(growable: false);
      }
      if (decoded is Map<String, dynamic>) {
        final entries = <ActivityDiffItem>[];
        for (final entry in decoded.entries) {
          entries.add(
            ActivityDiffItem(field: entry.key, after: entry.value?.toString()),
          );
        }
        return entries;
      }
    } catch (_) {
      // Ignore malformed legacy diff payloads cleanly.
    }
    return const [];
  }

  static String? encodeList(List<ActivityDiffItem> items) {
    if (items.isEmpty) return null;
    return jsonEncode(items.map((e) => e.toJson()).toList(growable: false));
  }

  @override
  List<Object?> get props => [field, before, after];
}

class UserActivityLogEntity extends Equatable {
  const UserActivityLogEntity({
    required this.id,
    required this.hashId,
    this.actorUserId,
    this.actorUserHashId,
    required this.actorUsername,
    required this.actorDisplayName,
    required this.actorRoleName,
    required this.actorTier,
    this.targetUserId,
    this.targetUserHashId,
    this.targetUsername,
    this.targetTier,
    required this.operationType,
    required this.moduleKey,
    required this.entityType,
    this.entityId,
    required this.title,
    required this.summary,
    this.diffItems = const [],
    required this.dayKey,
    required this.createdAtMs,
    required this.createdAt,
    this.isDirty = false,
  });

  final int id;
  final String hashId;
  final int? actorUserId;
  final String? actorUserHashId;
  final String actorUsername;
  final String actorDisplayName;
  final String actorRoleName;
  final int actorTier;
  final int? targetUserId;
  final String? targetUserHashId;
  final String? targetUsername;
  final int? targetTier;
  final ActivityOperationType operationType;
  final String moduleKey;
  final String entityType;
  final String? entityId;
  final String title;
  final String summary;
  final List<ActivityDiffItem> diffItems;
  final String dayKey;
  final int createdAtMs;
  final DateTime createdAt;
  final bool isDirty;

  ActivityModule get module => ActivityModule.fromDbKey(moduleKey);

  bool isAboutPerson({int? userId, String? username}) {
    final normalized = username?.trim().toLowerCase();
    if (userId != null && actorUserId == userId) return true;
    if (userId != null && targetUserId == userId) return true;
    if (normalized != null && normalized.isNotEmpty) {
      if (actorUsername.trim().toLowerCase() == normalized) return true;
      if ((targetUsername?.trim().toLowerCase() ?? '') == normalized) {
        return true;
      }
    }
    return false;
  }

  bool isOnTargetPerson({int? userId, String? username}) {
    final normalized = username?.trim().toLowerCase();
    if (userId != null && targetUserId == userId) return true;
    if (normalized != null && normalized.isNotEmpty) {
      if ((targetUsername?.trim().toLowerCase() ?? '') == normalized) {
        return true;
      }
    }
    return false;
  }

  @override
  List<Object?> get props => [
    id,
    hashId,
    actorUserId,
    actorUserHashId,
    actorUsername,
    actorDisplayName,
    actorRoleName,
    actorTier,
    targetUserId,
    targetUserHashId,
    targetUsername,
    targetTier,
    operationType,
    moduleKey,
    entityType,
    entityId,
    title,
    summary,
    diffItems,
    dayKey,
    createdAtMs,
    createdAt,
    isDirty,
  ];
}

class ActivityKpiSummary extends Equatable {
  const ActivityKpiSummary({
    required this.totalCount,
    required this.editCount,
    required this.criticalCount,
    this.latestCreatedAtMs,
  });

  static const empty = ActivityKpiSummary(
    totalCount: 0,
    editCount: 0,
    criticalCount: 0,
  );

  final int totalCount;
  final int editCount;
  final int criticalCount;
  final int? latestCreatedAtMs;

  DateTime? get latestCreatedAt => latestCreatedAtMs == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(latestCreatedAtMs!, isUtc: true);

  @override
  List<Object?> get props => [
    totalCount,
    editCount,
    criticalCount,
    latestCreatedAtMs,
  ];
}

class ActivityUserProfileSummary extends Equatable {
  const ActivityUserProfileSummary({
    required this.userId,
    required this.userHashId,
    required this.username,
    required this.email,
    required this.displayName,
    required this.primaryRoleName,
    required this.roles,
    required this.authorityTier,
    required this.isActive,
    this.lastLoginAt,
    required this.effectivePermissions,
    required this.totalPermissionCount,
    required this.activityCount,
  });

  final int userId;
  final String userHashId;
  final String username;
  final String email;
  final String displayName;
  final String primaryRoleName;
  final List<String> roles;
  final int authorityTier;
  final bool isActive;
  final DateTime? lastLoginAt;
  final List<String> effectivePermissions;
  final int totalPermissionCount;
  final int activityCount;

  @override
  List<Object?> get props => [
    userId,
    userHashId,
    username,
    email,
    displayName,
    primaryRoleName,
    roles,
    authorityTier,
    isActive,
    lastLoginAt,
    effectivePermissions,
    totalPermissionCount,
    activityCount,
  ];
}

class ActivityActorContext extends Equatable {
  const ActivityActorContext({
    this.actorUserId,
    this.actorUserHashId,
    required this.actorUsername,
    required this.actorDisplayName,
    required this.actorRoleName,
    required this.actorTier,
    required this.canViewActivity,
    required this.includeOwnerTier,
    required this.canDeleteLogs,
  });

  final int? actorUserId;
  final String? actorUserHashId;
  final String actorUsername;
  final String actorDisplayName;
  final String actorRoleName;
  final int actorTier;
  final bool canViewActivity;
  final bool includeOwnerTier;
  final bool canDeleteLogs;

  @override
  List<Object?> get props => [
    actorUserId,
    actorUserHashId,
    actorUsername,
    actorDisplayName,
    actorRoleName,
    actorTier,
    canViewActivity,
    includeOwnerTier,
    canDeleteLogs,
  ];
}

class ActivityFilter extends Equatable {
  const ActivityFilter({
    this.personUserId,
    this.personUsername,
    this.direction = ActivityHistoryDirection.all,
    this.operationType = ActivityOperationType.all,
    this.module = ActivityModule.all,
    this.datePreset = ActivityDatePreset.all,
    this.fromDayKey,
    this.toDayKey,
    this.searchQuery,
  });

  final int? personUserId;
  final String? personUsername;
  final ActivityHistoryDirection direction;
  final ActivityOperationType operationType;
  final ActivityModule module;
  final ActivityDatePreset datePreset;
  final String? fromDayKey;
  final String? toDayKey;
  final String? searchQuery;

  bool get hasPersonSelected =>
      personUserId != null ||
      (personUsername != null && personUsername!.trim().isNotEmpty);

  bool get hasAnyFilter =>
      hasPersonSelected ||
      direction != ActivityHistoryDirection.all ||
      operationType != ActivityOperationType.all ||
      module != ActivityModule.all ||
      datePreset != ActivityDatePreset.all ||
      (fromDayKey != null && fromDayKey!.isNotEmpty) ||
      (toDayKey != null && toDayKey!.isNotEmpty) ||
      (searchQuery != null && searchQuery!.trim().isNotEmpty);

  ActivityFilter copyWith({
    int? personUserId,
    String? personUsername,
    bool clearPerson = false,
    ActivityHistoryDirection? direction,
    ActivityOperationType? operationType,
    ActivityModule? module,
    ActivityDatePreset? datePreset,
    String? fromDayKey,
    String? toDayKey,
    bool clearDateRange = false,
    String? searchQuery,
    bool clearSearch = false,
  }) {
    return ActivityFilter(
      personUserId: clearPerson ? null : (personUserId ?? this.personUserId),
      personUsername: clearPerson
          ? null
          : (personUsername ?? this.personUsername),
      direction: direction ?? this.direction,
      operationType: operationType ?? this.operationType,
      module: module ?? this.module,
      datePreset: clearDateRange
          ? ActivityDatePreset.all
          : (datePreset ?? this.datePreset),
      fromDayKey: clearDateRange ? null : (fromDayKey ?? this.fromDayKey),
      toDayKey: clearDateRange ? null : (toDayKey ?? this.toDayKey),
      searchQuery: clearSearch ? null : (searchQuery ?? this.searchQuery),
    );
  }

  @override
  List<Object?> get props => [
    personUserId,
    personUsername,
    direction,
    operationType,
    module,
    datePreset,
    fromDayKey,
    toDayKey,
    searchQuery,
  ];
}

class ActivityPageResult extends Equatable {
  const ActivityPageResult({
    required this.items,
    required this.kpiSummary,
    required this.hasMore,
    required this.actorContext,
  });

  final List<UserActivityLogEntity> items;
  final ActivityKpiSummary kpiSummary;
  final bool hasMore;
  final ActivityActorContext actorContext;

  @override
  List<Object?> get props => [items, kpiSummary, hasMore, actorContext];
}

class RecordActivityInput extends Equatable {
  const RecordActivityInput({
    required this.operationType,
    required this.module,
    required this.entityType,
    this.entityId,
    required this.title,
    required this.summary,
    this.targetUserId,
    this.targetUserHashId,
    this.targetUsername,
    this.targetTier,
    this.diffItems = const [],
    this.actorOverride,
    this.createdAt,
  });

  final ActivityOperationType operationType;
  final String module;
  final String entityType;
  final String? entityId;
  final String title;
  final String summary;
  final int? targetUserId;
  final String? targetUserHashId;
  final String? targetUsername;
  final int? targetTier;
  final List<ActivityDiffItem> diffItems;
  final ActivityActorContext? actorOverride;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    operationType,
    module,
    entityType,
    entityId,
    title,
    summary,
    targetUserId,
    targetUserHashId,
    targetUsername,
    targetTier,
    diffItems,
    actorOverride,
    createdAt,
  ];
}
