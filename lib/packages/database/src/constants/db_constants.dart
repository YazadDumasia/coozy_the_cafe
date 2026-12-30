/// Central database constants, canonical RBAC permission keys, default role
/// templates, and excluded backend-only permission identifiers.
class DbConstants {
  DbConstants._();

  static const String fullBackupPrefix = 'coozy_full_backup';
  static const String dailyBackupPrefix = 'coozy_daily_backup';
  static const String weeklyBackupPrefix = 'coozy_weekly_backup';

  // ---- EXCLUDED BACKEND-ONLY SCOPES ----
  static const Set<String> excludedPermissions = {
    'api_keys:manage',
    'system:admin',
  };

  // ---- CANONICAL APP FEATURE PERMISSION KEYS (30 SCOPES) ----
  static const String permUsersManage = 'users:manage';
  static const String permStaffManage = 'staff:manage';
  static const String permActivityRead = 'activity:read';
  static const String permActivityDelete = 'activity:delete';

  static const String permTablesRead = 'tables:read';
  static const String permTablesWrite = 'tables:write';
  static const String permReservationsWrite = 'reservations:write';
  static const String permWaitlistWrite = 'waitlist:write';

  static const String permMenuRead = 'menu:read';
  static const String permMenuWrite = 'menu:write';
  static const String permSoldOutWrite = 'sold_out:write';

  static const String permOrdersRead = 'orders:read';
  static const String permOrdersWrite = 'orders:write';
  static const String permKitchenRead = 'kitchen:read';
  static const String permKitchenWrite = 'kitchen:write';

  static const String permCheckoutCalculate = 'checkout:calculate';
  static const String permInvoicesRead = 'invoices:read';
  static const String permInvoicesWrite = 'invoices:write';
  static const String permCustomersRead = 'customers:read';
  static const String permCustomersWrite = 'customers:write';
  static const String permReportsRead = 'reports:read';
  static const String permExpenditureWrite = 'expenditure:write';

  static const String permInventoryRead = 'inventory:read';
  static const String permInventoryWrite = 'inventory:write';
  static const String permSettingsRead = 'settings:read';
  static const String permSettingsWrite = 'settings:write';
  static const String permNotificationsRead = 'notifications:read';
  static const String permAiUse = 'ai:use';
  static const String permSyncRead = 'sync:read';
  static const String permSyncWrite = 'sync:write';

  /// Newly added app permissions backfilled idempotently onto built-in roles
  /// when upgrading from older local seed versions.
  static const Set<String> backfillableNewPermissions = {
    permActivityRead,
    permActivityDelete,
    permReservationsWrite,
    permSoldOutWrite,
    permExpenditureWrite,
    permAiUse,
  };

  /// Complete map of real Coozy The Cafe capabilities shown across RBAC screens.
  /// Excludes `system:admin` and `api_keys:manage` and removes legacy aliases.
  static const Map<String, String> appPermissionDescriptions = {
    permUsersManage: 'Create staff login accounts, activate or suspend access, assign roles, and review permissions immediately.',
    permStaffManage: 'Add and edit employee profiles, mark daily attendance, approve leaves, and view staff payroll reports.',
    permActivityRead: 'Inspect team activity timeline, login events, order/billing history, and permission change diffs.',
    permActivityDelete: 'Delete individual activity timeline entries or purge historical audit logs.',
    permTablesRead: 'Inspect cafe floor tables, chair capacities, table QR codes, and live seating occupancy.',
    permTablesWrite: 'Create or edit floor tables, seating capacities, layout order, and table QR assignments.',
    permReservationsWrite: 'Create, confirm, reschedule, seat, and cancel customer table reservations.',
    permWaitlistWrite: 'Add walk-in parties to the waitlist, update guest status, and seat waiting parties at vacant tables.',
    permMenuRead: 'Browse menu categories, subcategories, menu items, combos, sold-out status, and kitchen recipes.',
    permMenuWrite: 'Create or edit categories, subcategories, menu items, prices, combos, and kitchen recipes.',
    permSoldOutWrite: 'Mark dishes or ingredients as Sold Out Today and clear daily availability overrides on the Sold Out Board.',
    permOrdersRead: 'View active dine-in and takeaway orders, item remarks, and order fulfillment progress.',
    permOrdersWrite: 'Take waiter orders, scan table QR codes, add extras or combos, and send tickets to the kitchen.',
    permKitchenRead: 'Monitor incoming preparation tickets, prep timers, and station queues on the Kitchen Display.',
    permKitchenWrite: 'Mark dishes preparing, ready to serve, or completed on the Kitchen Display System.',
    permCheckoutCalculate: 'Calculate order subtotals, taxes, discounts, tips, extra charges, and split bills before settlement.',
    permInvoicesRead: 'Inspect past invoices, Today invoices feed, payment receipts, and the Void & Refund Log.',
    permInvoicesWrite: 'Generate final invoices, settle multi-tender cash/card/UPI payments, and process voids or refunds.',
    permCustomersRead: 'Search customer directory, view visit history, and check loyalty point balances.',
    permCustomersWrite: 'Register new customers, update contact details, and manage customer loyalty tiers and points.',
    permReportsRead: 'Access sales analytics charts, item performance, profit summaries, and expenditure reports.',
    permExpenditureWrite:
        'Record, edit, categorize, and delete operational cafe expenditures.',
    permInventoryRead: 'Check stock quantities, low-stock deficit alerts, supplier purchase history, and waste logs.',
    permInventoryWrite: 'Adjust inventory stock, record supplier purchases, log food waste, and perform shelf counts.',
    permSettingsRead: 'View cafe business profile, currency exchange rates, thermal printer config, and app preferences.',
    permSettingsWrite: 'Update cafe branding, business profile, thermal printers, currency exchange rates, and checkout toggles.',
    permNotificationsRead: 'Read and clear operational alerts, low-stock notices, and shift reminders.',
    permAiUse: 'Open Coozy On-Device AI Assistant to summarize cafe data and run approved assistant tools.',
    permSyncRead: 'View cloud and peer-to-peer multi-device Wi-Fi sync status and queued changes.',
    permSyncWrite: 'Configure P2P hub/client mode, run multi-device sync, and import or export full database backups.',
  };

  static List<String> get allPermissions =>
      appPermissionDescriptions.keys.toList(growable: false);

  static const Map<String, String> defaultRoleDescriptions = {
    'superuser': 'Unrestricted cafe operator with full access to all roles and app capabilities',
    'owner': 'Cafe owner with full user, staff, financial, audit deletion, backup, and operational access',
    'admin': 'Cafe administrator with full operational, settings, sync, and user management access (excluding audit log purge)',
    'manager': 'Floor & shift manager with cafe operations, team history, AI assistant, and staff user management',
    'waiter': 'Floor and table service, reservations, waitlist, waiter ordering, customers, and KDS lookup',
    'cashier': 'POS checkout calculation, bill settlement, invoices, void log lookup, and customer billing',
    'chef': 'Kitchen Display System (KDS), ticket updates, Sold Out Board toggles, recipes, and stock lookup',
    'staff': 'Basic front-of-house read-only menu, table view, and operational notifications access',
  };

  static Map<String, List<String>> get defaultRolePermissionNames => {
    'superuser': allPermissions,
    'owner': allPermissions,
    'admin': allPermissions
        .where((p) => p != permActivityDelete)
        .toList(growable: false),
    'manager': allPermissions
        .where(
          (p) =>
              p != permActivityDelete &&
              p != permSettingsWrite &&
              p != permSyncWrite,
        )
        .toList(growable: false),
    'waiter': const [
      permMenuRead,
      permTablesRead,
      permTablesWrite,
      permReservationsWrite,
      permWaitlistWrite,
      permOrdersRead,
      permOrdersWrite,
      permKitchenRead,
      permCustomersRead,
      permCustomersWrite,
      permNotificationsRead,
    ],
    'cashier': const [
      permMenuRead,
      permTablesRead,
      permOrdersRead,
      permOrdersWrite,
      permCustomersRead,
      permCustomersWrite,
      permCheckoutCalculate,
      permInvoicesRead,
      permInvoicesWrite,
      permNotificationsRead,
    ],
    'chef': const [
      permMenuRead,
      permSoldOutWrite,
      permOrdersRead,
      permKitchenRead,
      permKitchenWrite,
      permInventoryRead,
      permNotificationsRead,
    ],
    'staff': const [permMenuRead, permTablesRead, permNotificationsRead],
  };
}
