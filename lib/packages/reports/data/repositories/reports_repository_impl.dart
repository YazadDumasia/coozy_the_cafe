import '../../domain/entities/daily_sales_entry.dart';
import '../../domain/entities/sales_trend_entry.dart';
import '../../domain/entities/menu_item_sales_entry.dart';
import '../../domain/entities/monthly_sales_entry.dart';
import '../../domain/entities/top_item_entry.dart';
import '../../domain/entities/payment_mode_entry.dart';
import '../../domain/entities/sales_dashboard.dart';
import '../../domain/entities/inventory_stock_entry.dart';
import '../../domain/entities/purchase_summary_entry.dart';
import '../../domain/entities/expenditure_summary_entry.dart';
import '../../domain/entities/stock_adjustment_entry.dart';
import '../../domain/entities/demand_insights.dart';
import '../../domain/entities/business_overview.dart';
import '../../domain/entities/profit_loss_summary.dart';
import '../../domain/entities/menu_engineering_entry.dart';
import '../../domain/entities/peak_hour_entry.dart';
import '../../domain/entities/category_sales_entry.dart';
import '../../domain/entities/order_type_entry.dart';
import '../../domain/entities/customer_insight_entry.dart';
import '../../domain/entities/table_performance_entry.dart';
import '../../domain/entities/discount_tax_entry.dart';
import '../../domain/entities/staff_attendance_entry.dart';
import '../../domain/utils/offline_forecasting_engine.dart';
import '../../domain/repositories/reports_repository.dart';
import '../datasources/reports_local_data_source.dart';

class ReportsRepositoryImpl implements ReportsRepository {
  ReportsRepositoryImpl({required this.localDataSource});
  final ReportsLocalDataSource localDataSource;

  @override
  Future<List<SalesTrendEntry>> getSalesTrendsReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async {
    final maps = await localDataSource.getSalesTrendsReport(
      startIso,
      endIso,
      format: format.sqlFormat,
    );
    return maps.map(SalesTrendEntry.fromMap).toList();
  }

  @override
  Future<List<DailySalesEntry>> getDailySalesSummary(
    String startIso,
    String endIso,
  ) async {
    final maps = await localDataSource.getDailySalesSummary(startIso, endIso);
    return maps.map(DailySalesEntry.fromMap).toList();
  }

  @override
  Future<List<MonthlySalesEntry>> getMonthlySalesSummary(
    String startIso,
    String endIso,
  ) async {
    final maps = await localDataSource.getMonthlySalesSummary(startIso, endIso);
    return maps.map(MonthlySalesEntry.fromMap).toList();
  }

  @override
  Future<List<TopItemEntry>> getTopSellingItems(
    String startIso,
    String endIso, {
    int limit = 10,
  }) async {
    final maps = await localDataSource.getTopSellingItems(
      startIso,
      endIso,
      limit: limit,
    );
    return maps.map(TopItemEntry.fromMap).toList();
  }

  @override
  Future<List<PaymentModeEntry>> getPaymentModeReport(
    String startIso,
    String endIso,
  ) async {
    final maps = await localDataSource.getPaymentModeReport(startIso, endIso);
    return maps.map(PaymentModeEntry.fromMap).toList();
  }

  @override
  Future<SalesDashboard> getSalesDashboard(
    String startIso,
    String endIso,
  ) async {
    final map = await localDataSource.getSalesDashboard(startIso, endIso);
    if (map.isEmpty) return SalesDashboard.empty();
    return SalesDashboard.fromMap(map);
  }

  @override
  Future<List<MenuItemSalesEntry>> getMenuItemSalesReport(
    String startIso,
    String endIso, {
    String? itemName,
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async {
    final maps = await localDataSource.getMenuItemSalesReport(
      startIso,
      endIso,
      itemName: itemName,
      format: format.sqlFormat,
    );
    return maps.map(MenuItemSalesEntry.fromMap).toList();
  }

  @override
  Future<List<InventoryStockEntry>> getInventoryStockReport() async {
    final maps = await localDataSource.getInventoryStockReport();
    return maps.map(InventoryStockEntry.fromMap).toList();
  }

  @override
  Future<List<PurchaseSummaryEntry>> getPurchaseSummaryReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async {
    final maps = await localDataSource.getPurchaseSummaryReport(
      startIso,
      endIso,
      format: format.sqlFormat,
    );
    return maps.map(PurchaseSummaryEntry.fromMap).toList();
  }

  @override
  Future<List<ExpenditureSummaryEntry>> getExpenditureSummaryReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async {
    final maps = await localDataSource.getExpenditureSummaryReport(
      startIso,
      endIso,
      format: format.sqlFormat,
    );
    return maps.map(ExpenditureSummaryEntry.fromMap).toList();
  }

  @override
  Future<List<StockAdjustmentEntry>> getStockAdjustmentsReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async {
    final maps = await localDataSource.getStockAdjustmentsReport(
      startIso,
      endIso,
      format: format.sqlFormat,
    );
    return maps.map(StockAdjustmentEntry.fromMap).toList();
  }

  @override
  Future<AiDemandInsights> getAiDemandInsights({
    required String startIso,
    required String endIso,
  }) async {
    const engine = OfflineForecastingEngine();

    // 1. Fetch historical sales & orders for trend forecasting
    final salesHistory = await localDataSource.getDailySalesHistoryForForecast(
      startIso: startIso,
      endIso: endIso,
    );

    // 2. Fetch hourly orders distribution
    final hourlyDistribution = await localDataSource.getHourlyOrderDistribution(
      startIso: startIso,
      endIso: endIso,
    );

    // 3. Fetch current inventory & consumption rates
    final currentInventory = await localDataSource.getInventoryStockReport();
    final recentConsumption = await localDataSource
        .getRecentInventoryConsumption(startIso: startIso, endIso: endIso);

    // 4. Fetch menu engineering popularity vs margin raw data
    final menuRawData = await localDataSource.getMenuEngineeringRawData(
      startIso: startIso,
      endIso: endIso,
    );

    // Compute forecasting & predictions
    final salesForecasts = engine.predictSales(salesHistory, forecastDays: 7);
    final hourlyDemands = engine.analyzeHourlyDemand(hourlyDistribution);
    final depletionForecasts = engine.forecastDepletion(
      currentInventory: currentInventory,
      recentConsumption: recentConsumption,
    );
    final menuMatrix = engine.computeMenuEngineering(menuRawData);

    final expectedTomorrow = salesForecasts.isNotEmpty
        ? salesForecasts.first.predictedSales
        : 0.0;

    double growthTrend = 0.0;
    if (salesHistory.length >= 2) {
      final firstHalf = salesHistory.take(salesHistory.length ~/ 2);
      final secondHalf = salesHistory.skip(salesHistory.length ~/ 2);
      final firstAvg =
          firstHalf.fold<double>(
            0.0,
            (acc, el) => acc + (el['sales'] as num).toDouble(),
          ) /
          firstHalf.length;
      final secondAvg =
          secondHalf.fold<double>(
            0.0,
            (acc, el) => acc + (el['sales'] as num).toDouble(),
          ) /
          secondHalf.length;
      if (firstAvg > 0) {
        growthTrend = ((secondAvg - firstAvg) / firstAvg) * 100;
      }
    }

    return AiDemandInsights(
      salesForecasts: salesForecasts,
      hourlyDemands: hourlyDemands,
      depletionForecasts: depletionForecasts,
      menuMatrixItems: menuMatrix,
      expectedTomorrowSales: double.parse(expectedTomorrow.toStringAsFixed(2)),
      growthTrendPercentage: double.parse(growthTrend.toStringAsFixed(1)),
    );
  }

  @override
  Future<BusinessOverview> getBusinessOverview({
    required String todayStartIso,
    required String todayEndIso,
    required String yesterdayStartIso,
    required String yesterdayEndIso,
  }) async {
    final results = await Future.wait([
      localDataSource.getSalesDashboard(todayStartIso, todayEndIso),
      localDataSource.getSalesDashboard(yesterdayStartIso, yesterdayEndIso),
      localDataSource.getExpenditureSummaryReport(todayStartIso, todayEndIso),
      localDataSource.getInventoryStockReport(),
    ]);

    final todayDash = SalesDashboard.fromMap(
      results[0] as Map<String, dynamic>,
    );
    final yesterdayDash = SalesDashboard.fromMap(
      results[1] as Map<String, dynamic>,
    );
    final expMaps = results[2] as List<Map<String, dynamic>>;
    final stockMaps = results[3] as List<Map<String, dynamic>>;

    double todayExpenses = 0.0;
    double todayOtherIncome = 0.0;
    for (final m in expMaps) {
      final amount = (m['totalAmount'] as num?)?.toDouble() ?? 0.0;
      final type = (m['type'] as String? ?? 'EXPENSE').toUpperCase();
      if (type == 'INCOME') {
        todayOtherIncome += amount;
      } else {
        todayExpenses += amount;
      }
    }

    final todayNetProfit =
        todayDash.totalProfit + todayOtherIncome - todayExpenses;
    final totalInflow = todayDash.netTotal + todayOtherIncome;
    final todayNetMarginPct = totalInflow > 0
        ? (todayNetProfit / totalInflow) * 100
        : null;

    int lowStockCount = 0;
    int outOfStockCount = 0;
    for (final s in stockMaps) {
      final qty = (s['currentStock'] as num?)?.toDouble() ?? 0.0;
      final minQty = (s['minThreshold'] as num?)?.toDouble() ?? 5.0;
      if (qty <= 0) {
        outOfStockCount++;
      } else if (minQty > 0 && qty <= minQty) {
        lowStockCount++;
      }
    }

    double? pctChange(double current, double previous) {
      if (previous <= 0) return current > 0 ? 100.0 : null;
      return ((current - previous) / previous) * 100;
    }

    return BusinessOverview(
      todayRevenue: todayDash.netTotal,
      yesterdayRevenue: yesterdayDash.netTotal,
      revenueChangePct: pctChange(todayDash.netTotal, yesterdayDash.netTotal),
      todayOrders: todayDash.totalInvoices,
      yesterdayOrders: yesterdayDash.totalInvoices,
      ordersChangePct: pctChange(
        todayDash.totalInvoices.toDouble(),
        yesterdayDash.totalInvoices.toDouble(),
      ),
      todayAov: todayDash.averageOrderValue,
      yesterdayAov: yesterdayDash.averageOrderValue,
      aovChangePct: pctChange(
        todayDash.averageOrderValue,
        yesterdayDash.averageOrderValue,
      ),
      todayOtherIncome: todayOtherIncome,
      todayExpenses: todayExpenses,
      todayNetProfit: todayNetProfit,
      todayNetMarginPct: todayNetMarginPct,
      lowStockCount: lowStockCount,
      outOfStockCount: outOfStockCount,
    );
  }

  @override
  Future<ProfitLossSummary> getProfitLossSummary(
    String startIso,
    String endIso,
  ) async {
    final results = await Future.wait([
      localDataSource.getSalesDashboard(startIso, endIso),
      localDataSource.getPurchaseSummaryReport(startIso, endIso),
      localDataSource.getExpenditureSummaryReport(startIso, endIso),
    ]);

    final dash = SalesDashboard.fromMap(results[0] as Map<String, dynamic>);
    final purchaseMaps = results[1] as List<Map<String, dynamic>>;
    final expMaps = results[2] as List<Map<String, dynamic>>;

    final totalPurchases = purchaseMaps.fold<double>(
      0.0,
      (sum, m) => sum + ((m['totalCost'] as num?)?.toDouble() ?? 0.0),
    );
    double totalExpenditure = 0.0;
    double otherIncome = 0.0;
    for (final m in expMaps) {
      final amount = (m['totalAmount'] as num?)?.toDouble() ?? 0.0;
      final type = (m['type'] as String? ?? 'EXPENSE').toUpperCase();
      if (type == 'INCOME') {
        otherIncome += amount;
      } else {
        totalExpenditure += amount;
      }
    }

    final grossProfit = dash.netTotal - dash.totalCost;
    final grossMarginPct = dash.netTotal > 0
        ? (grossProfit / dash.netTotal) * 100
        : null;
    final netProfit = grossProfit + otherIncome - totalExpenditure;
    final totalInflow = dash.netTotal + otherIncome;
    final netMarginPct = totalInflow > 0
        ? (netProfit / totalInflow) * 100
        : null;

    return ProfitLossSummary(
      totalInvoices: dash.totalInvoices,
      grossSales: dash.totalSales,
      totalDiscount: dash.totalDiscount,
      totalTax: dash.totalTax,
      netRevenue: dash.netTotal,
      totalCogs: dash.totalCost,
      grossProfit: grossProfit,
      grossMarginPct: grossMarginPct,
      otherIncome: otherIncome,
      totalPurchases: totalPurchases,
      totalExpenditure: totalExpenditure,
      netProfit: netProfit,
      netMarginPct: netMarginPct,
    );
  }

  @override
  Future<List<MenuEngineeringEntry>> getMenuEngineeringReport(
    String startIso,
    String endIso,
  ) async {
    final raw = await localDataSource.getMenuEngineeringRawData(
      startIso: startIso,
      endIso: endIso,
    );
    if (raw.isEmpty) return [];

    final parsed = raw.map((m) {
      final name = (m['itemName'] as String?) ?? 'Unknown';
      final qty = (m['totalQuantity'] as num?)?.toInt() ?? 0;
      final revenue = (m['totalRevenue'] as num?)?.toDouble() ?? 0.0;
      final cost = (m['totalCost'] as num?)?.toDouble() ?? 0.0;
      final profit = revenue - cost;
      final marginPct = revenue > 0 ? (profit / revenue) * 100 : 0.0;
      return (
        name: name,
        qty: qty,
        revenue: revenue,
        cost: cost,
        profit: profit,
        marginPct: marginPct,
      );
    }).toList();

    final avgQty = parsed.fold<int>(0, (s, e) => s + e.qty) / parsed.length;
    final avgMargin =
        parsed.fold<double>(0.0, (s, e) => s + e.marginPct) / parsed.length;

    return parsed.map((e) {
      final highPop = e.qty >= avgQty;
      final highMargin = e.marginPct >= avgMargin;
      final MenuQuadrant quadrant;
      if (highPop && highMargin) {
        quadrant = MenuQuadrant.star;
      } else if (highPop && !highMargin) {
        quadrant = MenuQuadrant.plowhorse;
      } else if (!highPop && highMargin) {
        quadrant = MenuQuadrant.puzzle;
      } else {
        quadrant = MenuQuadrant.dog;
      }
      return MenuEngineeringEntry(
        itemName: e.name,
        quantitySold: e.qty,
        revenue: e.revenue,
        cost: e.cost,
        profit: e.profit,
        profitMarginPct: e.marginPct,
        quadrant: quadrant,
      );
    }).toList();
  }

  @override
  Future<List<PeakHourEntry>> getPeakHoursReport(
    String startIso,
    String endIso,
  ) async {
    final raw = await localDataSource.getHourlyOrderDistribution(
      startIso: startIso,
      endIso: endIso,
    );
    return raw.map((m) {
      final hour = (m['hour'] as num?)?.toInt() ?? 0;
      final count = (m['orders'] as num?)?.toInt() ?? 0;
      final revenue = (m['sales'] as num?)?.toDouble() ?? 0.0;
      final aov = count > 0 ? revenue / count : 0.0;
      return PeakHourEntry(
        hour: hour,
        orderCount: count,
        totalRevenue: revenue,
        averageOrderValue: aov,
      );
    }).toList()..sort((a, b) => a.hour.compareTo(b.hour));
  }

  @override
  Future<List<CategorySalesEntry>> getCategorySalesReport(
    String startIso,
    String endIso,
  ) async {
    final maps = await localDataSource.getCategorySalesReport(startIso, endIso);
    return maps.map(CategorySalesEntry.fromMap).toList();
  }

  @override
  Future<List<OrderTypeEntry>> getOrderTypeReport(
    String startIso,
    String endIso,
  ) async {
    final maps = await localDataSource.getOrderTypeReport(startIso, endIso);
    return maps.map(OrderTypeEntry.fromMap).toList();
  }

  @override
  Future<List<CustomerInsightEntry>> getCustomerInsightsReport(
    String startIso,
    String endIso,
  ) async {
    final maps = await localDataSource.getCustomerInsightsReport(
      startIso,
      endIso,
    );
    return maps.map(CustomerInsightEntry.fromMap).toList();
  }

  @override
  Future<List<TablePerformanceEntry>> getTablePerformanceReport(
    String startIso,
    String endIso,
  ) async {
    final maps = await localDataSource.getTablePerformanceReport(
      startIso,
      endIso,
    );
    return maps.map(TablePerformanceEntry.fromMap).toList();
  }

  @override
  Future<List<DiscountTaxEntry>> getDiscountAndTaxReport(
    String startIso,
    String endIso,
  ) async {
    final maps = await localDataSource.getDiscountAndTaxReport(
      startIso,
      endIso,
    );
    return maps.map(DiscountTaxEntry.fromMap).toList();
  }

  @override
  Future<List<StaffAttendanceEntry>> getStaffAttendanceReport(
    String startIso,
    String endIso,
  ) async {
    final maps = await localDataSource.getStaffAttendanceReport(
      startIso,
      endIso,
    );
    return maps.map(StaffAttendanceEntry.fromMap).toList();
  }
}
