import 'package:coozy_the_cafe/packages/auth/domain/entities/user_role.dart';

/// Access control policy for viewing daily invoice summaries and invoice screens.
class InvoiceAccessPolicy {
  const InvoiceAccessPolicy._();

  static const Set<UserRole> allowedRoles = {
    UserRole.superUser,
    UserRole.admin,
    UserRole.owner,
    UserRole.manager,
    UserRole.cashier,
  };

  static bool canViewInvoices({
    required String? userRole,
    required bool isSuperUser,
  }) {
    if (isSuperUser) return true;
    final parsed = UserRole.fromString(userRole);
    return allowedRoles.contains(parsed);
  }
}
