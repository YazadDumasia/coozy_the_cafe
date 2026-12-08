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

  // ─────────────────────────────────────────────────────────────────────────
  // Sales Trends Report (Daily, Weekly, Monthly, Yearly)
  // Aggregates invoices with CTE invoice_costs to compute exact costs and profits.
  // format can be: 'daily', 'weekly', 'monthly', or 'yearly'
  // ─────────────────────────────────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getSalesTrendsReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) async {
    const sql = '''
      WITH invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * oi.cost_price), 0) AS cost
        FROM invoice_items ii
        LEFT JOIN order_items oi ON oi.id = ii.order_item_id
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
    const sql = '''
      WITH invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * oi.cost_price), 0) AS cost
        FROM invoice_items ii
        LEFT JOIN order_items oi ON oi.id = ii.order_item_id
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
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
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
    const sql = '''
      WITH invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * oi.cost_price), 0) AS cost
        FROM invoice_items ii
        LEFT JOIN order_items oi ON oi.id = ii.order_item_id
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
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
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
  }) async {
    final sql = '''
      SELECT
        ii.item_name                          AS itemName,
        SUM(ii.quantity)                      AS totalQuantity,
        COALESCE(SUM(ii.total_price), 0)      AS totalRevenue,
        COALESCE(SUM(ii.quantity * oi.cost_price), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      LEFT JOIN  order_items oi ON oi.id = ii.order_item_id
      WHERE i.created_date >= ?
        AND i.created_date <= ?
        AND (i.is_deleted IS NULL OR i.is_deleted = 0)
      GROUP BY ii.item_name
      ORDER BY totalQuantity DESC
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
    const sql = '''
      WITH invoice_costs AS (
        SELECT
          ii.invoice_id,
          COALESCE(SUM(ii.quantity * oi.cost_price), 0) AS cost
        FROM invoice_items ii
        LEFT JOIN order_items oi ON oi.id = ii.order_item_id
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
      variables: [Variable.withString(startIso), Variable.withString(endIso)],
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
        COALESCE(SUM(ii.quantity * oi.cost_price), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      LEFT JOIN  order_items oi ON oi.id = ii.order_item_id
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
    const sql = '''
      SELECT
        ii.item_name                          AS itemName,
        SUM(ii.quantity)                      AS totalCount,
        COALESCE(SUM(ii.total_price), 0)      AS totalRevenue,
        COALESCE(SUM(ii.quantity * oi.cost_price), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      LEFT JOIN  order_items oi ON oi.id = ii.order_item_id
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
        COALESCE(st.reorder_quantity, 20.0) AS reorderQuantity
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
          WHEN 'yearly' THEN SUBSTR(p.purchase_date_time, 1, 4)
          WHEN 'monthly' THEN SUBSTR(p.purchase_date_time, 1, 7)
          WHEN 'weekly' THEN STRFTIME('%Y-W%W', p.purchase_date_time)
          ELSE DATE(p.purchase_date_time)
        END AS period,
        CASE ?
          WHEN 'weekly' THEN MIN(DATE(p.purchase_date_time, '-' || ((CAST(STRFTIME('%w', p.purchase_date_time) AS INTEGER) + 6) % 7) || ' days'))
          ELSE NULL
        END AS startDate,
        CASE ?
          WHEN 'weekly' THEN MAX(DATE(p.purchase_date_time, '+' || (6 - ((CAST(STRFTIME('%w', p.purchase_date_time) AS INTEGER) + 6) % 7)) || ' days'))
          ELSE NULL
        END AS endDate,
        COALESCE(SUM(p.purchase_qty), 0) AS totalQty,
        COALESCE(SUM(p.purchase_qty * p.purchase_price), 0) AS totalCost
      FROM purchase p
      WHERE p.purchase_date_time >= ?
        AND p.purchase_date_time <= ?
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
        COALESCE(SUM(total_cost), 0) AS sales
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
    const sql = '''
      SELECT
        mi.id AS itemId,
        mi.name AS itemName,
        COALESCE(SUM(ii.quantity), 0) AS totalQuantity,
        COALESCE(SUM(ii.total_price), 0) AS totalRevenue,
        COALESCE(SUM(ii.quantity * oi.cost_price), 0) AS totalCost
      FROM invoice_items ii
      JOIN invoices inv ON inv.id = ii.invoice_id
      LEFT JOIN order_items oi ON oi.id = ii.order_item_id
      LEFT JOIN menu_items mi ON mi.id = oi.item_id
      WHERE inv.created_date >= ? AND inv.created_date <= ?
        AND (inv.is_deleted IS NULL OR inv.is_deleted = 0)
        AND mi.id IS NOT NULL
      GROUP BY mi.id, mi.name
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
    const sql = '''
      SELECT
        COALESCE(mc.name, 'Uncategorized')            AS categoryName,
        SUM(ii.quantity)                              AS quantitySold,
        COALESCE(SUM(ii.total_price), 0)              AS totalAmount,
        COALESCE(SUM(ii.quantity * oi.cost_price), 0) AS totalCost
      FROM invoice_items ii
      INNER JOIN invoices i ON ii.invoice_id = i.id
      LEFT JOIN  order_items oi ON oi.id = ii.order_item_id
      LEFT JOIN  menu_items mi ON mi.id = oi.item_id
      LEFT JOIN  menu_categories mc ON mc.id = mi.category_id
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
}
