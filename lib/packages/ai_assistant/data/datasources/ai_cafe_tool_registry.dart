import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/business_overview.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/category_sales_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/expenditure_summary_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/inventory_stock_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/order_type_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/payment_mode_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/peak_hour_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/profit_loss_summary.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/purchase_summary_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/sales_trend_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/staff_attendance_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/top_item_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/repositories/reports_repository.dart';
import 'package:coozy_the_cafe/packages/synchronise/data/datasources/sync_local_data_source.dart';
import 'package:coozy_the_cafe/packages/synchronise/domain/repositories/sync_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/ai_chat_models.dart';
import '../../domain/services/ai_cafe_tool_executor.dart';
import 'mcp_backend_data_source.dart';

/// Read-only registry exposing 8 scoped Drift/report tools locally, plus
/// optional feature-flagged backend MCP tools for unobtainable global data and sync.
class AiCafeToolRegistry implements AiCafeToolExecutor {
  AiCafeToolRegistry({
    required this.reportsRepository,
    required this.stockAlertsDao,
    required this.ordersDao,
    required this.walkInWaitlistDao,
    required this.reservationsDao,
    required this.menuItemsDao,
    this.mcpDataSource,
    this.syncLocalDataSource,
    this.syncRepository,
    this.sharedPreferences,
  });

  final ReportsRepository reportsRepository;
  final StockAlertsDao stockAlertsDao;
  final OrdersDao ordersDao;
  final WalkInWaitlistDao walkInWaitlistDao;
  final ReservationsDao reservationsDao;
  final MenuItemsDao menuItemsDao;
  final McpBackendDataSource? mcpDataSource;
  final SyncLocalDataSource? syncLocalDataSource;
  final SyncRepository? syncRepository;
  final SharedPreferences? sharedPreferences;

  static const int _maxListItems = 15;
  static const String _prefSyncCursorKey = 'sync_delta_cursor';
  static const String _prefSyncDeviceIdKey = 'sync_device_id';

  static const List<AiToolSchema> _localToolSchemas = [
    AiToolSchema(
      name: 'get_business_overview',
      description: 'Returns today vs yesterday revenue, orders, average order value, net profit, expenses, and low-stock alert count.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    AiToolSchema(
      name: 'get_sales_and_pnl',
      description: 'Returns profit & loss summary, revenue trends, and payment method breakdown for a date range (DD-MM-YYYY).',
      parameters: {
        'type': 'object',
        'properties': {
          'start_date': {
            'type': 'string',
            'description': 'Start date DD-MM-YYYY. Defaults to 7 days ago.',
          },
          'end_date': {
            'type': 'string',
            'description': 'End date DD-MM-YYYY. Defaults to today.',
          },
          'format': {
            'type': 'string',
            'description': 'daily, weekly, monthly, or yearly.',
          },
        },
      },
    ),
    AiToolSchema(
      name: 'get_top_menu_items',
      description: 'Returns top selling menu items, category sales totals, and items currently marked sold out today.',
      parameters: {
        'type': 'object',
        'properties': {
          'start_date': {'type': 'string', 'description': 'DD-MM-YYYY'},
          'end_date': {'type': 'string', 'description': 'DD-MM-YYYY'},
          'limit': {
            'type': 'integer',
            'description': 'Max top items (1..15). Defaults to 5.',
          },
        },
      },
    ),
    AiToolSchema(
      name: 'get_peak_hours_and_order_types',
      description: 'Returns peak ordering hours and dine-in vs takeaway/delivery order breakdown for a date range.',
      parameters: {
        'type': 'object',
        'properties': {
          'start_date': {'type': 'string', 'description': 'DD-MM-YYYY'},
          'end_date': {'type': 'string', 'description': 'DD-MM-YYYY'},
        },
      },
    ),
    AiToolSchema(
      name: 'get_inventory_and_stock_alerts',
      description: 'Returns active low-stock / out-of-stock deficit alerts and current inventory stock levels.',
      parameters: {
        'type': 'object',
        'properties': {
          'only_low_stock': {
            'type': 'boolean',
            'description': 'Defaults to true to prioritize deficit items.',
          },
        },
      },
    ),
    AiToolSchema(
      name: 'get_expenditures_and_purchases',
      description: 'Returns expenses, non-order income, and purchase order summaries for a date range.',
      parameters: {
        'type': 'object',
        'properties': {
          'start_date': {'type': 'string', 'description': 'DD-MM-YYYY'},
          'end_date': {'type': 'string', 'description': 'DD-MM-YYYY'},
        },
      },
    ),
    AiToolSchema(
      name: 'get_live_operations_status',
      description: 'Returns live open/kitchen orders, current walk-in waitlist guests, and today or upcoming reservations.',
      parameters: {'type': 'object', 'properties': {}},
    ),
    AiToolSchema(
      name: 'get_staff_attendance',
      description: 'Returns staff attendance summary (present, half-day, absent counts) for a date range.',
      parameters: {
        'type': 'object',
        'properties': {
          'start_date': {'type': 'string', 'description': 'DD-MM-YYYY'},
          'end_date': {'type': 'string', 'description': 'DD-MM-YYYY'},
        },
      },
    ),
  ];

  static const List<AiToolSchema> _mcpToolSchemas = [
    AiToolSchema(
      name: 'mcp_get_global_cafe_data',
      description:
          'Queries the backend MCP server for global cross-terminal data unobtainable in local DB: overview, inventory, customers, orders, report, or sync_status.',
      parameters: {
        'type': 'object',
        'properties': {
          'topic': {
            'type': 'string',
            'description':
                'One of: overview, inventory, customers, orders, report, sync_status.',
          },
          'query': {
            'type': 'string',
            'description': 'Optional search text (customer, item, order/invoice #).',
          },
          'report_name': {
            'type': 'string',
            'description':
                'Required when topic=report (e.g. profit-loss, sales-trends, demand-insights, menu-engineering).',
          },
          'from': {'type': 'string', 'description': 'DD-MM-YYYY start date'},
          'to': {'type': 'string', 'description': 'DD-MM-YYYY end date'},
          'only_low_stock': {'type': 'boolean'},
          'only_open_orders': {'type': 'boolean'},
          'limit': {'type': 'integer'},
        },
        'required': ['topic'],
      },
    ),
    AiToolSchema(
      name: 'mcp_search_global_records',
      description:
          'Searches the global backend across menu items, categories, customers, users, and void/refund logs (ideal for looking up items or receipts spotted in an image).',
      parameters: {
        'type': 'object',
        'properties': {
          'query': {
            'type': 'string',
            'description': 'Text query to search globally.',
          },
          'scope': {
            'type': 'string',
            'description':
                'Optional: all, menu_categories, menu_items, customers, users, void_refund_logs.',
          },
          'limit': {'type': 'integer'},
        },
        'required': ['query'],
      },
    ),
    AiToolSchema(
      name: 'mcp_sync_global_state',
      description:
          'Synchronizes missing or updated global backend records into the local Flutter Drift database via MCP pull_sync_delta or full snapshot sync.',
      parameters: {
        'type': 'object',
        'properties': {
          'entity_types': {
            'type': 'string',
            'description':
                'Optional comma-separated entity types (e.g. menu_items,inventory,customers,orders,invoices).',
          },
          'full_snapshot': {
            'type': 'boolean',
            'description': 'Set true to run a full snapshot sync via SyncRepository.',
          },
        },
      },
    ),
  ];

  @override
  List<AiToolSchema> get toolSchemas {
    if (mcpDataSource?.isAvailable ?? false) {
      return [..._localToolSchemas, ..._mcpToolSchemas];
    }
    return _localToolSchemas;
  }

  @override
  Future<AiToolExecutionResult> execute(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    switch (toolName) {
      case 'get_business_overview':
        return _runBusinessOverview();
      case 'get_sales_and_pnl':
        return _runSalesAndPnl(arguments);
      case 'get_top_menu_items':
        return _runTopMenuItems(arguments);
      case 'get_peak_hours_and_order_types':
        return _runPeakHoursAndOrderTypes(arguments);
      case 'get_inventory_and_stock_alerts':
        return _runInventoryAndAlerts(arguments);
      case 'get_expenditures_and_purchases':
        return _runExpendituresAndPurchases(arguments);
      case 'get_live_operations_status':
        return _runLiveOperations();
      case 'get_staff_attendance':
        return _runStaffAttendance(arguments);
      case 'mcp_get_global_cafe_data':
        return _runMcpGlobalCafeData(arguments);
      case 'mcp_search_global_records':
        return _runMcpSearchGlobalRecords(arguments);
      case 'mcp_sync_global_state':
        return _runMcpSyncGlobalState(arguments);
      default:
        return AiToolExecutionResult(
          modelPayload: {'error': 'Unknown read-only tool: $toolName'},
          uiSummary: AiToolExecutionSummary(
            toolName: toolName,
            title: toolName,
            highlights: const ['Unknown tool requested'],
          ),
        );
    }
  }

  Future<AiToolExecutionResult> _runBusinessOverview() async {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    final todayStart = DateUtil.startOfDay(now).toIso8601String();
    final todayEnd = DateUtil.endOfDay(now).toIso8601String();
    final yestStart = DateUtil.startOfDay(yesterday).toIso8601String();
    final yestEnd = DateUtil.endOfDay(yesterday).toIso8601String();

    final res = await reportsRepository.getBusinessOverview(
      todayStartIso: todayStart,
      todayEndIso: todayEnd,
      yesterdayStartIso: yestStart,
      yesterdayEndIso: yestEnd,
    );

    return res.fold(
      (failure) => _failureResult('get_business_overview', failure.message),
      (BusinessOverview o) {
        final payload = {
          'today_revenue': o.todayRevenue,
          'today_revenue_formatted': CurrencyFormatter.format(
            value: o.todayRevenue,
          ),
          'yesterday_revenue': o.yesterdayRevenue,
          'yesterday_revenue_formatted': CurrencyFormatter.format(
            value: o.yesterdayRevenue,
          ),
          'revenue_change_pct': o.revenueChangePct,
          'today_orders': o.todayOrders,
          'yesterday_orders': o.yesterdayOrders,
          'today_aov_formatted': CurrencyFormatter.format(value: o.todayAov),
          'today_expenses_formatted': CurrencyFormatter.format(
            value: o.todayExpenses,
          ),
          'today_net_profit_formatted': CurrencyFormatter.format(
            value: o.todayNetProfit,
          ),
          'low_stock_count': o.lowStockCount,
          'out_of_stock_count': o.outOfStockCount,
        };
        return AiToolExecutionResult(
          modelPayload: payload,
          uiSummary: AiToolExecutionSummary(
            toolName: 'get_business_overview',
            title: 'Business Overview (Today)',
            metrics: [
              AiToolMetricItem(
                label: 'Today Sales',
                value: CurrencyFormatter.format(value: o.todayRevenue),
              ),
              AiToolMetricItem(
                label: 'Yesterday Sales',
                value: CurrencyFormatter.format(value: o.yesterdayRevenue),
              ),
              AiToolMetricItem(
                label: 'Today Orders',
                value: '${o.todayOrders}',
              ),
              AiToolMetricItem(
                label: 'Net Profit',
                value: CurrencyFormatter.format(value: o.todayNetProfit),
              ),
              AiToolMetricItem(
                label: 'Low Stock Alerts',
                value: '${o.lowStockCount}',
              ),
              AiToolMetricItem(
                label: 'Out of Stock',
                value: '${o.outOfStockCount}',
              ),
            ],
          ),
        );
      },
    );
  }

  Future<AiToolExecutionResult> _runSalesAndPnl(
    Map<String, dynamic> args,
  ) async {
    final range = _parseDateRange(args, defaultDaysBack: 6);
    final rawFormat = args['format'];
    final formatStr = rawFormat is String
        ? rawFormat.trim().toLowerCase()
        : null;
    final format = SalesPeriodFormat.values.firstWhere(
      (f) => f.name == formatStr,
      orElse: () => SalesPeriodFormat.daily,
    );

    final pnlRes = await reportsRepository.getProfitLossSummary(
      range.startIso,
      range.endIso,
    );
    final trendsRes = await reportsRepository.getSalesTrendsReport(
      range.startIso,
      range.endIso,
      format: format,
    );
    final paymentsRes = await reportsRepository.getPaymentModeReport(
      range.startIso,
      range.endIso,
    );

    final errors = <String>[];
    final pnl = pnlRes.fold((f) {
      errors.add('P&L query failed: ${f.message}');
      return ProfitLossSummary.empty();
    }, (v) => v);
    final trends = trendsRes.fold((f) {
      errors.add('Sales trends query failed: ${f.message}');
      return const <SalesTrendEntry>[];
    }, (v) => v);
    final payments = paymentsRes.fold((f) {
      errors.add('Payment breakdown query failed: ${f.message}');
      return const <PaymentModeEntry>[];
    }, (v) => v);

    final cappedTrends = trends.take(_maxListItems).map((t) {
      return {
        'period': t.period,
        'invoices': t.totalInvoices,
        'net_sales': CurrencyFormatter.format(value: t.netTotal),
        'profit': CurrencyFormatter.format(value: t.totalProfit),
      };
    }).toList();

    final cappedPayments = payments.take(_maxListItems).map((p) {
      return {
        'method': _sanitizeText(p.paymentMethodName),
        'count': p.transactionCount,
        'amount': CurrencyFormatter.format(value: p.totalAmount),
      };
    }).toList();

    return AiToolExecutionResult(
      modelPayload: {
        'range': range.label,
        'total_invoices': pnl.totalInvoices,
        'net_revenue': CurrencyFormatter.format(value: pnl.netRevenue),
        'gross_profit': CurrencyFormatter.format(value: pnl.grossProfit),
        'total_expenditure': CurrencyFormatter.format(
          value: pnl.totalExpenditure,
        ),
        'net_profit': CurrencyFormatter.format(value: pnl.netProfit),
        'net_margin_pct': pnl.netMarginPct,
        'trends_total_count': trends.length,
        'trends': cappedTrends,
        'payment_modes': cappedPayments,
        if (errors.isNotEmpty) 'errors': errors,
      },
      uiSummary: AiToolExecutionSummary(
        toolName: 'get_sales_and_pnl',
        title: 'Sales & P&L (${range.label})',
        metrics: [
          AiToolMetricItem(
            label: 'Net Revenue',
            value: CurrencyFormatter.format(value: pnl.netRevenue),
          ),
          AiToolMetricItem(
            label: 'Net Profit',
            value: CurrencyFormatter.format(value: pnl.netProfit),
          ),
          AiToolMetricItem(label: 'Invoices', value: '${pnl.totalInvoices}'),
          AiToolMetricItem(
            label: 'Expenses',
            value: CurrencyFormatter.format(value: pnl.totalExpenditure),
          ),
        ],
        highlights: [
          ...cappedPayments
              .take(3)
              .map((p) => '${p['method']}: ${p['amount']} (${p['count']})'),
          ...errors,
        ],
      ),
    );
  }

  Future<AiToolExecutionResult> _runTopMenuItems(
    Map<String, dynamic> args,
  ) async {
    final range = _parseDateRange(args, defaultDaysBack: 6);
    final rawLimit = args['limit'];
    final limit = (rawLimit is num ? rawLimit.toInt() : 5).clamp(
      1,
      _maxListItems,
    );

    final topRes = await reportsRepository.getTopSellingItems(
      range.startIso,
      range.endIso,
      limit: limit,
    );
    final catRes = await reportsRepository.getCategorySalesReport(
      range.startIso,
      range.endIso,
    );
    final errors = <String>[];
    final catalog = await _runListDaoSafely(
      label: 'Menu catalog query failed',
      errors: errors,
      task: menuItemsDao.getAllMenuItemsForCatalog,
    );
    final topItems = topRes.fold((f) {
      errors.add('Top selling items query failed: ${f.message}');
      return const <TopItemEntry>[];
    }, (v) => v);
    final categories = catRes.fold((f) {
      errors.add('Category sales query failed: ${f.message}');
      return const <CategorySalesEntry>[];
    }, (v) => v);

    final soldOutNames = <String>[];
    for (final entry in catalog) {
      final safeItemName = _sanitizeText(entry.item.name);
      if (entry.item.isTodayAvailable == false) {
        soldOutNames.add(safeItemName);
      } else {
        for (final v in entry.variations) {
          if (v.isTodayAvailable == false) {
            final safeVariant = _sanitizeText(v.name ?? 'Variant');
            soldOutNames.add('$safeItemName ($safeVariant)');
          }
        }
      }
    }

    return AiToolExecutionResult(
      modelPayload: {
        'range': range.label,
        'top_items': topItems.take(limit).map((i) {
          return {
            'name': _sanitizeText(i.itemName),
            'qty_sold': i.totalQuantity,
            'revenue': CurrencyFormatter.format(value: i.totalRevenue),
          };
        }).toList(),
        'categories_total_count': categories.length,
        'categories': categories.take(_maxListItems).map((c) {
          return {
            'category': _sanitizeText(c.categoryName),
            'qty': c.quantitySold,
            'revenue': CurrencyFormatter.format(value: c.totalAmount),
          };
        }).toList(),
        'sold_out_total_count': soldOutNames.length,
        'sold_out_today': soldOutNames.take(_maxListItems).toList(),
        if (errors.isNotEmpty) 'errors': errors,
      },
      uiSummary: AiToolExecutionSummary(
        toolName: 'get_top_menu_items',
        title: 'Menu & Sold-Out Status (${range.label})',
        metrics: [
          AiToolMetricItem(
            label: 'Top Items Found',
            value: '${topItems.length}',
          ),
          AiToolMetricItem(
            label: 'Sold Out Today',
            value: '${soldOutNames.length}',
          ),
        ],
        highlights: [
          ...topItems
              .take(4)
              .map(
                (i) =>
                    '${_sanitizeText(i.itemName)} • ${i.totalQuantity} sold (${CurrencyFormatter.format(value: i.totalRevenue)})',
              ),
          if (soldOutNames.isNotEmpty)
            'Sold out: ${soldOutNames.take(3).join(', ')}',
          ...errors,
        ],
      ),
    );
  }

  Future<AiToolExecutionResult> _runPeakHoursAndOrderTypes(
    Map<String, dynamic> args,
  ) async {
    final range = _parseDateRange(args, defaultDaysBack: 6);
    final peakRes = await reportsRepository.getPeakHoursReport(
      range.startIso,
      range.endIso,
    );
    final typeRes = await reportsRepository.getOrderTypeReport(
      range.startIso,
      range.endIso,
    );

    final errors = <String>[];
    final peaks = peakRes.fold((f) {
      errors.add('Peak hours query failed: ${f.message}');
      return const <PeakHourEntry>[];
    }, (v) => v);
    final types = typeRes.fold((f) {
      errors.add('Order types query failed: ${f.message}');
      return const <OrderTypeEntry>[];
    }, (v) => v);

    final sortedPeaks = [...peaks]
      ..sort((a, b) => b.orderCount.compareTo(a.orderCount));

    return AiToolExecutionResult(
      modelPayload: {
        'range': range.label,
        'peak_hours': sortedPeaks.take(_maxListItems).map((p) {
          return {
            'hour_label': _formatHour(p.hour),
            'orders': p.orderCount,
            'revenue': CurrencyFormatter.format(value: p.totalRevenue),
          };
        }).toList(),
        'order_types': types.take(_maxListItems).map((t) {
          return {
            'type': t.orderType,
            'completed': t.completedOrders,
            'canceled': t.canceledOrders,
            'revenue': CurrencyFormatter.format(value: t.totalRevenue),
          };
        }).toList(),
        if (errors.isNotEmpty) 'errors': errors,
      },
      uiSummary: AiToolExecutionSummary(
        toolName: 'get_peak_hours_and_order_types',
        title: 'Peak Hours & Order Types (${range.label})',
        metrics: [
          AiToolMetricItem(
            label: 'Busiest Hour',
            value: sortedPeaks.isNotEmpty
                ? '${_formatHour(sortedPeaks.first.hour)} (${sortedPeaks.first.orderCount})'
                : 'None',
          ),
          AiToolMetricItem(label: 'Order Types', value: '${types.length}'),
        ],
        highlights: [
          ...types
              .take(4)
              .map(
                (t) =>
                    '${t.orderType}: ${t.completedOrders} orders (${CurrencyFormatter.format(value: t.totalRevenue)})',
              ),
          ...errors,
        ],
      ),
    );
  }

  Future<AiToolExecutionResult> _runInventoryAndAlerts(
    Map<String, dynamic> args,
  ) async {
    final onlyLowStock = _parseBoolArg(args['only_low_stock'], fallback: true);
    final errors = <String>[];
    final alerts = await _runListDaoSafely(
      label: 'Stock alerts query failed',
      errors: errors,
      task: stockAlertsDao.getActiveAlerts,
    );
    final stockRes = await reportsRepository.getInventoryStockReport();
    final stockItems = stockRes.fold((f) {
      errors.add('Inventory stock query failed: ${f.message}');
      return const <InventoryStockEntry>[];
    }, (v) => v);

    final lowItems = stockItems
        .where((i) => i.isEnabled && i.currentStock <= i.minThreshold)
        .toList();
    final shownStock = onlyLowStock ? lowItems : stockItems;

    return AiToolExecutionResult(
      modelPayload: {
        'active_alerts_count': alerts.length,
        'active_alerts': alerts.take(_maxListItems).map((a) {
          return {
            'name': _sanitizeText(a.inventoryName),
            'current_stock': a.currentStock,
            'min_threshold': a.minThreshold,
            'unit': _sanitizeText(a.purchaseUnit),
            'severity': _sanitizeText(a.severity),
          };
        }).toList(),
        'inventory_items_total_count': shownStock.length,
        'inventory_items': shownStock.take(_maxListItems).map((s) {
          return {
            'name': _sanitizeText(s.name),
            'current_stock': s.currentStock,
            'min_threshold': s.minThreshold,
            'unit': _sanitizeText(s.purchaseUnit),
          };
        }).toList(),
        if (errors.isNotEmpty) 'errors': errors,
      },
      uiSummary: AiToolExecutionSummary(
        toolName: 'get_inventory_and_stock_alerts',
        title: 'Inventory & Stock Alerts',
        metrics: [
          AiToolMetricItem(label: 'Active Alerts', value: '${alerts.length}'),
          AiToolMetricItem(
            label: 'Below Threshold',
            value: '${lowItems.length}',
          ),
          AiToolMetricItem(
            label: 'Tracked Items',
            value: '${stockItems.length}',
          ),
        ],
        highlights: [
          ...alerts
              .take(4)
              .map(
                (a) =>
                    '${_sanitizeText(a.inventoryName)}: ${a.currentStock} / min ${a.minThreshold} ${_sanitizeText(a.purchaseUnit)} (${_sanitizeText(a.severity)})',
              ),
          ...errors,
        ],
      ),
    );
  }

  Future<AiToolExecutionResult> _runExpendituresAndPurchases(
    Map<String, dynamic> args,
  ) async {
    final range = _parseDateRange(args, defaultDaysBack: 6);
    final expRes = await reportsRepository.getExpenditureSummaryReport(
      range.startIso,
      range.endIso,
      format: SalesPeriodFormat.daily,
    );
    final purRes = await reportsRepository.getPurchaseSummaryReport(
      range.startIso,
      range.endIso,
      format: SalesPeriodFormat.daily,
    );

    final errors = <String>[];
    final expenditures = expRes.fold((f) {
      errors.add('Expenditure query failed: ${f.message}');
      return const <ExpenditureSummaryEntry>[];
    }, (v) => v);
    final purchases = purRes.fold((f) {
      errors.add('Purchase query failed: ${f.message}');
      return const <PurchaseSummaryEntry>[];
    }, (v) => v);

    final totalExpense = expenditures
        .where((e) => e.type.toUpperCase() == 'EXPENSE')
        .fold<double>(0.0, (sum, e) => sum + e.totalAmount);
    final totalIncome = expenditures
        .where((e) => e.type.toUpperCase() == 'INCOME')
        .fold<double>(0.0, (sum, e) => sum + e.totalAmount);
    final totalPurchases = purchases.fold<double>(
      0.0,
      (sum, p) => sum + p.totalCost,
    );

    return AiToolExecutionResult(
      modelPayload: {
        'range': range.label,
        'total_expense_formatted': CurrencyFormatter.format(
          value: totalExpense,
        ),
        'total_other_income_formatted': CurrencyFormatter.format(
          value: totalIncome,
        ),
        'total_purchases_formatted': CurrencyFormatter.format(
          value: totalPurchases,
        ),
        'expenditure_entries_count': expenditures.length,
        'expenditures': expenditures.take(_maxListItems).map((e) {
          return {
            'type': _sanitizeText(e.type),
            'category': _sanitizeText(e.categoryName),
            'amount': CurrencyFormatter.format(value: e.totalAmount),
            'count': e.transactionCount,
          };
        }).toList(),
        'purchases_count': purchases.length,
        'purchases': purchases.take(_maxListItems).map((p) {
          return {
            'item': _sanitizeText(p.itemName),
            'qty': '${p.totalQty} ${_sanitizeText(p.purchaseUnit)}',
            'cost': CurrencyFormatter.format(value: p.totalCost),
          };
        }).toList(),
        if (errors.isNotEmpty) 'errors': errors,
      },
      uiSummary: AiToolExecutionSummary(
        toolName: 'get_expenditures_and_purchases',
        title: 'Expenditures & Purchases (${range.label})',
        metrics: [
          AiToolMetricItem(
            label: 'Total Expenses',
            value: CurrencyFormatter.format(value: totalExpense),
          ),
          AiToolMetricItem(
            label: 'Purchases Cost',
            value: CurrencyFormatter.format(value: totalPurchases),
          ),
          AiToolMetricItem(
            label: 'Other Income',
            value: CurrencyFormatter.format(value: totalIncome),
          ),
        ],
        highlights: [
          ...expenditures
              .take(3)
              .map(
                (e) =>
                    '${e.categoryName} (${e.type}): ${CurrencyFormatter.format(value: e.totalAmount)}',
              ),
          ...errors,
        ],
      ),
    );
  }

  Future<AiToolExecutionResult> _runLiveOperations() async {
    final errors = <String>[];
    final allOrders = await _runListDaoSafely(
      label: 'Orders query failed',
      errors: errors,
      task: ordersDao.getAllActiveOrders,
    );
    final openOrders = allOrders.where((o) {
      if (o.order.isCanceled == true) return false;
      final status = OrderStatus.fromString(o.order.status);
      return status != OrderStatus.completed && status != OrderStatus.cancelled;
    }).toList();

    final waitlist = await _runListDaoSafely(
      label: 'Waitlist query failed',
      errors: errors,
      task: walkInWaitlistDao.getAllEntries,
    );
    final waitingGuests = waitlist.where((w) => w.status == 'waiting').toList();
    final todayReservations = await _runListDaoSafely(
      label: 'Today reservations query failed',
      errors: errors,
      task: reservationsDao.getCurrentReservations,
    );
    final upcomingReservations = await _runListDaoSafely(
      label: 'Upcoming reservations query failed',
      errors: errors,
      task: () => reservationsDao.getUpcomingReservations(
        limit: _maxListItems,
        pageNo: 1,
      ),
    );

    return AiToolExecutionResult(
      modelPayload: {
        'open_orders_count': openOrders.length,
        'open_orders': openOrders.take(_maxListItems).map((o) {
          return {
            'id': o.order.id,
            'table': _sanitizeText(
              o.order.tableNameText ?? o.order.orderType ?? 'Order',
            ),
            'status': _sanitizeText(o.order.status ?? 'placed'),
            'items_count': o.items.length,
            'total': CurrencyFormatter.format(value: o.order.grandTotal ?? 0.0),
          };
        }).toList(),
        'waiting_walk_ins_count': waitingGuests.length,
        'waiting_walk_ins': waitingGuests.take(_maxListItems).map((w) {
          return {
            'guest': _maskGuestName(w.guestName),
            'party_size': w.partySize,
            'joined_at': DateUtil.localFormat(w.joinedAt, DateUtil.timeFormat2),
          };
        }).toList(),
        'today_reservations_count': todayReservations.length,
        'upcoming_reservations_count': upcomingReservations.length,
        if (errors.isNotEmpty) 'errors': errors,
      },
      uiSummary: AiToolExecutionSummary(
        toolName: 'get_live_operations_status',
        title: 'Live Floor & Kitchen Status',
        metrics: [
          AiToolMetricItem(label: 'Open Orders', value: '${openOrders.length}'),
          AiToolMetricItem(
            label: 'Waiting Guests',
            value: '${waitingGuests.length}',
          ),
          AiToolMetricItem(
            label: 'Today Reservations',
            value: '${todayReservations.length}',
          ),
          AiToolMetricItem(
            label: 'Upcoming Reservations',
            value: '${upcomingReservations.length}',
          ),
        ],
        highlights: [
          ...openOrders
              .take(3)
              .map(
                (o) =>
                    'Order #${o.order.id} (${_sanitizeText(o.order.tableNameText ?? o.order.orderType ?? '')}) • ${_sanitizeText(o.order.status ?? 'placed')}',
              ),
          ...waitingGuests
              .take(2)
              .map(
                (w) =>
                    'Waitlist: ${_maskGuestName(w.guestName)} (party of ${w.partySize})',
              ),
          ...errors,
        ],
      ),
    );
  }

  Future<List<T>> _runListDaoSafely<T>({
    required String label,
    required List<String> errors,
    required Future<List<T>> Function() task,
  }) async {
    try {
      return await task();
    } catch (e) {
      errors.add('$label: $e');
      return const [];
    }
  }

  Future<AiToolExecutionResult> _runStaffAttendance(
    Map<String, dynamic> args,
  ) async {
    final range = _parseDateRange(args, defaultDaysBack: 6);
    final res = await reportsRepository.getStaffAttendanceReport(
      range.startIso,
      range.endIso,
    );

    return res.fold(
      (failure) => _failureResult('get_staff_attendance', failure.message),
      (List<StaffAttendanceEntry> entries) {
        final totalPresent = entries.fold<int>(
          0,
          (sum, e) => sum + e.presentDays,
        );
        final totalAbsent = entries.fold<int>(
          0,
          (sum, e) => sum + e.absentDays,
        );
        return AiToolExecutionResult(
          modelPayload: {
            'range': range.label,
            'staff_total_count': entries.length,
            'staff': entries.take(_maxListItems).map((e) {
              return {
                'name': _sanitizeText(e.employeeName),
                'position': _sanitizeText(e.position),
                'present_days': e.presentDays,
                'half_days': e.halfDays,
                'absent_days': e.absentDays,
              };
            }).toList(),
          },
          uiSummary: AiToolExecutionSummary(
            toolName: 'get_staff_attendance',
            title: 'Staff Attendance (${range.label})',
            metrics: [
              AiToolMetricItem(
                label: 'Staff Count',
                value: '${entries.length}',
              ),
              AiToolMetricItem(label: 'Present Days', value: '$totalPresent'),
              AiToolMetricItem(label: 'Absent Days', value: '$totalAbsent'),
            ],
            highlights: entries
                .take(4)
                .map(
                  (e) =>
                      '${_sanitizeText(e.employeeName)}: ${e.presentDays} present, ${e.absentDays} absent',
                )
                .toList(),
          ),
        );
      },
    );
  }

  Future<AiToolExecutionResult> _runMcpGlobalCafeData(
    Map<String, dynamic> args,
  ) async {
    final client = mcpDataSource;
    if (client == null || !client.isAvailable) {
      return _mcpFailureResult(
        'mcp_get_global_cafe_data',
        'Online MCP service is disabled or not configured.',
      );
    }

    final topic = (args['topic'] as String? ?? 'overview').trim().toLowerCase();
    final query = (args['query'] as String?)?.trim();
    final limit = (args['limit'] as num?)?.toInt();

    late final String remoteTool;
    late final Map<String, dynamic> remoteArgs;
    late final String title;

    switch (topic) {
      case 'overview':
        remoteTool = 'get_global_business_overview';
        remoteArgs = {};
        title = 'Global Business Overview (MCP)';
      case 'inventory':
        remoteTool = 'get_global_inventory_status';
        remoteArgs = {
          if (query != null && query.isNotEmpty) 'query': query,
          if (args['only_low_stock'] != null)
            'only_low_stock': _parseBoolArg(
              args['only_low_stock'],
              fallback: false,
            ),
          'limit': ?limit,
        };
        title = 'Global Inventory Status (MCP)';
      case 'customers':
        remoteTool = 'get_global_customer_loyalty';
        remoteArgs = {
          if (query != null && query.isNotEmpty) 'query': query,
          'limit': ?limit,
        };
        title = 'Global Customer Loyalty (MCP)';
      case 'orders':
        remoteTool = 'get_global_orders_and_invoices';
        remoteArgs = {
          if (query != null && query.isNotEmpty) 'query': query,
          if (args['only_open_orders'] != null)
            'only_open_orders': _parseBoolArg(
              args['only_open_orders'],
              fallback: false,
            ),
          'limit': ?limit,
        };
        title = 'Global Orders & Invoices (MCP)';
      case 'report':
        final reportName = (args['report_name'] as String? ?? 'sales-trends')
            .trim();
        remoteTool = 'query_global_report';
        remoteArgs = {
          'report_name': reportName,
          if (args['from'] is String) 'from': args['from'],
          if (args['to'] is String) 'to': args['to'],
          'limit': ?limit,
        };
        title = 'Global Report: $reportName (MCP)';
      case 'sync_status':
        remoteTool = 'get_global_sync_status';
        final deviceId = sharedPreferences?.getString(_prefSyncDeviceIdKey);
        remoteArgs = {
          if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
        };
        title = 'Global Sync Status (MCP)';
      default:
        return _mcpFailureResult(
          'mcp_get_global_cafe_data',
          'Unsupported MCP topic `$topic`.',
        );
    }

    try {
      final payload = await client.callTool(remoteTool, remoteArgs);
      final metrics = <AiToolMetricItem>[];
      final highlights = <String>[];

      if (topic == 'overview') {
        final rev = payload['today_revenue'];
        final orders = payload['today_orders'];
        final profit = payload['today_net_profit'];
        if (rev != null) {
          metrics.add(AiToolMetricItem(label: 'Global Today Sales', value: '$rev'));
        }
        if (orders != null) {
          metrics.add(AiToolMetricItem(label: 'Global Orders', value: '$orders'));
        }
        if (profit != null) {
          metrics.add(AiToolMetricItem(label: 'Global Net Profit', value: '$profit'));
        }
      } else if (topic == 'inventory') {
        metrics.add(
          AiToolMetricItem(
            label: 'Matched Items',
            value: '${payload['items_count'] ?? 0}',
          ),
        );
        metrics.add(
          AiToolMetricItem(
            label: 'Active Alerts',
            value: '${payload['active_alerts_count'] ?? 0}',
          ),
        );
      } else if (topic == 'customers') {
        metrics.add(
          AiToolMetricItem(
            label: 'Customers',
            value: '${payload['count'] ?? 0}',
          ),
        );
      } else if (topic == 'orders') {
        metrics.add(
          AiToolMetricItem(
            label: 'Orders',
            value: '${payload['orders_count'] ?? 0}',
          ),
        );
        metrics.add(
          AiToolMetricItem(
            label: 'Invoices',
            value: '${payload['invoices_count'] ?? 0}',
          ),
        );
      } else if (topic == 'sync_status') {
        metrics.add(
          AiToolMetricItem(
            label: 'Open Conflicts',
            value: '${payload['open_conflicts_count'] ?? 0}',
          ),
        );
        metrics.add(
          AiToolMetricItem(
            label: 'Tombstones',
            value: '${payload['total_tombstones'] ?? 0}',
          ),
        );
      }

      if (metrics.isEmpty) {
        highlights.add('Retrieved global $topic data from backend MCP.');
      }

      return AiToolExecutionResult(
        modelPayload: payload,
        uiSummary: AiToolExecutionSummary(
          toolName: 'mcp_get_global_cafe_data',
          title: title,
          metrics: metrics,
          highlights: highlights,
          isRemoteMcp: true,
        ),
      );
    } catch (e) {
      return _mcpFailureResult('mcp_get_global_cafe_data', e.toString());
    }
  }

  Future<AiToolExecutionResult> _runMcpSearchGlobalRecords(
    Map<String, dynamic> args,
  ) async {
    final client = mcpDataSource;
    if (client == null || !client.isAvailable) {
      return _mcpFailureResult(
        'mcp_search_global_records',
        'Online MCP service is disabled or not configured.',
      );
    }

    final query = (args['query'] as String? ?? '').trim();
    if (query.isEmpty) {
      return _mcpFailureResult(
        'mcp_search_global_records',
        'Search query cannot be empty.',
      );
    }

    try {
      final payload = await client.callTool('search_global_records', {
        'query': query,
        if (args['scope'] is String) 'scope': args['scope'],
        if (args['limit'] is num) 'limit': (args['limit'] as num).toInt(),
      });
      final count = payload['count'] ?? 0;
      final suggestions = payload['suggestions'] as List<dynamic>? ?? const [];
      final highlights = suggestions
          .whereType<Map<String, dynamic>>()
          .take(4)
          .map(
            (item) =>
                '${item['label'] ?? ''} (${item['resource'] ?? 'record'})',
          )
          .where((s) => s.trim().isNotEmpty)
          .toList();

      return AiToolExecutionResult(
        modelPayload: payload,
        uiSummary: AiToolExecutionSummary(
          toolName: 'mcp_search_global_records',
          title: 'Global Search: "$query"',
          metrics: [AiToolMetricItem(label: 'Matches', value: '$count')],
          highlights: highlights,
          isRemoteMcp: true,
        ),
      );
    } catch (e) {
      return _mcpFailureResult('mcp_search_global_records', e.toString());
    }
  }

  Future<AiToolExecutionResult> _runMcpSyncGlobalState(
    Map<String, dynamic> args,
  ) async {
    final client = mcpDataSource;
    if (client == null || !client.isAvailable) {
      return _mcpFailureResult(
        'mcp_sync_global_state',
        'Online MCP service is disabled or not configured.',
      );
    }

    final fullSnapshot = _parseBoolArg(args['full_snapshot'], fallback: false);
    if (fullSnapshot && syncRepository != null) {
      final res = await syncRepository!.performFullSnapshotSync();
      return res.fold(
        (failure) =>
            _mcpFailureResult('mcp_sync_global_state', failure.message),
        (syncRes) => AiToolExecutionResult(
          modelPayload: {
            'mode': 'full_snapshot',
            'processed_count': syncRes.processedCount,
            'message': syncRes.message,
          },
          uiSummary: AiToolExecutionSummary(
            toolName: 'mcp_sync_global_state',
            title: 'Global Snapshot Synced (MCP)',
            metrics: [
              AiToolMetricItem(
                label: 'Synced Records',
                value: '${syncRes.processedCount}',
              ),
            ],
            highlights: [syncRes.message],
            isRemoteMcp: true,
          ),
        ),
      );
    }

    try {
      final cursor = sharedPreferences?.getString(_prefSyncCursorKey);
      final deviceId = sharedPreferences?.getString(_prefSyncDeviceIdKey);
      final delta = await client.callTool('pull_sync_delta', {
        if (args['entity_types'] is String)
          'entity_types': args['entity_types'],
        if (cursor != null && cursor.isNotEmpty) 'since_cursor': cursor,
        if (deviceId != null && deviceId.isNotEmpty) 'device_id': deviceId,
        'limit': 150,
      });

      final items = (delta['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      final tombstones = (delta['tombstones'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

      int importedCount = 0;
      if (items.isNotEmpty && syncLocalDataSource != null) {
        final grouped = <String, List<Map<String, dynamic>>>{};
        for (final entry in items) {
          final entityType = entry['entity_type'] as String?;
          final payload = entry['payload'];
          if (entityType != null && payload is Map<String, dynamic>) {
            grouped.putIfAbsent(entityType, () => []).add(payload);
          }
        }
        if (grouped.isNotEmpty) {
          importedCount = await syncLocalDataSource!.ingestSnapshot(grouped);
        }
      }

      final nextCursor = delta['cursor'] as String?;
      if (nextCursor != null && nextCursor.isNotEmpty) {
        await sharedPreferences?.setString(_prefSyncCursorKey, nextCursor);
      }

      return AiToolExecutionResult(
        modelPayload: {
          'mode': 'mcp_delta',
          'pulled_items': items.length,
          'imported_records': importedCount,
          'tombstones_count': tombstones.length,
          'has_more': delta['has_more'] ?? false,
          'cursor': nextCursor,
        },
        uiSummary: AiToolExecutionSummary(
          toolName: 'mcp_sync_global_state',
          title: 'Global Delta Synced (MCP)',
          metrics: [
            AiToolMetricItem(label: 'Pulled', value: '${items.length}'),
            AiToolMetricItem(label: 'Merged Local', value: '$importedCount'),
            AiToolMetricItem(
              label: 'Deletions',
              value: '${tombstones.length}',
            ),
          ],
          isRemoteMcp: true,
        ),
      );
    } catch (e) {
      return _mcpFailureResult('mcp_sync_global_state', e.toString());
    }
  }

  AiToolExecutionResult _mcpFailureResult(String toolName, String message) {
    return AiToolExecutionResult(
      modelPayload: {'error': message},
      uiSummary: AiToolExecutionSummary(
        toolName: toolName,
        title: toolName,
        highlights: [message],
        isRemoteMcp: true,
      ),
    );
  }

  AiToolExecutionResult _failureResult(String toolName, String message) {
    return AiToolExecutionResult(
      modelPayload: {'error': message},
      uiSummary: AiToolExecutionSummary(
        toolName: toolName,
        title: toolName,
        highlights: [message],
      ),
    );
  }

  bool _parseBoolArg(dynamic raw, {required bool fallback}) {
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    if (raw is String) {
      final lower = raw.trim().toLowerCase();
      if (lower == 'true' || lower == '1' || lower == 'yes') return true;
      if (lower == 'false' || lower == '0' || lower == 'no') return false;
    }
    return fallback;
  }

  ({String startIso, String endIso, String label}) _parseDateRange(
    Map<String, dynamic> args, {
    required int defaultDaysBack,
  }) {
    final now = DateTime.now();
    final rawStartVal = args['start_date'];
    final rawEndVal = args['end_date'];
    final rawStart = rawStartVal is String ? rawStartVal.trim() : null;
    final rawEnd = rawEndVal is String ? rawEndVal.trim() : null;
    final parsedStart = rawStart != null ? DateTime.tryParse(rawStart) : null;
    final parsedEnd = rawEnd != null ? DateTime.tryParse(rawEnd) : null;

    final startDate =
        parsedStart ?? now.subtract(Duration(days: defaultDaysBack));
    final endDate = parsedEnd ?? now;
    final orderedStart = startDate.isAfter(endDate) ? endDate : startDate;
    final orderedEnd = endDate.isBefore(startDate) ? startDate : endDate;

    return (
      startIso: DateUtil.startOfDay(orderedStart).toIso8601String(),
      endIso: DateUtil.endOfDay(orderedEnd).toIso8601String(),
      label:
          '${DateUtil.formatDateLabel(orderedStart)} to ${DateUtil.formatDateLabel(orderedEnd)}',
    );
  }

  String _formatHour(int hourOfDay) {
    final normalized = hourOfDay.clamp(0, 23);
    final hour12 = normalized % 12 == 0 ? 12 : normalized % 12;
    final suffix = normalized < 12 ? 'AM' : 'PM';
    return '$hour12:00 $suffix';
  }

  static String _sanitizeText(String? raw, {int maxLen = 64}) {
    if (raw == null) return '';
    final compact = raw
        .replaceAll(RegExp(r'[\r\n\x00-\x1F\x7F]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (compact.length <= maxLen) return compact;
    return '${compact.substring(0, maxLen)}...';
  }

  static String _maskGuestName(String? raw) {
    final clean = _sanitizeText(raw, maxLen: 40);
    if (clean.isEmpty) return 'Guest';
    return clean
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w.length <= 1 ? '*' : '${w[0]}***')
        .join(' ');
  }
}
