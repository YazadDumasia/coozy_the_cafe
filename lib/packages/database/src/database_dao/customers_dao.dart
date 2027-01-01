import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import '../tables.dart';

part 'customers_dao.g.dart';

@DriftAccessor(tables: [CustomersTable, TableInfoTable])
class CustomersDao extends DatabaseAccessor<CoozyDatabase>
    with _$CustomersDaoMixin {
  CustomersDao(super.db);

  /// Create a new customer
  Future<int> createCustomer(CustomersTableCompanion customer) async {
    return await into(customersTable)
        .insert(customer, mode: InsertMode.replace);
  }

  /// Get a single customer by ID
  Future<Customer?> getCustomer(int id) async {
    final query = select(customersTable)..where((t) => t.id.equals(id));
    return await query.getSingleOrNull();
  }

  /// Get a single customer by phone number
  Future<Customer?> getCustomerByPhoneNumber(String phoneNumber) async {
    final query = select(customersTable)
      ..where((t) => t.phoneNumber.equals(phoneNumber))
      ..limit(1);
    return await query.getSingleOrNull();
  }

  /// Get a list of all customers with pagination and optional search
  Future<List<Customer>?> searchCustomers({
    int pageNumber = 1,
    int limit = 20,
    String? search,
  }) async {
    final offset = (pageNumber - 1) * limit;
    final query = select(customersTable);

    query.orderBy([
      (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
    ]);
    if (search != null && search.isNotEmpty) {
      query.where(
        (t) =>
            t.name.like('%$search%') |
            t.phoneNumber.like('%$search%') |
            t.isoCode.like('%$search%'),
      );
    }
    final results = await (query..limit(limit, offset: offset)).get();
    return results.isNotEmpty ? results : null;
  }

  /// is customer exist or not
  Future<bool> isCustomerExist(String searchTerm) async {
    final query = select(customersTable)
      ..where(
        (t) =>
            t.name.like('%$searchTerm%') | t.phoneNumber.like('%$searchTerm%'),
      )
      ..limit(1);
    final results = await query.get();
    return results.isNotEmpty;
  }

  /// Update a customer
  Future<int?> updateCustomer(CustomersTableCompanion customer) async {
    await transaction(() async {
      await update(customersTable).replace(customer);
    });
    return 1;
  }

  /// Delete a customer
  Future<int?> deleteCustomer(int id) async {
    return await transaction(() async {
      // // Unlink customer from orders, invoices, reservations, and reviews to prevent foreign key constraint failures
      // await customUpdate(
      //   'UPDATE orders_table SET customer_id = NULL WHERE customer_id = ?',
      //   variables: [Variable.withInt(id)],
      //   updates: {db.ordersTable},
      // );
      // await customUpdate(
      //   'UPDATE invoices_table SET customer_id = NULL WHERE customer_id = ?',
      //   variables: [Variable.withInt(id)],
      //   updates: {db.invoicesTable},
      // );
      // await customUpdate(
      //   'UPDATE reservations_table SET customer_id = NULL WHERE customer_id = ?',
      //   variables: [Variable.withInt(id)],
      //   updates: {db.reservationsTable},
      // );
      // await customUpdate(
      //   'UPDATE menu_item_reviews_table SET customer_id = NULL WHERE customer_id = ?',
      //   variables: [Variable.withInt(id)],
      //   updates: {db.menuItemReviewsTable},
      // );

      return await (delete(customersTable)..where((t) => t.id.equals(id))).go();
    });
  }

  // TableInfo CRUD operations

  List<OrderingTerm Function($TableInfoTableTable)> get _tableOrderings => [
    (t) => OrderingTerm(
      expression: t.sortOrderIndex.isNull(),
      mode: OrderingMode.asc,
    ),
    (t) => OrderingTerm(expression: t.sortOrderIndex, mode: OrderingMode.asc),
    (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
  ];

  /// Normalizes any legacy null, negative, or duplicate `sortOrderIndex` rows
  /// and returns the next available sequential index at the end of `table_info`.
  Future<int> _normalizeAndNextTableSortOrder() async {
    final rows = await (select(tableInfoTable)..orderBy(_tableOrderings)).get();
    if (rows.isEmpty) return 0;

    final seen = <int>{};
    bool needsNormalization = false;
    int maxIndex = -1;

    for (final row in rows) {
      final idx = row.sortOrderIndex;
      if (idx == null || idx < 0 || !seen.add(idx)) {
        needsNormalization = true;
      } else if (idx > maxIndex) {
        maxIndex = idx;
      }
    }

    if (needsNormalization) {
      await batch((b) {
        for (int i = 0; i < rows.length; i++) {
          final existing = rows[i];
          if (existing.sortOrderIndex != i) {
            b.update(
              tableInfoTable,
              TableInfoTableCompanion(
                sortOrderIndex: Value(i),
                isDirty: const Value(true),
              ),
              where: (t) => t.id.equals(existing.id),
            );
          }
        }
      });
      return rows.length;
    }

    return maxIndex + 1;
  }

  /// Create a new table info
  Future<int?> addTableInfo(TableInfoTableCompanion newTableInfo) async {
    return await transaction(() async {
      final nextIndex =
          (newTableInfo.sortOrderIndex.present &&
              newTableInfo.sortOrderIndex.value != null)
          ? newTableInfo.sortOrderIndex.value!
          : await _normalizeAndNextTableSortOrder();

      final toInsert = newTableInfo.copyWith(
        hashId:
            newTableInfo.hashId.present && newTableInfo.hashId.value.isNotEmpty
            ? newTableInfo.hashId
            : Value(const Uuid().v4()),
        sortOrderIndex: Value(nextIndex),
      );

      return await into(tableInfoTable)
          .insert(toInsert, mode: InsertMode.replace);
    });
  }

  /// Get a list of all table infos
  Future<List<TableInfoData>?> getTableInfos() async {
    final query = select(tableInfoTable)..orderBy(_tableOrderings);
    final results = await query.get();
    return results.isNotEmpty ? results : null;
  }

  /// Get table infos page (default: 20 per page, page 1)
  Future<List<TableInfoData>?> getTableInfosPage({
    int limit = 20,
    int pageNumber = 1,
  }) async {
    final offset = (pageNumber - 1) * limit;
    final query = select(tableInfoTable)
      ..orderBy(_tableOrderings)
      ..limit(limit, offset: offset);
    final results = await query.get();
    return results.isNotEmpty ? results : null;
  }

  /// Get a single table info by ID
  Future<TableInfoData?> getTableInfo(int id) async {
    final query = select(tableInfoTable)..where((t) => t.id.equals(id));
    return await query.getSingleOrNull();
  }

  /// Update a table info
  Future<int?> updateTableInfo(TableInfoTableCompanion tableInfo) async {
    if (!tableInfo.id.present) return null;
    final targetId = tableInfo.id.value;
    final sanitized =
        (tableInfo.sortOrderIndex.present &&
            tableInfo.sortOrderIndex.value == null)
        ? tableInfo.copyWith(
            sortOrderIndex: const Value.absent(),
            isDirty: const Value(true),
          )
        : tableInfo.copyWith(isDirty: const Value(true));
    final rows = await (update(
      tableInfoTable,
    )..where((t) => t.id.equals(targetId))).write(sanitized);
    return rows > 0 ? rows : null;
  }

  /// Batch updates `sortOrderIndex` across all reordered tables.
  Future<void> updateTableSortOrders(
    List<({int id, int sortOrderIndex})> updates,
  ) async {
    if (updates.isEmpty) return;
    await batch((b) {
      for (final item in updates) {
        b.update(
          tableInfoTable,
          TableInfoTableCompanion(
            sortOrderIndex: Value(item.sortOrderIndex),
            isDirty: const Value(true),
          ),
          where: (t) => t.id.equals(item.id),
        );
      }
    });
  }

  /// Get table info record count (for pagination)
  Future<int> getTableInfoRecordCount() async {
    final countExpr = tableInfoTable.id.count();
    final query = selectOnly(tableInfoTable)..addColumns([countExpr]);
    final row = await query.getSingle();
    return row.read(countExpr) ?? 0;
  }

  /// Delete a table info
  Future<int?> deleteTableInfo(TableInfoData model) async {
    return await transaction(() async {
      final rowsAffected = await (delete(
        tableInfoTable,
      )..where((t) => t.id.equals(model.id))).go();

      if (rowsAffected > 0) {
        final remaining = await (select(
          tableInfoTable,
        )..orderBy(_tableOrderings)).get();
        for (int i = 0; i < remaining.length; i++) {
          if (remaining[i].sortOrderIndex != i) {
            await (update(
              tableInfoTable,
            )..where((t) => t.id.equals(remaining[i].id))).write(
              TableInfoTableCompanion(
                sortOrderIndex: Value(i),
                isDirty: const Value(true),
              ),
            );
          }
        }
      }

      return rowsAffected > 0 ? rowsAffected : null;
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Customer Loyalty & Rewards Queries
  // ─────────────────────────────────────────────────────────────────────────

  /// Get loyalty summary for a customer
  Future<Map<String, dynamic>?> getCustomerLoyalty(int customerId) async {
    final rows = await customSelect(
      '''
      SELECT * FROM customer_loyalty WHERE customer_id = ? LIMIT 1;
      ''',
      variables: [Variable.withInt(customerId)],
    ).get();

    if (rows.isEmpty) return null;
    return Map<String, dynamic>.from(rows.first.data);
  }

  /// Ensure customer loyalty record exists or initialize it
  Future<void> ensureCustomerLoyaltyRecord(
    int customerId, {
    String defaultTier = 'Bronze',
  }) async {
    await customStatement(
      '''
      INSERT OR IGNORE INTO customer_loyalty (
        hash_id, customer_id, points_balance, lifetime_points_earned, lifetime_points_redeemed,
        tier, total_spent, total_visits, created_at, modified_at
      ) VALUES (?, ?, 0, 0, 0, ?, 0.0, 0, datetime('now'), datetime('now'));
      ''',
      [const Uuid().v8(), customerId, defaultTier],
    );
  }

  /// Add loyalty points earned from an order
  Future<void> addLoyaltyPoints({
    required int customerId,
    required int points,
    required double billAmount,
    int? orderId,
    int? invoiceId,
    String? notes,
    String defaultTier = 'Bronze',
  }) async {
    await transaction(() async {
      await ensureCustomerLoyaltyRecord(customerId, defaultTier: defaultTier);

      // 1. Insert transaction log
      final hashId = const Uuid().v8();
      await customStatement(
        '''
        INSERT INTO loyalty_transactions (
          hash_id, customer_id, order_id, invoice_id, transaction_type,
          points, bill_amount, notes, created_date
        ) VALUES (?, ?, ?, ?, 'EARNED', ?, ?, ?, datetime('now'));
        ''',
        [
          hashId,
          customerId,
          orderId,
          invoiceId,
          points,
          billAmount,
          notes ?? 'Order reward',
        ],
      );

      // 2. Update loyalty balance, spend, visits (keep existing tier set by user)
      final loyalty = await getCustomerLoyalty(customerId);
      final currentTier = (loyalty?['tier'] as String?) ?? 'Bronze';

      await customStatement(
        '''
        UPDATE customer_loyalty
        SET points_balance = points_balance + ?,
            lifetime_points_earned = lifetime_points_earned + ?,
            total_spent = total_spent + ?,
            total_visits = total_visits + 1,
            tier = ?,
            last_visit_date = datetime('now'),
            modified_at = datetime('now')
        WHERE customer_id = ?;
        ''',
        [points, points, billAmount, currentTier, customerId],
      );
    });
  }

  /// Redeem loyalty points as discount
  Future<bool> redeemLoyaltyPoints({
    required int customerId,
    required int pointsToRedeem,
    int? orderId,
    int? invoiceId,
    String? notes,
  }) async {
    return await transaction(() async {
      final loyalty = await getCustomerLoyalty(customerId);
      if (loyalty == null) return false;

      final currentBalance = (loyalty['points_balance'] as num?)?.toInt() ?? 0;
      if (currentBalance < pointsToRedeem) return false;

      // 1. Insert transaction log
      final hashId = const Uuid().v8();
      await customStatement(
        '''
        INSERT INTO loyalty_transactions (
          hash_id, customer_id, order_id, invoice_id, transaction_type,
          points, notes, created_date
        ) VALUES (?, ?, ?, ?, 'REDEEMED', ?, ?, datetime('now'));
        ''',
        [
          hashId,
          customerId,
          orderId,
          invoiceId,
          pointsToRedeem,
          notes ?? 'Points redemption discount',
        ],
      );

      // 2. Deduct from balance
      await customStatement(
        '''
        UPDATE customer_loyalty
        SET points_balance = points_balance - ?,
            lifetime_points_redeemed = lifetime_points_redeemed + ?,
            modified_at = datetime('now')
        WHERE customer_id = ?;
        ''',
        [pointsToRedeem, pointsToRedeem, customerId],
      );

      return true;
    });
  }

  /// Get transaction history for customer
  Future<List<Map<String, dynamic>>> getLoyaltyTransactions(
    int customerId,
  ) async {
    final rows = await customSelect(
      '''
      SELECT * FROM loyalty_transactions
      WHERE customer_id = ?
      ORDER BY created_date DESC, id DESC
      LIMIT 50;
      ''',
      variables: [Variable.withInt(customerId)],
    ).get();

    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  /// Manually update customer loyalty tier
  Future<void> updateCustomerTier({
    required int customerId,
    required String tier,
  }) async {
    await ensureCustomerLoyaltyRecord(customerId);
    await customStatement(
      '''
      UPDATE customer_loyalty
      SET tier = ?,
          modified_at = datetime('now')
      WHERE customer_id = ?;
      ''',
      [tier, customerId],
    );
  }
}
