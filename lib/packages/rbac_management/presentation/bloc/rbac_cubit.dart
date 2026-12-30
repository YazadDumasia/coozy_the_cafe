import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/rbac_local_data_source.dart';
import '../../domain/entities/rbac_models.dart';
import '../../domain/usecases/rbac_usecases.dart';
import 'rbac_state.dart';

class RbacCubit extends Cubit<RbacState> {
  RbacCubit({
    required this.getWorkspaceUseCase,
    required this.createUserUseCase,
    required this.updateUserProfileUseCase,
    required this.setUserStatusUseCase,
    required this.replaceUserRolesUseCase,
    required this.replaceUserDirectPermissionsUseCase,
    required this.createRoleUseCase,
    required this.updateRoleUseCase,
    required this.deleteRoleUseCase,
    required this.replaceRolePermissionsUseCase,
    required this.createPermissionUseCase,
  }) : super(const RbacInitial());

  final GetRbacWorkspaceUseCase getWorkspaceUseCase;
  final CreateRbacUserUseCase createUserUseCase;
  final UpdateRbacUserProfileUseCase updateUserProfileUseCase;
  final SetRbacUserStatusUseCase setUserStatusUseCase;
  final ReplaceRbacUserRolesUseCase replaceUserRolesUseCase;
  final ReplaceRbacUserDirectPermissionsUseCase
  replaceUserDirectPermissionsUseCase;
  final CreateRbacRoleUseCase createRoleUseCase;
  final UpdateRbacRoleUseCase updateRoleUseCase;
  final DeleteRbacRoleUseCase deleteRoleUseCase;
  final ReplaceRbacRolePermissionsUseCase replaceRolePermissionsUseCase;
  final CreateRbacPermissionUseCase createPermissionUseCase;

  String? _lastError;
  String? get lastError => _lastError;

  Future<void> loadWorkspace({String? callerRoleOverride}) async {
    final prev = state is RbacLoaded ? state as RbacLoaded : null;
    if (prev == null) {
      emit(const RbacLoading());
    }
    try {
      final effectiveOverride = callerRoleOverride ?? prev?.callerRoleOverride;
      final snapshot = await getWorkspaceUseCase(
        callerRoleOverride: effectiveOverride,
      );
      emit(
        RbacLoaded(
          snapshot: snapshot,
          selectedUserId:
              prev?.selectedUserId ??
              (snapshot.users.isNotEmpty ? snapshot.users.first.id : null),
          selectedRoleId:
              prev?.selectedRoleId ??
              (snapshot.roles.isNotEmpty ? snapshot.roles.first.id : null),
          userSearch: prev?.userSearch ?? '',
          includeInactive: prev?.includeInactive ?? true,
          groupedByTier: prev?.groupedByTier ?? true,
          permFilter: prev?.permFilter ?? RbacPermissionFilter.all,
          permSearch: prev?.permSearch ?? '',
          roleSearch: prev?.roleSearch ?? '',
          rolePermFilter: prev?.rolePermFilter ?? RbacRolePermissionFilter.all,
          rolePermSearch: prev?.rolePermSearch ?? '',
          callerRoleOverride: effectiveOverride,
        ),
      );
    } catch (e) {
      emit(RbacError(e.toString()));
    }
  }

  void selectUser(int userId) {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(selectedUserId: userId, clearSnack: true));
  }

  void selectRole(int roleId) {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(selectedRoleId: roleId, clearSnack: true));
  }

  void setUserSearch(String query) {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(userSearch: query, clearSnack: true));
  }

  void setIncludeInactive(bool value) {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(includeInactive: value, clearSnack: true));
  }

  void toggleGroupedByTier() {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(groupedByTier: !cur.groupedByTier, clearSnack: true));
  }

  void setPermFilter(RbacPermissionFilter filter) {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(permFilter: filter, clearSnack: true));
  }

  void setPermSearch(String query) {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(permSearch: query, clearSnack: true));
  }

  void setRoleSearch(String query) {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(roleSearch: query, clearSnack: true));
  }

  void setRolePermFilter(RbacRolePermissionFilter filter) {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(rolePermFilter: filter, clearSnack: true));
  }

  void setRolePermSearch(String query) {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(rolePermSearch: query, clearSnack: true));
  }

  void resetUserFilters() {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(userSearch: '', includeInactive: true, clearSnack: true));
  }

  void resetPermissionFilters() {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(
      cur.copyWith(
        permFilter: RbacPermissionFilter.all,
        permSearch: '',
        clearSnack: true,
      ),
    );
  }

  void resetRoleFilters() {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(
      cur.copyWith(
        roleSearch: '',
        rolePermFilter: RbacRolePermissionFilter.all,
        rolePermSearch: '',
        clearSnack: true,
      ),
    );
  }

  Future<bool> createUser(CreateRbacUserInput input) async {
    final cur = state;
    if (cur is! RbacLoaded) return false;
    emit(
      cur.copyWith(
        isSubmitting: true,
        clearSnack: true,
        clearJustCreatedUser: true,
        clearActionFailure: true,
      ),
    );
    try {
      final created = await createUserUseCase(
        input,
        callerRoleOverride: cur.callerRoleOverride,
      );
      final snapshot = await getWorkspaceUseCase(
        callerRoleOverride: cur.callerRoleOverride,
      );
      emit(
        cur.copyWith(
          snapshot: snapshot,
          selectedUserId: created.id,
          isSubmitting: false,
          justCreatedUser: created,
          clearActionFailure: true,
        ),
      );
      return true;
    } on RbacOperationException catch (e) {
      emit(
        cur.copyWith(
          isSubmitting: false,
          actionFailure: RbacFailureDetail(
            code: e.code,
            title: e.title,
            message: e.message,
            hint: e.hint,
          ),
        ),
      );
      return false;
    } catch (e) {
      emit(
        cur.copyWith(
          isSubmitting: false,
          actionFailure: RbacFailureDetail(
            code: 'UNEXPECTED_ERROR',
            title: 'Could Not Create Account',
            message: e.toString(),
          ),
        ),
      );
      return false;
    }
  }

  Future<bool> updateUserProfile(UpdateRbacUserInput input) async {
    return _runUserMutation(
      action: (override) =>
          updateUserProfileUseCase(input, callerRoleOverride: override),
      successMessage: 'User profile updated.',
      surfaceFailureView: true,
    );
  }

  Future<bool> setUserStatus({
    required int userId,
    required bool isActive,
  }) async {
    return _runUserMutation(
      action: (override) => setUserStatusUseCase(
        userId: userId,
        isActive: isActive,
        callerRoleOverride: override,
      ),
      successMessage: isActive
          ? 'Login account activated.'
          : 'Login account deactivated.',
      surfaceFailureView: true,
    );
  }

  Future<bool> toggleUserRole({
    required RbacUserEntity user,
    required RbacRoleEntity role,
  }) async {
    final cur = state;
    if (cur is! RbacLoaded) return false;
    final roleByName = {for (final r in cur.snapshot.roles) r.name: r.id};
    final nextRoleIds = <int>[];
    for (final rn in user.roles) {
      final rid = roleByName[rn];
      if (rid != null) nextRoleIds.add(rid);
    }
    if (nextRoleIds.contains(role.id)) {
      nextRoleIds.remove(role.id);
    } else {
      nextRoleIds.add(role.id);
    }

    return _runUserMutation(
      action: (override) => replaceUserRolesUseCase(
        userId: user.id,
        roleIds: nextRoleIds,
        callerRoleOverride: override,
      ),
      successMessage: 'Roles updated for ${user.fullName}.',
      surfaceFailureView: false,
    );
  }

  Future<bool> toggleUserDirectPermission({
    required RbacUserEntity user,
    required RbacPermissionEntity permission,
  }) async {
    final cur = state;
    if (cur is! RbacLoaded) return false;
    final permByName = {for (final p in cur.snapshot.permissions) p.name: p.id};
    final nextIds = <int>[];
    for (final pn in user.directPermissions) {
      final pid = permByName[pn];
      if (pid != null) nextIds.add(pid);
    }
    if (nextIds.contains(permission.id)) {
      nextIds.remove(permission.id);
    } else {
      nextIds.add(permission.id);
    }

    return _runUserMutation(
      action: (override) => replaceUserDirectPermissionsUseCase(
        userId: user.id,
        permissionIds: nextIds,
        callerRoleOverride: override,
      ),
      successMessage: nextIds.contains(permission.id)
          ? 'Granted "${permission.title}" directly.'
          : 'Revoked "${permission.title}" direct grant.',
      surfaceFailureView: false,
    );
  }

  Future<bool> clearUserDirectPermissions(RbacUserEntity user) async {
    return _runUserMutation(
      action: (override) => replaceUserDirectPermissionsUseCase(
        userId: user.id,
        permissionIds: const <int>[],
        callerRoleOverride: override,
      ),
      successMessage: 'Cleared direct permission overrides.',
      surfaceFailureView: false,
    );
  }

  Future<bool> toggleRoleTemplatePermission({
    required RbacRoleEntity role,
    required RbacPermissionEntity permission,
  }) async {
    final cur = state;
    if (cur is! RbacLoaded) return false;
    final permByName = {for (final p in cur.snapshot.permissions) p.name: p.id};
    final nextIds = <int>[];
    for (final pn in role.permissionNames) {
      final pid = permByName[pn];
      if (pid != null) nextIds.add(pid);
    }
    if (nextIds.contains(permission.id)) {
      nextIds.remove(permission.id);
    } else {
      nextIds.add(permission.id);
    }

    emit(cur.copyWith(isSubmitting: true, clearSnack: true));
    try {
      await replaceRolePermissionsUseCase(
        roleId: role.id,
        permissionIds: nextIds,
        callerRoleOverride: cur.callerRoleOverride,
      );
      final snapshot = await getWorkspaceUseCase(
        callerRoleOverride: cur.callerRoleOverride,
      );
      emit(
        cur.copyWith(
          snapshot: snapshot,
          isSubmitting: false,
          snackMessage: 'Updated "${role.name}" permissions.',
          isErrorSnack: false,
        ),
      );
      return true;
    } on RbacOperationException catch (e) {
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: e.message,
          isErrorSnack: true,
        ),
      );
      return false;
    } catch (e) {
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: e.toString(),
          isErrorSnack: true,
        ),
      );
      return false;
    }
  }

  Future<bool> createCustomRole({
    required String name,
    String? description,
    bool suppressErrorSnack = false,
  }) async {
    _lastError = null;
    final cur = state;
    if (cur is! RbacLoaded) return false;
    emit(
      cur.copyWith(
        isSubmitting: true,
        clearSnack: true,
        clearActionFailure: true,
      ),
    );
    try {
      final role = await createRoleUseCase(
        name: name,
        description: description,
        callerRoleOverride: cur.callerRoleOverride,
      );
      final snapshot = await getWorkspaceUseCase(
        callerRoleOverride: cur.callerRoleOverride,
      );
      emit(
        cur.copyWith(
          snapshot: snapshot,
          selectedRoleId: role.id,
          isSubmitting: false,
          snackMessage: 'Created custom role "${role.name}".',
          isErrorSnack: false,
        ),
      );
      return true;
    } on RbacOperationException catch (e) {
      _lastError = e.message;
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: suppressErrorSnack ? null : e.message,
          clearSnack: suppressErrorSnack,
          isErrorSnack: !suppressErrorSnack,
        ),
      );
      return false;
    } catch (e) {
      _lastError = e.toString();
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: suppressErrorSnack ? null : e.toString(),
          clearSnack: suppressErrorSnack,
          isErrorSnack: !suppressErrorSnack,
        ),
      );
      return false;
    }
  }

  Future<bool> updateCustomRole({
    required int roleId,
    String? name,
    String? description,
    bool suppressErrorSnack = false,
  }) async {
    _lastError = null;
    final cur = state;
    if (cur is! RbacLoaded) return false;
    emit(cur.copyWith(isSubmitting: true, clearSnack: true));
    try {
      final role = await updateRoleUseCase(
        roleId: roleId,
        name: name,
        description: description,
        callerRoleOverride: cur.callerRoleOverride,
      );
      final snapshot = await getWorkspaceUseCase(
        callerRoleOverride: cur.callerRoleOverride,
      );
      emit(
        cur.copyWith(
          snapshot: snapshot,
          selectedRoleId: role.id,
          isSubmitting: false,
          snackMessage: 'Updated role "${role.name}".',
          isErrorSnack: false,
        ),
      );
      return true;
    } on RbacOperationException catch (e) {
      _lastError = e.message;
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: suppressErrorSnack ? null : e.message,
          clearSnack: suppressErrorSnack,
          isErrorSnack: !suppressErrorSnack,
        ),
      );
      return false;
    } catch (e) {
      _lastError = e.toString();
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: suppressErrorSnack ? null : e.toString(),
          clearSnack: suppressErrorSnack,
          isErrorSnack: !suppressErrorSnack,
        ),
      );
      return false;
    }
  }

  Future<bool> deleteCustomRole(RbacRoleEntity role) async {
    final cur = state;
    if (cur is! RbacLoaded) return false;
    emit(cur.copyWith(isSubmitting: true, clearSnack: true));
    try {
      await deleteRoleUseCase(
        roleId: role.id,
        callerRoleOverride: cur.callerRoleOverride,
      );
      final snapshot = await getWorkspaceUseCase(
        callerRoleOverride: cur.callerRoleOverride,
      );
      emit(
        cur.copyWith(
          snapshot: snapshot,
          selectedRoleId: snapshot.roles.isNotEmpty
              ? snapshot.roles.first.id
              : null,
          isSubmitting: false,
          snackMessage: 'Deleted custom role "${role.name}".',
          isErrorSnack: false,
        ),
      );
      return true;
    } on RbacOperationException catch (e) {
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: e.message,
          isErrorSnack: true,
        ),
      );
      return false;
    } catch (e) {
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: e.toString(),
          isErrorSnack: true,
        ),
      );
      return false;
    }
  }

  Future<bool> createCustomPermission({
    required String name,
    String? description,
    bool suppressErrorSnack = false,
  }) async {
    _lastError = null;
    final cur = state;
    if (cur is! RbacLoaded) return false;
    emit(cur.copyWith(isSubmitting: true, clearSnack: true));
    try {
      final perm = await createPermissionUseCase(
        name: name,
        description: description,
        callerRoleOverride: cur.callerRoleOverride,
      );
      final snapshot = await getWorkspaceUseCase(
        callerRoleOverride: cur.callerRoleOverride,
      );
      emit(
        cur.copyWith(
          snapshot: snapshot,
          isSubmitting: false,
          snackMessage: 'Created permission "${perm.title}".',
          isErrorSnack: false,
        ),
      );
      return true;
    } on RbacOperationException catch (e) {
      _lastError = e.message;
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: suppressErrorSnack ? null : e.message,
          clearSnack: suppressErrorSnack,
          isErrorSnack: !suppressErrorSnack,
        ),
      );
      return false;
    } catch (e) {
      _lastError = e.toString();
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: suppressErrorSnack ? null : e.toString(),
          clearSnack: suppressErrorSnack,
          isErrorSnack: !suppressErrorSnack,
        ),
      );
      return false;
    }
  }

  void clearOutcomeOverlays() {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(clearJustCreatedUser: true, clearActionFailure: true));
  }

  void clearSnack() {
    final cur = state;
    if (cur is! RbacLoaded) return;
    emit(cur.copyWith(clearSnack: true));
  }

  Future<bool> _runUserMutation({
    required Future<RbacUserEntity> Function(String? override) action,
    required String successMessage,
    required bool surfaceFailureView,
  }) async {
    final cur = state;
    if (cur is! RbacLoaded) return false;
    emit(cur.copyWith(isSubmitting: true, clearSnack: true));
    try {
      final updated = await action(cur.callerRoleOverride);
      final snapshot = await getWorkspaceUseCase(
        callerRoleOverride: cur.callerRoleOverride,
      );
      emit(
        cur.copyWith(
          snapshot: snapshot,
          selectedUserId: updated.id,
          isSubmitting: false,
          snackMessage: successMessage,
          isErrorSnack: false,
        ),
      );
      return true;
    } on RbacOperationException catch (e) {
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: surfaceFailureView ? null : e.message,
          isErrorSnack: !surfaceFailureView,
          actionFailure: surfaceFailureView
              ? RbacFailureDetail(
                  code: e.code,
                  title: e.title,
                  message: e.message,
                  hint: e.hint,
                )
              : null,
        ),
      );
      return false;
    } catch (e) {
      emit(
        cur.copyWith(
          isSubmitting: false,
          snackMessage: surfaceFailureView ? null : e.toString(),
          isErrorSnack: !surfaceFailureView,
          actionFailure: surfaceFailureView
              ? RbacFailureDetail(
                  code: 'UNEXPECTED_ERROR',
                  title: 'Operation Failed',
                  message: e.toString(),
                )
              : null,
        ),
      );
      return false;
    }
  }
}
