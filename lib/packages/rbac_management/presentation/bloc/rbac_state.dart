import 'package:equatable/equatable.dart';

import '../../domain/entities/rbac_models.dart';

enum RbacPermissionFilter { all, enabled, disabled, direct }

enum RbacRolePermissionFilter { all, enabled, disabled }

/// Failure payload shown in [UserActionFailureView] when an account action fails.
class RbacFailureDetail extends Equatable {
  const RbacFailureDetail({
    required this.code,
    required this.title,
    required this.message,
    this.hint,
  });

  final String code;
  final String title;
  final String message;
  final String? hint;

  @override
  List<Object?> get props => [code, title, message, hint];
}

abstract class RbacState extends Equatable {
  const RbacState();

  @override
  List<Object?> get props => [];
}

class RbacInitial extends RbacState {
  const RbacInitial();
}

class RbacLoading extends RbacState {
  const RbacLoading();
}

class RbacError extends RbacState {
  const RbacError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class RbacLoaded extends RbacState {
  const RbacLoaded({
    required this.snapshot,
    this.selectedUserId,
    this.selectedRoleId,
    this.userSearch = '',
    this.includeInactive = true,
    this.groupedByTier = true,
    this.permFilter = RbacPermissionFilter.all,
    this.permSearch = '',
    this.roleSearch = '',
    this.rolePermFilter = RbacRolePermissionFilter.all,
    this.rolePermSearch = '',
    this.isSubmitting = false,
    this.snackMessage,
    this.isErrorSnack = false,
    this.justCreatedUser,
    this.actionFailure,
    this.callerRoleOverride,
  });

  final RbacWorkspaceSnapshot snapshot;
  final int? selectedUserId;
  final int? selectedRoleId;
  final String userSearch;
  final bool includeInactive;
  final bool groupedByTier;
  final RbacPermissionFilter permFilter;
  final String permSearch;
  final String roleSearch;
  final RbacRolePermissionFilter rolePermFilter;
  final String rolePermSearch;
  final bool isSubmitting;
  final String? snackMessage;
  final bool isErrorSnack;
  final RbacUserEntity? justCreatedUser;
  final RbacFailureDetail? actionFailure;
  final String? callerRoleOverride;

  List<RbacUserEntity> get filteredUsers {
    final q = userSearch.trim().toLowerCase();
    return snapshot.users.where((u) {
      if (!includeInactive && !u.isActive) return false;
      if (q.isEmpty) return true;
      final haystack =
          '${u.firstName} ${u.lastName} ${u.username} ${u.email} '
                  '${u.phoneNumber ?? ''} ${u.isoCode} ${u.roles.join(' ')}'
              .toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  RbacUserEntity? get selectedUser {
    final list = filteredUsers;
    if (list.isEmpty) return null;
    if (selectedUserId != null) {
      for (final u in list) {
        if (u.id == selectedUserId) return u;
      }
    }
    return list.first;
  }

  List<RbacRoleEntity> get filteredRoles {
    final q = roleSearch.trim().toLowerCase();
    return snapshot.roles.where((r) {
      if (q.isEmpty) return true;
      return '${r.name} ${r.description ?? ''}'.toLowerCase().contains(q);
    }).toList();
  }

  RbacRoleEntity? get selectedRole {
    final list = filteredRoles;
    if (list.isEmpty) return null;
    if (selectedRoleId != null) {
      for (final r in list) {
        if (r.id == selectedRoleId) return r;
      }
    }
    return list.first;
  }

  RbacLoaded copyWith({
    RbacWorkspaceSnapshot? snapshot,
    int? selectedUserId,
    bool clearSelectedUserId = false,
    int? selectedRoleId,
    bool clearSelectedRoleId = false,
    String? userSearch,
    bool? includeInactive,
    bool? groupedByTier,
    RbacPermissionFilter? permFilter,
    String? permSearch,
    String? roleSearch,
    RbacRolePermissionFilter? rolePermFilter,
    String? rolePermSearch,
    bool? isSubmitting,
    String? snackMessage,
    bool clearSnack = false,
    bool? isErrorSnack,
    RbacUserEntity? justCreatedUser,
    bool clearJustCreatedUser = false,
    RbacFailureDetail? actionFailure,
    bool clearActionFailure = false,
    String? callerRoleOverride,
    bool clearCallerRoleOverride = false,
  }) {
    return RbacLoaded(
      snapshot: snapshot ?? this.snapshot,
      selectedUserId: clearSelectedUserId
          ? null
          : (selectedUserId ?? this.selectedUserId),
      selectedRoleId: clearSelectedRoleId
          ? null
          : (selectedRoleId ?? this.selectedRoleId),
      userSearch: userSearch ?? this.userSearch,
      includeInactive: includeInactive ?? this.includeInactive,
      groupedByTier: groupedByTier ?? this.groupedByTier,
      permFilter: permFilter ?? this.permFilter,
      permSearch: permSearch ?? this.permSearch,
      roleSearch: roleSearch ?? this.roleSearch,
      rolePermFilter: rolePermFilter ?? this.rolePermFilter,
      rolePermSearch: rolePermSearch ?? this.rolePermSearch,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      snackMessage: clearSnack ? null : (snackMessage ?? this.snackMessage),
      isErrorSnack: isErrorSnack ?? this.isErrorSnack,
      justCreatedUser: clearJustCreatedUser
          ? null
          : (justCreatedUser ?? this.justCreatedUser),
      actionFailure: clearActionFailure
          ? null
          : (actionFailure ?? this.actionFailure),
      callerRoleOverride: clearCallerRoleOverride
          ? null
          : (callerRoleOverride ?? this.callerRoleOverride),
    );
  }

  @override
  List<Object?> get props => [
    snapshot,
    selectedUserId,
    selectedRoleId,
    userSearch,
    includeInactive,
    groupedByTier,
    permFilter,
    permSearch,
    roleSearch,
    rolePermFilter,
    rolePermSearch,
    isSubmitting,
    snackMessage,
    isErrorSnack,
    justCreatedUser,
    actionFailure,
    callerRoleOverride,
  ];
}
