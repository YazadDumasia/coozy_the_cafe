import '../entities/rbac_models.dart';

/// Repository contract for local RBAC user, role, and permission management.
abstract class RbacRepository {
  Future<RbacWorkspaceSnapshot> loadWorkspace({String? callerRoleOverride});

  Future<RbacUserEntity> createUser(
    CreateRbacUserInput input, {
    String? callerRoleOverride,
  });

  Future<RbacUserEntity> updateUserProfile(
    UpdateRbacUserInput input, {
    String? callerRoleOverride,
  });

  Future<RbacUserEntity> setUserStatus({
    required int userId,
    required bool isActive,
    String? callerRoleOverride,
  });

  Future<RbacUserEntity> replaceUserRoles({
    required int userId,
    required List<int> roleIds,
    String? callerRoleOverride,
  });

  Future<RbacUserEntity> replaceUserDirectPermissions({
    required int userId,
    required List<int> permissionIds,
    String? callerRoleOverride,
  });

  Future<RbacRoleEntity> createRole({
    required String name,
    String? description,
    String? callerRoleOverride,
  });

  Future<RbacRoleEntity> updateRole({
    required int roleId,
    String? name,
    String? description,
    String? callerRoleOverride,
  });

  Future<void> deleteRole({required int roleId, String? callerRoleOverride});

  Future<RbacRoleEntity> replaceRolePermissions({
    required int roleId,
    required List<int> permissionIds,
    String? callerRoleOverride,
  });

  Future<RbacPermissionEntity> createPermission({
    required String name,
    String? description,
    String? callerRoleOverride,
  });
}
