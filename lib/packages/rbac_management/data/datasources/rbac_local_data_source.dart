import 'dart:async';

import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/auth/data/services/security_storage_service.dart';
import 'package:coozy_the_cafe/packages/auth/domain/entities/user_role.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart'
    hide UserRole;
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/rbac_models.dart';
import '../../domain/services/rbac_permission_catalog.dart';

/// Structured exception raised by local RBAC operations for descriptive failure UI.
class RbacOperationException implements Exception {
  const RbacOperationException({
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
  String toString() => message;
}

/// Contract for local SQLite/Drift RBAC persistence.
abstract class RbacLocalDataSource {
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

class RbacLocalDataSourceImpl implements RbacLocalDataSource {
  RbacLocalDataSourceImpl({
    required this.database,
    required this.authLocalDataSource,
    SecurityStorageService? securityStorageService,
  }) : _securityStorage = securityStorageService ?? SecurityStorageService();

  final CoozyDatabase database;
  final AuthLocalDataSource authLocalDataSource;
  final SecurityStorageService _securityStorage;

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _roleNameRegex = RegExp(r'^[a-z][a-z0-9_]{0,49}$');
  static final RegExp _permNameRegex = RegExp(
    r'^[a-z][a-z0-9_]*:[a-z][a-z0-9_]*$',
  );

  @override
  Future<RbacWorkspaceSnapshot> loadWorkspace({
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    final permissions = await _fetchPermissions();
    final roles = await _fetchRoles();
    final users = await _fetchUsers();
    final activeMgrCount = users
        .where(
          (u) => u.isActive && u.effectivePermissions.contains('users:manage'),
        )
        .length;

    return RbacWorkspaceSnapshot(
      caller: caller,
      users: users,
      roles: roles,
      permissions: permissions,
      activeUserManagerCount: activeMgrCount,
    );
  }

  @override
  Future<RbacUserEntity> createUser(
    CreateRbacUserInput input, {
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireUserManagement(caller);

    final firstName = input.firstName.trim();
    final lastName = input.lastName.trim();
    final username = input.username.trim().toLowerCase();
    final email = input.email.trim().toLowerCase();
    final phone = input.phoneNumber?.trim();
    final isoCode = input.isoCode.trim().isEmpty ? '+91' : input.isoCode.trim();
    final gender = input.gender?.trim();
    final password = input.password;

    if (firstName.isEmpty || firstName.length > 100) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid First Name',
        message: 'First name must be between 1 and 100 characters.',
      );
    }
    if (lastName.isEmpty || lastName.length > 100) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid Last Name',
        message: 'Last name must be between 1 and 100 characters.',
      );
    }
    if (username.length < 3 || username.length > 100) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid Username',
        message: 'Username must be at least 3 characters long.',
      );
    }
    if (!_emailRegex.hasMatch(email) || email.length > 255) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid Email Address',
        message: 'Enter a valid email address (e.g. staff@coozycafe.in).',
      );
    }
    if (password.length < 12 || password.length > 128) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Password Too Short',
        message: 'Password must be between 12 and 128 characters.',
        hint: 'Use 12+ characters mixing uppercase, lowercase, digits, and symbols.',
      );
    }
    if (password.toLowerCase() == username || password.toLowerCase() == email) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Unsafe Password',
        message: 'Password must not match the username or email address.',
      );
    }
    _validateRoleIds(input.roleIds);
    _validatePermissionIds(input.directPermissionIds);

    final roles = await _fetchRoles();
    final roleById = {for (final r in roles) r.id: r};
    for (final roleId in input.roleIds) {
      final role = roleById[roleId];
      if (role == null) {
        throw const RbacOperationException(
          code: 'VALIDATION_FAILED',
          title: 'Unknown Role Selected',
          message: 'One or more selected role IDs do not exist.',
        );
      }
      if (!caller.canAssignRole(role)) {
        throw RbacOperationException(
          code: 'SCOPE_CEILING_EXCEEDED',
          title: 'Role Outside Your Authority',
          message:
              'As ${caller.roleName}, you cannot assign the "${role.name}" role.',
          hint: 'Choose a role within your ceiling or ask an Owner/Superuser.',
        );
      }
    }

    final permissions = await _fetchPermissions();
    final permById = {for (final p in permissions) p.id: p};
    for (final permId in input.directPermissionIds) {
      final perm = permById[permId];
      if (perm == null) {
        throw const RbacOperationException(
          code: 'VALIDATION_FAILED',
          title: 'Unknown Permission Selected',
          message: 'One or more selected permission IDs do not exist.',
        );
      }
      if (!caller.canGrantPermission(perm.name)) {
        throw RbacOperationException(
          code: 'SCOPE_CEILING_EXCEEDED',
          title: 'Permission Outside Your Authority',
          message:
              'As ${caller.roleName}, you cannot grant "${perm.title}" (${perm.name}).',
        );
      }
    }

    final passwordHash = await _securityStorage.hashPasswordAsync(password);
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final hashId = const Uuid().v4();

    final createdId = await database.transaction(() async {
      final dup = await database
          .customSelect(
            'SELECT username, email FROM user_logins '
            'WHERE lower(username) = ? OR lower(email) = ? LIMIT 1',
            variables: [Variable<String>(username), Variable<String>(email)],
          )
          .get();
      if (dup.isNotEmpty) {
        final existingUsername = dup.first
            .read<String>('username')
            .toLowerCase();
        if (existingUsername == username) {
          throw RbacOperationException(
            code: 'DUPLICATE_USERNAME',
            title: 'Username Already Taken',
            message: 'An account with username "@$username" already exists.',
            hint: 'Choose a unique username for this staff member.',
          );
        }
        throw RbacOperationException(
          code: 'DUPLICATE_EMAIL',
          title: 'Email Already Registered',
          message: 'An account with email "$email" already exists.',
          hint: 'Use a different email address or edit the existing account.',
        );
      }

      await database.customStatement(
        '''
        INSERT INTO user_logins (
          hash_id, first_name, last_name, username, email, phone_number,
          iso_code, gender, password_hash, role_id, is_active,
          created_by_username, created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?, ?)
        ''',
        [
          hashId,
          firstName,
          lastName,
          username,
          email,
          (phone != null && phone.isNotEmpty) ? phone : null,
          isoCode,
          (gender != null && gender.isNotEmpty) ? gender : null,
          passwordHash,
          input.roleIds.first,
          caller.userEmail ?? caller.roleName,
          nowIso,
          nowIso,
        ],
      );

      final idRow = await database
          .customSelect(
            'SELECT id FROM user_logins WHERE hash_id = ?',
            variables: [Variable<String>(hashId)],
          )
          .getSingle();
      final userId = idRow.read<int>('id');

      for (final roleId in input.roleIds) {
        await database.customStatement(
          'INSERT INTO user_roles (user_id, role_id, created_at) VALUES (?, ?, ?)',
          [userId, roleId, nowIso],
        );
      }

      for (final permId in input.directPermissionIds) {
        await database.customStatement(
          'INSERT INTO user_permissions (user_id, permission_id, granted_by_username, created_at) '
          'VALUES (?, ?, ?, ?)',
          [userId, permId, caller.userEmail ?? caller.roleName, nowIso],
        );
      }

      return userId;
    });

    final created = (await _fetchUsers(userIdFilter: createdId)).first;
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'user_account',
        entityId: '${created.id}',
        title: 'Created user account: ${created.fullName}',
        summary:
            'Username @${created.username} • Roles: ${created.roles.join(', ')}',
        targetUserId: created.id,
        targetUserHashId: created.hashId,
        targetUsername: created.username,
        targetTier: created.authorityTier,
        diffItems: [
          ActivityDiffItem(field: 'username', after: created.username),
          ActivityDiffItem(field: 'email', after: created.email),
          ActivityDiffItem(field: 'roles', after: created.roles.join(', ')),
          ActivityDiffItem(
            field: 'directPermissions',
            after: '${created.directPermissions.length} override(s)',
          ),
        ],
      ),
    );
    return created;
  }

  @override
  Future<RbacUserEntity> updateUserProfile(
    UpdateRbacUserInput input, {
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireUserManagement(caller);

    final target = await _requireTargetUser(input.userId);
    if (!caller.canManageTargetUser(target)) {
      throw RbacOperationException(
        code: 'SCOPE_CEILING_EXCEEDED',
        title: 'Cannot Edit Higher-Rank Account',
        message:
            'As ${caller.roleName}, you cannot edit ${target.fullName} (${target.roles.join(", ")}).',
      );
    }

    final firstName = input.firstName.trim();
    final lastName = input.lastName.trim();
    final username = input.username.trim().toLowerCase();
    final email = input.email.trim().toLowerCase();
    final phone = input.phoneNumber?.trim();
    final isoCode = input.isoCode.trim().isEmpty ? '+91' : input.isoCode.trim();
    final gender = input.gender?.trim();

    if (firstName.isEmpty || lastName.isEmpty) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Missing Name',
        message: 'First and last name cannot be empty.',
      );
    }
    if (username.length < 3 || !_emailRegex.hasMatch(email)) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid Username or Email',
        message: 'Provide a valid email and username of at least 3 characters.',
      );
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    await database.transaction(() async {
      final dup = await database
          .customSelect(
            'SELECT id FROM user_logins '
            'WHERE id <> ? AND (lower(username) = ? OR lower(email) = ?) LIMIT 1',
            variables: [
              Variable<int>(input.userId),
              Variable<String>(username),
              Variable<String>(email),
            ],
          )
          .get();
      if (dup.isNotEmpty) {
        throw const RbacOperationException(
          code: 'DUPLICATE_ACCOUNT',
          title: 'Username or Email Already Used',
          message: 'Another account already uses that username or email.',
        );
      }

      await database.customStatement(
        '''
        UPDATE user_logins
        SET first_name = ?, last_name = ?, username = ?, email = ?,
            phone_number = ?, iso_code = ?, gender = ?, updated_at = ?
        WHERE id = ?
        ''',
        [
          firstName,
          lastName,
          username,
          email,
          (phone != null && phone.isNotEmpty) ? phone : null,
          isoCode,
          (gender != null && gender.isNotEmpty) ? gender : null,
          nowIso,
          input.userId,
        ],
      );
    });

    final updated = (await _fetchUsers(userIdFilter: input.userId)).first;
    final diffs = ActivityTracker.buildChangedDiff([
      (field: 'firstName', before: target.firstName, after: updated.firstName),
      (field: 'lastName', before: target.lastName, after: updated.lastName),
      (field: 'username', before: target.username, after: updated.username),
      (field: 'email', before: target.email, after: updated.email),
      (
        field: 'phoneNumber',
        before: target.phoneNumber,
        after: updated.phoneNumber,
      ),
      (field: 'gender', before: target.gender, after: updated.gender),
    ]);
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'user_account',
        entityId: '${updated.id}',
        title: 'Updated user profile: ${updated.fullName}',
        summary: 'Modified profile fields for @${updated.username}',
        targetUserId: updated.id,
        targetUserHashId: updated.hashId,
        targetUsername: updated.username,
        targetTier: updated.authorityTier,
        diffItems: diffs,
      ),
    );
    return updated;
  }

  @override
  Future<RbacUserEntity> setUserStatus({
    required int userId,
    required bool isActive,
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireUserManagement(caller);

    final users = await _fetchUsers();
    final target = users.firstWhere(
      (u) => u.id == userId,
      orElse: () => throw const RbacOperationException(
        code: 'RESOURCE_NOT_FOUND',
        title: 'User Not Found',
        message: 'The selected user account could not be found.',
      ),
    );
    if (!caller.canManageTargetUser(target)) {
      throw RbacOperationException(
        code: 'SCOPE_CEILING_EXCEEDED',
        title: 'Account Above Scope Ceiling',
        message:
            'As ${caller.roleName}, you cannot change the status of ${target.fullName}.',
      );
    }

    final isSelf =
        (caller.userId != null && target.id == caller.userId) ||
        (caller.userEmail != null &&
            caller.userEmail!.trim().toLowerCase() ==
                target.email.trim().toLowerCase());
    if (!isActive && isSelf) {
      throw const RbacOperationException(
        code: 'SELF_DEACTIVATION_BLOCKED',
        title: 'Cannot Deactivate Current Account',
        message: 'You cannot deactivate your own active login account.',
      );
    }

    if (target.isActive &&
        !isActive &&
        target.effectivePermissions.contains('users:manage')) {
      final activeManagers = users
          .where(
            (u) =>
                u.isActive && u.effectivePermissions.contains('users:manage'),
          )
          .length;
      if (activeManagers <= 1) {
        throw const RbacOperationException(
          code: 'LAST_MANAGER_LOCKOUT',
          title: 'Last Manager Guard',
          message:
              'Cannot deactivate the last active user who can manage accounts.',
          hint: 'Activate or grant "Manage Login Accounts" to another user first.',
        );
      }
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    await database.customStatement(
      'UPDATE user_logins SET is_active = ?, updated_at = ? WHERE id = ?',
      [isActive ? 1 : 0, nowIso, userId],
    );

    final updated = (await _fetchUsers(userIdFilter: userId)).first;
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'user_status',
        entityId: '${updated.id}',
        title:
            '${isActive ? 'Activated' : 'Disabled'} account: ${updated.fullName}',
        summary:
            '@${updated.username} status changed from ${target.isActive ? 'Active' : 'Disabled'} to ${isActive ? 'Active' : 'Disabled'}',
        targetUserId: updated.id,
        targetUserHashId: updated.hashId,
        targetUsername: updated.username,
        targetTier: updated.authorityTier,
        diffItems: [
          ActivityDiffItem(
            field: 'isActive',
            before: '${target.isActive}',
            after: '$isActive',
          ),
        ],
      ),
    );
    return updated;
  }

  @override
  Future<RbacUserEntity> replaceUserRoles({
    required int userId,
    required List<int> roleIds,
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireUserManagement(caller);
    _validateRoleIds(roleIds);

    final users = await _fetchUsers();
    final target = users.firstWhere(
      (u) => u.id == userId,
      orElse: () => throw const RbacOperationException(
        code: 'RESOURCE_NOT_FOUND',
        title: 'User Not Found',
        message: 'The selected user account could not be found.',
      ),
    );
    if (!caller.canManageTargetUser(target)) {
      throw RbacOperationException(
        code: 'SCOPE_CEILING_EXCEEDED',
        title: 'Account Above Scope Ceiling',
        message:
            'As ${caller.roleName}, you cannot update roles for ${target.fullName}.',
      );
    }

    final roles = await _fetchRoles();
    final roleById = {for (final r in roles) r.id: r};
    var grantsManage = false;
    for (final id in roleIds) {
      final role = roleById[id];
      if (role == null) {
        throw const RbacOperationException(
          code: 'VALIDATION_FAILED',
          title: 'Unknown Role',
          message: 'One or more role IDs do not exist.',
        );
      }
      if (!caller.canAssignRole(role)) {
        throw RbacOperationException(
          code: 'SCOPE_CEILING_EXCEEDED',
          title: 'Role Outside Authority',
          message:
              'As ${caller.roleName}, you cannot assign the "${role.name}" role.',
        );
      }
      if (role.permissionNames.contains('users:manage')) {
        grantsManage = true;
      }
    }

    final retainsDirectManage = target.directPermissions.contains(
      'users:manage',
    );
    if (target.isActive &&
        target.effectivePermissions.contains('users:manage') &&
        !grantsManage &&
        !retainsDirectManage) {
      final activeManagers = users
          .where(
            (u) =>
                u.isActive && u.effectivePermissions.contains('users:manage'),
          )
          .length;
      if (activeManagers <= 1) {
        throw const RbacOperationException(
          code: 'LAST_MANAGER_LOCKOUT',
          title: 'Last Manager Guard',
          message: 'Removing this role would leave zero active users able to manage accounts.',
        );
      }
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    await database.transaction(() async {
      await database.customStatement(
        'UPDATE user_logins SET role_id = ?, updated_at = ? WHERE id = ?',
        [roleIds.first, nowIso, userId],
      );
      await database.customStatement(
        'DELETE FROM user_roles WHERE user_id = ?',
        [userId],
      );
      for (final id in roleIds) {
        await database.customStatement(
          'INSERT INTO user_roles (user_id, role_id, created_at) VALUES (?, ?, ?)',
          [userId, id, nowIso],
        );
      }
    });

    final updated = (await _fetchUsers(userIdFilter: userId)).first;
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'user_roles',
        entityId: '${updated.id}',
        title: 'Updated roles for ${updated.fullName}',
        summary: '@${updated.username} roles: ${updated.roles.join(', ')}',
        targetUserId: updated.id,
        targetUserHashId: updated.hashId,
        targetUsername: updated.username,
        targetTier: updated.authorityTier,
        diffItems: [
          ActivityDiffItem(
            field: 'roles',
            before: target.roles.join(', '),
            after: updated.roles.join(', '),
          ),
        ],
      ),
    );
    return updated;
  }

  @override
  Future<RbacUserEntity> replaceUserDirectPermissions({
    required int userId,
    required List<int> permissionIds,
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireUserManagement(caller);
    _validatePermissionIds(permissionIds);

    final users = await _fetchUsers();
    final target = users.firstWhere(
      (u) => u.id == userId,
      orElse: () => throw const RbacOperationException(
        code: 'RESOURCE_NOT_FOUND',
        title: 'User Not Found',
        message: 'The selected user account could not be found.',
      ),
    );
    if (!caller.canManageTargetUser(target)) {
      throw RbacOperationException(
        code: 'SCOPE_CEILING_EXCEEDED',
        title: 'Account Above Scope Ceiling',
        message:
            'As ${caller.roleName}, you cannot edit direct permissions for ${target.fullName}.',
      );
    }

    final permissions = await _fetchPermissions();
    final permById = {for (final p in permissions) p.id: p};
    var directGrantsManage = false;
    for (final pid in permissionIds) {
      final perm = permById[pid];
      if (perm == null) {
        throw const RbacOperationException(
          code: 'VALIDATION_FAILED',
          title: 'Unknown Permission',
          message: 'One or more permission IDs do not exist.',
        );
      }
      if (!caller.canGrantPermission(perm.name)) {
        throw RbacOperationException(
          code: 'SCOPE_CEILING_EXCEEDED',
          title: 'Permission Outside Authority',
          message: 'As ${caller.roleName}, you cannot grant "${perm.title}".',
        );
      }
      if (perm.name == 'users:manage') directGrantsManage = true;
    }

    final roleGrantsManage = target.inheritedFromRoles.containsKey(
      'users:manage',
    );
    if (target.isActive &&
        target.effectivePermissions.contains('users:manage') &&
        !roleGrantsManage &&
        !directGrantsManage) {
      final activeManagers = users
          .where(
            (u) =>
                u.isActive && u.effectivePermissions.contains('users:manage'),
          )
          .length;
      if (activeManagers <= 1) {
        throw const RbacOperationException(
          code: 'LAST_MANAGER_LOCKOUT',
          title: 'Last Manager Guard',
          message: 'Cannot strip "Manage Login Accounts" from the sole active manager.',
        );
      }
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    await database.transaction(() async {
      await database.customStatement(
        'DELETE FROM user_permissions WHERE user_id = ?',
        [userId],
      );
      for (final pid in permissionIds) {
        await database.customStatement(
          'INSERT INTO user_permissions (user_id, permission_id, granted_by_username, created_at) '
          'VALUES (?, ?, ?, ?)',
          [userId, pid, caller.userEmail ?? caller.roleName, nowIso],
        );
      }
    });

    final updated = (await _fetchUsers(userIdFilter: userId)).first;
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'user_permissions',
        entityId: '${updated.id}',
        title: 'Updated direct permissions for ${updated.fullName}',
        summary:
            '@${updated.username} direct permissions (${updated.directPermissions.length})',
        targetUserId: updated.id,
        targetUserHashId: updated.hashId,
        targetUsername: updated.username,
        targetTier: updated.authorityTier,
        diffItems: [
          ActivityDiffItem(
            field: 'directPermissions',
            before: target.directPermissions.join(', '),
            after: updated.directPermissions.join(', '),
          ),
        ],
      ),
    );
    return updated;
  }

  @override
  Future<RbacRoleEntity> createRole({
    required String name,
    String? description,
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireSuperUser(caller);

    final normalized = name.trim();
    if (!_roleNameRegex.hasMatch(normalized) ||
        RbacPermissionCatalog.isSystemRole(normalized)) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid Role Name',
        message: 'Role name must be lowercase letters/numbers/underscores (e.g. shift_lead) and cannot reuse a built-in role name.',
      );
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final cleanDesc = description?.trim();
    await database.transaction(() async {
      final dup = await database
          .customSelect(
            'SELECT id FROM roles WHERE name = ? LIMIT 1',
            variables: [Variable<String>(normalized)],
          )
          .get();
      if (dup.isNotEmpty) {
        throw RbacOperationException(
          code: 'DUPLICATE_ROLE',
          title: 'Role Already Exists',
          message: 'A role named "$normalized" already exists.',
        );
      }
      await database.customStatement(
        'INSERT INTO roles (name, description, created_at, updated_at) VALUES (?, ?, ?, ?)',
        [
          normalized,
          (cleanDesc != null && cleanDesc.isNotEmpty) ? cleanDesc : null,
          nowIso,
          nowIso,
        ],
      );
    });

    final roles = await _fetchRoles();
    final created = roles.firstWhere((r) => r.name == normalized);
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'role_template',
        entityId: '${created.id}',
        title: 'Created role template: ${created.name}',
        summary: created.description ?? 'Custom role template created',
        diffItems: [
          ActivityDiffItem(field: 'name', after: created.name),
          if (created.description != null)
            ActivityDiffItem(field: 'description', after: created.description),
        ],
      ),
    );
    return created;
  }

  @override
  Future<RbacRoleEntity> updateRole({
    required int roleId,
    String? name,
    String? description,
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireSuperUser(caller);

    final roles = await _fetchRoles();
    final target = roles.firstWhere(
      (r) => r.id == roleId,
      orElse: () => throw const RbacOperationException(
        code: 'RESOURCE_NOT_FOUND',
        title: 'Role Not Found',
        message: 'The selected role does not exist.',
      ),
    );
    if (target.isSystem) {
      throw const RbacOperationException(
        code: 'SYSTEM_ROLE_LOCKED',
        title: 'Built-in Role Protected',
        message: 'Built-in cafe role names and definitions cannot be renamed.',
      );
    }

    final nextName = name?.trim();
    if (nextName != null &&
        (!_roleNameRegex.hasMatch(nextName) ||
            RbacPermissionCatalog.isSystemRole(nextName))) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid Role Name',
        message: 'Role name must be lowercase letters/numbers/underscores and cannot use a built-in role name.',
      );
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    await database.customStatement(
      '''
      UPDATE roles
      SET name = COALESCE(?, name),
          description = COALESCE(?, description),
          updated_at = ?
      WHERE id = ?
      ''',
      [nextName, description?.trim(), nowIso, roleId],
    );

    final updatedRoles = await _fetchRoles();
    final updated = updatedRoles.firstWhere((r) => r.id == roleId);
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'role_template',
        entityId: '${updated.id}',
        title: 'Updated role template: ${updated.name}',
        summary: updated.description ?? 'Updated custom role details',
        diffItems: ActivityTracker.buildChangedDiff([
          (field: 'name', before: target.name, after: updated.name),
          (
            field: 'description',
            before: target.description,
            after: updated.description,
          ),
        ]),
      ),
    );
    return updated;
  }

  @override
  Future<void> deleteRole({
    required int roleId,
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireSuperUser(caller);

    final roles = await _fetchRoles();
    final target = roles.firstWhere(
      (r) => r.id == roleId,
      orElse: () => throw const RbacOperationException(
        code: 'RESOURCE_NOT_FOUND',
        title: 'Role Not Found',
        message: 'The selected role does not exist.',
      ),
    );
    if (target.isSystem) {
      throw const RbacOperationException(
        code: 'SYSTEM_ROLE_LOCKED',
        title: 'Cannot Delete Built-in Role',
        message: 'Built-in cafe roles are permanent and cannot be deleted.',
      );
    }
    if (target.assignedUserCount > 0) {
      throw RbacOperationException(
        code: 'ROLE_IN_USE',
        title: 'Role Currently Assigned',
        message:
            'Reassign the ${target.assignedUserCount} user(s) holding "${target.name}" before deleting it.',
      );
    }

    await database.customStatement('DELETE FROM roles WHERE id = ?', [roleId]);
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'role_template',
        entityId: '${target.id}',
        title: 'Deleted role template: ${target.name}',
        summary: 'Removed custom role "${target.name}"',
        diffItems: [ActivityDiffItem(field: 'name', before: target.name)],
      ),
    );
  }

  @override
  Future<RbacRoleEntity> replaceRolePermissions({
    required int roleId,
    required List<int> permissionIds,
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireSuperUser(caller);
    _validatePermissionIds(permissionIds);

    final roles = await _fetchRoles();
    final target = roles.firstWhere(
      (r) => r.id == roleId,
      orElse: () => throw const RbacOperationException(
        code: 'RESOURCE_NOT_FOUND',
        title: 'Role Not Found',
        message: 'The selected role does not exist.',
      ),
    );
    if (target.isImmutable) {
      throw const RbacOperationException(
        code: 'IMMUTABLE_ROLE',
        title: 'Superuser Role Immutable',
        message: 'The superuser role always retains all permissions.',
      );
    }
    if (target.isSystem && permissionIds.isEmpty) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Minimum Permission Required',
        message: 'Built-in cafe roles must retain at least 1 permission.',
      );
    }

    final permissions = await _fetchPermissions();
    final permById = {for (final p in permissions) p.id: p};
    for (final pid in permissionIds) {
      if (!permById.containsKey(pid)) {
        throw const RbacOperationException(
          code: 'VALIDATION_FAILED',
          title: 'Unknown Permission',
          message: 'One or more permission IDs do not exist.',
        );
      }
    }

    final willGrantManage = permissionIds.any(
      (id) => permById[id]?.name == 'users:manage',
    );
    if (target.permissionNames.contains('users:manage') && !willGrantManage) {
      final users = await _fetchUsers();
      final wouldOrphan = users.any((u) {
        if (!u.isActive || !u.roles.contains(target.name)) return false;
        if (u.directPermissions.contains('users:manage')) return false;
        final otherRoleGrants = u.roles
            .where((rn) => rn != target.name)
            .any(
              (rn) => roles
                  .where((r) => r.name == rn)
                  .any((r) => r.permissionNames.contains('users:manage')),
            );
        return !otherRoleGrants;
      });
      if (wouldOrphan) {
        throw const RbacOperationException(
          code: 'LAST_MANAGER_LOCKOUT',
          title: 'Would Orphan Active Manager',
          message: 'Removing "Manage Login Accounts" from this role would lock out an active manager.',
        );
      }
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    await database.transaction(() async {
      await database.customStatement(
        'DELETE FROM role_permissions WHERE role_id = ?',
        [roleId],
      );
      for (final pid in permissionIds) {
        await database.customStatement(
          'INSERT INTO role_permissions (role_id, permission_id, created_at) VALUES (?, ?, ?)',
          [roleId, pid, nowIso],
        );
      }
      await database.customStatement(
        'UPDATE roles SET updated_at = ? WHERE id = ?',
        [nowIso, roleId],
      );
    });

    final updated = await _fetchRoles();
    final role = updated.firstWhere((r) => r.id == roleId);
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'role_permissions',
        entityId: '${role.id}',
        title: 'Updated permissions for role: ${role.name}',
        summary:
            '${role.permissionNames.length} capabilities assigned to ${role.name}',
        diffItems: [
          ActivityDiffItem(
            field: 'permissions',
            before: '${target.permissionNames.length} scopes',
            after: '${role.permissionNames.length} scopes',
          ),
        ],
      ),
    );
    return role;
  }

  @override
  Future<RbacPermissionEntity> createPermission({
    required String name,
    String? description,
    String? callerRoleOverride,
  }) async {
    await database.warmUp();
    final caller = await _resolveCallerContext(
      callerRoleOverride: callerRoleOverride,
    );
    _requireSuperUser(caller);

    final normalized = name.trim();
    if (!_permNameRegex.hasMatch(normalized) ||
        RbacPermissionCatalog.excludedPermissions.contains(normalized)) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid Permission Format',
        message: 'Use lowercase resource:action format (e.g. bakery:manage) and avoid excluded system scopes.',
      );
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final cleanDesc = description?.trim();
    await database.transaction(() async {
      final dup = await database
          .customSelect(
            'SELECT id FROM permissions WHERE name = ? LIMIT 1',
            variables: [Variable<String>(normalized)],
          )
          .get();
      if (dup.isNotEmpty) {
        throw RbacOperationException(
          code: 'DUPLICATE_PERMISSION',
          title: 'Permission Already Exists',
          message: 'Permission "$normalized" already exists.',
        );
      }
      await database.customStatement(
        'INSERT INTO permissions (name, description, created_at) VALUES (?, ?, ?)',
        [
          normalized,
          (cleanDesc != null && cleanDesc.isNotEmpty) ? cleanDesc : null,
          nowIso,
        ],
      );
      final row = await database
          .customSelect(
            'SELECT id FROM permissions WHERE name = ?',
            variables: [Variable<String>(normalized)],
          )
          .getSingle();
      final permId = row.read<int>('id');

      final privilegedRoles = await database
          .customSelect(
            "SELECT id FROM roles WHERE name IN ('superuser', 'owner', 'admin', 'manager')",
          )
          .get();
      for (final r in privilegedRoles) {
        await database.customStatement(
          'INSERT INTO role_permissions (role_id, permission_id, created_at) VALUES (?, ?, ?)',
          [r.read<int>('id'), permId, nowIso],
        );
      }
    });

    final perms = await _fetchPermissions();
    final created = perms.firstWhere((p) => p.name == normalized);
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.rbac,
        module: ActivityModule.rbac.dbKey,
        entityType: 'permission',
        entityId: '${created.id}',
        title: 'Created permission scope: ${created.name}',
        summary: created.description,
        diffItems: [ActivityDiffItem(field: 'name', after: created.name)],
      ),
    );
    return created;
  }

  Future<RbacCallerContext> _resolveCallerContext({
    String? callerRoleOverride,
  }) async {
    final activeUserIdPref = callerRoleOverride == null
        ? authLocalDataSource.getActiveUserId()
        : null;
    final activeUsernamePref = callerRoleOverride == null
        ? authLocalDataSource.getActiveUsername()
        : null;
    final storedEmail = await authLocalDataSource.getStoredEmail();
    final callerIdentifier =
        (activeUsernamePref != null && activeUsernamePref.isNotEmpty)
        ? activeUsernamePref
        : storedEmail;
    final isSuperFlag = authLocalDataSource.getSuperUserFlag();
    final rawRole = callerRoleOverride ?? authLocalDataSource.getUserRole();
    final parsedRole = UserRole.fromString(rawRole);
    final roleName = switch (parsedRole) {
      UserRole.superUser => 'superuser',
      UserRole.owner => 'owner',
      UserRole.admin => 'admin',
      UserRole.manager => 'manager',
      UserRole.waiter => 'waiter',
      UserRole.cashier => 'cashier',
      UserRole.chef => 'chef',
      UserRole.staff => 'staff',
      UserRole.unknown => isSuperFlag ? 'superuser' : 'owner',
    };

    final roles = await _fetchRoles();
    final matchingRole = roles.where((r) => r.name == roleName).toList();
    final held = matchingRole.isNotEmpty
        ? matchingRole.first.permissionNames.toSet()
        : RbacPermissionCatalog.definitions.map((d) => d.name).toSet();

    int? activeUserId;
    String? effectiveEmail = storedEmail;
    UserLogin? dbUser;
    if (activeUserIdPref != null) {
      dbUser = await database.userLoginsDao.getUserById(activeUserIdPref);
    }
    if (dbUser == null &&
        callerIdentifier != null &&
        callerIdentifier.isNotEmpty) {
      dbUser = await database.userLoginsDao.getUserByUsernameOrEmail(
        callerIdentifier,
      );
    }
    if (dbUser != null) {
      activeUserId = dbUser.id;
      if (callerRoleOverride == null) {
        effectiveEmail = dbUser.email;
        final users = await _fetchUsers(userIdFilter: dbUser.id);
        if (users.isNotEmpty) {
          held
            ..clear()
            ..addAll(users.first.effectivePermissions);
        }
      }
    }

    return RbacCallerContext(
      roleName: roleName,
      isSuperUser:
          roleName == 'superuser' ||
          (callerRoleOverride == null &&
              isSuperFlag &&
              roleName == 'superuser'),
      heldPermissions: held,
      userEmail: effectiveEmail,
      userId: activeUserId,
    );
  }

  Future<List<RbacPermissionEntity>> _fetchPermissions() async {
    final rows = await database
        .customSelect(
          'SELECT id, name, description, created_at FROM permissions ORDER BY name',
        )
        .get();

    final items = rows
        .where(
          (row) => !RbacPermissionCatalog.excludedPermissions.contains(
            row.read<String>('name'),
          ),
        )
        .map((row) {
          final name = row.read<String>('name');
          final storedDesc = row.read<String?>('description');
          final descriptor = RbacPermissionCatalog.describe(
            name,
            storedDescription: storedDesc,
          );
          return RbacPermissionEntity(
            id: row.read<int>('id'),
            name: name,
            title: descriptor.title,
            description: descriptor.description,
            category: descriptor.category,
            isSensitive: descriptor.isSensitive,
            createdAt: DateTime.tryParse(row.read<String?>('created_at') ?? ''),
          );
        })
        .toList();
    items.sort((a, b) {
      final orderCmp = RbacPermissionCatalog.sortOrderIndex(a.name)
          .compareTo(RbacPermissionCatalog.sortOrderIndex(b.name));
      if (orderCmp != 0) return orderCmp;
      return a.name.compareTo(b.name);
    });
    return items;
  }

  Future<List<RbacRoleEntity>> _fetchRoles() async {
    final roleRows = await database
        .customSelect(
          'SELECT id, name, description, created_at, updated_at FROM roles ORDER BY id',
        )
        .get();
    final rolePermRows = await database.customSelect('''
      SELECT rp.role_id, p.name AS perm_name
      FROM role_permissions rp
      JOIN permissions p ON p.id = rp.permission_id
      ORDER BY p.name
    ''').get();
    final assignmentRows = await database.customSelect('''
      SELECT role_id, COUNT(DISTINCT user_id) AS cnt
      FROM (
        SELECT role_id, user_id FROM user_roles
        UNION
        SELECT role_id, id AS user_id FROM user_logins WHERE role_id IS NOT NULL
      )
      GROUP BY role_id
    ''').get();

    final permsByRoleId = <int, List<String>>{};
    for (final row in rolePermRows) {
      final permName = row.read<String>('perm_name');
      if (RbacPermissionCatalog.excludedPermissions.contains(permName)) {
        continue;
      }
      permsByRoleId
          .putIfAbsent(row.read<int>('role_id'), () => <String>[])
          .add(permName);
    }
    final countByRoleId = <int, int>{
      for (final row in assignmentRows)
        row.read<int>('role_id'): row.read<int>('cnt'),
    };

    return roleRows.map((row) {
      final id = row.read<int>('id');
      final name = row.read<String>('name');
      return RbacRoleEntity(
        id: id,
        name: name,
        description: row.read<String?>('description'),
        isSystem: RbacPermissionCatalog.isSystemRole(name),
        tier: RbacPermissionCatalog.roleTier(name),
        permissionNames: permsByRoleId[id] ?? const <String>[],
        assignedUserCount: countByRoleId[id] ?? 0,
        createdAt: DateTime.tryParse(row.read<String?>('created_at') ?? ''),
        updatedAt: DateTime.tryParse(row.read<String?>('updated_at') ?? ''),
      );
    }).toList();
  }

  Future<List<RbacUserEntity>> _fetchUsers({int? userIdFilter}) async {
    final whereClause = userIdFilter != null ? 'WHERE u.id = ?' : '';
    final vars = userIdFilter != null
        ? [Variable<int>(userIdFilter)]
        : const <Variable<Object>>[];

    final userRows = await database.customSelect('''
      SELECT u.id, u.hash_id, u.first_name, u.last_name, u.username, u.email,
             u.phone_number, u.iso_code, u.gender, u.role_id,
             COALESCE(u.is_active, 1) AS is_active,
             u.created_by_username, u.created_at, u.updated_at, u.last_login_at
      FROM user_logins u
      $whereClause
      ORDER BY u.id DESC
      ''', variables: vars).get();

    final roles = await _fetchRoles();
    final roleById = {for (final r in roles) r.id: r};

    final userRoleRows = await database.customSelect('''
      SELECT ur.user_id, r.name AS role_name
      FROM user_roles ur
      JOIN roles r ON r.id = ur.role_id
      ORDER BY ur.rowid
    ''').get();
    final rolesByUserId = <int, List<String>>{};
    for (final row in userRoleRows) {
      rolesByUserId
          .putIfAbsent(row.read<int>('user_id'), () => <String>[])
          .add(row.read<String>('role_name'));
    }

    final userPermRows = await database.customSelect('''
      SELECT up.user_id, p.name AS perm_name
      FROM user_permissions up
      JOIN permissions p ON p.id = up.permission_id
      ORDER BY p.name
    ''').get();
    final directPermsByUserId = <int, List<String>>{};
    for (final row in userPermRows) {
      final permName = row.read<String>('perm_name');
      if (RbacPermissionCatalog.excludedPermissions.contains(permName)) {
        continue;
      }
      directPermsByUserId
          .putIfAbsent(row.read<int>('user_id'), () => <String>[])
          .add(permName);
    }

    final roleByName = {for (final r in roles) r.name: r};

    return userRows.map((row) {
      final id = row.read<int>('id');
      final fallbackRoleId = row.read<int?>('role_id');
      final assignedRoles = List<String>.from(
        rolesByUserId[id] ?? const <String>[],
      );
      if (assignedRoles.isEmpty && fallbackRoleId != null) {
        final fallback = roleById[fallbackRoleId];
        if (fallback != null) assignedRoles.add(fallback.name);
      }

      final inheritedMap = <String, List<String>>{};
      for (final rn in assignedRoles) {
        final roleObj = roleByName[rn];
        if (roleObj == null) continue;
        for (final p in roleObj.permissionNames) {
          inheritedMap.putIfAbsent(p, () => <String>[]).add(rn);
        }
      }

      final directPerms = directPermsByUserId[id] ?? const <String>[];
      final effective = <String>{...inheritedMap.keys, ...directPerms}.toList()
        ..sort();

      return RbacUserEntity(
        id: id,
        hashId: row.read<String>('hash_id'),
        firstName: row.read<String>('first_name'),
        lastName: row.read<String>('last_name'),
        username: row.read<String>('username'),
        email: row.read<String>('email'),
        phoneNumber: row.read<String?>('phone_number'),
        isoCode: row.read<String?>('iso_code') ?? '+91',
        gender: row.read<String?>('gender'),
        isActive: row.read<int>('is_active') == 1,
        roles: assignedRoles,
        directPermissions: directPerms,
        effectivePermissions: effective,
        inheritedFromRoles: inheritedMap,
        createdByUsername: row.read<String?>('created_by_username'),
        createdAt: DateTime.tryParse(row.read<String?>('created_at') ?? ''),
        updatedAt: DateTime.tryParse(row.read<String?>('updated_at') ?? ''),
        lastLoginAt: DateTime.tryParse(
          row.read<String?>('last_login_at') ?? '',
        ),
      );
    }).toList();
  }

  Future<RbacUserEntity> _requireTargetUser(int userId) async {
    final list = await _fetchUsers(userIdFilter: userId);
    if (list.isEmpty) {
      throw const RbacOperationException(
        code: 'RESOURCE_NOT_FOUND',
        title: 'User Not Found',
        message: 'The selected user account could not be found.',
      );
    }
    return list.first;
  }

  void _requireUserManagement(RbacCallerContext caller) {
    if (!caller.canManageUsers) {
      throw const RbacOperationException(
        code: 'FORBIDDEN',
        title: 'Permission Required',
        message:
            'Your account does not have permission to manage login accounts.',
      );
    }
  }

  void _requireSuperUser(RbacCallerContext caller) {
    if (!caller.isPrivilegedSuperUser) {
      throw RbacOperationException(
        code: 'FORBIDDEN',
        title: 'Superuser Required',
        message:
            'As ${caller.roleName}, role templates are view-only. Only Superuser can modify role templates.',
      );
    }
  }

  void _validateRoleIds(List<int> roleIds) {
    if (roleIds.isEmpty ||
        roleIds.length > 8 ||
        roleIds.any((id) => id <= 0) ||
        roleIds.toSet().length != roleIds.length) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid Role Selection',
        message: 'Select between 1 and 8 unique roles for the user.',
      );
    }
  }

  void _validatePermissionIds(List<int> permissionIds) {
    if (permissionIds.length > 100 ||
        permissionIds.any((id) => id <= 0) ||
        permissionIds.toSet().length != permissionIds.length) {
      throw const RbacOperationException(
        code: 'VALIDATION_FAILED',
        title: 'Invalid Permission Selection',
        message: 'Selected permission IDs must be unique.',
      );
    }
  }
}
