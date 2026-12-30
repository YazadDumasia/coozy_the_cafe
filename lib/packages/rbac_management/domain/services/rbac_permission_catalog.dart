import 'package:coozy_the_cafe/packages/database/coozy_database.dart' as db_pkg;

import '../entities/rbac_models.dart';

/// Canonical UI catalog describing every Coozy The Cafe app capability (30
/// scopes across 6 domains), backed by [db_pkg.DbConstants].
///
/// Excludes backend-only `system:admin` and `api_keys:manage` permissions.
class RbacPermissionCatalog {
  const RbacPermissionCatalog._();

  static Set<String> get excludedPermissions =>
      db_pkg.DbConstants.excludedPermissions;

  static const Set<String> builtInSystemRoles = {
    'superuser',
    'admin',
    'owner',
    'manager',
    'waiter',
    'cashier',
    'chef',
    'staff',
  };

  static const List<RbacPermissionDescriptor> definitions = [
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permUsersManage,
      title: 'Manage Login Accounts & Access',
      description: 'Create staff login accounts, activate or suspend access, assign roles, and review permissions immediately.',
      category: RbacPermissionCategory.usersAndStaff,
      isSensitive: true,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permStaffManage,
      title: 'Staff Profiles, Attendance & Leaves',
      description: 'Add and edit employee profiles, mark daily attendance, approve leaves, and view staff payroll reports.',
      category: RbacPermissionCategory.usersAndStaff,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permActivityRead,
      title: 'View Activity Timeline & Audit Logs',
      description: 'Inspect team activity timeline, login events, order/billing history, and permission change diffs.',
      category: RbacPermissionCategory.usersAndStaff,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permActivityDelete,
      title: 'Delete & Purge Activity Audit Logs',
      description: 'Delete individual activity timeline entries or purge historical audit logs.',
      category: RbacPermissionCategory.usersAndStaff,
      isSensitive: true,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permTablesRead,
      title: 'View Floor & Table Status',
      description: 'Inspect cafe floor tables, chair capacities, table QR codes, and live seating occupancy.',
      category: RbacPermissionCategory.floorAndTables,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permTablesWrite,
      title: 'Manage Tables & Floor Layout',
      description: 'Create or edit floor tables, seating capacities, layout order, and table QR assignments.',
      category: RbacPermissionCategory.floorAndTables,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permReservationsWrite,
      title: 'Manage Table Reservations',
      description: 'Create, confirm, reschedule, seat, and cancel customer table reservations.',
      category: RbacPermissionCategory.floorAndTables,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permWaitlistWrite,
      title: 'Manage Walk-In Waitlist',
      description: 'Add walk-in parties to the waitlist, update guest status, and seat waiting parties at vacant tables.',
      category: RbacPermissionCategory.floorAndTables,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permMenuRead,
      title: 'View Menu, Combos & Recipes',
      description: 'Browse menu categories, subcategories, menu items, combos, sold-out status, and kitchen recipes.',
      category: RbacPermissionCategory.menuAndCombos,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permMenuWrite,
      title: 'Edit Menu, Combos & Recipes',
      description: 'Create or edit categories, subcategories, menu items, prices, combos, and kitchen recipes.',
      category: RbacPermissionCategory.menuAndCombos,
      isSensitive: true,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permSoldOutWrite,
      title: 'Update Sold Out Today Board',
      description: 'Mark dishes or ingredients as Sold Out Today and clear daily availability overrides on the Sold Out Board.',
      category: RbacPermissionCategory.menuAndCombos,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permOrdersRead,
      title: 'View Orders & Order History',
      description: 'View active dine-in and takeaway orders, item remarks, and order fulfillment progress.',
      category: RbacPermissionCategory.ordersAndKitchen,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permOrdersWrite,
      title: 'Place & Modify Orders (Waiter POS)',
      description: 'Take waiter orders, scan table QR codes, add extras or combos, and send tickets to the kitchen.',
      category: RbacPermissionCategory.ordersAndKitchen,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permKitchenRead,
      title: 'View Kitchen Display System (KDS)',
      description: 'Monitor incoming preparation tickets, prep timers, and station queues on the Kitchen Display.',
      category: RbacPermissionCategory.ordersAndKitchen,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permKitchenWrite,
      title: 'Update Kitchen Ticket Status',
      description: 'Mark dishes preparing, ready to serve, or completed on the Kitchen Display System.',
      category: RbacPermissionCategory.ordersAndKitchen,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permCheckoutCalculate,
      title: 'Run Checkout & Bill Previews',
      description: 'Calculate order subtotals, taxes, discounts, tips, extra charges, and split bills before settlement.',
      category: RbacPermissionCategory.checkoutAndReports,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permInvoicesRead,
      title: 'View Invoices, Today Feed & Void Log',
      description: 'Inspect past invoices, Today invoices feed, payment receipts, and the Void & Refund Log.',
      category: RbacPermissionCategory.checkoutAndReports,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permInvoicesWrite,
      title: 'Settle Bills, Payments & Refunds',
      description: 'Generate final invoices, settle multi-tender cash/card/UPI payments, and process voids or refunds.',
      category: RbacPermissionCategory.checkoutAndReports,
      isSensitive: true,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permCustomersRead,
      title: 'View Customers & Loyalty Profiles',
      description: 'Search customer directory, view visit history, and check loyalty point balances.',
      category: RbacPermissionCategory.checkoutAndReports,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permCustomersWrite,
      title: 'Create & Edit Customers & Loyalty',
      description: 'Register new customers, update contact details, and manage customer loyalty tiers and points.',
      category: RbacPermissionCategory.checkoutAndReports,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permReportsRead,
      title: 'View Sales Reports & Profit Analytics',
      description: 'Access sales analytics charts, item performance, profit summaries, and expenditure reports.',
      category: RbacPermissionCategory.checkoutAndReports,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permExpenditureWrite,
      title: 'Record & Manage Expenditures',
      description:
          'Record, edit, categorize, and delete operational cafe expenditures.',
      category: RbacPermissionCategory.checkoutAndReports,
      isSensitive: true,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permInventoryRead,
      title: 'View Inventory, Alerts & Shelf Counts',
      description: 'Check stock quantities, low-stock deficit alerts, supplier purchase history, and waste logs.',
      category: RbacPermissionCategory.inventoryAndSettings,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permInventoryWrite,
      title: 'Manage Stock, Purchases & Food Waste',
      description: 'Adjust inventory stock, record supplier purchases, log food waste, and perform shelf counts.',
      category: RbacPermissionCategory.inventoryAndSettings,
      isSensitive: true,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permSettingsRead,
      title: 'View App, Printer & Business Settings',
      description: 'View cafe business profile, currency exchange rates, thermal printer config, and app preferences.',
      category: RbacPermissionCategory.inventoryAndSettings,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permSettingsWrite,
      title: 'Update App, Printer & Business Profile',
      description: 'Update cafe branding, business profile, thermal printers, currency exchange rates, and checkout toggles.',
      category: RbacPermissionCategory.inventoryAndSettings,
      isSensitive: true,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permNotificationsRead,
      title: 'View Cafe Notifications & Alerts',
      description: 'Read and clear operational alerts, low-stock notices, and shift reminders.',
      category: RbacPermissionCategory.inventoryAndSettings,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permAiUse,
      title: 'Use On-Device AI Assistant & Tools',
      description: 'Open Coozy On-Device AI Assistant to summarize cafe data and run approved assistant tools.',
      category: RbacPermissionCategory.inventoryAndSettings,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permSyncRead,
      title: 'View Cloud & Local P2P Sync Status',
      description: 'Check peer-to-peer multi-device Wi-Fi sync status and pending sync queue.',
      category: RbacPermissionCategory.inventoryAndSettings,
    ),
    RbacPermissionDescriptor(
      name: db_pkg.DbConstants.permSyncWrite,
      title: 'Run Sync, P2P Hub & DB Backups',
      description: 'Configure P2P hub/client mode, run multi-device sync, and import or export full database backups.',
      category: RbacPermissionCategory.inventoryAndSettings,
      isSensitive: true,
    ),
  ];

  static final Map<String, RbacPermissionDescriptor> _byName = {
    for (final d in definitions) d.name: d,
  };

  static final Map<String, int> _orderByName = {
    for (var i = 0; i < definitions.length; i++) definitions[i].name: i,
  };

  /// Returns canonical workflow display index so grouped permissions render in
  /// curated domain order instead of raw SQL alphabetical order.
  static int sortOrderIndex(String name) =>
      _orderByName[name] ?? definitions.length;

  /// Resolves a rich descriptor for [name], falling back cleanly for custom scopes.
  static RbacPermissionDescriptor describe(
    String name, {
    String? storedDescription,
  }) {
    final existing = _byName[name];
    if (existing != null) return existing;

    final parts = name.split(':');
    final resource = parts.isNotEmpty ? parts.first : name;
    final action = parts.length > 1 ? parts[1] : 'access';
    final title =
        '${_titleCase(action)} ${_titleCase(resource.replaceAll('_', ' '))}';
    final category = _inferCategory(resource);
    final desc =
        (storedDescription != null && storedDescription.trim().isNotEmpty)
        ? storedDescription.trim()
        : 'Allows $action access for ${_titleCase(resource.replaceAll('_', ' '))} screens and actions.';

    return RbacPermissionDescriptor(
      name: name,
      title: title,
      description: desc,
      category: category,
      isSensitive:
          action == 'write' || action == 'manage' || action == 'delete',
    );
  }

  static int roleTier(String roleName) {
    return switch (roleName) {
      'superuser' || 'owner' || 'admin' => 1,
      'manager' => 2,
      'waiter' || 'cashier' || 'chef' || 'staff' => 3,
      _ => 2,
    };
  }

  static bool isSystemRole(String roleName) =>
      builtInSystemRoles.contains(roleName);

  static RbacPermissionCategory _inferCategory(String resource) {
    return switch (resource) {
      'users' || 'staff' || 'activity' => RbacPermissionCategory.usersAndStaff,
      'tables' ||
      'waitlist' ||
      'reservations' => RbacPermissionCategory.floorAndTables,
      'menu' ||
      'recipes' ||
      'combos' ||
      'sold_out' => RbacPermissionCategory.menuAndCombos,
      'orders' || 'kitchen' => RbacPermissionCategory.ordersAndKitchen,
      'checkout' ||
      'invoices' ||
      'customers' ||
      'reports' ||
      'expenditure' => RbacPermissionCategory.checkoutAndReports,
      _ => RbacPermissionCategory.inventoryAndSettings,
    };
  }

  static String _titleCase(String raw) {
    return raw
        .split(' ')
        .where((s) => s.isNotEmpty)
        .map((s) => '${s[0].toUpperCase()}${s.substring(1)}')
        .join(' ');
  }
}
