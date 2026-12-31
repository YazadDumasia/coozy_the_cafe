import 'dart:io';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart' as path_provider;
import 'package:synchronized/synchronized.dart' as sync;

import 'constants/db_constants.dart' as db_constants;

import 'tables.dart';
import 'connection.dart';
import 'database_dao/categories_dao.dart';
import 'database_dao/customers_dao.dart';
import 'database_dao/staff_management_dao.dart';
import 'database_dao/inventory_dao.dart';
import 'database_dao/expenditure_dao.dart';
import 'database_dao/invoices_dao.dart';
import 'database_dao/kitchen_orders_dao.dart';
import 'database_dao/menu_items_dao.dart';
import 'database_dao/orders_dao.dart';
import 'database_dao/recipes_dao.dart';
import 'database_dao/reports_dao.dart';
import 'database_dao/reservations_dao.dart';
import 'database_dao/user_logins_dao.dart';
import 'database_dao/user_activity_logs_dao.dart';
import 'database_dao/combos_dao.dart';
import 'database_dao/stock_alerts_dao.dart';
import 'database_dao/sync_queue_dao.dart';
import 'database_dao/walk_in_waitlist_dao.dart';
import 'database_dao/void_refund_logs_dao.dart';
import 'database_dao/ai_assistant_dao.dart';

import 'package:flutter/foundation.dart';

import 'utils/database_backup_crypto.dart';
import 'utils/database_json_export_service.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    TableInfoTable,
    CategoriesTable,
    SubcategoriesTable,
    MenuItemsTable,
    MenuItemVariationsTable,
    MenuItemReviewsTable,
    InventoryTable,
    InventoryStockAdjustmentsTable,
    PurchaseTable,
    CustomersTable,
    OrdersTable,
    OrderItemsTable,
    InvoicesTable,
    DailyInvoiceSummariesTable,
    InvoiceItemsTable,
    PaymentModesTable,
    PaymentTransactionsTable,
    RecipesTable,
    EmployeesTable,
    AttendanceTable,
    LeavesTable,
    ReservationsTable,
    RolesTable,
    UserLoginsTable,
    PermissionsTable,
    RolePermissionsTable,
    TaxesTable,
    DiscountsTable,
    ExtraChargesTable,
    PaymentMethodsTable,
    ExpenditureCategoriesTable,
    ExpendituresTable,
    CustomerLoyaltyTable,
    LoyaltyTransactionsTable,
    CombosTable,
    ComboItemsTable,
    StockThresholdsTable,
    StockAlertsTable,
    SyncQueueTable,
    WalkInWaitlistTable,
    VoidRefundLogsTable,
    AiChatSessionsTable,
    AiChatMessagesTable,
    UserActivityLogsTable,
  ],
  daos: [
    CategoriesDao,
    CustomersDao,
    StaffManagementDao,
    InventoryDao,
    InvoicesDao,
    KitchenOrdersDao,
    MenuItemsDao,
    OrdersDao,
    RecipesDao,
    ReportsDao,
    ReservationsDao,
    UserLoginsDao,
    ExpenditureDao,
    CombosDao,
    StockAlertsDao,
    SyncQueueDao,
    WalkInWaitlistDao,
    VoidRefundLogsDao,
    AiAssistantDao,
    UserActivityLogsDao,
  ],
)
class CoozyDatabase extends _$CoozyDatabase {
  CoozyDatabase() : super(openConnection('coozy_the_cafe.db'));

  CoozyDatabase.withQueryExecutor(super.e);

  Future<void> _ensureInvoiceSummarySchema({required bool backfill}) async {
    try {
      await customStatement('ALTER TABLE invoices ADD COLUMN day_key TEXT;');
    } catch (_) {
      // Column may already exist.
    }
    try {
      await customStatement(
        'ALTER TABLE invoices ADD COLUMN created_at_ms INTEGER;',
      );
    } catch (_) {
      // Column may already exist.
    }

    await customStatement('''
      CREATE TABLE IF NOT EXISTS daily_invoice_summaries (
        day_key TEXT NOT NULL PRIMARY KEY,
        invoice_count INTEGER NOT NULL DEFAULT 0,
        received_total REAL NOT NULL DEFAULT 0.0,
        updated_at TEXT
      );
    ''');

    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_invoices_feed_cursor ON invoices (is_deleted, day_key DESC, created_at_ms DESC, id DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_invoices_feed_cursor_active ON invoices (day_key DESC, created_at_ms DESC, id DESC) WHERE is_deleted = 0 OR is_deleted IS NULL;',
    );

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS trg_invoices_summary_ai
      AFTER INSERT ON invoices
      WHEN COALESCE(NEW.is_deleted, 0) = 0
        AND COALESCE(NULLIF(NEW.day_key, ''), substr(NEW.created_date, 1, 10)) IS NOT NULL
        AND COALESCE(NULLIF(NEW.day_key, ''), substr(NEW.created_date, 1, 10)) != ''
      BEGIN
        INSERT INTO daily_invoice_summaries (day_key, invoice_count, received_total, updated_at)
        VALUES (
          COALESCE(NULLIF(NEW.day_key, ''), substr(NEW.created_date, 1, 10)),
          1,
          COALESCE(NEW.record_amount_paid, 0.0),
          NEW.created_date
        )
        ON CONFLICT(day_key) DO UPDATE SET
          invoice_count = invoice_count + 1,
          received_total = received_total + COALESCE(NEW.record_amount_paid, 0.0),
          updated_at = excluded.updated_at;
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS trg_invoices_summary_au
      AFTER UPDATE OF record_amount_paid, is_deleted, created_date, day_key ON invoices
      BEGIN
        UPDATE daily_invoice_summaries
        SET invoice_count = invoice_count - 1,
            received_total = received_total - COALESCE(OLD.record_amount_paid, 0.0)
        WHERE COALESCE(OLD.is_deleted, 0) = 0
          AND COALESCE(NULLIF(OLD.day_key, ''), substr(OLD.created_date, 1, 10)) IS NOT NULL
          AND COALESCE(NULLIF(OLD.day_key, ''), substr(OLD.created_date, 1, 10)) != ''
          AND day_key = COALESCE(NULLIF(OLD.day_key, ''), substr(OLD.created_date, 1, 10));

        DELETE FROM daily_invoice_summaries
        WHERE invoice_count <= 0
          AND COALESCE(NULLIF(OLD.day_key, ''), substr(OLD.created_date, 1, 10)) IS NOT NULL
          AND day_key = COALESCE(NULLIF(OLD.day_key, ''), substr(OLD.created_date, 1, 10));

        INSERT INTO daily_invoice_summaries (day_key, invoice_count, received_total, updated_at)
        SELECT
          COALESCE(NULLIF(NEW.day_key, ''), substr(NEW.created_date, 1, 10)),
          1,
          COALESCE(NEW.record_amount_paid, 0.0),
          COALESCE(NEW.modified_date, NEW.created_date)
        WHERE COALESCE(NEW.is_deleted, 0) = 0
          AND COALESCE(NULLIF(NEW.day_key, ''), substr(NEW.created_date, 1, 10)) IS NOT NULL
          AND COALESCE(NULLIF(NEW.day_key, ''), substr(NEW.created_date, 1, 10)) != ''
        ON CONFLICT(day_key) DO UPDATE SET
          invoice_count = invoice_count + 1,
          received_total = received_total + excluded.received_total,
          updated_at = excluded.updated_at;
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS trg_invoices_summary_ad
      AFTER DELETE ON invoices
      WHEN COALESCE(OLD.is_deleted, 0) = 0
        AND COALESCE(NULLIF(OLD.day_key, ''), substr(OLD.created_date, 1, 10)) IS NOT NULL
        AND COALESCE(NULLIF(OLD.day_key, ''), substr(OLD.created_date, 1, 10)) != ''
      BEGIN
        UPDATE daily_invoice_summaries
        SET invoice_count = invoice_count - 1,
            received_total = received_total - COALESCE(OLD.record_amount_paid, 0.0)
        WHERE day_key = COALESCE(NULLIF(OLD.day_key, ''), substr(OLD.created_date, 1, 10));

        DELETE FROM daily_invoice_summaries
        WHERE invoice_count <= 0
          AND day_key = COALESCE(NULLIF(OLD.day_key, ''), substr(OLD.created_date, 1, 10));
      END;
    ''');

    if (backfill) {
      await invoicesDao.rebuildDailyInvoiceSummaries();
    }
  }

  Future<void> _ensureUserActivitySchema() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS user_activity_logs (
        created_by INTEGER,
        updated_by INTEGER,
        is_dirty INTEGER NOT NULL DEFAULT 1,
        last_synced_at TEXT,
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        hash_id TEXT NOT NULL UNIQUE,
        actor_user_id INTEGER REFERENCES user_logins (id) ON DELETE SET NULL,
        actor_user_hash_id TEXT,
        actor_username TEXT NOT NULL,
        actor_display_name TEXT NOT NULL,
        actor_role_name TEXT NOT NULL,
        actor_tier INTEGER NOT NULL,
        target_user_id INTEGER REFERENCES user_logins (id) ON DELETE SET NULL,
        target_user_hash_id TEXT,
        target_username TEXT,
        target_tier INTEGER,
        operation_type TEXT NOT NULL,
        module TEXT NOT NULL,
        entity_type TEXT NOT NULL,
        entity_id TEXT,
        title TEXT NOT NULL,
        summary TEXT NOT NULL,
        before_after_json TEXT,
        day_key TEXT NOT NULL,
        created_at_ms INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_activity_logs_created ON user_activity_logs (created_at_ms DESC, id DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_activity_logs_tier_created ON user_activity_logs (actor_tier, target_tier, created_at_ms DESC, id DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_activity_logs_day_created ON user_activity_logs (day_key, created_at_ms DESC, id DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_activity_logs_day_tier_created ON user_activity_logs (day_key, actor_tier, created_at_ms DESC, id DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_activity_logs_actor_created ON user_activity_logs (actor_user_id, created_at_ms DESC, id DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_activity_logs_target_created ON user_activity_logs (target_user_id, created_at_ms DESC, id DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_activity_logs_op_created ON user_activity_logs (operation_type, created_at_ms DESC, id DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_activity_logs_module_created ON user_activity_logs (module, created_at_ms DESC, id DESC);',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_activity_logs_dirty ON user_activity_logs (is_dirty, created_at_ms);',
    );
  }

  Future<void> _ensureRbacSchemaAndSeeds() async {
    final userLoginCols = await customSelect("PRAGMA table_info('user_logins')")
        .get();
    final colNames = userLoginCols.map((r) => r.read<String>('name')).toSet();
    if (!colNames.contains('is_active')) {
      try {
        await customStatement(
          'ALTER TABLE user_logins ADD COLUMN is_active INTEGER NOT NULL DEFAULT 1;',
        );
      } catch (_) {}
    }
    if (!colNames.contains('last_login_at')) {
      try {
        await customStatement(
          'ALTER TABLE user_logins ADD COLUMN last_login_at TEXT;',
        );
      } catch (_) {}
    }
    if (!colNames.contains('created_by_username')) {
      try {
        await customStatement(
          'ALTER TABLE user_logins ADD COLUMN created_by_username TEXT;',
        );
      } catch (_) {}
    }

    await customStatement('''
      CREATE TABLE IF NOT EXISTS user_roles (
        user_id INTEGER NOT NULL REFERENCES user_logins (id) ON DELETE CASCADE,
        role_id INTEGER NOT NULL REFERENCES roles (id) ON DELETE CASCADE,
        created_at TEXT NOT NULL,
        PRIMARY KEY (user_id, role_id)
      );
    ''');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_roles_role_id ON user_roles (role_id);',
    );

    await customStatement('''
      CREATE TABLE IF NOT EXISTS user_permissions (
        user_id INTEGER NOT NULL REFERENCES user_logins (id) ON DELETE CASCADE,
        permission_id INTEGER NOT NULL REFERENCES permissions (id) ON DELETE CASCADE,
        granted_by_username TEXT,
        created_at TEXT NOT NULL,
        PRIMARY KEY (user_id, permission_id)
      );
    ''');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_user_permissions_perm_user ON user_permissions (permission_id, user_id);',
    );

    // Remove system-admin, API-key, and legacy placeholder permissions if present.
    const removedPermSqlList =
        "('api_keys:manage','system:admin','manage_menu','take_orders','kitchen_view','billing','manage_inventory','manage_employees','manage_reservations','view_reports','admin_settings')";
    await customStatement('''
      DELETE FROM role_permissions WHERE permission_id IN (
        SELECT id FROM permissions WHERE name IN $removedPermSqlList
      );
    ''');
    await customStatement('''
      DELETE FROM user_permissions WHERE permission_id IN (
        SELECT id FROM permissions WHERE name IN $removedPermSqlList
      );
    ''');
    await customStatement('''
      DELETE FROM permissions WHERE name IN $removedPermSqlList;
    ''');

    final nowIso = DateTime.now().toUtc().toIso8601String();
    for (final entry
        in db_constants.DbConstants.appPermissionDescriptions.entries) {
      await customStatement(
        '''
        INSERT INTO permissions (name, description, created_at)
        VALUES (?, ?, ?)
        ON CONFLICT(name) DO UPDATE SET description = excluded.description
        ''',
        [entry.key, entry.value, nowIso],
      );
    }

    for (final entry
        in db_constants.DbConstants.defaultRoleDescriptions.entries) {
      await customStatement(
        '''
        INSERT INTO roles (name, description, created_at, updated_at)
        VALUES (?, ?, ?, ?)
        ON CONFLICT(name) DO NOTHING
        ''',
        [entry.key, entry.value, nowIso, nowIso],
      );
    }

    final roleRows = await select(rolesTable).get();
    final roleIdByName = {for (final r in roleRows) r.name: r.id};
    final permRows = await select(permissionsTable).get();
    final permIdByName = {for (final p in permRows) p.name: p.id};

    final unassignedBackfillPerms = <String>{};
    for (final permName
        in db_constants.DbConstants.backfillableNewPermissions) {
      final permId = permIdByName[permName];
      if (permId == null) continue;
      final assigned = await customSelect(
        'SELECT 1 FROM role_permissions WHERE permission_id = ? LIMIT 1',
        variables: [Variable<int>(permId)],
      ).get();
      if (assigned.isEmpty) {
        unassignedBackfillPerms.add(permName);
      }
    }

    for (final entry
        in db_constants.DbConstants.defaultRolePermissionNames.entries) {
      final roleId = roleIdByName[entry.key];
      if (roleId == null) continue;
      final existing = await customSelect(
        'SELECT 1 FROM role_permissions WHERE role_id = ? LIMIT 1',
        variables: [Variable<int>(roleId)],
      ).get();
      final Iterable<String> targetPerms;
      if (existing.isNotEmpty && entry.key != 'superuser') {
        if (unassignedBackfillPerms.isEmpty) {
          continue;
        }
        targetPerms = entry.value.where(unassignedBackfillPerms.contains);
      } else {
        targetPerms = entry.value;
      }
      for (final permName in targetPerms) {
        final permId = permIdByName[permName];
        if (permId == null) continue;
        await customStatement(
          '''
          INSERT OR IGNORE INTO role_permissions (role_id, permission_id, created_at)
          SELECT ?, ?, ?
          WHERE NOT EXISTS (
            SELECT 1 FROM role_permissions WHERE role_id = ? AND permission_id = ?
          )
          ''',
          [roleId, permId, nowIso, roleId, permId],
        );
      }
    }

    // Backfill user_roles from user_logins.role_id for legacy records.
    await customStatement(
      '''
      INSERT OR IGNORE INTO user_roles (user_id, role_id, created_at)
      SELECT id, role_id, COALESCE(created_at, ?)
      FROM user_logins
      WHERE role_id IS NOT NULL
    ''',
      [nowIso],
    );
  }

  Future<void> repairMenuItemVariationFlags() async {
    await customStatement('''
      UPDATE menu_items
      SET is_simple_variation = 0,
          is_dirty = 1
      WHERE COALESCE(is_simple_variation, 1) = 1
        AND (
          (
            SELECT COUNT(*)
            FROM menu_item_variations miv
            WHERE miv.menu_item_id = menu_items.id
          ) > 1
          OR EXISTS (
            SELECT 1
            FROM menu_item_variations miv
            WHERE miv.menu_item_id = menu_items.id
              AND TRIM(COALESCE(miv.name, '')) != ''
          )
        );
    ''');

    await customStatement('''
      UPDATE menu_item_variations
      SET quantity = '1',
          is_dirty = 1
      WHERE (quantity IS NULL OR TRIM(CAST(quantity AS TEXT)) = '')
        AND LOWER(TRIM(COALESCE(purchase_unit, ''))) = 'unit';
    ''');
  }

  Future<void> migrateMenuItemDurationsFromSecondsToMinutes() async {
    await customStatement('''
      UPDATE menu_items
      SET duration = CAST(ROUND(duration / 60.0) AS INTEGER),
          is_dirty = 1
      WHERE duration IS NOT NULL AND duration >= 60;
    ''');

    await customStatement('''
      UPDATE menu_item_variations
      SET duration = CAST(ROUND(duration / 60.0) AS INTEGER),
          is_dirty = 1
      WHERE duration IS NOT NULL AND duration >= 60;
    ''');
  }

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      for (final entity in allSchemaEntities) {
        if (entity is TableInfo) {
          await m.createTable(entity);
        } else if (entity is Index) {
          // Use CREATE INDEX IF NOT EXISTS to prevent duplicates across migrations or re-runs
          final stmt =
              entity.createStatementsByDialect[SqlDialect.sqlite] ??
              entity.createStatementsByDialect.values.first;
          final safeStmt = stmt.replaceFirst(
            'CREATE INDEX ',
            'CREATE INDEX IF NOT EXISTS ',
          );
          await customStatement(safeStmt);
        } else if (entity is Trigger) {
          await m.createTrigger(entity);
        } else if (entity is ViewInfo) {
          await m.createView(entity);
        }
      }
      await _ensureInvoiceSummarySchema(backfill: false);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_invoice_pagination ON invoices (created_date DESC, id DESC);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_reservations_pagination ON reservations (reservation_date_time DESC, id DESC);',
      );

      // On fresh creation, `onCreate` has already created all tables and columns
      // from the current Drift schema; skip redundant legacy column/table patching.
      var needsLegacyPatch = false;
      var needsAiTablesPatch = false;
      var needsAiImageColumnPatch = false;
      var needsInvoiceSummaryPatch = false;
      if (!details.wasCreated) {
        final orderCols = await customSelect("PRAGMA table_info('orders')")
            .get();
        final hasIsDirty = orderCols.any(
          (r) => r.read<String>('name') == 'is_dirty',
        );
        final voidTable = await customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' AND name='void_refund_logs'",
        ).get();
        needsLegacyPatch = !hasIsDirty || voidTable.isEmpty;

        final aiSessionsTable = await customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' AND name='ai_chat_sessions'",
        ).get();
        final aiMessagesTable = await customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' AND name='ai_chat_messages'",
        ).get();
        needsAiTablesPatch = aiSessionsTable.isEmpty || aiMessagesTable.isEmpty;
        if (!needsAiTablesPatch) {
          final aiMsgCols = await customSelect(
            "PRAGMA table_info('ai_chat_messages')",
          ).get();
          needsAiImageColumnPatch = !aiMsgCols.any(
            (r) => r.read<String>('name') == 'image_path',
          );
        }

        final invoiceCols = await customSelect("PRAGMA table_info('invoices')")
            .get();
        final hasDayKey = invoiceCols.any(
          (r) => r.read<String>('name') == 'day_key',
        );
        final hasCreatedAtMs = invoiceCols.any(
          (r) => r.read<String>('name') == 'created_at_ms',
        );
        final summaryTable = await customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' AND name='daily_invoice_summaries'",
        ).get();
        final triggerRows = await customSelect(
          "SELECT name FROM sqlite_master WHERE type='trigger' AND name LIKE 'trg_invoices_summary_%'",
        ).get();
        final activeCursorIdx = await customSelect(
          "SELECT name FROM sqlite_master WHERE type='index' AND name='idx_invoices_feed_cursor_active'",
        ).get();
        needsInvoiceSummaryPatch =
            !hasDayKey ||
            !hasCreatedAtMs ||
            summaryTable.isEmpty ||
            triggerRows.length < 3 ||
            activeCursorIdx.isEmpty;
      }

      if (needsInvoiceSummaryPatch) {
        await _ensureInvoiceSummarySchema(backfill: true);
      } else if (!details.wasCreated) {
        final missingKeys = await customSelect(
          'SELECT 1 FROM invoices WHERE (day_key IS NULL OR created_at_ms IS NULL) LIMIT 1',
        ).get();
        if (missingKeys.isNotEmpty) {
          await invoicesDao.rebuildDailyInvoiceSummaries();
        } else {
          final hasActiveInvoices = await customSelect(
            'SELECT 1 FROM invoices WHERE COALESCE(is_deleted, 0) = 0 LIMIT 1',
          ).get();
          if (hasActiveInvoices.isNotEmpty) {
            final hasSummaryRows = await customSelect(
              'SELECT 1 FROM daily_invoice_summaries LIMIT 1',
            ).get();
            if (hasSummaryRows.isEmpty) {
              await invoicesDao.rebuildDailyInvoiceSummaries();
            }
          }
        }
      }

      if (needsAiTablesPatch) {
        await customStatement('''
          CREATE TABLE IF NOT EXISTS ai_chat_sessions (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            hash_id TEXT NOT NULL UNIQUE,
            title TEXT NOT NULL,
            model_id TEXT,
            user_role TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            is_deleted INTEGER NOT NULL DEFAULT 0
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_ai_chat_sessions_updated_at ON ai_chat_sessions (updated_at);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_ai_chat_sessions_is_deleted ON ai_chat_sessions (is_deleted);',
        );
        await customStatement('''
          CREATE TABLE IF NOT EXISTS ai_chat_messages (
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            hash_id TEXT NOT NULL UNIQUE,
            session_id INTEGER NOT NULL REFERENCES ai_chat_sessions (id) ON DELETE CASCADE,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            tool_summaries_json TEXT,
            thinking_content TEXT,
            image_path TEXT,
            is_error INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_ai_chat_messages_session_id ON ai_chat_messages (session_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_ai_chat_messages_created_at ON ai_chat_messages (created_at);',
        );
      } else if (needsAiImageColumnPatch) {
        try {
          await customStatement(
            'ALTER TABLE ai_chat_messages ADD COLUMN image_path TEXT;',
          );
        } catch (_) {}
      }

      if (needsLegacyPatch) {
        try {
          await customStatement(
            'ALTER TABLE invoices ADD COLUMN is_deleted INTEGER DEFAULT 0;',
          );
        } catch (_) {
          // Column may already exist
        }
        await customStatement('''
          CREATE TABLE IF NOT EXISTS sync_queue (
            created_by INTEGER,
            updated_by INTEGER,
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            entity_type TEXT NOT NULL,
            operation TEXT NOT NULL,
            record_hash_id TEXT,
            payload TEXT NOT NULL,
            created_at TEXT NOT NULL,
            retry_count INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'PENDING',
            last_error TEXT,
            last_attempt_at TEXT
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_sync_queue_status ON sync_queue (status);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_sync_queue_entity_type ON sync_queue (entity_type);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_sync_queue_created_at ON sync_queue (created_at);',
        );

        // Safe column additions for is_dirty and last_synced_at across existing tables
        const coreTables = [
          'table_info',
          'menu_categories',
          'menu_subcategories',
          'menu_items',
          'menu_item_variations',
          'orders',
          'order_items',
          'invoices',
          'invoice_items',
          'reservations',
          'combos',
          'employees',
          'customers',
          'inventory',
        ];
        for (final tbl in coreTables) {
          try {
            await customStatement(
              'ALTER TABLE $tbl ADD COLUMN is_dirty INTEGER NOT NULL DEFAULT 1;',
            );
          } catch (_) {}
          try {
            await customStatement(
              'ALTER TABLE $tbl ADD COLUMN last_synced_at TEXT;',
            );
          } catch (_) {}
        }

        await customStatement('''
          CREATE TABLE IF NOT EXISTS inventory_stock_adjustments (
            created_by INTEGER,
            updated_by INTEGER,
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            hash_id TEXT NOT NULL UNIQUE,
            inventory_id INTEGER REFERENCES inventory (id),
            inventory_name TEXT,
            adjustment_type TEXT,
            adjusted_qty REAL,
            previous_stock REAL,
            new_stock REAL,
            reason TEXT,
            created_date TEXT
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_stock_adjustment_inventoryId ON inventory_stock_adjustments (inventory_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_stock_adjustment_date ON inventory_stock_adjustments (created_date);',
        );
        await customStatement('''
          CREATE TABLE IF NOT EXISTS expenditure_categories (
            created_by INTEGER,
            updated_by INTEGER,
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            hash_id TEXT NOT NULL UNIQUE,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            icon_code_point INTEGER,
            icon_font_family TEXT,
            color_hex TEXT,
            is_custom INTEGER NOT NULL DEFAULT 0,
            is_enabled INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS expenditures (
            created_by INTEGER,
            updated_by INTEGER,
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            hash_id TEXT NOT NULL UNIQUE,
            type TEXT NOT NULL,
            category_id INTEGER REFERENCES expenditure_categories (id) ON DELETE SET NULL,
            category_name TEXT NOT NULL,
            amount REAL NOT NULL,
            party_name TEXT,
            date TEXT NOT NULL,
            payment_method TEXT,
            notes TEXT,
            reference_type TEXT,
            reference_id INTEGER,
            is_deleted INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            modified_at TEXT NOT NULL
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_expenditures_date ON expenditures (date DESC, id DESC);',
        );
        await customStatement('''
          CREATE TABLE IF NOT EXISTS customer_loyalty (
            created_by INTEGER,
            updated_by INTEGER,
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            hash_id TEXT NOT NULL UNIQUE,
            customer_id INTEGER NOT NULL UNIQUE REFERENCES customers (id) ON DELETE CASCADE,
            points_balance INTEGER NOT NULL DEFAULT 0,
            lifetime_points_earned INTEGER NOT NULL DEFAULT 0,
            lifetime_points_redeemed INTEGER NOT NULL DEFAULT 0,
            tier TEXT NOT NULL DEFAULT 'Bronze',
            total_spent REAL NOT NULL DEFAULT 0.0,
            total_visits INTEGER NOT NULL DEFAULT 0,
            last_visit_date TEXT,
            created_at TEXT NOT NULL,
            modified_at TEXT NOT NULL
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_loyalty_customer_id ON customer_loyalty (customer_id);',
        );
        await customStatement('''
          CREATE TABLE IF NOT EXISTS loyalty_transactions (
            created_by INTEGER,
            updated_by INTEGER,
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            hash_id TEXT NOT NULL UNIQUE,
            customer_id INTEGER NOT NULL REFERENCES customers (id) ON DELETE CASCADE,
            order_id INTEGER REFERENCES orders (id),
            invoice_id INTEGER REFERENCES invoices (id),
            transaction_type TEXT NOT NULL,
            points INTEGER NOT NULL,
            bill_amount REAL,
            notes TEXT,
            created_date TEXT NOT NULL
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_loyalty_tx_customer_id ON loyalty_transactions (customer_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_loyalty_tx_date ON loyalty_transactions (created_date);',
        );
        await customStatement('''
          CREATE TABLE IF NOT EXISTS walk_in_waitlist (
            created_by INTEGER,
            updated_by INTEGER,
            is_dirty INTEGER NOT NULL DEFAULT 1,
            last_synced_at TEXT,
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            hash_id TEXT NOT NULL UNIQUE,
            guest_name TEXT NOT NULL,
            party_size INTEGER NOT NULL DEFAULT 2,
            phone_number TEXT,
            seating_preference TEXT,
            notes TEXT,
            status TEXT NOT NULL DEFAULT 'waiting',
            assigned_table_id INTEGER REFERENCES table_info (id) ON DELETE SET NULL,
            assigned_table_name TEXT,
            joined_at TEXT NOT NULL,
            seated_at TEXT,
            modification_date TEXT
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_walk_in_waitlist_status ON walk_in_waitlist (status);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_walk_in_waitlist_joined_at ON walk_in_waitlist (joined_at);',
        );
        await customStatement('''
          CREATE TABLE IF NOT EXISTS void_refund_logs (
            created_by INTEGER,
            updated_by INTEGER,
            is_dirty INTEGER NOT NULL DEFAULT 1,
            last_synced_at TEXT,
            id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            hash_id TEXT NOT NULL UNIQUE,
            event_type TEXT NOT NULL,
            reference_type TEXT NOT NULL,
            reference_id INTEGER,
            order_id INTEGER,
            invoice_id INTEGER,
            table_name TEXT,
            item_name TEXT,
            quantity INTEGER NOT NULL DEFAULT 1,
            amount_affected REAL NOT NULL DEFAULT 0.0,
            reason_code TEXT NOT NULL,
            reason_label TEXT NOT NULL,
            custom_notes TEXT,
            performed_by TEXT,
            created_at TEXT NOT NULL
          );
        ''');
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_void_refund_event_type ON void_refund_logs (event_type);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_void_refund_created_at ON void_refund_logs (created_at);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_void_refund_order_id ON void_refund_logs (order_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_void_refund_invoice_id ON void_refund_logs (invoice_id);',
        );
      }

      await _ensureUserActivitySchema();
      await _ensureRbacSchemaAndSeeds();
      if (!details.wasCreated) {
        await repairMenuItemVariationFlags();
      }
      // Seed initial default categories if table is empty
      final shouldSeedCategories =
          details.wasCreated ||
          (await (select(expenditureCategoriesTable)..limit(1)).get()).isEmpty;
      if (shouldSeedCategories) {
        final defaultExpenses = [
          'Tax',
          'Fuel',
          'Food',
          'Bill',
          'Transportation',
          'Insurance',
          'Salary',
          'Rent',
          'Repairs',
          'Commissions',
          'Advertising',
          'Fee',
          'Interest',
          'Loan',
          'Supplies',
          'Transfer',
          'Contract',
          'Miscellaneous',
          'Disposable',
          'Bread',
          'Vegetables',
          'Milk',
          'Cold Drinks',
          'Sauce',
        ];
        final defaultIncomes = [
          'Profit',
          'Salary',
          'Awards',
          'Rental',
          'Sale',
          'Refund',
          'Lottery',
          'Dividend',
          'Investment',
          'Interest',
          'Commission',
          'Fee',
          'Loan',
          'Miscellaneous',
        ];
        await batch((batch) {
          for (final exp in defaultExpenses) {
            batch.insert(
              expenditureCategoriesTable,
              ExpenditureCategoriesTableCompanion.insert(
                name: exp,
                type: 'EXPENSE',
                isCustom: const Value(false),
                isEnabled: const Value(true),
              ),
            );
          }
          for (final inc in defaultIncomes) {
            batch.insert(
              expenditureCategoriesTable,
              ExpenditureCategoriesTableCompanion.insert(
                name: inc,
                type: 'INCOME',
                isCustom: const Value(false),
                isEnabled: const Value(true),
              ),
            );
          }
        });
      }
    },
    onUpgrade: (m, from, to) async {
      if (from < 3) {
        await m.alterTable(TableMigration(menuItemsTable));
        await m.alterTable(
          TableMigration(
            menuItemVariationsTable,
            columnTransformer: {
              if (from < 2)
                menuItemVariationsTable.quantity: menuItemVariationsTable
                    .quantity
                    .cast<String>(),
            },
          ),
        );
      }
      if (from < 2) {
        await m.alterTable(TableMigration(orderItemsTable));
        await migrateMenuItemDurationsFromSecondsToMinutes();
        await repairMenuItemVariationFlags();
      }
    },
  );

  final sync.Lock _dbLock = sync.Lock();
  final DatabaseBackupCrypto _backupCrypto = DatabaseBackupCrypto();

  /// Triggers lazy database opening and schema initialization early (e.g., on SplashScreen).
  Future<void> warmUp() async {
    await customSelect('SELECT 1').getSingleOrNull();
  }

  Future<String> getDbPath() async {
    if (kIsWeb) return 'coozy_the_cafe.db';
    final dbDir = await path_provider.getApplicationDocumentsDirectory();
    return path.join(dbDir.path, 'coozy_the_cafe.db');
  }

  Future<void> wipeDatabase() async {
    await _dbLock.synchronized(() async {
      await close();
      if (!kIsWeb) {
        final dbPath = await getDbPath();
        final file = File(dbPath);
        if (await file.exists()) {
          await file.delete();
        }
      }
    });
  }

  Future<String> backupDatabase({
    bool encryptBackup = true,
    String? passphrase,
    void Function(double progress, String status)? onProgress,
  }) async {
    if (kIsWeb) {
      onProgress?.call(0.05, 'Starting Web Database backup...');
      final exportService = DatabaseJsonExportService(this);
      return await exportService.exportToFile(onProgress: onProgress);
    }

    final sourcePath = await getDbPath();
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) throw Exception('Database file not found');

    onProgress?.call(0.05, 'Closing database...');
    await _dbLock.synchronized(() async {
      await close();
    });

    onProgress?.call(0.1, 'Creating backup...');
    final backupDir = await _getBackupDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final backupFile = File(
      path.join(
        backupDir.path,
        '${db_constants.DbConstants.fullBackupPrefix}_$ts.db',
      ),
    );

    final totalBytes = await sourceFile.length();
    int copied = 0;
    final sink = backupFile.openWrite();
    await for (final chunk in sourceFile.openRead()) {
      sink.add(chunk);
      copied += chunk.length;
      onProgress?.call(
        totalBytes > 0 ? 0.1 + (copied / totalBytes) * 0.4 : 0.5,
        'Copying...',
      );
    }
    await sink.close();

    String finalPath = backupFile.path;
    if (encryptBackup) {
      try {
        final enc = await _encryptFile(
          backupFile,
          passphrase: passphrase,
          onProgress: onProgress,
        );
        finalPath = enc.path;
      } finally {
        if (await backupFile.exists()) {
          await backupFile.delete();
        }
      }
    }

    onProgress?.call(0.95, 'Reopening database...');
    // The database is lazily opened again on next request.
    onProgress?.call(1.0, 'Backup complete!');
    return finalPath;
  }

  Future<void> restoreDatabase(
    String backupFilePath, {
    String? passphrase,
    void Function(double progress, String status)? onProgress,
  }) async {
    if (kIsWeb) {
      onProgress?.call(0.05, 'Restoring Web Database from JSON...');
      final exportService = DatabaseJsonExportService(this);
      await exportService.importFromJsonString(
        backupFilePath,
        onProgress: onProgress,
      );
      onProgress?.call(1.0, 'Restore complete!');
      return;
    }

    final backupFile = File(backupFilePath);
    if (!await backupFile.exists()) throw Exception('Backup not found');

    if (backupFilePath.toLowerCase().endsWith('.json')) {
      onProgress?.call(0.05, 'Restoring Database from JSON...');
      final jsonContent = await backupFile.readAsString();
      final exportService = DatabaseJsonExportService(this);
      await exportService.importFromJsonString(
        jsonContent,
        onProgress: onProgress,
      );
      onProgress?.call(1.0, 'Restore complete!');
      return;
    }

    final isEncrypted = backupFilePath.toLowerCase().endsWith('.enc');
    File? decryptedTempFile;
    File? stagingFile;

    try {
      final File sourceFile = isEncrypted
          ? (decryptedTempFile = await _decryptFile(
              backupFile,
              passphrase: passphrase,
              onProgress: onProgress,
            ))
          : backupFile;

      // Validate SQLite 3 magic header before touching live database file.
      final headerBytes = await sourceFile
          .openRead(0, 16)
          .fold<List<int>>(<int>[], (prev, chunk) => prev..addAll(chunk));
      if (!DatabaseBackupCrypto.hasValidSqliteHeader(headerBytes)) {
        throw const FormatException(
          'Selected file is not a valid SQLite database backup.',
        );
      }

      await _dbLock.synchronized(() async {
        await close();

        onProgress?.call(0.5, 'Restoring...');
        final targetPath = await getDbPath();
        final targetFile = File(targetPath);
        stagingFile = File('$targetPath.staging');
        final totalBytes = await sourceFile.length();
        int copied = 0;
        final sink = stagingFile!.openWrite();
        await for (final chunk in sourceFile.openRead()) {
          sink.add(chunk);
          copied += chunk.length;
          onProgress?.call(
            totalBytes > 0 ? 0.5 + (copied / totalBytes) * 0.45 : 0.95,
            'Restoring...',
          );
        }
        await sink.close();

        if (await targetFile.exists()) {
          await targetFile.delete();
        }
        await stagingFile!.rename(targetPath);
        stagingFile = null;
      });

      onProgress?.call(0.95, 'Reopening database...');
      // Will be reopened lazily.
      onProgress?.call(1.0, 'Restore complete!');
    } finally {
      if (decryptedTempFile != null && await decryptedTempFile.exists()) {
        await decryptedTempFile.delete();
      }
      if (stagingFile != null && await stagingFile!.exists()) {
        await stagingFile!.delete();
      }
    }
  }

  Future<File> _encryptFile(
    File inputFile, {
    String? passphrase,
    void Function(double, String)? onProgress,
  }) async {
    onProgress?.call(0.55, 'Encrypting...');
    final inputBytes = await inputFile.readAsBytes();
    final encryptedEnvelope = passphrase != null && passphrase.isNotEmpty
        ? _backupCrypto.encryptBytesWithPassphrase(inputBytes, passphrase)
        : await _backupCrypto.encryptBytes(inputBytes);
    final encryptedFile = File('${inputFile.path}.enc');
    await encryptedFile.writeAsBytes(encryptedEnvelope, flush: true);
    return encryptedFile;
  }

  Future<File> _decryptFile(
    File encryptedFile, {
    String? passphrase,
    void Function(double, String)? onProgress,
  }) async {
    onProgress?.call(0.05, 'Decrypting...');
    final encryptedBytes = await encryptedFile.readAsBytes();
    final isPassphraseEnvelope = DatabaseBackupCrypto.isPassphraseEnvelope(
      encryptedBytes,
    );
    final Uint8List decrypted;
    if (isPassphraseEnvelope) {
      if (passphrase == null || passphrase.isEmpty) {
        throw const FormatException(
          'A backup passphrase is required to decrypt this portable backup.',
        );
      }
      decrypted = _backupCrypto.decryptBytesWithPassphrase(
        encryptedBytes,
        passphrase,
      );
    } else {
      decrypted = await _backupCrypto.decryptBytes(encryptedBytes);
    }
    final backupDir = await _getBackupDirectory();
    final decryptedFile = File(
      path.join(
        backupDir.path,
        'restore_${DateTime.now().microsecondsSinceEpoch}.decrypted',
      ),
    );
    await decryptedFile.writeAsBytes(decrypted, flush: true);
    return decryptedFile;
  }

  Future<Directory> _getBackupDirectory() async {
    final Directory baseDir = !kIsWeb && (Platform.isAndroid || Platform.isIOS)
        ? await path_provider.getApplicationSupportDirectory()
        : await path_provider.getApplicationDocumentsDirectory();
    final backupDir = Directory(path.join(baseDir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }
}
