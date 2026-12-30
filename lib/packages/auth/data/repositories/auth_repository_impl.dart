import 'dart:async';

import 'package:drift/drift.dart';

import '../../../activity_tracking/coozy_activity_tracking.dart';
import '../../../ai_assistant/coozy_ai_assistant.dart';
import '../../../core/coozy_core.dart';
import '../../../database/coozy_database.dart';
import '../../domain/entities/user.dart';
import '../../domain/entities/user_role.dart' as domain;
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../services/security_storage_service.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthLocalDataSource localDataSource;
  final UserLoginsDao userLoginsDao;

  AuthRepositoryImpl({
    required this.localDataSource,
    required this.userLoginsDao,
  });

  @override
  Future<User?> login({required String email, required String password}) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      return null;
    }

    final storedEmail = await localDataSource.getStoredEmail();
    final matchesStoredAccount =
        storedEmail != null &&
        storedEmail.isNotEmpty &&
        SecurityStorageService.constantTimeStringEquals(
          normalizedEmail,
          storedEmail.trim().toLowerCase(),
        );

    final dbUser = await userLoginsDao.getUserByUsernameOrEmail(
      normalizedEmail,
    );

    bool isDbUserActive = true;
    if (dbUser != null) {
      try {
        final activeRows = await userLoginsDao.attachedDatabase
            .customSelect(
              'SELECT COALESCE(is_active, 1) AS is_active FROM user_logins WHERE id = ? LIMIT 1',
              variables: [Variable<int>(dbUser.id)],
            )
            .get();
        if (activeRows.isNotEmpty) {
          isDbUserActive = activeRows.first.read<int>('is_active') == 1;
        }
      } catch (_) {
        isDbUserActive = true;
      }
    }

    domain.UserRole role = domain.UserRole.staff;
    var authenticated = false;

    if (matchesStoredAccount) {
      final isPasswordValid = await localDataSource.verifyPassword(password);
      if (!isPasswordValid || !isDbUserActive) {
        return null;
      }
      authenticated = true;

      // Resolve role from persisted account metadata or DB role record;
      // never infer privileged roles from email substrings.
      final storedAccountRole = await localDataSource.getStoredAccountRole();
      if (storedAccountRole != null && storedAccountRole.isNotEmpty) {
        final parsed = domain.UserRole.fromString(storedAccountRole);
        if (parsed != domain.UserRole.unknown) {
          role = parsed;
        }
      } else if (dbUser?.roleId != null) {
        final dbRole = await userLoginsDao.getRoleById(dbUser!.roleId!);
        final parsed = domain.UserRole.fromString(dbRole?.name);
        if (parsed != domain.UserRole.unknown) {
          role = parsed;
        }
      }
    } else if (dbUser != null &&
        isDbUserActive &&
        dbUser.passwordHash.isNotEmpty) {
      final isDbPasswordValid = await localDataSource.verifyPasswordHash(
        password,
        dbUser.passwordHash,
      );
      if (!isDbPasswordValid) {
        return null;
      }
      authenticated = true;

      if (dbUser.roleId != null) {
        final dbRole = await userLoginsDao.getRoleById(dbUser.roleId!);
        final parsed = domain.UserRole.fromString(dbRole?.name);
        if (parsed != domain.UserRole.unknown) {
          role = parsed;
        }
      }
    }

    if (!authenticated) {
      return null;
    }

    if (dbUser != null) {
      final nonNullDbUser = dbUser;
      final displayName = [
        nonNullDbUser.firstName.trim(),
        nonNullDbUser.lastName.trim(),
      ].where((part) => part.isNotEmpty).join(' ');

      try {
        await userLoginsDao.attachedDatabase.customStatement(
          'UPDATE user_logins SET last_login_at = ? WHERE id = ?',
          [DateTime.now().toUtc().toIso8601String(), nonNullDbUser.id],
        );
      } catch (_) {}

      final user = User(email: normalizedEmail, role: role);

      await localDataSource.saveLoginState(true);
      await localDataSource.saveUserRole(role.name);
      await localDataSource.saveSuperUserFlag(
        role == domain.UserRole.superUser ||
            role == domain.UserRole.admin ||
            role == domain.UserRole.owner,
      );
      await localDataSource.saveActiveUserSession(
        userId: nonNullDbUser.id,
        username: nonNullDbUser.username,
        displayName: displayName.isNotEmpty ? displayName : normalizedEmail,
      );

      final resolvedTier = ActivityActorResolver.authorityTierForRoleName(
        role.name,
      );
      unawaited(
        ActivityTracker.recordBestEffort(
          operationType: ActivityOperationType.auth,
          module: ActivityModule.auth.dbKey,
          entityType: 'user_session',
          entityId: '${nonNullDbUser.id}',
          title: 'User signed in (${role.name})',
          summary:
              '${displayName.isNotEmpty ? displayName : normalizedEmail} authenticated locally.',
          targetUserId: nonNullDbUser.id,
          targetUserHashId: nonNullDbUser.hashId,
          targetUsername: nonNullDbUser.username,
          targetTier: resolvedTier,
        ),
      );

      return user;
    }

    final user = User(email: normalizedEmail, role: role);

    await localDataSource.saveLoginState(true);
    await localDataSource.saveUserRole(role.name);
    await localDataSource.saveSuperUserFlag(
      role == domain.UserRole.superUser ||
          role == domain.UserRole.admin ||
          role == domain.UserRole.owner,
    );
    await localDataSource.saveActiveUserSession(
      userId: null,
      username: normalizedEmail,
      displayName: normalizedEmail,
    );

    final resolvedTier = ActivityActorResolver.authorityTierForRoleName(
      role.name,
    );
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.auth,
        module: ActivityModule.auth.dbKey,
        entityType: 'user_session',
        title: 'User signed in (${role.name})',
        summary: '$normalizedEmail authenticated locally.',
        targetUsername: normalizedEmail,
        targetTier: resolvedTier,
      ),
    );

    return user;
  }

  @override
  Future<bool> registerAccount({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    String? phoneNumber,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      return false;
    }

    final alreadyProvisioned = await localDataSource.hasCredentials();
    final assignedRole = alreadyProvisioned
        ? domain.UserRole.staff
        : domain.UserRole.owner;

    final results = await Future.wait([
      localDataSource.saveCredentials(
        email: normalizedEmail,
        password: password,
        role: assignedRole.name,
      ),
      localDataSource.hashPasswordAsync(password),
    ]);
    final hashedForDb = results[1] as String;
    final roleId = await _ensureRoleExists(assignedRole);

    final existingUser = await userLoginsDao.getUserByUsernameOrEmail(
      normalizedEmail,
    );
    if (existingUser != null) {
      await userLoginsDao.updateUser(
        existingUser.id,
        UserLoginsTableCompanion(
          firstName: firstName != null
              ? Value(firstName.trim())
              : const Value.absent(),
          lastName: lastName != null
              ? Value(lastName.trim())
              : const Value.absent(),
          phoneNumber: phoneNumber != null
              ? Value(phoneNumber.trim())
              : const Value.absent(),
          passwordHash: Value(hashedForDb),
          roleId: Value(roleId),
          updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
        ),
      );
    } else {
      await userLoginsDao.createUserLogin(
        UserLoginsTableCompanion(
          firstName: Value(firstName?.trim() ?? ''),
          lastName: Value(lastName?.trim() ?? ''),
          username: Value(normalizedEmail),
          email: Value(normalizedEmail),
          phoneNumber: phoneNumber != null
              ? Value(phoneNumber.trim())
              : const Value.absent(),
          passwordHash: Value(hashedForDb),
          roleId: Value(roleId),
        ),
      );
    }

    final assignedTier = ActivityActorResolver.authorityTierForRoleName(
      assignedRole.name,
    );
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.create,
        module: ActivityModule.auth.dbKey,
        entityType: 'user_account',
        title: 'Registered account (${assignedRole.name})',
        summary: '$normalizedEmail provisioned locally.',
        targetUsername: normalizedEmail,
        targetTier: assignedTier,
        actorOverride: ActivityActorContext(
          actorUsername: normalizedEmail,
          actorDisplayName:
              [
                firstName?.trim() ?? '',
                lastName?.trim() ?? '',
              ].where((s) => s.isNotEmpty).join(' ').isNotEmpty
              ? [
                  firstName?.trim() ?? '',
                  lastName?.trim() ?? '',
                ].where((s) => s.isNotEmpty).join(' ')
              : normalizedEmail,
          actorRoleName: assignedRole.name,
          actorTier: assignedTier,
          canViewActivity: assignedTier <= 2,
          includeOwnerTier: assignedTier == 1,
          canDeleteLogs:
              assignedRole == domain.UserRole.owner ||
              assignedRole == domain.UserRole.superUser,
        ),
      ),
    );

    return true;
  }

  Future<int> _ensureRoleExists(domain.UserRole role) async {
    final existingRoles = await userLoginsDao.getAllRoles();
    final match = existingRoles
        .where((r) => r.name.toLowerCase() == role.name.toLowerCase())
        .toList();
    if (match.isNotEmpty) {
      return match.first.id;
    }
    return userLoginsDao.createRole(
      RolesTableCompanion(
        name: Value(role.name),
        description: Value('${role.name} role'),
      ),
    );
  }

  @override
  Future<domain.UserRole> getCurrentUserRole() async {
    final roleString = localDataSource.getUserRole();
    return domain.UserRole.fromString(roleString);
  }

  @override
  Future<bool> checkAuthStatus() async {
    return localDataSource.getLoginState();
  }

  @override
  Future<void> logout() async {
    await ActivityTracker.recordBestEffort(
      operationType: ActivityOperationType.auth,
      module: ActivityModule.auth.dbKey,
      entityType: 'user_session',
      entityId: localDataSource.getActiveUserId()?.toString(),
      title: 'User signed out',
      summary:
          '${localDataSource.getActiveUsername() ?? 'Active user'} ended POS session.',
      targetUserId: localDataSource.getActiveUserId(),
      targetUsername: localDataSource.getActiveUsername(),
    );
    if (sl.isRegistered<DisposeAiRuntimeUseCase>()) {
      await sl<DisposeAiRuntimeUseCase>()();
    }
    await localDataSource.clear();
  }

  @override
  Future<int> registerSuperUser({
    required String email,
    required String firstName,
    required String lastName,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    // 1. Create the "superuser" role if it doesn't exist
    final existingRoles = await userLoginsDao.getAllRoles();
    int superUserRoleId;

    final existingSuperRole = existingRoles
        .where((r) => r.name.toLowerCase() == 'superuser')
        .toList();

    if (existingSuperRole.isNotEmpty) {
      superUserRoleId = existingSuperRole.first.id;
    } else {
      superUserRoleId = await userLoginsDao.createRole(
        RolesTableCompanion(
          name: const Value('superuser'),
          description: const Value('Super User with all privileges'),
        ),
      );
    }

    // 2. Assign any missing permissions to the superuser role in one batch
    final assignedPermissions = await userLoginsDao.getPermissionsForRole(
      superUserRoleId,
    );
    final assignedPermissionIds = assignedPermissions.map((p) => p.id).toSet();
    final allPermissions = await userLoginsDao.getAllPermissions();
    final missingPermissionIds = allPermissions
        .where((p) => !assignedPermissionIds.contains(p.id))
        .map((p) => p.id)
        .toList();
    if (missingPermissionIds.isNotEmpty) {
      await userLoginsDao.assignPermissionsToRoleBatch(
        superUserRoleId,
        missingPermissionIds,
      );
    }

    // 3. Create or update the user login entry with superuser role
    final existingUser = await userLoginsDao.getUserByUsernameOrEmail(
      normalizedEmail,
    );
    if (existingUser != null) {
      if (existingUser.roleId != superUserRoleId) {
        await userLoginsDao.updateUser(
          existingUser.id,
          UserLoginsTableCompanion(
            roleId: Value(superUserRoleId),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );
      }
      await localDataSource.saveSuperUserFlag(true);
      return existingUser.id;
    }

    final userId = await userLoginsDao.createUserLogin(
      UserLoginsTableCompanion(
        firstName: Value(firstName),
        lastName: Value(lastName),
        username: Value(normalizedEmail),
        email: Value(normalizedEmail),
        passwordHash: const Value(''),
        roleId: Value(superUserRoleId),
      ),
    );

    await localDataSource.saveSuperUserFlag(true);

    return userId;
  }

  @override
  Future<bool> sendPasswordResetEmail({
    required String email,
    String? temporaryPassword,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty ||
        temporaryPassword == null ||
        temporaryPassword.isEmpty) {
      return false;
    }

    final storedEmail = await localDataSource.getStoredEmail();
    final dbUser = await userLoginsDao.getUserByUsernameOrEmail(
      normalizedEmail,
    );

    final matchesStored =
        storedEmail != null &&
        SecurityStorageService.constantTimeStringEquals(
          normalizedEmail,
          storedEmail.trim().toLowerCase(),
        );
    if (!matchesStored && dbUser == null) {
      return false;
    }

    // Store an expiring, single-use hashed reset challenge instead of overwriting
    // the active account password or writing plaintext into SQLite.
    await localDataSource.savePasswordResetChallenge(
      email: normalizedEmail,
      token: temporaryPassword,
    );

    return true;
  }

  @override
  Future<bool> resetPassword({
    required String email,
    required String temporaryPassword,
    required String newPassword,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty ||
        temporaryPassword.isEmpty ||
        newPassword.isEmpty) {
      return false;
    }

    final challengeValid = await localDataSource
        .verifyAndConsumePasswordResetChallenge(
          email: normalizedEmail,
          token: temporaryPassword,
        );
    if (!challengeValid) {
      return false;
    }

    final storedEmail = await localDataSource.getStoredEmail();
    if (storedEmail != null &&
        SecurityStorageService.constantTimeStringEquals(
          normalizedEmail,
          storedEmail.trim().toLowerCase(),
        )) {
      await localDataSource.savePassword(newPassword);
    }

    final user = await userLoginsDao.getUserByUsernameOrEmail(normalizedEmail);
    if (user != null) {
      final hashedForDb = await localDataSource.hashPasswordAsync(newPassword);
      final updated = await userLoginsDao.updatePassword(user.id, hashedForDb);
      if (updated) {
        unawaited(
          ActivityTracker.recordBestEffort(
            operationType: ActivityOperationType.auth,
            module: ActivityModule.auth.dbKey,
            entityType: 'credentials',
            entityId: '${user.id}',
            title: 'Password reset completed',
            summary: 'Credentials reset for @${user.username}',
            targetUserId: user.id,
            targetUserHashId: user.hashId,
            targetUsername: user.username,
            diffItems: const [
              ActivityDiffItem(
                field: 'password',
                before: '[REDACTED]',
                after: '[REDACTED]',
              ),
            ],
          ),
        );
      }
      return updated;
    }
    if (storedEmail != null) {
      unawaited(
        ActivityTracker.recordBestEffort(
          operationType: ActivityOperationType.auth,
          module: ActivityModule.auth.dbKey,
          entityType: 'credentials',
          title: 'Password reset completed',
          summary: 'Credentials reset for $normalizedEmail',
          targetUsername: normalizedEmail,
          diffItems: const [
            ActivityDiffItem(
              field: 'password',
              before: '[REDACTED]',
              after: '[REDACTED]',
            ),
          ],
        ),
      );
    }
    return storedEmail != null;
  }

  @override
  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (oldPassword.isEmpty || newPassword.isEmpty) {
      return false;
    }
    final isOldPasswordValid = await localDataSource.verifyPassword(
      oldPassword,
    );
    if (!isOldPasswordValid) {
      return false;
    }
    await localDataSource.savePassword(newPassword);
    final storedEmail = await localDataSource.getStoredEmail();
    int? targetUserId;
    String? targetUserHashId;
    String? targetUsername;
    if (storedEmail != null) {
      final user = await userLoginsDao.getUserByUsernameOrEmail(storedEmail);
      if (user != null) {
        targetUserId = user.id;
        targetUserHashId = user.hashId;
        targetUsername = user.username;
        final hashedForDb = await localDataSource.hashPasswordAsync(
          newPassword,
        );
        await userLoginsDao.updatePassword(user.id, hashedForDb);
      }
    }
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.auth,
        module: ActivityModule.auth.dbKey,
        entityType: 'credentials',
        entityId: targetUserId?.toString(),
        title: 'Password changed',
        summary: 'Account password updated by signed-in user.',
        targetUserId: targetUserId,
        targetUserHashId: targetUserHashId,
        targetUsername: targetUsername ?? storedEmail,
        diffItems: const [
          ActivityDiffItem(
            field: 'password',
            before: '[REDACTED]',
            after: '[REDACTED]',
          ),
        ],
      ),
    );

    return true;
  }
}
