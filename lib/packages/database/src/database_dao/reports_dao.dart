import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'reports_dao.g.dart';

@DriftAccessor(
  tables: [
    InvoicesTable,
    InvoiceItemsTable,
    PaymentTransactionsTable,
    OrderItemsTable,
    InventoryTable,
    InventoryStockAdjustmentsTable,
    PurchaseTable,
    ExpendituresTable,
  ],
)
class ReportsDao extends DatabaseAccessor<CoozyDatabase>
    with _$ReportsDaoMixin {
  ReportsDao(super.db);

  static const String _resolvedCostExpr =
      'COALESCE(oi.cost_price, mi_direct.cost_price, miv.cost_price, 0)';

  static const String _resolvedMenuItemIdExpr =
      'COALESCE(mi_oi.id, mi_direct.id, mi_var.id)';

  static const String _resolvedItemJoins = '''
    LEFT JOIN order_items oi ON oi.id = ii.order_item_id
    LEFT JOIN menu_items mi_oi ON mi_oi.id = COALESCE(oi.menu_item_id, oi.item_id)
    LEFT JOIN menu_items mi_direct
      ON ii.order_item_id IS NULL
      AND mi_direct.id = ii.item_id
      AND LOWER(TRIM(mi_direct.name)) = LOWER(TRIM(COALESCE(ii.item_name, '')))
    LEFT JOIN menu_item_variations miv
      ON ii.order_item_id IS NULL
      AND mi_direct.id IS NULL
      AND miv.id = ii.item_id
    LEFT JOIN menu_items mi_var
      ON mi_var.id = miv.menu_item_id
      AND LOWER(TRIM(COALESCE(ii.item_name, ''))) LIKE LOWER(TRIM(mi_var.name)) || '%'
  ''';

  // ─────────────────────────────────────────────────────────────────────────
  // Sales Trends Report (Daily, Weekly, Monthly, Yearly)
  // Aggregates invoices with CTE invoice_costs scoped to the requested range.
  // format can be: 'daily', 'weekly', 'monthly', or 'yearly'
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getSalesTrendsReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) async {
    const sql =
        '''
      WITH invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS cost
        FROM invoice_items ii
        INNER JOIN invoices inv ON inv.id = ii.invoice_id
        $_resolvedItemJoins
        WHERE inv.created_date >= ?
          AND inv.created_date <= ?
          AND (inv.is_deleted IS NULL OR inv.is_deleted = 0)
        GROUP BY ii.invoice_id
      )
      SELECT
        CASE ?
          WHEN 'yearly' THEN SUBSTR(i.created_date, 1, 4)
          WHEN 'monthly' THEN SUBSTR(i.created_date, 1, 7)
          WHEN 'weekly' THEN STRFTIME('%Y-W%W', i.created_date)
          ELSE DATE(i.created_date)
        END AS period,
        CASE ?
          WHEN 'weekly' THEN MIN(DATE(i.created_date, '-' || ((CAST(STRFTIME('%w', i.created_date) AS INTEGER) + 6) % 7) || ' days'))
          ELSE NULL
        END AS startDate,
        CASE ?
          WHEN 'weekly' THEN MAX(DATE(i.created_date, '+' || (6 - ((CAST(STRFTIME('%w', i.created_date) AS INTEGER) + 6) % 7)) || ' days'))
          ELSE NULL
        END AS endDate,
        COUNT(DISTINCT i.id)           AS totalInvoices,
        COALESCE(SUM(i.total_cost), 0)           AS totalSales,
        COALESCE(SUM(i.tax_cost), 0)             AS totalTax,
        COALESCE(SUM(i.discount_amount), 0)      AS totalDiscount,
        COALESCE(SUM(i.net_payment_amount), 0)   AS netTotal,
        COALESCE(SUM(ic.cost), 0)                AS totalCost,
        COALESCE(SUM(i.net_payment_amount), 0)
          - COALESCE(SUM(ic.cost), 0)            AS totalProfit
      FROM invoices i
      LEFT JOIN invoice_costs ic ON ic.invoice_id = i.id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY period
      ORDER BY period DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [
        Variable.withString(startIso),
        Variable.withString(endIso),
        Variable.withString(format),
        Variable.withString(format),
        Variable.withString(format),
        Variable.withString(startIso),
        Variable.withString(endIso),
      ],
    ).get();
    return rows.map((r) {
      final data = Map<String, dynamic>.from(r.data);
      final netTotal = (data['netTotal'] as num?)?.toDouble() ?? 0.0;
      final totalCost = (data['totalCost'] as num?)?.toDouble() ?? 0.0;
      final totalProfit = netTotal - totalCost;
      data['totalProfit'] = totalProfit;
      data['profitPercentage'] = netTotal != 0
          ? (totalProfit / netTotal) * 100
          : null;
      return data;
    }).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Daily Sales Summary
  // Joins invoice_items → order_items to compute dailyCost & dailyProfit.
  // Excludes soft-deleted invoices.
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getDailySalesSummary(
    String startIso,
    String endIso,
  ) async {
    const sql =
        '''
      WITH invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS cost
        FROM invoice_items ii
        INNER JOIN invoices inv ON inv.id = ii.invoice_id
        $_resolvedItemJoins
        WHERE inv.created_date >= ?
          AND inv.created_date <= ?
          AND (inv.is_deleted IS NULL OR inv.is_deleted = 0)
        GROUP BY ii.invoice_id
      )
      SELECT
        DATE(i.created_date) AS saleDate,
        COUNT(DISTINCT i.id)           AS totalInvoices,
        COALESCE(SUM(i.total_cost), 0)           AS totalSales,
        COALESCE(SUM(i.tax_cost), 0)             AS totalTax,
        COALESCE(SUM(i.discount_amount), 0)      AS totalDiscount,
        COALESCE(SUM(i.net_payment_amount), 0)   AS netTotal,
        COALESCE(SUM(ic.cost), 0)                AS dailyCost,
        COALESCE(SUM(i.net_payment_amount), 0)
          - COALESCE(SUM(ic.cost), 0)            AS dailyProfit
      FROM invoices i
      LEFT JOIN invoice_costs ic ON ic.invoice_id = i.id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY DATE(i.created_date)
      ORDER BY saleDate DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [
        Variable.withString(startIso),
        Variable.withString(endIso),
        Variable.withString(startIso),
        Variable.withString(endIso),
      ],
    ).get();
    return rows.map((r) {
      final data = Map<String, dynamic>.from(r.data);
      final netTotal = (data['netTotal'] as num?)?.toDouble() ?? 0.0;
      final dailyCost = (data['dailyCost'] as num?)?.toDouble() ?? 0.0;
      final dailyProfit = netTotal - dailyCost;
      data['dailyProfit'] = dailyProfit;
      data['profitPercentage'] = netTotal != 0
          ? (dailyProfit / netTotal) * 100
          : null;
      return data;
    }).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Monthly Sales Summary
  // Same as daily but groups by YYYY-MM.
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getMonthlySalesSummary(
    String startIso,
    String endIso,
  ) async {
    const sql =
        '''
      WITH invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS cost
        FROM invoice_items ii
        INNER JOIN invoices inv ON inv.id = ii.invoice_id
        $_resolvedItemJoins
        WHERE inv.created_date >= ?
          AND inv.created_date <= ?
          AND (inv.is_deleted IS NULL OR inv.is_deleted = 0)
        GROUP BY ii.invoice_id
      )
      SELECT
        SUBSTR(i.created_date, 1, 7)  AS saleMonth,
        COUNT(DISTINCT i.id)           AS totalInvoices,
        COALESCE(SUM(i.total_cost), 0)           AS totalSales,
        COALESCE(SUM(i.tax_cost), 0)             AS totalTax,
        COALESCE(SUM(i.discount_amount), 0)      AS totalDiscount,
        COALESCE(SUM(i.net_payment_amount), 0)   AS netTotal,
        COALESCE(SUM(ic.cost), 0)                AS monthlyCost,
        COALESCE(SUM(i.net_payment_amount), 0)
          - COALESCE(SUM(ic.cost), 0)            AS monthlyProfit
      FROM invoices i
      LEFT JOIN invoice_costs ic ON ic.invoice_id = i.id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY SUBSTR(i.created_date, 1, 7)
      ORDER BY saleMonth DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [
        Variable.withString(startIso),
        Variable.withString(endIso),
        Variable.withString(startIso),
        Variable.withString(endIso),
      ],
    ).get();
    return rows.map((r) {
      final data = Map<String, dynamic>.from(r.data);
      final netTotal = (data['netTotal'] as num?)?.toDouble() ?? 0.0;
      final monthlyCost = (data['monthlyCost'] as num?)?.toDouble() ?? 0.0;
      final monthlyProfit = netTotal - monthlyCost;
      data['monthlyProfit'] = monthlyProfit;
      data['profitPercentage'] = netTotal != 0
          ? (monthlyProfit / netTotal) * 100
          : null;
      return data;
    }).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Top Selling Items
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getTopSellingItems(
    String startIso,
    String endIso, {
    int limit = 10,
  }) => _queryTopSellingItems(
    startIso,
    endIso,
    limit: limit,
    orderByColumn: 'totalQuantity',
  );

  Future<List<Map<String, dynamic>>> _queryTopSellingItems(
    String startIso,
    String endIso, {
    required int limit,
    required String orderByColumn,
  }) async {
    final sql =
        '''
      SELECT
        ii.item_name                          AS itemName,
        SUM(ii.quantity)                      AS totalQuantity,
        COALESCE(SUM(ii.total_price), 0)      AS totalRevenue,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      $_resolvedItemJoins
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY ii.item_name
      ORDER BY $orderByColumn DESC
      LIMIT ?
    ''';
    final rows = await customSelect(
      sql,
      variables: [
        Variable.withString(startIso),
        Variable.withString(endIso),
        Variable.withInt(limit),
      ],
    ).get();
    return rows.map((r) => r.data).toList();
  }

  Future<Map<String, dynamic>> getTopSellingItemsAnalytics(
    String startIso,
    String endIso, {
    int limit = 15,
  }) async {
    const totalsSql = '''
      SELECT
        COALESCE(SUM(ii.quantity), 0)    AS totalMenuQuantity,
        COALESCE(SUM(ii.total_price), 0) AS totalMenuRevenue
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
    ''';
    final results = await Future.wait([
      _queryTopSellingItems(
        startIso,
        endIso,
        limit: limit,
        orderByColumn: 'totalQuantity',
      ),
      _queryTopSellingItems(
        startIso,
        endIso,
        limit: limit,
        orderByColumn: 'totalRevenue',
      ),
      customSelect(
        totalsSql,
        variables: [Variable.withString(startIso), Variable.withString(endIso)],
      ).getSingleOrNull(),
    ]);
    final totalsRow = results[2] as QueryRow?;
    final totalsData = totalsRow?.data ?? const <String, dynamic>{};
    return {
      'topByQuantity': results[0] as List<Map<String, dynamic>>,
      'topByRevenue': results[1] as List<Map<String, dynamic>>,
      'totalMenuQuantity':
          (totalsData['totalMenuQuantity'] as num?)?.toInt() ?? 0,
      'totalMenuRevenue':
          (totalsData['totalMenuRevenue'] as num?)?.toDouble() ?? 0.0,
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Payment Mode Report
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getPaymentModeReport(
    String startIso,
    String endIso,
  ) async {
    const sql = '''
      SELECT
        pt.payment_method_name            AS paymentMethodName,
        COUNT(*)                          AS transactionCount,
        COALESCE(SUM(pt.amount), 0)       AS totalAmount
      FROM payment_transactions pt
      INNER JOIN invoices i ON pt.invoice_id = i.id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY pt.payment_method_name
      ORDER BY totalAmount DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => r.data).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Sales Dashboard (KPI Summary)
  // ─────────────────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> getSalesDashboard(
    String startIso,
    String endIso,
  ) async {
    const sql =
        '''
      WITH invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS cost
        FROM invoice_items ii
        INNER JOIN invoices inv ON inv.id = ii.invoice_id
        $_resolvedItemJoins
        WHERE inv.created_date >= ?
          AND inv.created_date <= ?
          AND (inv.is_deleted IS NULL OR inv.is_deleted = 0)
        GROUP BY ii.invoice_id
      )
      SELECT
        COUNT(DISTINCT i.id)                       AS totalInvoices,
        COALESCE(SUM(i.total_cost), 0)             AS totalSales,
        COALESCE(SUM(i.tax_cost), 0)               AS totalTax,
        COALESCE(SUM(i.discount_amount), 0)        AS totalDiscount,
        COALESCE(SUM(i.net_payment_amount), 0)     AS netTotal,
        COALESCE(AVG(i.net_payment_amount), 0)     AS averageOrderValue,
        COALESCE(SUM(ic.cost), 0)                  AS totalCost
      FROM invoices i
      LEFT JOIN invoice_costs ic ON ic.invoice_id = i.id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
    ''';
    final row = await customSelect(
      sql,
      variables: [
        Variable.withString(startIso),
        Variable.withString(endIso),
        Variable.withString(startIso),
        Variable.withString(endIso),
      ],
    ).getSingleOrNull();
    if (row == null) return {};
    final data = Map<String, dynamic>.from(row.data);
    final netTotal = (data['netTotal'] as num?)?.toDouble() ?? 0.0;
    final totalCost = (data['totalCost'] as num?)?.toDouble() ?? 0.0;
    data['totalProfit'] = netTotal - totalCost;
    data['profitPercentage'] = netTotal != 0
        ? ((netTotal - totalCost) / netTotal) * 100
        : null;
    return data;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Menu Item Sales Report (daily, for all items in range)
  // Mirrors old generateDailySalesReportForMenuItem but across all items.
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getMenuItemSalesReport(
    String startIso,
    String endIso, {
    String? itemName,
    String format = 'daily',
  }) async {
    final hasItemFilter = itemName != null && itemName.trim().isNotEmpty;
    final itemFilterClause = hasItemFilter ? 'AND ii.item_name = ?' : '';

    final sql =
        '''
      SELECT
        ii.item_name                                AS itemName,
        CASE ?
          WHEN 'yearly' THEN SUBSTR(i.created_date, 1, 4)
          WHEN 'monthly' THEN SUBSTR(i.created_date, 1, 7)
          WHEN 'weekly' THEN STRFTIME('%Y-W%W', i.created_date)
          ELSE DATE(i.created_date)
        END                                         AS period,
        CASE ?
          WHEN 'weekly' THEN MIN(DATE(i.created_date, '-' || ((CAST(STRFTIME('%w', i.created_date) AS INTEGER) + 6) % 7) || ' days'))
          ELSE NULL
        END                                         AS startDate,
        CASE ?
          WHEN 'weekly' THEN MAX(DATE(i.created_date, '+' || (6 - ((CAST(STRFTIME('%w', i.created_date) AS INTEGER) + 6) % 7)) || ' days'))
          ELSE NULL
        END                                         AS endDate,
        SUM(ii.quantity)                            AS quantitySold,
        COALESCE(SUM(ii.total_price), 0)            AS totalAmount,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      $_resolvedItemJoins
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
        $itemFilterClause
      GROUP BY ii.item_name, period
      ORDER BY period DESC, totalAmount DESC
    ''';

    final variables = <Variable>[
      Variable.withString(format),
      Variable.withString(format),
      Variable.withString(format),
      Variable.withString(startIso),
      Variable.withString(endIso),
      if (hasItemFilter) Variable.withString(itemName),
    ];

    final rows = await customSelect(sql, variables: variables).get();
    return rows.map((r) {
      final data = Map<String, dynamic>.from(r.data);
      final totalAmount = (data['totalAmount'] as num?)?.toDouble() ?? 0.0;
      final totalCost = (data['totalCost'] as num?)?.toDouble() ?? 0.0;
      final profit = totalAmount - totalCost;
      data['totalProfit'] = profit;
      data['profitPercentage'] = totalAmount != 0
          ? (profit / totalAmount) * 100
          : null;
      return data;
    }).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Analyze Menu Item Order Counts (all-time)
  // Returns total order count + revenue per menu item.
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> analyzeMenuItemOrderCounts() async {
    const sql =
        '''
      SELECT
        ii.item_name                          AS itemName,
        SUM(ii.quantity)                      AS totalCount,
        COALESCE(SUM(ii.total_price), 0)      AS totalRevenue,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      $_resolvedItemJoins
      WHERE (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY ii.item_name
      ORDER BY totalCount DESC
    ''';
    final rows = await customSelect(sql).get();
    return rows.map((r) => r.data).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Inventory Stock Report
  // Current stock level and unit for each active inventory item.
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getInventoryStockReport() async {
    const sql = '''
      SELECT
        inv.id,
        inv.name,
        COALESCE(inv.current_stock, 0) AS currentStock,
        inv.purchase_unit AS purchaseUnit,
        inv.is_enabled AS isEnabled,
        COALESCE(st.min_threshold, 5.0) AS minThreshold,
        COALESCE(st.reorder_quantity, 20.0) AS reorderQuantity,
        COALESCE(st.preferred_supplier, '') AS preferredSupplier,
        COALESCE(st.preferred_unit_cost, 0.0) AS preferredUnitCost,
        COALESCE(st.is_auto_reorder_enabled, 0) AS isAutoReorderEnabled,
        COALESCE((
          SELECT p.purchase_price
          FROM purchase p
          WHERE p.inventory_id = inv.id
            AND COALESCE(p.purchase_qty, 0) > 0
            AND COALESCE(p.purchase_price, 0) > 0
          ORDER BY COALESCE(p.purchase_date_time, p.created_date) DESC, p.id DESC
          LIMIT 1
        ), 0.0) AS lastPurchaseUnitCost
      FROM inventory inv
      LEFT JOIN stock_thresholds st ON st.inventory_id = inv.id
      WHERE inv.is_enabled = 1 OR inv.is_enabled = 1.0 OR inv.is_enabled IS NULL
      ORDER BY currentStock ASC, inv.name ASC
    ''';
    final rows = await customSelect(sql).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Purchase Summary Report (by item in range)
  // Aggregate purchases: total qty bought and total spent per inventory item.
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getPurchaseSummaryReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) async {
    const sql = '''
      SELECT
        p.name AS itemName,
        p.purchase_unit AS purchaseUnit,
        CASE ?
          WHEN 'yearly' THEN SUBSTR(COALESCE(p.purchase_date_time, p.created_date), 1, 4)
          WHEN 'monthly' THEN SUBSTR(COALESCE(p.purchase_date_time, p.created_date), 1, 7)
          WHEN 'weekly' THEN STRFTIME('%Y-W%W', COALESCE(p.purchase_date_time, p.created_date))
          ELSE DATE(COALESCE(p.purchase_date_time, p.created_date))
        END AS period,
        CASE ?
          WHEN 'weekly' THEN MIN(DATE(COALESCE(p.purchase_date_time, p.created_date), '-' || ((CAST(STRFTIME('%w', COALESCE(p.purchase_date_time, p.created_date)) AS INTEGER) + 6) % 7) || ' days'))
          ELSE NULL
        END AS startDate,
        CASE ?
          WHEN 'weekly' THEN MAX(DATE(COALESCE(p.purchase_date_time, p.created_date), '+' || (6 - ((CAST(STRFTIME('%w', COALESCE(p.purchase_date_time, p.created_date)) AS INTEGER) + 6) % 7)) || ' days'))
          ELSE NULL
        END AS endDate,
        COALESCE(SUM(p.purchase_qty), 0) AS totalQty,
        COALESCE(SUM(p.purchase_qty * p.purchase_price), 0) AS totalCost
      FROM purchase p
      WHERE COALESCE(p.purchase_date_time, p.created_date) >= ?
        AND COALESCE(p.purchase_date_time, p.created_date) <= ?
      GROUP BY p.name, p.purchase_unit, period
      ORDER BY period DESC, totalCost DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [
        Variable.withString(format),
        Variable.withString(format),
        Variable.withString(format),
        Variable.withString(startIso),
        Variable.withString(endIso),
      ],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Expenditure Summary Report (by category and type in range)
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getExpenditureSummaryReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) async {
    const sql = '''
      SELECT
        e.type AS type,
        e.category_name AS categoryName,
        CASE ?
          WHEN 'yearly' THEN SUBSTR(e.date, 1, 4)
          WHEN 'monthly' THEN SUBSTR(e.date, 1, 7)
          WHEN 'weekly' THEN STRFTIME('%Y-W%W', e.date)
          ELSE DATE(e.date)
        END AS period,
        CASE ?
          WHEN 'weekly' THEN MIN(DATE(e.date, '-' || ((CAST(STRFTIME('%w', e.date) AS INTEGER) + 6) % 7) || ' days'))
          ELSE NULL
        END AS startDate,
        CASE ?
          WHEN 'weekly' THEN MAX(DATE(e.date, '+' || (6 - ((CAST(STRFTIME('%w', e.date) AS INTEGER) + 6) % 7)) || ' days'))
          ELSE NULL
        END AS endDate,
        COALESCE(SUM(e.amount), 0) AS totalAmount,
        COUNT(e.id) AS transactionCount
      FROM expenditures e
      WHERE e.date >= ?
        AND e.date <= ?
        AND (e.is_deleted IS NULL OR e.is_deleted = 0)
      GROUP BY e.type, e.category_name, period
      ORDER BY period DESC, totalAmount DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [
        Variable.withString(format),
        Variable.withString(format),
        Variable.withString(format),
        Variable.withString(startIso),
        Variable.withString(endIso),
      ],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Inventory Stock Adjustments Report
  // Returns stock adjustment logs in the specified date range.
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getStockAdjustmentsReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) async {
    const sql = '''
      SELECT
        id,
        hash_id AS hashId,
        inventory_id AS inventoryId,
        inventory_name AS inventoryName,
        adjustment_type AS adjustmentType,
        adjusted_qty AS adjustedQty,
        previous_stock AS previousStock,
        new_stock AS newStock,
        reason,
        created_date AS createdDate,
        CASE ?
          WHEN 'yearly' THEN SUBSTR(created_date, 1, 4)
          WHEN 'monthly' THEN SUBSTR(created_date, 1, 7)
          WHEN 'weekly' THEN STRFTIME('%Y-W%W', created_date)
          ELSE DATE(created_date)
        END AS period,
        CASE ?
          WHEN 'weekly' THEN DATE(created_date, '-' || ((CAST(STRFTIME('%w', created_date) AS INTEGER) + 6) % 7) || ' days')
          ELSE NULL
        END AS startDate,
        CASE ?
          WHEN 'weekly' THEN DATE(created_date, '+' || (6 - ((CAST(STRFTIME('%w', created_date) AS INTEGER) + 6) % 7)) || ' days')
          ELSE NULL
        END AS endDate
      FROM inventory_stock_adjustments
      WHERE created_date >= ?
        AND created_date <= ?
      ORDER BY created_date DESC, id DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [
        Variable.withString(format),
        Variable.withString(format),
        Variable.withString(format),
        Variable.withString(startIso),
        Variable.withString(endIso),
      ],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // AI Demand Forecasting & Insights Queries
  // ─────────────────────────────────────────────────────────────────────────

  /// Daily sales and orders aggregated for time series forecasting
  Future<List<Map<String, dynamic>>> getDailySalesHistoryForForecast({
    required String startIso,
    required String endIso,
  }) async {
    const sql = '''
      SELECT
        DATE(created_date) AS date,
        COUNT(DISTINCT id) AS orders,
        COALESCE(SUM(net_payment_amount), 0) AS sales
      FROM invoices
      WHERE created_date >= ? AND created_date <= ?
        AND (is_deleted IS NULL OR is_deleted = 0)
      GROUP BY DATE(created_date)
      ORDER BY date ASC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  /// Hourly order volume and revenue for rush-hour peak demand distribution
  Future<List<Map<String, dynamic>>> getHourlyOrderDistribution({
    required String startIso,
    required String endIso,
  }) async {
    const sql = '''
      SELECT
        CAST(STRFTIME('%H', created_date) AS INTEGER) AS hour,
        COUNT(DISTINCT id) AS orders,
        COALESCE(SUM(net_payment_amount), 0) AS sales
      FROM invoices
      WHERE created_date >= ? AND created_date <= ?
        AND (is_deleted IS NULL OR is_deleted = 0)
      GROUP BY CAST(STRFTIME('%H', created_date) AS INTEGER)
      ORDER BY hour ASC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  /// Recent stock removals/consumption for inventory burn-rate velocity
  Future<List<Map<String, dynamic>>> getRecentInventoryConsumption({
    required String startIso,
    required String endIso,
  }) async {
    const sql = '''
      SELECT
        inventory_id AS inventoryId,
        COALESCE(SUM(adjusted_qty), 0) AS consumedQty
      FROM inventory_stock_adjustments
      WHERE created_date >= ? AND created_date <= ?
        AND adjustment_type = 'remove'
      GROUP BY inventory_id
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  /// Menu items popularity and margin data for BCG Matrix classification
  Future<List<Map<String, dynamic>>> getMenuEngineeringRawData({
    required String startIso,
    required String endIso,
  }) async {
    const sql =
        '''
      SELECT
        COALESCE($_resolvedMenuItemIdExpr, ii.item_id, 0) AS itemId,
        COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name, 'Menu Item') AS itemName,
        COALESCE(SUM(ii.quantity), 0) AS totalQuantity,
        COALESCE(SUM(ii.total_price), 0) AS totalRevenue,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost
      FROM invoice_items ii
      JOIN invoices inv ON inv.id = ii.invoice_id
      $_resolvedItemJoins
      WHERE inv.created_date >= ? AND inv.created_date <= ?
        AND (inv.is_deleted IS NULL OR inv.is_deleted = 0)
        AND (ii.item_name IS NOT NULL OR $_resolvedMenuItemIdExpr IS NOT NULL)
      GROUP BY COALESCE($_resolvedMenuItemIdExpr, ii.item_id, 0),
        COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name, 'Menu Item')
      ORDER BY totalQuantity DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  Future<List<Map<String, dynamic>>> getCategorySalesReport(
    String startIso,
    String endIso,
  ) async {
    const sql =
        '''
      SELECT
        COALESCE(mc.name, 'Uncategorized')            AS categoryName,
        SUM(ii.quantity)                              AS quantitySold,
        COALESCE(SUM(ii.total_price), 0)              AS totalAmount,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      $_resolvedItemJoins
      LEFT JOIN  menu_items mi_cat ON mi_cat.id = $_resolvedMenuItemIdExpr
      LEFT JOIN  menu_categories mc ON mc.id = mi_cat.category_id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY COALESCE(mc.name, 'Uncategorized')
      ORDER BY quantitySold DESC, totalAmount DESC
    ''';

    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  /// Order type breakdown (Dine-In, Takeaway, Delivery) + Canceled orders
  Future<List<Map<String, dynamic>>> getOrderTypeReport(
    String startIso,
    String endIso,
  ) async {
    const sql = '''
      SELECT
        COALESCE(NULLIF(TRIM(o.order_type), ''), 'Dine-In') AS orderType,
        COUNT(DISTINCT CASE WHEN (o.is_canceled IS NULL OR o.is_canceled = 0) THEN o.id END) AS completedOrders,
        COUNT(DISTINCT CASE WHEN o.is_canceled = 1 THEN o.id END) AS canceledOrders,
        COALESCE(SUM(CASE WHEN (o.is_canceled IS NULL OR o.is_canceled = 0) THEN o.grand_total ELSE 0 END), 0) AS totalRevenue,
        COALESCE(SUM(CASE WHEN o.is_canceled = 1 THEN o.grand_total ELSE 0 END), 0) AS canceledAmount
      FROM orders o
      WHERE o.creation_date >= ?
        AND o.creation_date <= ?
        AND (o.is_deleted IS NULL OR o.is_deleted = 0)
      GROUP BY COALESCE(NULLIF(TRIM(o.order_type), ''), 'Dine-In')
      ORDER BY totalRevenue DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  /// Top Customers & Loyalty Insights in range
  Future<List<Map<String, dynamic>>> getCustomerInsightsReport(
    String startIso,
    String endIso,
  ) async {
    const sql = '''
      SELECT
        COALESCE(c.id, i.customer_id, 0) AS customerId,
        COALESCE(NULLIF(TRIM(c.name), ''), NULLIF(TRIM(i.customer_name), ''), 'Walk-in Customer') AS customerName,
        COALESCE(c.phone_number, i.phone_number, '') AS phoneNumber,
        COUNT(DISTINCT i.id) AS orderCount,
        COALESCE(SUM(i.net_payment_amount), 0) AS totalSpent,
        COALESCE(AVG(i.net_payment_amount), 0) AS avgOrderValue,
        COALESCE(cl.tier, 'Standard') AS loyaltyTier,
        COALESCE(cl.points_balance, 0) AS pointsBalance
      FROM invoices i
      LEFT JOIN customers c ON c.id = i.customer_id
      LEFT JOIN customer_loyalty cl ON cl.customer_id = i.customer_id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY COALESCE(c.id, i.customer_id, 0), customerName, phoneNumber, loyaltyTier, pointsBalance
      ORDER BY totalSpent DESC, orderCount DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  /// Table Performance & Turnover in range
  Future<List<Map<String, dynamic>>> getTablePerformanceReport(
    String startIso,
    String endIso,
  ) async {
    const sql = '''
      SELECT
        COALESCE(NULLIF(TRIM(ti.table_label), ''), NULLIF(TRIM(ti.table_no), ''), NULLIF(TRIM(o.table_name_text), ''), 'Takeaway / Counter') AS tableName,
        COALESCE(ti.nos_of_chairs, 0) AS seatCount,
        COUNT(DISTINCT o.id) AS orderCount,
        COALESCE(SUM(o.grand_total), 0) AS totalRevenue,
        COALESCE(AVG(o.grand_total), 0) AS avgOrderValue
      FROM orders o
      LEFT JOIN table_info ti ON ti.id = o.table_info_id
      WHERE o.creation_date >= ?
        AND o.creation_date <= ?
        AND (o.is_deleted IS NULL OR o.is_deleted = 0)
        AND (o.is_canceled IS NULL OR o.is_canceled = 0)
      GROUP BY tableName, seatCount
      ORDER BY totalRevenue DESC, orderCount DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  /// Daily Discount & Tax Summary (for GST/tax filing and discount leakage tracking)
  Future<List<Map<String, dynamic>>> getDiscountAndTaxReport(
    String startIso,
    String endIso,
  ) async {
    const sql = '''
      SELECT
        DATE(i.created_date) AS period,
        COUNT(DISTINCT i.id) AS invoiceCount,
        COALESCE(SUM(i.total_cost), 0) AS grossSales,
        COALESCE(SUM(i.discount_amount), 0) AS totalDiscount,
        COALESCE(SUM(i.taxable_amount), 0) AS taxableAmount,
        COALESCE(SUM(i.tax_cost), 0) AS totalTax,
        COALESCE(SUM(i.net_payment_amount), 0) AS netTotal
      FROM invoices i
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY DATE(i.created_date)
      ORDER BY period DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  /// Staff Attendance & Shift Summary in range
  Future<List<Map<String, dynamic>>> getStaffAttendanceReport(
    String startIso,
    String endIso,
  ) async {
    const sql = '''
      SELECT
        e.id AS employeeId,
        COALESCE(NULLIF(TRIM(e.name), ''), NULLIF(TRIM(a.employee_name), ''), 'Staff') AS employeeName,
        COALESCE(NULLIF(TRIM(e.position), ''), NULLIF(TRIM(a.employee_position), ''), 'Staff') AS position,
        COALESCE(e.salary, 0) AS monthlySalary,
        COUNT(CASE WHEN a.current_status = 1 THEN 1 END) AS presentDays,
        COUNT(CASE WHEN a.current_status = 2 THEN 1 END) AS halfDays,
        COUNT(CASE WHEN a.current_status = 3 THEN 1 END) AS absentDays,
        COUNT(a.id) AS totalRecords
      FROM employees e
      LEFT JOIN attendance a
        ON a.employee_id = e.id
        AND a.creation_date >= ?
        AND a.creation_date <= ?
        AND (a.is_deleted IS NULL OR a.is_deleted = 0)
      WHERE (e.is_deleted IS NULL OR e.is_deleted = 0)
      GROUP BY e.id, employeeName, position, monthlySalary
      ORDER BY presentDays DESC, employeeName ASC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // In-Depth Drill-Down Queries (Per-Category, Menu Item, Invoices, Orders,
  // Customers, Tables, Staff Shifts, Inventory Ledger & Expenditures)
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getCategoryItemsDrillDown(
    String categoryName,
    String startIso,
    String endIso,
  ) async {
    const sql =
        '''
      SELECT
        COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name, 'Menu Item') AS itemName,
        COALESCE(SUM(ii.quantity), 0) AS quantitySold,
        COALESCE(SUM(ii.total_price), 0) AS totalRevenue,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      $_resolvedItemJoins
      LEFT JOIN menu_items mi_cat ON mi_cat.id = $_resolvedMenuItemIdExpr
      LEFT JOIN menu_categories mc ON mc.id = mi_cat.category_id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
        AND COALESCE(mc.name, 'Uncategorized') = ?
      GROUP BY itemName
      ORDER BY totalRevenue DESC, quantitySold DESC
    ''';
    final rows = await customSelect(
      sql,
      variables: [
        Variable.withString(startIso),
        Variable.withString(endIso),
        Variable.withString(categoryName),
      ],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  Future<Map<String, dynamic>> getMenuItemDrillDown(
    String itemName,
    String startIso,
    String endIso,
  ) async {
    const summarySql =
        '''
      SELECT
        COALESCE(MAX(mc.name), 'Uncategorized') AS categoryName,
        COALESCE(SUM(ii.quantity), 0) AS totalQuantity,
        COALESCE(SUM(ii.total_price), 0) AS totalRevenue,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost,
        COUNT(DISTINCT i.id) AS invoiceCount
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      $_resolvedItemJoins
      LEFT JOIN menu_items mi_cat ON mi_cat.id = $_resolvedMenuItemIdExpr
      LEFT JOIN menu_categories mc ON mc.id = mi_cat.category_id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
        AND (
          ii.item_name = ?
          OR COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name) = ?
        )
    ''';

    const linesSql =
        '''
      SELECT
        i.id AS invoiceId,
        COALESCE(NULLIF(TRIM(i.hash_id), ''), CAST(i.id AS TEXT)) AS invoiceHashId,
        COALESCE(i.created_date, '') AS createdDate,
        COALESCE(NULLIF(TRIM(i.customer_name), ''), 'Walk-in Customer') AS customerName,
        COALESCE(NULLIF(TRIM(o.order_type), ''), 'Counter') AS orderType,
        COALESCE(ii.quantity, 0) AS quantity,
        COALESCE(ii.selling_price, 0) AS sellingPrice,
        COALESCE(ii.total_price, 0) AS totalPrice,
        $_resolvedCostExpr AS unitCost,
        COALESCE(ii.tax_amount, 0) AS taxAmount,
        COALESCE(ii.discount_amount, 0) AS discountAmount
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      LEFT JOIN orders o ON o.id = i.order_id
      $_resolvedItemJoins
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
        AND (
          ii.item_name = ?
          OR COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name) = ?
        )
      ORDER BY i.created_date DESC, ii.id DESC
      LIMIT 100
    ''';

    final summaryRow = await customSelect(
      summarySql,
      variables: [
        Variable.withString(startIso),
        Variable.withString(endIso),
        Variable.withString(itemName),
        Variable.withString(itemName),
      ],
    ).getSingleOrNull();

    final lineRows = await customSelect(
      linesSql,
      variables: [
        Variable.withString(startIso),
        Variable.withString(endIso),
        Variable.withString(itemName),
        Variable.withString(itemName),
      ],
    ).get();

    return {
      'summary': summaryRow != null
          ? Map<String, dynamic>.from(summaryRow.data)
          : <String, dynamic>{},
      'lines': lineRows.map((r) => Map<String, dynamic>.from(r.data)).toList(),
    };
  }

  Future<Map<String, dynamic>> getPeriodSalesDrillDown({
    required String startIso,
    required String endIso,
    String? period,
    String format = 'daily',
    String? paymentMethod,
    int? hour,
  }) async {
    final whereClauses = <String>[
      'i.created_date >= ?',
      'i.created_date <= ?',
      '(i.is_deleted IS NULL OR i.is_deleted = 0)',
    ];
    final baseVars = <Variable>[
      Variable.withString(startIso),
      Variable.withString(endIso),
    ];

    if (period != null && period.trim().isNotEmpty) {
      whereClauses.add('''
        (CASE ?
          WHEN 'yearly' THEN SUBSTR(i.created_date, 1, 4)
          WHEN 'monthly' THEN SUBSTR(i.created_date, 1, 7)
          WHEN 'weekly' THEN STRFTIME('%Y-W%W', i.created_date)
          ELSE DATE(i.created_date)
        END) = ?
      ''');
      baseVars.addAll([
        Variable.withString(format),
        Variable.withString(period.trim()),
      ]);
    }

    if (hour != null) {
      whereClauses.add("CAST(STRFTIME('%H', i.created_date) AS INTEGER) = ?");
      baseVars.add(Variable.withInt(hour));
    }

    final hasPaymentFilter =
        paymentMethod != null && paymentMethod.trim().isNotEmpty;
    if (hasPaymentFilter) {
      whereClauses.add('''
        EXISTS (
          SELECT 1 FROM payment_transactions pt_f
          WHERE pt_f.invoice_id = i.id
            AND pt_f.payment_method_name = ?
        )
      ''');
      baseVars.add(Variable.withString(paymentMethod.trim()));
    }

    final whereSql = whereClauses.join(' AND ');

    final summarySql =
        '''
      WITH filtered_invoices AS (
        SELECT i.*
        FROM invoices i
        WHERE $whereSql
      ),
      invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS cost
        FROM invoice_items ii
        INNER JOIN filtered_invoices fi ON fi.id = ii.invoice_id
        $_resolvedItemJoins
        GROUP BY ii.invoice_id
      )
      SELECT
        COUNT(DISTINCT fi.id) AS totalInvoices,
        COALESCE(SUM(fi.total_cost), 0) AS grossSales,
        COALESCE(SUM(fi.discount_amount), 0) AS totalDiscount,
        COALESCE(SUM(fi.taxable_amount), 0) AS taxableAmount,
        COALESCE(SUM(fi.tax_cost), 0) AS totalTax,
        COALESCE(SUM(fi.net_payment_amount), 0) AS netTotal,
        COALESCE(SUM(ic.cost), 0) AS totalCost
      FROM filtered_invoices fi
      LEFT JOIN invoice_costs ic ON ic.invoice_id = fi.id
    ''';

    final invoicesSql = hasPaymentFilter
        ? '''
      WITH filtered_invoices AS (
        SELECT i.*
        FROM invoices i
        WHERE $whereSql
      ),
      invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS cost,
          COALESCE(SUM(ii.quantity), 0) AS itemCount
        FROM invoice_items ii
        INNER JOIN filtered_invoices fi ON fi.id = ii.invoice_id
        $_resolvedItemJoins
        GROUP BY ii.invoice_id
      )
      SELECT
        fi.id AS invoiceId,
        COALESCE(NULLIF(TRIM(fi.hash_id), ''), CAST(fi.id AS TEXT)) AS invoiceHashId,
        COALESCE(fi.created_date, '') AS createdDate,
        COALESCE(NULLIF(TRIM(fi.customer_name), ''), 'Walk-in Customer') AS customerName,
        COALESCE(pt.payment_method_name, fi.payment_method_name, '') AS paymentMethodName,
        COALESCE(NULLIF(TRIM(o.order_type), ''), 'Counter') AS orderType,
        COALESCE(fi.total_cost, 0) AS grossAmount,
        COALESCE(fi.discount_amount, 0) AS discountAmount,
        COALESCE(fi.tax_cost, 0) AS taxAmount,
        COALESCE(fi.net_payment_amount, 0) AS netAmount,
        COALESCE(ic.cost, 0) AS totalCost,
        COALESCE(ic.itemCount, 0) AS itemCount,
        pt.transaction_reference AS paymentReference,
        COALESCE(pt.amount, fi.net_payment_amount, 0) AS tenderAmount
      FROM filtered_invoices fi
      INNER JOIN payment_transactions pt
        ON pt.invoice_id = fi.id
        AND pt.payment_method_name = ?
      LEFT JOIN orders o ON o.id = fi.order_id
      LEFT JOIN invoice_costs ic ON ic.invoice_id = fi.id
      ORDER BY fi.created_date DESC, fi.id DESC
      LIMIT 100
    '''
        : '''
      WITH filtered_invoices AS (
        SELECT i.*
        FROM invoices i
        WHERE $whereSql
      ),
      invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS cost,
          COALESCE(SUM(ii.quantity), 0) AS itemCount
        FROM invoice_items ii
        INNER JOIN filtered_invoices fi ON fi.id = ii.invoice_id
        $_resolvedItemJoins
        GROUP BY ii.invoice_id
      )
      SELECT
        fi.id AS invoiceId,
        COALESCE(NULLIF(TRIM(fi.hash_id), ''), CAST(fi.id AS TEXT)) AS invoiceHashId,
        COALESCE(fi.created_date, '') AS createdDate,
        COALESCE(NULLIF(TRIM(fi.customer_name), ''), 'Walk-in Customer') AS customerName,
        COALESCE(NULLIF(TRIM(fi.payment_method_name), ''), '') AS paymentMethodName,
        COALESCE(NULLIF(TRIM(o.order_type), ''), 'Counter') AS orderType,
        COALESCE(fi.total_cost, 0) AS grossAmount,
        COALESCE(fi.discount_amount, 0) AS discountAmount,
        COALESCE(fi.tax_cost, 0) AS taxAmount,
        COALESCE(fi.net_payment_amount, 0) AS netAmount,
        COALESCE(ic.cost, 0) AS totalCost,
        COALESCE(ic.itemCount, 0) AS itemCount,
        fi.payment_method_details AS paymentReference,
        NULL AS tenderAmount
      FROM filtered_invoices fi
      LEFT JOIN orders o ON o.id = fi.order_id
      LEFT JOIN invoice_costs ic ON ic.invoice_id = fi.id
      ORDER BY fi.created_date DESC, fi.id DESC
      LIMIT 100
    ''';

    final topItemsSql =
        '''
      SELECT
        COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name, 'Menu Item') AS itemName,
        COALESCE(SUM(ii.quantity), 0) AS quantitySold,
        COALESCE(SUM(ii.total_price), 0) AS totalRevenue,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      $_resolvedItemJoins
      WHERE $whereSql
      GROUP BY itemName
      ORDER BY quantitySold DESC, totalRevenue DESC
      LIMIT 15
    ''';

    final paymentSplitSql =
        '''
      SELECT
        COALESCE(NULLIF(TRIM(pt.payment_method_name), ''), 'Other') AS paymentMethodName,
        COUNT(*) AS transactionCount,
        COALESCE(SUM(pt.amount), 0) AS totalAmount
      FROM payment_transactions pt
      INNER JOIN invoices i ON pt.invoice_id = i.id
      WHERE $whereSql
      GROUP BY paymentMethodName
      ORDER BY totalAmount DESC
    ''';

    final summaryRow = await customSelect(
      summarySql,
      variables: baseVars,
    ).getSingleOrNull();

    final invoiceVars = hasPaymentFilter
        ? [...baseVars, Variable.withString(paymentMethod.trim())]
        : baseVars;
    final invoiceRows = await customSelect(
      invoicesSql,
      variables: invoiceVars,
    ).get();
    final topItemRows = await customSelect(
      topItemsSql,
      variables: baseVars,
    ).get();
    final splitRows = await customSelect(
      paymentSplitSql,
      variables: baseVars,
    ).get();

    return {
      'summary': summaryRow != null
          ? Map<String, dynamic>.from(summaryRow.data)
          : <String, dynamic>{},
      'invoices': invoiceRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
      'topItems': topItemRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
      'paymentSplits': splitRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
    };
  }

  Future<Map<String, dynamic>> getOrderChannelDrillDown(
    String orderType,
    String startIso,
    String endIso,
  ) async {
    const summarySql = '''
      SELECT
        COUNT(DISTINCT CASE WHEN (o.is_canceled IS NULL OR o.is_canceled = 0) THEN o.id END) AS completedOrders,
        COUNT(DISTINCT CASE WHEN o.is_canceled = 1 THEN o.id END) AS canceledOrders,
        COALESCE(SUM(CASE WHEN (o.is_canceled IS NULL OR o.is_canceled = 0) THEN o.grand_total ELSE 0 END), 0) AS totalRevenue,
        COALESCE(SUM(CASE WHEN o.is_canceled = 1 THEN o.grand_total ELSE 0 END), 0) AS canceledAmount
      FROM orders o
      WHERE o.creation_date >= ?
        AND o.creation_date <= ?
        AND (o.is_deleted IS NULL OR o.is_deleted = 0)
        AND COALESCE(NULLIF(TRIM(o.order_type), ''), 'Dine-In') = ?
    ''';

    const ordersSql = '''
      SELECT
        o.id AS orderId,
        COALESCE(NULLIF(TRIM(o.hash_id), ''), CAST(o.id AS TEXT)) AS orderHashId,
        COALESCE(o.creation_date, '') AS creationDate,
        COALESCE(NULLIF(TRIM(ti.table_label), ''), NULLIF(TRIM(ti.table_no), ''), NULLIF(TRIM(o.table_name_text), ''), 'Counter') AS tableName,
        COALESCE(NULLIF(TRIM(o.customer_name), ''), 'Walk-in Customer') AS customerName,
        COALESCE(NULLIF(TRIM(o.order_type), ''), 'Dine-In') AS orderType,
        COALESCE(o.status, '') AS status,
        COALESCE(o.is_canceled, 0) AS isCanceled,
        COALESCE(o.subtotal_amount, 0) AS subtotalAmount,
        COALESCE(o.discount_amount, 0) AS discountAmount,
        COALESCE(o.tax_amount, 0) AS taxAmount,
        COALESCE(o.grand_total, 0) AS grandTotal,
        (SELECT COALESCE(SUM(oi.quantity), 0) FROM order_items oi WHERE oi.order_id = o.id) AS itemCount
      FROM orders o
      LEFT JOIN table_info ti ON ti.id = o.table_info_id
      WHERE o.creation_date >= ?
        AND o.creation_date <= ?
        AND (o.is_deleted IS NULL OR o.is_deleted = 0)
        AND COALESCE(NULLIF(TRIM(o.order_type), ''), 'Dine-In') = ?
      ORDER BY o.creation_date DESC, o.id DESC
      LIMIT 100
    ''';

    const topItemsSql = '''
      SELECT
        COALESCE(mi.name, miv.name, 'Item #' || oi.id) AS itemName,
        COALESCE(SUM(oi.quantity), 0) AS quantitySold,
        COALESCE(SUM(COALESCE(oi.quantity, 0) * COALESCE(oi.selling_price, 0)), 0) AS totalRevenue,
        COALESCE(SUM(COALESCE(oi.quantity, 0) * COALESCE(oi.cost_price, miv.cost_price, mi.cost_price, 0)), 0) AS totalCost
      FROM order_items oi
      INNER JOIN orders o ON oi.order_id = o.id
      LEFT JOIN menu_items mi ON mi.id = COALESCE(oi.menu_item_id, oi.item_id)
      LEFT JOIN menu_item_variations miv ON miv.id = oi.selected_variation_id
      WHERE o.creation_date >= ?
        AND o.creation_date <= ?
        AND (o.is_deleted IS NULL OR o.is_deleted = 0)
        AND (o.is_canceled IS NULL OR o.is_canceled = 0)
        AND COALESCE(NULLIF(TRIM(o.order_type), ''), 'Dine-In') = ?
      GROUP BY itemName
      ORDER BY quantitySold DESC, totalRevenue DESC
      LIMIT 15
    ''';

    final vars = [
      Variable.withString(startIso),
      Variable.withString(endIso),
      Variable.withString(orderType),
    ];

    final summaryRow = await customSelect(
      summarySql,
      variables: vars,
    ).getSingleOrNull();
    final orderRows = await customSelect(ordersSql, variables: vars).get();
    final itemRows = await customSelect(topItemsSql, variables: vars).get();

    return {
      'summary': summaryRow != null
          ? Map<String, dynamic>.from(summaryRow.data)
          : <String, dynamic>{},
      'orders': orderRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
      'topItems': itemRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
    };
  }

  Future<Map<String, dynamic>> getCustomerDrillDown({
    required int customerId,
    required String customerName,
    required String startIso,
    required String endIso,
  }) async {
    final isIdentified = customerId > 0;
    final customerFilter = isIdentified
        ? 'i.customer_id = ?'
        : "(i.customer_id IS NULL OR i.customer_id = 0) AND COALESCE(NULLIF(TRIM(i.customer_name), ''), 'Walk-in Customer') = ?";

    final baseVars = <Variable>[
      Variable.withString(startIso),
      Variable.withString(endIso),
      if (isIdentified)
        Variable.withInt(customerId)
      else
        Variable.withString(customerName),
    ];

    Map<String, dynamic> profileData = {};
    List<Map<String, dynamic>> loyaltyTx = [];

    if (isIdentified) {
      const profileSql = '''
        SELECT
          c.id AS customerId,
          COALESCE(NULLIF(TRIM(c.name), ''), 'Customer') AS customerName,
          COALESCE(c.phone_number, '') AS phoneNumber,
          COALESCE(cl.tier, 'Standard') AS loyaltyTier,
          COALESCE(cl.points_balance, 0) AS pointsBalance,
          COALESCE(cl.lifetime_points_earned, 0) AS lifetimeEarned,
          COALESCE(cl.lifetime_points_redeemed, 0) AS lifetimeRedeemed,
          COALESCE(cl.total_spent, 0) AS allTimeSpent,
          COALESCE(cl.total_visits, 0) AS allTimeVisits,
          COALESCE(cl.last_visit_date, '') AS lastVisitDate
        FROM customers c
        LEFT JOIN customer_loyalty cl ON cl.customer_id = c.id
        WHERE c.id = ?
      ''';
      final pRow = await customSelect(
        profileSql,
        variables: [Variable.withInt(customerId)],
      ).getSingleOrNull();
      if (pRow != null) {
        profileData = Map<String, dynamic>.from(pRow.data);
      }

      const loyaltySql = '''
        SELECT
          transaction_type AS transactionType,
          points,
          COALESCE(bill_amount, 0) AS billAmount,
          COALESCE(notes, '') AS notes,
          created_date AS createdDate
        FROM loyalty_transactions
        WHERE customer_id = ?
        ORDER BY created_date DESC, id DESC
        LIMIT 50
      ''';
      final lRows = await customSelect(
        loyaltySql,
        variables: [Variable.withInt(customerId)],
      ).get();
      loyaltyTx = lRows.map((r) => Map<String, dynamic>.from(r.data)).toList();
    }

    final summarySql =
        '''
      SELECT
        COUNT(DISTINCT i.id) AS periodOrders,
        COALESCE(SUM(i.net_payment_amount), 0) AS periodSpent
      FROM invoices i
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
        AND $customerFilter
    ''';

    final invoicesSql =
        '''
      WITH filtered_invoices AS (
        SELECT i.*
        FROM invoices i
        WHERE i.created_date >= ?
          AND i.created_date <= ?
          AND (i.is_deleted IS NULL OR i.is_deleted = 0)
          AND $customerFilter
      ),
      invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS cost,
          COALESCE(SUM(ii.quantity), 0) AS itemCount
        FROM invoice_items ii
        INNER JOIN filtered_invoices fi ON fi.id = ii.invoice_id
        $_resolvedItemJoins
        GROUP BY ii.invoice_id
      )
      SELECT
        fi.id AS invoiceId,
        COALESCE(NULLIF(TRIM(fi.hash_id), ''), CAST(fi.id AS TEXT)) AS invoiceHashId,
        COALESCE(fi.created_date, '') AS createdDate,
        COALESCE(NULLIF(TRIM(fi.customer_name), ''), 'Walk-in Customer') AS customerName,
        COALESCE(NULLIF(TRIM(fi.payment_method_name), ''), '') AS paymentMethodName,
        COALESCE(NULLIF(TRIM(o.order_type), ''), 'Counter') AS orderType,
        COALESCE(fi.total_cost, 0) AS grossAmount,
        COALESCE(fi.discount_amount, 0) AS discountAmount,
        COALESCE(fi.tax_cost, 0) AS taxAmount,
        COALESCE(fi.net_payment_amount, 0) AS netAmount,
        COALESCE(ic.cost, 0) AS totalCost,
        COALESCE(ic.itemCount, 0) AS itemCount
      FROM filtered_invoices fi
      LEFT JOIN orders o ON o.id = fi.order_id
      LEFT JOIN invoice_costs ic ON ic.invoice_id = fi.id
      ORDER BY fi.created_date DESC, fi.id DESC
      LIMIT 100
    ''';

    final favItemsSql =
        '''
      SELECT
        COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name, 'Menu Item') AS itemName,
        COALESCE(SUM(ii.quantity), 0) AS quantitySold,
        COALESCE(SUM(ii.total_price), 0) AS totalRevenue,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      $_resolvedItemJoins
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
        AND $customerFilter
      GROUP BY itemName
      ORDER BY quantitySold DESC, totalRevenue DESC
      LIMIT 15
    ''';

    final summaryRow = await customSelect(
      summarySql,
      variables: baseVars,
    ).getSingleOrNull();
    final invoiceRows = await customSelect(
      invoicesSql,
      variables: baseVars,
    ).get();
    final favRows = await customSelect(favItemsSql, variables: baseVars).get();

    return {
      'profile': profileData,
      'summary': summaryRow != null
          ? Map<String, dynamic>.from(summaryRow.data)
          : <String, dynamic>{},
      'invoices': invoiceRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
      'favoriteItems': favRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
      'loyaltyHistory': loyaltyTx,
    };
  }

  Future<Map<String, dynamic>> getTableDrillDown(
    String tableName,
    String startIso,
    String endIso,
  ) async {
    const tableExpr =
        "COALESCE(NULLIF(TRIM(ti.table_label), ''), NULLIF(TRIM(ti.table_no), ''), NULLIF(TRIM(o.table_name_text), ''), 'Takeaway / Counter')";

    const summarySql =
        '''
      SELECT
        COALESCE(MAX(ti.nos_of_chairs), 0) AS seatCount,
        COUNT(DISTINCT o.id) AS orderCount,
        COALESCE(SUM(o.grand_total), 0) AS totalRevenue
      FROM orders o
      LEFT JOIN table_info ti ON ti.id = o.table_info_id
      WHERE o.creation_date >= ?
        AND o.creation_date <= ?
        AND (o.is_deleted IS NULL OR o.is_deleted = 0)
        AND (o.is_canceled IS NULL OR o.is_canceled = 0)
        AND $tableExpr = ?
    ''';

    const ordersSql =
        '''
      SELECT
        o.id AS orderId,
        COALESCE(NULLIF(TRIM(o.hash_id), ''), CAST(o.id AS TEXT)) AS orderHashId,
        COALESCE(o.creation_date, '') AS creationDate,
        $tableExpr AS tableName,
        COALESCE(NULLIF(TRIM(o.customer_name), ''), 'Walk-in Customer') AS customerName,
        COALESCE(NULLIF(TRIM(o.order_type), ''), 'Dine-In') AS orderType,
        COALESCE(o.status, '') AS status,
        COALESCE(o.is_canceled, 0) AS isCanceled,
        COALESCE(o.subtotal_amount, 0) AS subtotalAmount,
        COALESCE(o.discount_amount, 0) AS discountAmount,
        COALESCE(o.tax_amount, 0) AS taxAmount,
        COALESCE(o.grand_total, 0) AS grandTotal,
        (SELECT COALESCE(SUM(oi.quantity), 0) FROM order_items oi WHERE oi.order_id = o.id) AS itemCount
      FROM orders o
      LEFT JOIN table_info ti ON ti.id = o.table_info_id
      WHERE o.creation_date >= ?
        AND o.creation_date <= ?
        AND (o.is_deleted IS NULL OR o.is_deleted = 0)
        AND (o.is_canceled IS NULL OR o.is_canceled = 0)
        AND $tableExpr = ?
      ORDER BY o.creation_date DESC, o.id DESC
      LIMIT 100
    ''';

    const topItemsSql =
        '''
      SELECT
        COALESCE(mi.name, miv.name, 'Item #' || oi.id) AS itemName,
        COALESCE(SUM(oi.quantity), 0) AS quantitySold,
        COALESCE(SUM(COALESCE(oi.quantity, 0) * COALESCE(oi.selling_price, 0)), 0) AS totalRevenue,
        COALESCE(SUM(COALESCE(oi.quantity, 0) * COALESCE(oi.cost_price, miv.cost_price, mi.cost_price, 0)), 0) AS totalCost
      FROM order_items oi
      INNER JOIN orders o ON oi.order_id = o.id
      LEFT JOIN table_info ti ON ti.id = o.table_info_id
      LEFT JOIN menu_items mi ON mi.id = COALESCE(oi.menu_item_id, oi.item_id)
      LEFT JOIN menu_item_variations miv ON miv.id = oi.selected_variation_id
      WHERE o.creation_date >= ?
        AND o.creation_date <= ?
        AND (o.is_deleted IS NULL OR o.is_deleted = 0)
        AND (o.is_canceled IS NULL OR o.is_canceled = 0)
        AND $tableExpr = ?
      GROUP BY itemName
      ORDER BY quantitySold DESC, totalRevenue DESC
      LIMIT 15
    ''';

    final vars = [
      Variable.withString(startIso),
      Variable.withString(endIso),
      Variable.withString(tableName),
    ];

    final summaryRow = await customSelect(
      summarySql,
      variables: vars,
    ).getSingleOrNull();
    final orderRows = await customSelect(ordersSql, variables: vars).get();
    final itemRows = await customSelect(topItemsSql, variables: vars).get();

    return {
      'summary': summaryRow != null
          ? Map<String, dynamic>.from(summaryRow.data)
          : <String, dynamic>{},
      'orders': orderRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
      'topItems': itemRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
    };
  }

  Future<Map<String, dynamic>> getStaffShiftDrillDown(
    int employeeId,
    String startIso,
    String endIso,
  ) async {
    const profileSql = '''
      SELECT
        id AS employeeId,
        COALESCE(NULLIF(TRIM(name), ''), 'Staff') AS employeeName,
        COALESCE(NULLIF(TRIM(position), ''), 'Staff') AS position,
        COALESCE(salary, 0) AS monthlySalary,
        COALESCE(joining_date, '') AS joiningDate,
        COALESCE(working_hours, '') AS workingHours
      FROM employees
      WHERE id = ?
    ''';

    const attendanceSummarySql = '''
      SELECT
        COALESCE(SUM(CASE WHEN COALESCE(current_status, 0) = 1 THEN 1 ELSE 0 END), 0) AS presentDays,
        COALESCE(SUM(CASE WHEN COALESCE(current_status, 0) = 2 THEN 1 ELSE 0 END), 0) AS halfDays,
        COALESCE(SUM(CASE WHEN COALESCE(current_status, 0) = 3 THEN 1 ELSE 0 END), 0) AS absentDays,
        COUNT(*) AS totalRecords
      FROM attendance
      WHERE employee_id = ?
        AND creation_date >= ?
        AND creation_date <= ?
        AND (is_deleted IS NULL OR is_deleted = 0)
    ''';

    const attendanceSql = '''
      SELECT
        COALESCE(current_status, 0) AS currentStatus,
        COALESCE(creation_date, '') AS creationDate,
        COALESCE(check_in, '') AS checkIn,
        COALESCE(check_out, '') AS checkOut,
        COALESCE(employee_working_durations, working_time_durations, '') AS workedDuration
      FROM attendance
      WHERE employee_id = ?
        AND creation_date >= ?
        AND creation_date <= ?
        AND (is_deleted IS NULL OR is_deleted = 0)
      ORDER BY creation_date DESC, id DESC
      LIMIT 200
    ''';

    const leavesSql = '''
      SELECT
        COALESCE(start_date, '') AS startDate,
        COALESCE(end_date, '') AS endDate,
        COALESCE(reason, '') AS reason,
        COALESCE(current_status, 0) AS currentStatus
      FROM leaves
      WHERE employee_id = ?
        AND DATE(start_date) <= DATE(?)
        AND DATE(COALESCE(NULLIF(TRIM(end_date), ''), start_date)) >= DATE(?)
        AND (is_deleted IS NULL OR is_deleted = 0)
      ORDER BY start_date DESC, id DESC
      LIMIT 200
    ''';

    final profileRow = await customSelect(
      profileSql,
      variables: [Variable.withInt(employeeId)],
    ).getSingleOrNull();

    final attendanceSummaryRow = await customSelect(
      attendanceSummarySql,
      variables: [
        Variable.withInt(employeeId),
        Variable.withString(startIso),
        Variable.withString(endIso),
      ],
    ).getSingleOrNull();

    final attendanceRows = await customSelect(
      attendanceSql,
      variables: [
        Variable.withInt(employeeId),
        Variable.withString(startIso),
        Variable.withString(endIso),
      ],
    ).get();

    final leaveRows = await customSelect(
      leavesSql,
      variables: [
        Variable.withInt(employeeId),
        Variable.withString(endIso),
        Variable.withString(startIso),
      ],
    ).get();

    return {
      'profile': profileRow != null
          ? Map<String, dynamic>.from(profileRow.data)
          : <String, dynamic>{},
      'attendanceSummary': attendanceSummaryRow != null
          ? Map<String, dynamic>.from(attendanceSummaryRow.data)
          : <String, dynamic>{},
      'attendanceLogs': attendanceRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
      'leaves': leaveRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
    };
  }

  Future<Map<String, dynamic>> getInventoryLedgerDrillDown({
    int? inventoryId,
    required String itemName,
    required String startIso,
    required String endIso,
  }) async {
    Map<String, dynamic> itemData = {};
    int? resolvedId = inventoryId;

    if (resolvedId != null && resolvedId > 0) {
      const byIdSql = '''
        SELECT
          inv.id,
          inv.name,
          COALESCE(inv.purchase_unit, 'unit') AS purchaseUnit,
          COALESCE(inv.current_stock, 0) AS currentStock,
          COALESCE(st.min_threshold, 5.0) AS minThreshold,
          COALESCE(st.reorder_quantity, 20.0) AS reorderQuantity,
          COALESCE(st.preferred_supplier, '') AS preferredSupplier
        FROM inventory inv
        LEFT JOIN stock_thresholds st ON st.inventory_id = inv.id
        WHERE inv.id = ?
      ''';
      final row = await customSelect(
        byIdSql,
        variables: [Variable.withInt(resolvedId)],
      ).getSingleOrNull();
      if (row != null) {
        itemData = Map<String, dynamic>.from(row.data);
      }
    } else {
      const byNameSql = '''
        SELECT
          inv.id,
          inv.name,
          COALESCE(inv.purchase_unit, 'unit') AS purchaseUnit,
          COALESCE(inv.current_stock, 0) AS currentStock,
          COALESCE(st.min_threshold, 5.0) AS minThreshold,
          COALESCE(st.reorder_quantity, 20.0) AS reorderQuantity,
          COALESCE(st.preferred_supplier, '') AS preferredSupplier
        FROM inventory inv
        LEFT JOIN stock_thresholds st ON st.inventory_id = inv.id
        WHERE LOWER(TRIM(inv.name)) = LOWER(TRIM(?))
        LIMIT 1
      ''';
      final row = await customSelect(
        byNameSql,
        variables: [Variable.withString(itemName)],
      ).getSingleOrNull();
      if (row != null) {
        itemData = Map<String, dynamic>.from(row.data);
        resolvedId = (itemData['id'] as num?)?.toInt();
      }
    }

    int activeAlertsCount = 0;
    if (resolvedId != null && resolvedId > 0) {
      const alertsSql = '''
        SELECT COUNT(*) AS cnt
        FROM stock_alerts
        WHERE inventory_id = ?
          AND status = 'active'
      ''';
      final aRow = await customSelect(
        alertsSql,
        variables: [Variable.withInt(resolvedId)],
      ).getSingleOrNull();
      activeAlertsCount = (aRow?.data['cnt'] as num?)?.toInt() ?? 0;
    }

    final purchaseSql = resolvedId != null && resolvedId > 0
        ? '''
      SELECT
        id,
        COALESCE(name, '') AS itemName,
        COALESCE(purchase_unit, 'unit') AS purchaseUnit,
        COALESCE(purchase_qty, 0) AS quantity,
        COALESCE(purchase_price, 0) AS unitPrice,
        COALESCE(purchase_date_time, created_date, '') AS date
      FROM purchase
      WHERE (inventory_id = ? OR LOWER(TRIM(name)) = LOWER(TRIM(?)))
        AND COALESCE(purchase_date_time, created_date) >= ?
        AND COALESCE(purchase_date_time, created_date) <= ?
      ORDER BY COALESCE(purchase_date_time, created_date) DESC, id DESC
      LIMIT 100
    '''
        : '''
      SELECT
        id,
        COALESCE(name, '') AS itemName,
        COALESCE(purchase_unit, 'unit') AS purchaseUnit,
        COALESCE(purchase_qty, 0) AS quantity,
        COALESCE(purchase_price, 0) AS unitPrice,
        COALESCE(purchase_date_time, created_date, '') AS date
      FROM purchase
      WHERE LOWER(TRIM(name)) = LOWER(TRIM(?))
        AND COALESCE(purchase_date_time, created_date) >= ?
        AND COALESCE(purchase_date_time, created_date) <= ?
      ORDER BY COALESCE(purchase_date_time, created_date) DESC, id DESC
      LIMIT 100
    ''';

    final adjSql = resolvedId != null && resolvedId > 0
        ? '''
      SELECT
        id,
        COALESCE(adjustment_type, 'remove') AS adjustmentType,
        COALESCE(adjusted_qty, 0) AS adjustedQty,
        COALESCE(previous_stock, 0) AS previousStock,
        COALESCE(new_stock, 0) AS newStock,
        COALESCE(reason, '') AS reason,
        COALESCE(created_date, '') AS createdDate
      FROM inventory_stock_adjustments
      WHERE (inventory_id = ? OR LOWER(TRIM(inventory_name)) = LOWER(TRIM(?)))
        AND created_date >= ?
        AND created_date <= ?
      ORDER BY created_date DESC, id DESC
      LIMIT 100
    '''
        : '''
      SELECT
        id,
        COALESCE(adjustment_type, 'remove') AS adjustmentType,
        COALESCE(adjusted_qty, 0) AS adjustedQty,
        COALESCE(previous_stock, 0) AS previousStock,
        COALESCE(new_stock, 0) AS newStock,
        COALESCE(reason, '') AS reason,
        COALESCE(created_date, '') AS createdDate
      FROM inventory_stock_adjustments
      WHERE LOWER(TRIM(inventory_name)) = LOWER(TRIM(?))
        AND created_date >= ?
        AND created_date <= ?
      ORDER BY created_date DESC, id DESC
      LIMIT 100
    ''';

    final queryVars = <Variable>[
      if (resolvedId != null && resolvedId > 0) Variable.withInt(resolvedId),
      Variable.withString(itemName),
      Variable.withString(startIso),
      Variable.withString(endIso),
    ];

    final purchaseRows = await customSelect(
      purchaseSql,
      variables: queryVars,
    ).get();
    final adjRows = await customSelect(adjSql, variables: queryVars).get();

    return {
      'item': itemData,
      'activeAlertsCount': activeAlertsCount,
      'purchases': purchaseRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
      'adjustments': adjRows
          .map((r) => Map<String, dynamic>.from(r.data))
          .toList(),
    };
  }

  Future<List<Map<String, dynamic>>> getExpenditureDrillDown({
    required String categoryName,
    String? type,
    String? period,
    String format = 'daily',
    required String startIso,
    required String endIso,
  }) async {
    final whereClauses = <String>[
      'e.date >= ?',
      'e.date <= ?',
      '(e.is_deleted IS NULL OR e.is_deleted = 0)',
      'e.category_name = ?',
    ];
    final vars = <Variable>[
      Variable.withString(startIso),
      Variable.withString(endIso),
      Variable.withString(categoryName),
    ];

    if (type != null && type.trim().isNotEmpty) {
      whereClauses.add('UPPER(e.type) = UPPER(?)');
      vars.add(Variable.withString(type.trim()));
    }

    if (period != null && period.trim().isNotEmpty) {
      whereClauses.add('''
        (CASE ?
          WHEN 'yearly' THEN SUBSTR(e.date, 1, 4)
          WHEN 'monthly' THEN SUBSTR(e.date, 1, 7)
          WHEN 'weekly' THEN STRFTIME('%Y-W%W', e.date)
          ELSE DATE(e.date)
        END) = ?
      ''');
      vars.addAll([
        Variable.withString(format),
        Variable.withString(period.trim()),
      ]);
    }

    final sql =
        '''
      SELECT
        e.id,
        COALESCE(e.type, 'EXPENSE') AS type,
        COALESCE(e.category_name, '') AS categoryName,
        COALESCE(e.amount, 0) AS amount,
        COALESCE(e.party_name, '') AS partyName,
        COALESCE(e.payment_method, '') AS paymentMethod,
        COALESCE(e.reference_type, 'MANUAL') AS referenceType,
        COALESCE(e.notes, '') AS notes,
        COALESCE(e.date, '') AS date
      FROM expenditures e
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY e.date DESC, e.id DESC
      LIMIT 100
    ''';

    final rows = await customSelect(sql, variables: vars).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Extended AI Demand Insights Queries (Dish Forecast, Combos, Waste, Prep)
  // ─────────────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getMenuItemDailyHistoryForForecast({
    required String startIso,
    required String endIso,
  }) async {
    const sql =
        '''
      SELECT
        COALESCE($_resolvedMenuItemIdExpr, ii.item_id, 0) AS itemId,
        COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name, 'Menu Item') AS itemName,
        DATE(inv.created_date) AS saleDate,
        COALESCE(SUM(ii.quantity), 0) AS totalQuantity,
        COALESCE(SUM(ii.total_price), 0) AS totalRevenue,
        COALESCE(SUM(ii.quantity * $_resolvedCostExpr), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices inv ON inv.id = ii.invoice_id
      $_resolvedItemJoins
      WHERE inv.created_date >= ?
        AND inv.created_date <= ?
        AND (inv.is_deleted IS NULL OR inv.is_deleted = 0)
        AND COALESCE(ii.quantity, 0) > 0
        AND (ii.item_name IS NOT NULL OR $_resolvedMenuItemIdExpr IS NOT NULL)
      GROUP BY
        COALESCE($_resolvedMenuItemIdExpr, ii.item_id, 0),
        COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name, 'Menu Item'),
        DATE(inv.created_date)
      ORDER BY saleDate ASC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  Future<List<Map<String, dynamic>>> getCoOrderedMenuItemPairs({
    required String startIso,
    required String endIso,
    int limit = 12,
  }) async {
    const sql =
        '''
      WITH invoice_resolved_items AS (
        SELECT
          ii.invoice_id AS invoiceId,
          COALESCE($_resolvedMenuItemIdExpr, ii.item_id, 0) AS itemId,
          COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name, 'Menu Item') AS itemName,
          SUM(ii.quantity) AS qty,
          SUM(ii.total_price) AS lineRevenue
        FROM invoice_items ii
        INNER JOIN invoices inv ON inv.id = ii.invoice_id
        $_resolvedItemJoins
        WHERE inv.created_date >= ?
          AND inv.created_date <= ?
          AND (inv.is_deleted IS NULL OR inv.is_deleted = 0)
          AND COALESCE(ii.quantity, 0) > 0
          AND (ii.item_name IS NOT NULL OR $_resolvedMenuItemIdExpr IS NOT NULL)
        GROUP BY
          ii.invoice_id,
          COALESCE($_resolvedMenuItemIdExpr, ii.item_id, 0),
          COALESCE(mi_oi.name, mi_direct.name, mi_var.name, ii.item_name, 'Menu Item')
      ),
      item_order_counts AS (
        SELECT itemId, itemName, COUNT(DISTINCT invoiceId) AS itemOrders
        FROM invoice_resolved_items
        GROUP BY itemId, itemName
      )
      SELECT
        a.itemId AS itemAId,
        a.itemName AS itemAName,
        b.itemId AS itemBId,
        b.itemName AS itemBName,
        COUNT(DISTINCT a.invoiceId) AS pairOrders,
        COALESCE(ia.itemOrders, 0) AS itemAOrders,
        COALESCE(ib.itemOrders, 0) AS itemBOrders,
        AVG(CASE WHEN a.qty > 0 THEN a.lineRevenue / a.qty ELSE 0 END) AS itemAAvgPrice,
        AVG(CASE WHEN b.qty > 0 THEN b.lineRevenue / b.qty ELSE 0 END) AS itemBAvgPrice,
        CASE WHEN a.itemId > 0 AND b.itemId > 0 AND EXISTS (
          SELECT 1
          FROM combos c
          INNER JOIN combo_items ci1 ON ci1.combo_id = c.id AND ci1.menu_item_id = a.itemId
          INNER JOIN combo_items ci2 ON ci2.combo_id = c.id AND ci2.menu_item_id = b.itemId
          WHERE c.is_active = 1
        ) THEN 1 ELSE 0 END AS alreadyInCombo
      FROM invoice_resolved_items a
      INNER JOIN invoice_resolved_items b
        ON a.invoiceId = b.invoiceId
        AND (a.itemId < b.itemId OR (a.itemId = b.itemId AND a.itemName < b.itemName))
      LEFT JOIN item_order_counts ia ON ia.itemId = a.itemId AND ia.itemName = a.itemName
      LEFT JOIN item_order_counts ib ON ib.itemId = b.itemId AND ib.itemName = b.itemName
      GROUP BY a.itemId, a.itemName, b.itemId, b.itemName, ia.itemOrders, ib.itemOrders
      HAVING COUNT(DISTINCT a.invoiceId) >= 2
      ORDER BY pairOrders DESC, COALESCE(SUM(a.lineRevenue + b.lineRevenue), 0) DESC
      LIMIT ?
    ''';
    final rows = await customSelect(
      sql,
      variables: [
        Variable.withString(startIso),
        Variable.withString(endIso),
        Variable.withInt(limit),
      ],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  Future<List<Map<String, dynamic>>> getInventoryWasteConsumption({
    required String startIso,
    required String endIso,
  }) async {
    const sql = '''
      SELECT
        inventory_id AS inventoryId,
        COALESCE(SUM(adjusted_qty), 0) AS consumedQty,
        COALESCE(SUM(
          CASE
            WHEN LOWER(COALESCE(reason, '')) LIKE '%waste%'
              OR LOWER(COALESCE(reason, '')) LIKE '%spoil%'
              OR LOWER(COALESCE(reason, '')) LIKE '%expir%'
              OR LOWER(COALESCE(reason, '')) LIKE '%damag%'
              OR LOWER(COALESCE(reason, '')) LIKE '%spill%'
              OR LOWER(COALESCE(reason, '')) LIKE '%broken%'
              OR LOWER(COALESCE(reason, '')) LIKE '%discard%'
            THEN adjusted_qty
            ELSE 0
          END
        ), 0) AS wasteQty
      FROM inventory_stock_adjustments
      WHERE created_date >= ?
        AND created_date <= ?
        AND adjustment_type = 'remove'
      GROUP BY inventory_id
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }

  Future<List<Map<String, dynamic>>> getUpcomingReservationsForForecast({
    required String startIso,
    required String endIso,
  }) async {
    const sql = '''
      SELECT
        DATE(reservation_date_time) AS dateIso,
        CAST(STRFTIME('%H', reservation_date_time) AS INTEGER) AS hourOfDay,
        COUNT(*) AS reservationCount,
        COALESCE(SUM(COALESCE(number_of_people, 1)), 0) AS totalGuests
      FROM reservations
      WHERE reservation_date_time IS NOT NULL
        AND reservation_date_time >= ?
        AND reservation_date_time <= ?
        AND (status IS NULL OR status IN (0, 1))
      GROUP BY DATE(reservation_date_time), CAST(STRFTIME('%H', reservation_date_time) AS INTEGER)
      ORDER BY dateIso ASC, hourOfDay ASC
    ''';
    final rows = await customSelect(
      sql,
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
    ).get();
    return rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
  }
}
