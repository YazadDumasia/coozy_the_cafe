import '../../domain/entities/rbac_models.dart';
import '../../domain/repositories/rbac_repository.dart';
import '../datasources/rbac_local_data_source.dart';

class RbacRepositoryImpl implements RbacRepository {
  const RbacRepositoryImpl({required this.localDataSource});

  final RbacLocalDataSource localDataSource;

  @override
  Future<RbacWorkspaceSnapshot> loadWorkspace({String? callerRoleOverride}) =>
      localDataSource.loadWorkspace(callerRoleOverride: callerRoleOverride);

  @override
  Future<RbacUserEntity> createUser(
    CreateRbacUserInput input, {
    String? callerRoleOverride,
  }) =>
      localDataSource.createUser(input, callerRoleOverride: callerRoleOverride);

  @override
  Future<RbacUserEntity> updateUserProfile(
    UpdateRbacUserInput input, {
    String? callerRoleOverride,
  }) => localDataSource.updateUserProfile(
    input,
    callerRoleOverride: callerRoleOverride,
  );

  @override
  Future<RbacUserEntity> setUserStatus({
    required int userId,
    required bool isActive,
    String? callerRoleOverride,
  }) => localDataSource.setUserStatus(
    userId: userId,
    isActive: isActive,
    callerRoleOverride: callerRoleOverride,
  );

  @override
  Future<RbacUserEntity> replaceUserRoles({
    required int userId,
    required List<int> roleIds,
    String? callerRoleOverride,
  }) => localDataSource.replaceUserRoles(
    userId: userId,
    roleIds: roleIds,
    callerRoleOverride: callerRoleOverride,
  );

  @override
  Future<RbacUserEntity> replaceUserDirectPermissions({
    required int userId,
    required List<int> permissionIds,
    String? callerRoleOverride,
  }) => localDataSource.replaceUserDirectPermissions(
    userId: userId,
    permissionIds: permissionIds,
    callerRoleOverride: callerRoleOverride,
  );

  @override
  Future<RbacRoleEntity> createRole({
    required String name,
    String? description,
    String? callerRoleOverride,
  }) => localDataSource.createRole(
    name: name,
    description: description,
    callerRoleOverride: callerRoleOverride,
  );

  @override
  Future<RbacRoleEntity> updateRole({
    required int roleId,
    String? name,
    String? description,
    String? callerRoleOverride,
  }) => localDataSource.updateRole(
    roleId: roleId,
    name: name,
    description: description,
    callerRoleOverride: callerRoleOverride,
  );

  @override
  Future<void> deleteRole({required int roleId, String? callerRoleOverride}) =>
      localDataSource.deleteRole(
        roleId: roleId,
        callerRoleOverride: callerRoleOverride,
      );

  @override
  Future<RbacRoleEntity> replaceRolePermissions({
    required int roleId,
    required List<int> permissionIds,
    String? callerRoleOverride,
  }) => localDataSource.replaceRolePermissions(
    roleId: roleId,
    permissionIds: permissionIds,
    callerRoleOverride: callerRoleOverride,
  );

  @override
  Future<RbacPermissionEntity> createPermission({
    required String name,
    String? description,
    String? callerRoleOverride,
  }) => localDataSource.createPermission(
    name: name,
    description: description,
    callerRoleOverride: callerRoleOverride,
  );
}
