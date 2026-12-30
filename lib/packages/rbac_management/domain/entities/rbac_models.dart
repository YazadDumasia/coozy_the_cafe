import 'package:equatable/equatable.dart';

/// App functional area grouping for RBAC permissions.
enum RbacPermissionCategory {
  usersAndStaff('Users & Staff'),
  floorAndTables('Floor, Tables & Waitlist'),
  menuAndCombos('Menu, Combos & Recipes'),
  ordersAndKitchen('Orders & Kitchen Display'),
  checkoutAndReports('Checkout, Invoices, Customers & Reports'),
  inventoryAndSettings('Inventory, Sync, Alerts & Settings');

  const RbacPermissionCategory(this.label);

  final String label;
}

/// Metadata describing an app capability permission in human terms.
class RbacPermissionDescriptor extends Equatable {
  const RbacPermissionDescriptor({
    required this.name,
    required this.title,
    required this.description,
    required this.category,
    this.isSensitive = false,
  });

  final String name;
  final String title;
  final String description;
  final RbacPermissionCategory category;
  final bool isSensitive;

  @override
  List<Object?> get props => [name, title, description, category, isSensitive];
}

/// Persisted permission record enriched with UI metadata.
class RbacPermissionEntity extends Equatable {
  const RbacPermissionEntity({
    required this.id,
    required this.name,
    required this.title,
    required this.description,
    required this.category,
    this.isSensitive = false,
    this.createdAt,
  });

  final int id;
  final String name;
  final String title;
  final String description;
  final RbacPermissionCategory category;
  final bool isSensitive;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    name,
    title,
    description,
    category,
    isSensitive,
    createdAt,
  ];
}

/// Persisted role template with enabled permission names and user assignment count.
class RbacRoleEntity extends Equatable {
  const RbacRoleEntity({
    required this.id,
    required this.name,
    this.description,
    required this.isSystem,
    required this.tier,
    required this.permissionNames,
    this.assignedUserCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String? description;
  final bool isSystem;
  final int tier;
  final List<String> permissionNames;
  final int assignedUserCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isImmutable => name == 'superuser';

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    isSystem,
    tier,
    permissionNames,
    assignedUserCount,
    createdAt,
    updatedAt,
  ];
}

/// Cafe user login account with multi-role and direct permission provenance.
class RbacUserEntity extends Equatable {
  const RbacUserEntity({
    required this.id,
    required this.hashId,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.email,
    this.phoneNumber,
    this.isoCode = '+91',
    this.gender,
    required this.isActive,
    required this.roles,
    required this.directPermissions,
    required this.effectivePermissions,
    required this.inheritedFromRoles,
    this.createdByUsername,
    this.createdAt,
    this.updatedAt,
    this.lastLoginAt,
  });

  final int id;
  final String hashId;
  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String? phoneNumber;
  final String isoCode;
  final String? gender;
  final bool isActive;
  final List<String> roles;
  final List<String> directPermissions;
  final List<String> effectivePermissions;
  final Map<String, List<String>> inheritedFromRoles;
  final String? createdByUsername;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? lastLoginAt;

  String get fullName {
    final joined = '${firstName.trim()} ${lastName.trim()}'.trim();
    return joined.isEmpty ? username : joined;
  }

  String get initials {
    final f = firstName.trim();
    final l = lastName.trim();
    final firstChar = f.isNotEmpty
        ? f[0]
        : (username.isNotEmpty ? username[0] : 'U');
    final lastChar = l.isNotEmpty ? l[0] : '';
    return '$firstChar$lastChar'.toUpperCase();
  }

  int get authorityTier {
    if (roles.contains('superuser') ||
        roles.contains('owner') ||
        roles.contains('admin')) {
      return 1;
    }
    if (roles.contains('manager') ||
        roles.any(
          (r) => !const {'waiter', 'cashier', 'chef', 'staff'}.contains(r),
        )) {
      return 2;
    }
    return 3;
  }

  int get directOnlyCount {
    return directPermissions
        .where((p) => !inheritedFromRoles.containsKey(p))
        .length;
  }

  @override
  List<Object?> get props => [
    id,
    hashId,
    firstName,
    lastName,
    username,
    email,
    phoneNumber,
    isoCode,
    gender,
    isActive,
    roles,
    directPermissions,
    effectivePermissions,
    inheritedFromRoles,
    createdByUsername,
    createdAt,
    updatedAt,
    lastLoginAt,
  ];
}

/// Active signed-in actor context enforcing autonomous creation within scope ceilings.
class RbacCallerContext extends Equatable {
  const RbacCallerContext({
    required this.roleName,
    required this.isSuperUser,
    required this.heldPermissions,
    this.userEmail,
    this.userId,
  });

  final String roleName;
  final bool isSuperUser;
  final Set<String> heldPermissions;
  final String? userEmail;
  final int? userId;

  bool get isPrivilegedSuperUser => isSuperUser || roleName == 'superuser';
  bool get isOwner => roleName == 'owner';
  bool get isAdmin => roleName == 'admin';
  bool get isManager => roleName == 'manager';

  bool get canManageUsers =>
      isPrivilegedSuperUser ||
      isOwner ||
      isAdmin ||
      isManager ||
      heldPermissions.contains('users:manage');

  bool get canEditRoleTemplates => isPrivilegedSuperUser;

  bool canAssignRole(RbacRoleEntity role) {
    if (isPrivilegedSuperUser) return true;
    if (role.name == 'superuser' || role.name == 'owner') return false;
    if (role.name == 'admin' && !isOwner) return false;
    return role.permissionNames.every(heldPermissions.contains);
  }

  bool canGrantPermission(String permissionName) {
    if (isPrivilegedSuperUser) return true;
    return heldPermissions.contains(permissionName);
  }

  bool canManageTargetUser(RbacUserEntity target) {
    if (isPrivilegedSuperUser) return true;
    if (!canManageUsers) return false;
    final isSelf =
        (userId != null && target.id == userId) ||
        (userEmail != null &&
            userEmail!.trim().toLowerCase() ==
                target.email.trim().toLowerCase());
    for (final role in target.roles) {
      final allowed = switch (role) {
        'superuser' => false,
        'owner' => isSelf && isOwner,
        'admin' => isOwner || (isSelf && isAdmin),
        _ => true,
      };
      if (!allowed) return false;
    }
    return target.effectivePermissions.every(heldPermissions.contains);
  }

  @override
  List<Object?> get props => [
    roleName,
    isSuperUser,
    heldPermissions,
    userEmail,
    userId,
  ];
}

/// Complete workspace snapshot loaded for RBAC UI.
class RbacWorkspaceSnapshot extends Equatable {
  const RbacWorkspaceSnapshot({
    required this.caller,
    required this.users,
    required this.roles,
    required this.permissions,
    required this.activeUserManagerCount,
  });

  final RbacCallerContext caller;
  final List<RbacUserEntity> users;
  final List<RbacRoleEntity> roles;
  final List<RbacPermissionEntity> permissions;
  final int activeUserManagerCount;

  bool isLastActiveManager(RbacUserEntity user) {
    return user.isActive &&
        user.effectivePermissions.contains('users:manage') &&
        activeUserManagerCount <= 1;
  }

  @override
  List<Object?> get props => [
    caller,
    users,
    roles,
    permissions,
    activeUserManagerCount,
  ];
}

/// Input payload for immediate user creation (no approval queue).
class CreateRbacUserInput extends Equatable {
  const CreateRbacUserInput({
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.email,
    this.phoneNumber,
    this.isoCode = '+91',
    this.gender,
    required this.password,
    required this.roleIds,
    this.directPermissionIds = const <int>[],
  });

  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String? phoneNumber;
  final String isoCode;
  final String? gender;
  final String password;
  final List<int> roleIds;
  final List<int> directPermissionIds;

  @override
  List<Object?> get props => [
    firstName,
    lastName,
    username,
    email,
    phoneNumber,
    isoCode,
    gender,
    password,
    roleIds,
    directPermissionIds,
  ];
}

/// Input payload for updating an existing user's profile fields.
class UpdateRbacUserInput extends Equatable {
  const UpdateRbacUserInput({
    required this.userId,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.email,
    this.phoneNumber,
    this.isoCode = '+91',
    this.gender,
  });

  final int userId;
  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String? phoneNumber;
  final String isoCode;
  final String? gender;

  @override
  List<Object?> get props => [
    userId,
    firstName,
    lastName,
    username,
    email,
    phoneNumber,
    isoCode,
    gender,
  ];
}
