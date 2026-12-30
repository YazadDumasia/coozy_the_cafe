import '../entities/rbac_models.dart';
import '../repositories/rbac_repository.dart';

class GetRbacWorkspaceUseCase {
  const GetRbacWorkspaceUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacWorkspaceSnapshot> call({String? callerRoleOverride}) =>
      _repository.loadWorkspace(callerRoleOverride: callerRoleOverride);
}

class CreateRbacUserUseCase {
  const CreateRbacUserUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacUserEntity> call(
    CreateRbacUserInput input, {
    String? callerRoleOverride,
  }) => _repository.createUser(input, callerRoleOverride: callerRoleOverride);
}

class UpdateRbacUserProfileUseCase {
  const UpdateRbacUserProfileUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacUserEntity> call(
    UpdateRbacUserInput input, {
    String? callerRoleOverride,
  }) => _repository.updateUserProfile(
    input,
    callerRoleOverride: callerRoleOverride,
  );
}

class SetRbacUserStatusUseCase {
  const SetRbacUserStatusUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacUserEntity> call({
    required int userId,
    required bool isActive,
    String? callerRoleOverride,
  }) => _repository.setUserStatus(
    userId: userId,
    isActive: isActive,
    callerRoleOverride: callerRoleOverride,
  );
}

class ReplaceRbacUserRolesUseCase {
  const ReplaceRbacUserRolesUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacUserEntity> call({
    required int userId,
    required List<int> roleIds,
    String? callerRoleOverride,
  }) => _repository.replaceUserRoles(
    userId: userId,
    roleIds: roleIds,
    callerRoleOverride: callerRoleOverride,
  );
}

class ReplaceRbacUserDirectPermissionsUseCase {
  const ReplaceRbacUserDirectPermissionsUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacUserEntity> call({
    required int userId,
    required List<int> permissionIds,
    String? callerRoleOverride,
  }) => _repository.replaceUserDirectPermissions(
    userId: userId,
    permissionIds: permissionIds,
    callerRoleOverride: callerRoleOverride,
  );
}

class CreateRbacRoleUseCase {
  const CreateRbacRoleUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacRoleEntity> call({
    required String name,
    String? description,
    String? callerRoleOverride,
  }) => _repository.createRole(
    name: name,
    description: description,
    callerRoleOverride: callerRoleOverride,
  );
}

class UpdateRbacRoleUseCase {
  const UpdateRbacRoleUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacRoleEntity> call({
    required int roleId,
    String? name,
    String? description,
    String? callerRoleOverride,
  }) => _repository.updateRole(
    roleId: roleId,
    name: name,
    description: description,
    callerRoleOverride: callerRoleOverride,
  );
}

class DeleteRbacRoleUseCase {
  const DeleteRbacRoleUseCase(this._repository);
  final RbacRepository _repository;

  Future<void> call({required int roleId, String? callerRoleOverride}) =>
      _repository.deleteRole(
        roleId: roleId,
        callerRoleOverride: callerRoleOverride,
      );
}

class ReplaceRbacRolePermissionsUseCase {
  const ReplaceRbacRolePermissionsUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacRoleEntity> call({
    required int roleId,
    required List<int> permissionIds,
    String? callerRoleOverride,
  }) => _repository.replaceRolePermissions(
    roleId: roleId,
    permissionIds: permissionIds,
    callerRoleOverride: callerRoleOverride,
  );
}

class CreateRbacPermissionUseCase {
  const CreateRbacPermissionUseCase(this._repository);
  final RbacRepository _repository;

  Future<RbacPermissionEntity> call({
    required String name,
    String? description,
    String? callerRoleOverride,
  }) => _repository.createPermission(
    name: name,
    description: description,
    callerRoleOverride: callerRoleOverride,
  );
}
