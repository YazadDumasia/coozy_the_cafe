import 'package:coozy_the_cafe/packages/auth/domain/entities/user_role.dart';

import '../entities/ai_device_capability.dart';

/// Enforces role and platform hardware access rules for the AI Assistant.
class AiAccessPolicy {
  const AiAccessPolicy._();

  static bool isPrivilegedRole({
    required String? userRole,
    required bool isSuperUser,
  }) {
    if (isSuperUser) return true;
    final parsed = UserRole.fromString(userRole);
    return parsed == UserRole.owner ||
        parsed == UserRole.manager ||
        parsed == UserRole.admin ||
        parsed == UserRole.superUser;
  }

  static bool canAccess({
    required AiDeviceCapability capability,
    required String? userRole,
    required bool isSuperUser,
  }) {
    if (capability.isWeb || !capability.isSupportedPlatform) {
      return false;
    }
    return isPrivilegedRole(userRole: userRole, isSuperUser: isSuperUser);
  }
}
