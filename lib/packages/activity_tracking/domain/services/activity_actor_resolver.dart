import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:drift/drift.dart';

import '../entities/activity_tracking_models.dart';

/// Resolves the active authenticated user's identity, authority tier, and
/// audit permissions without inferring privileges from email substrings or
/// trusting legacy broad `isSuperUser` flags.
class ActivityActorResolver {
  const ActivityActorResolver({
    required this.database,
    required this.authLocalDataSource,
  });

  final CoozyDatabase database;
  final AuthLocalDataSource authLocalDataSource;

  static const Set<String> excludedPermissionNames =
      DbConstants.excludedPermissions;

  static int authorityTierForRoleName(String? roleName) {
    final normalized = roleName?.trim().toLowerCase() ?? '';
    return switch (normalized) {
      'superuser' || 'owner' || 'admin' => 1,
      'manager' || 'supervisor' => 2,
      'waiter' || 'cashier' || 'chef' || 'staff' || 'unknown' || '' => 3,
      _ => 2, // Custom management roles sit in Tier 2 unless explicitly Tier 3
    };
  }

  static int minTierForRoles(List<String> roles, {String? fallbackRole}) {
    if (roles.isEmpty) {
      return authorityTierForRoleName(fallbackRole);
    }
    var minTier = 3;
    for (final role in roles) {
      final tier = authorityTierForRoleName(role);
      if (tier < minTier) {
        minTier = tier;
      }
    }
    return minTier;
  }

  static bool canDeleteForRoles(List<String> roles, {String? fallbackRole}) {
    final fallbackNormalized = fallbackRole?.trim().toLowerCase() ?? '';
    if (fallbackNormalized == 'owner' || fallbackNormalized == 'superuser') {
      return true;
    }
    return roles.any((r) {
      final normalized = r.trim().toLowerCase();
      return normalized == 'owner' || normalized == 'superuser';
    });
  }

  Future<ActivityActorContext> resolveActiveActor() async {
    await database.warmUp();

    final activeUserId = authLocalDataSource.getActiveUserId();
    final activeUsername = authLocalDataSource.getActiveUsername();
    final activeDisplayName = authLocalDataSource.getActiveUserDisplayName();
    final storedEmail = await authLocalDataSource.getStoredEmail();
    final prefRole = authLocalDataSource.getUserRole()?.trim().toLowerCase();

    SelectableUserRow? matchedUser;
    if (activeUserId != null) {
      matchedUser = await _loadUserByIdOrUsername(userId: activeUserId);
    }
    final lookupIdentifier =
        (activeUsername != null && activeUsername.isNotEmpty)
        ? activeUsername
        : storedEmail;
    if (matchedUser == null &&
        lookupIdentifier != null &&
        lookupIdentifier.trim().isNotEmpty) {
      matchedUser = await _loadUserByIdOrUsername(
        usernameOrEmail: lookupIdentifier.trim().toLowerCase(),
      );
    }

    if (matchedUser != null) {
      final roles = matchedUser.roles;
      final primaryRole = roles.isNotEmpty
          ? roles.first
          : (prefRole != null && prefRole.isNotEmpty ? prefRole : 'staff');
      final tier = minTierForRoles(roles, fallbackRole: primaryRole);
      final hasUsersManagePerm = matchedUser.permissions.contains(
        DbConstants.permUsersManage,
      );
      final hasActivityReadPerm = matchedUser.permissions.contains(
        DbConstants.permActivityRead,
      );
      final hasActivityDeletePerm = matchedUser.permissions.contains(
        DbConstants.permActivityDelete,
      );
      final canDelete =
          canDeleteForRoles(roles, fallbackRole: primaryRole) ||
          hasActivityDeletePerm;
      final canView = tier <= 2 || hasUsersManagePerm || hasActivityReadPerm;
      final effectiveTier =
          tier > 2 && (hasUsersManagePerm || hasActivityReadPerm) ? 2 : tier;

      return ActivityActorContext(
        actorUserId: matchedUser.id,
        actorUserHashId: matchedUser.hashId,
        actorUsername: matchedUser.username,
        actorDisplayName: matchedUser.displayName,
        actorRoleName: primaryRole,
        actorTier: effectiveTier,
        canViewActivity: canView,
        includeOwnerTier: effectiveTier == 1,
        canDeleteLogs: canDelete,
      );
    }

    // Fallback when app is running cleanly before DB user row creation
    // or with an active credentialed local owner session.
    final resolvedRole = (prefRole != null && prefRole.isNotEmpty)
        ? prefRole
        : ((authLocalDataSource.getLoginState() &&
                  authLocalDataSource.getSuperUserFlag())
              ? 'owner'
              : 'staff');
    final tier = authorityTierForRoleName(resolvedRole);
    final username = (lookupIdentifier?.trim().isNotEmpty ?? false)
        ? lookupIdentifier!.trim().toLowerCase()
        : resolvedRole;
    final displayName =
        (activeDisplayName != null && activeDisplayName.isNotEmpty)
        ? activeDisplayName
        : _formatFallbackDisplayName(username, resolvedRole);

    return ActivityActorContext(
      actorUserId: null,
      actorUserHashId: null,
      actorUsername: username,
      actorDisplayName: displayName,
      actorRoleName: resolvedRole,
      actorTier: tier,
      canViewActivity: tier <= 2,
      includeOwnerTier: tier == 1,
      canDeleteLogs: resolvedRole == 'owner' || resolvedRole == 'superuser',
    );
  }

  Future<SelectableUserRow?> _loadUserByIdOrUsername({
    int? userId,
    String? usernameOrEmail,
  }) async {
    final where = userId != null
        ? 'u.id = ?'
        : '(lower(u.username) = ? OR lower(u.email) = ?)';
    final vars = userId != null
        ? [Variable<int>(userId)]
        : [
            Variable<String>(usernameOrEmail!),
            Variable<String>(usernameOrEmail),
          ];

    final rows = await database.customSelect('''
      SELECT u.id, u.hash_id, u.first_name, u.last_name, u.username, u.email, u.role_id
      FROM user_logins u
      WHERE $where
      LIMIT 1
      ''', variables: vars).get();
    if (rows.isEmpty) return null;

    final userRow = rows.first;
    final id = userRow.read<int>('id');
    final hashId = userRow.read<String>('hash_id');
    final first = userRow.read<String>('first_name').trim();
    final last = userRow.read<String>('last_name').trim();
    final username = userRow.read<String>('username').trim();
    final email = userRow.read<String>('email').trim();
    final fallbackRoleId = userRow.read<int?>('role_id');

    final roleRows = await database
        .customSelect(
          '''
      SELECT r.name
      FROM user_roles ur
      JOIN roles r ON r.id = ur.role_id
      WHERE ur.user_id = ?
      ORDER BY ur.rowid
      ''',
          variables: [Variable<int>(id)],
        )
        .get();
    final roles = roleRows
        .map((r) => r.read<String>('name').trim().toLowerCase())
        .where((r) => r.isNotEmpty)
        .toList();
    if (roles.isEmpty && fallbackRoleId != null) {
      final fallbackRoleRows = await database
          .customSelect(
            'SELECT name FROM roles WHERE id = ? LIMIT 1',
            variables: [Variable<int>(fallbackRoleId)],
          )
          .get();
      if (fallbackRoleRows.isNotEmpty) {
        final name = fallbackRoleRows.first
            .read<String>('name')
            .trim()
            .toLowerCase();
        if (name.isNotEmpty) roles.add(name);
      }
    }

    final permRows = await database
        .customSelect(
          '''
      SELECT DISTINCT p.name
      FROM permissions p
      WHERE p.id IN (
        SELECT rp.permission_id
        FROM role_permissions rp
        JOIN user_roles ur ON ur.role_id = rp.role_id
        WHERE ur.user_id = ?
        UNION
        SELECT up.permission_id
        FROM user_permissions up
        WHERE up.user_id = ?
      )
      ''',
          variables: [Variable<int>(id), Variable<int>(id)],
        )
        .get();

    final perms = permRows
        .map((r) => r.read<String>('name').trim())
        .where((n) => n.isNotEmpty && !excludedPermissionNames.contains(n))
        .toList();

    final fullName = '$first $last'.trim();
    return SelectableUserRow(
      id: id,
      hashId: hashId,
      username: username.isNotEmpty ? username : email,
      displayName: fullName.isNotEmpty ? fullName : username,
      roles: roles,
      permissions: perms,
    );
  }

  static String _formatFallbackDisplayName(String username, String role) {
    if (username.contains('@')) {
      final prefix = username.split('@').first;
      if (prefix.isNotEmpty) {
        return '${prefix[0].toUpperCase()}${prefix.substring(1)}';
      }
    }
    if (username.isNotEmpty) {
      return '${username[0].toUpperCase()}${username.substring(1)}';
    }
    if (role.isNotEmpty) {
      return '${role[0].toUpperCase()}${role.substring(1)}';
    }
    return 'Staff';
  }
}

class SelectableUserRow {
  const SelectableUserRow({
    required this.id,
    required this.hashId,
    required this.username,
    required this.displayName,
    required this.roles,
    required this.permissions,
  });

  final int id;
  final String hashId;
  final String username;
  final String displayName;
  final List<String> roles;
  final List<String> permissions;
}
