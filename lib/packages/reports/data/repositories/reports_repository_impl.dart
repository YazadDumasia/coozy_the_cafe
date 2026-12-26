import 'package:dartz/dartz.dart';
import 'package:flutter/foundation.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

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
import '../../domain/entities/report_drill_down.dart';
import '../../domain/entities/staff_attendance_entry.dart';
import '../../domain/utils/offline_forecasting_engine.dart';
import '../../domain/repositories/reports_repository.dart';
import '../datasources/reports_local_data_source.dart';

class _AiForecastPayload {
  const _AiForecastPayload({
    required this.salesHistory,
    required this.hourlyDistribution,
    required this.currentInventory,
    required this.recentConsumption,
    required this.menuRawData,
    required this.menuItemDailyHistory,
    required this.coOrderedPairs,
    required this.upcomingReservations,
    required this.daysAnalyzed,
    required this.analysisEndIso,
    required this.anchorTodayIso,
  });

  final List<Map<String, dynamic>> salesHistory;
  final List<Map<String, dynamic>> hourlyDistribution;
  final List<Map<String, dynamic>> currentInventory;
  final List<Map<String, dynamic>> recentConsumption;
  final List<Map<String, dynamic>> menuRawData;
  final List<Map<String, dynamic>> menuItemDailyHistory;
  final List<Map<String, dynamic>> coOrderedPairs;
  final List<Map<String, dynamic>> upcomingReservations;
  final int daysAnalyzed;
  final String analysisEndIso;
  final String anchorTodayIso;
}

AiDemandInsights _computeAiDemandInsights(_AiForecastPayload payload) {
  const engine = OfflineForecastingEngine();
  final analysisEnd = DateTime.tryParse(payload.analysisEndIso);
  final anchorToday = DateTime.tryParse(payload.anchorTodayIso);

  final forecastOutput = engine.predictSalesWithPatterns(
    payload.salesHistory,
    forecastDays: 7,
    analysisEndDate: analysisEnd,
    anchorToday: anchorToday,
  );
  final salesForecasts = forecastOutput.forecasts;
  final hourlyDemands = engine.analyzeHourlyDemand(payload.hourlyDistribution);
  final depletionForecasts = engine.forecastDepletion(
    currentInventory: payload.currentInventory,
    recentConsumption: payload.recentConsumption,
    daysAnalyzed: payload.daysAnalyzed,
  );
  final menuMatrix = engine.computeMenuEngineering(payload.menuRawData);
  final reorderRecommendations = engine.buildReorderRecommendations(
    depletionForecasts,
    coverageDays: 7,
  );
  final dishForecasts = engine.predictDishDemand(
    menuItemDailyHistory: payload.menuItemDailyHistory,
    menuMatrixItems: menuMatrix,
    salesForecasts: salesForecasts,
    weekdayPatterns: forecastOutput.weekdayPatterns,
    daysAnalyzed: payload.daysAnalyzed,
    anchorToday: anchorToday,
  );
  final upcomingReservations = engine.buildReservationPrepWindows(
    payload.upcomingReservations,
  );
  final comboOpportunities = engine.buildComboOpportunities(
    payload.coOrderedPairs,
  );
  final briefSignals = engine.buildBriefSignals(
    salesForecasts: salesForecasts,
    growthTrendPercentage: forecastOutput.growthTrendPercentage,
    hourlyDemands: hourlyDemands,
    depletionForecasts: depletionForecasts,
    reorderRecommendations: reorderRecommendations,
    upcomingReservations: upcomingReservations,
    comboOpportunities: comboOpportunities,
    menuMatrixItems: menuMatrix,
  );

  final expectedTomorrow = salesForecasts.isNotEmpty
      ? salesForecasts.first.predictedSales
      : 0.0;
  final predictedTomorrowOrders = salesForecasts.isNotEmpty
      ? salesForecasts.first.predictedOrders
      : 0;
  final sevenDayRevenue = salesForecasts.fold<double>(
    0.0,
    (s, p) => s + p.predictedSales,
  );
  final sevenDayOrders = salesForecasts.fold<int>(
    0,
    (s, p) => s + p.predictedOrders,
  );

  return AiDemandInsights(
    salesForecasts: salesForecasts,
    hourlyDemands: hourlyDemands,
    depletionForecasts: depletionForecasts,
    menuMatrixItems: menuMatrix,
    expectedTomorrowSales: double.parse(expectedTomorrow.toStringAsFixed(2)),
    growthTrendPercentage: forecastOutput.growthTrendPercentage,
    hasSalesHistory: salesForecasts.isNotEmpty,
    hasHourlyData: hourlyDemands.isNotEmpty,
    hasConsumptionHistory: depletionForecasts.any((d) => d.hasConsumption),
    predictedTomorrowOrders: predictedTomorrowOrders,
    sevenDayProjectedRevenue: double.parse(sevenDayRevenue.toStringAsFixed(2)),
    sevenDayProjectedOrders: sevenDayOrders,
    weekdayPatterns: forecastOutput.weekdayPatterns,
    dishForecasts: dishForecasts,
    upcomingReservations: upcomingReservations,
    reorderRecommendations: reorderRecommendations,
    comboOpportunities: comboOpportunities,
    briefSignals: briefSignals,
  );
}

List<MenuEngineeringEntry> _computeMenuEngineeringEntries(
  List<Map<String, dynamic>> raw,
) {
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

class ReportsRepositoryImpl implements ReportsRepository {
  ReportsRepositoryImpl({required this.localDataSource});
  final ReportsLocalDataSource localDataSource;

  int _resolveDaysAnalyzed(String startIso, String endIso) {
    final start = DateTime.tryParse(startIso);
    final end = DateTime.tryParse(endIso);
    if (start == null || end == null) return 14;
    final startDay = DateTime.utc(start.year, start.month, start.day);
    final endDay = DateTime.utc(end.year, end.month, end.day);
    final diff = endDay.difference(startDay).inDays + 1;
    return diff < 1 ? 1 : diff;
  }

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<SalesTrendEntry>>> getSalesTrendsReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) => _guard(() async {
    final maps = await localDataSource.getSalesTrendsReport(
      startIso,
      endIso,
      format: format.sqlFormat,
    );
    return maps.map(SalesTrendEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<DailySalesEntry>>> getDailySalesSummary(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final maps = await localDataSource.getDailySalesSummary(startIso, endIso);
    return maps.map(DailySalesEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<MonthlySalesEntry>>> getMonthlySalesSummary(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final maps = await localDataSource.getMonthlySalesSummary(startIso, endIso);
    return maps.map(MonthlySalesEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<TopItemEntry>>> getTopSellingItems(
    String startIso,
    String endIso, {
    int limit = 10,
  }) => _guard(() async {
    final maps = await localDataSource.getTopSellingItems(
      startIso,
      endIso,
      limit: limit,
    );
    return maps.map(TopItemEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, TopSellingItemsAnalytics>> getTopSellingItemsAnalytics(
    String startIso,
    String endIso, {
    int limit = 15,
  }) => _guard(() async {
    final raw = await localDataSource.getTopSellingItemsAnalytics(
      startIso,
      endIso,
      limit: limit,
    );
    final byQtyMaps = _asMapList(raw['topByQuantity']);
    final byRevMaps = _asMapList(raw['topByRevenue']);
    return TopSellingItemsAnalytics(
      topByQuantity: byQtyMaps.map(TopItemEntry.fromMap).toList(),
      topByRevenue: byRevMaps.map(TopItemEntry.fromMap).toList(),
      totalMenuQuantity: (raw['totalMenuQuantity'] as num?)?.toInt() ?? 0,
      totalMenuRevenue: (raw['totalMenuRevenue'] as num?)?.toDouble() ?? 0.0,
    );
  });

  @override
  Future<Either<Failure, List<PaymentModeEntry>>> getPaymentModeReport(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final maps = await localDataSource.getPaymentModeReport(startIso, endIso);
    return maps.map(PaymentModeEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, SalesDashboard>> getSalesDashboard(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final map = await localDataSource.getSalesDashboard(startIso, endIso);
    if (map.isEmpty) return SalesDashboard.empty();
    return SalesDashboard.fromMap(map);
  });

  @override
  Future<Either<Failure, List<MenuItemSalesEntry>>> getMenuItemSalesReport(
    String startIso,
    String endIso, {
    String? itemName,
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) => _guard(() async {
    final maps = await localDataSource.getMenuItemSalesReport(
      startIso,
      endIso,
      itemName: itemName,
      format: format.sqlFormat,
    );
    return maps.map(MenuItemSalesEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<InventoryStockEntry>>>
  getInventoryStockReport() => _guard(() async {
    final maps = await localDataSource.getInventoryStockReport();
    return maps.map(InventoryStockEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<PurchaseSummaryEntry>>> getPurchaseSummaryReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) => _guard(() async {
    final maps = await localDataSource.getPurchaseSummaryReport(
      startIso,
      endIso,
      format: format.sqlFormat,
    );
    return maps.map(PurchaseSummaryEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<ExpenditureSummaryEntry>>>
  getExpenditureSummaryReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) => _guard(() async {
    final maps = await localDataSource.getExpenditureSummaryReport(
      startIso,
      endIso,
      format: format.sqlFormat,
    );
    return maps.map(ExpenditureSummaryEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<StockAdjustmentEntry>>> getStockAdjustmentsReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) => _guard(() async {
    final maps = await localDataSource.getStockAdjustmentsReport(
      startIso,
      endIso,
      format: format.sqlFormat,
    );
    return maps.map(StockAdjustmentEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, AiDemandInsights>> getAiDemandInsights({
    required String startIso,
    required String endIso,
  }) => _guard(() async {
    final now = DateTime.now();
    final todayStart = DateUtil.startOfDay(now);
    final sevenDaysOutEnd = DateUtil.endOfDay(now.add(const Duration(days: 7)));
    final parsedEnd = DateTime.tryParse(endIso);
    final reservationEnd =
        parsedEnd != null && parsedEnd.isAfter(sevenDaysOutEnd)
        ? parsedEnd
        : sevenDaysOutEnd;

    final results = await Future.wait([
      localDataSource.getDailySalesHistoryForForecast(
        startIso: startIso,
        endIso: endIso,
      ),
      localDataSource.getHourlyOrderDistribution(
        startIso: startIso,
        endIso: endIso,
      ),
      localDataSource.getInventoryStockReport(),
      localDataSource.getInventoryWasteConsumption(
        startIso: startIso,
        endIso: endIso,
      ),
      localDataSource.getMenuEngineeringRawData(
        startIso: startIso,
        endIso: endIso,
      ),
      localDataSource.getMenuItemDailyHistoryForForecast(
        startIso: startIso,
        endIso: endIso,
      ),
      localDataSource.getCoOrderedMenuItemPairs(
        startIso: startIso,
        endIso: endIso,
        limit: 12,
      ),
      localDataSource.getUpcomingReservationsForForecast(
        startIso: todayStart.toIso8601String(),
        endIso: reservationEnd.toIso8601String(),
      ),
    ]);

    final payload = _AiForecastPayload(
      salesHistory: results[0],
      hourlyDistribution: results[1],
      currentInventory: results[2],
      recentConsumption: results[3],
      menuRawData: results[4],
      menuItemDailyHistory: results[5],
      coOrderedPairs: results[6],
      upcomingReservations: results[7],
      daysAnalyzed: _resolveDaysAnalyzed(startIso, endIso),
      analysisEndIso: endIso,
      anchorTodayIso: now.toIso8601String(),
    );

    final totalRows =
        payload.salesHistory.length +
        payload.currentInventory.length +
        payload.menuRawData.length +
        payload.menuItemDailyHistory.length;
    if (totalRows > 500) {
      return compute(_computeAiDemandInsights, payload);
    }
    return _computeAiDemandInsights(payload);
  });

  @override
  Future<Either<Failure, BusinessOverview>> getBusinessOverview({
    required String todayStartIso,
    required String todayEndIso,
    required String yesterdayStartIso,
    required String yesterdayEndIso,
  }) => _guard(() async {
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
  });

  @override
  Future<Either<Failure, ProfitLossSummary>> getProfitLossSummary(
    String startIso,
    String endIso,
  ) => _guard(() async {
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
  });

  @override
  Future<Either<Failure, List<MenuEngineeringEntry>>> getMenuEngineeringReport(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final raw = await localDataSource.getMenuEngineeringRawData(
      startIso: startIso,
      endIso: endIso,
    );
    if (raw.length > 500) {
      return compute(_computeMenuEngineeringEntries, raw);
    }
    return _computeMenuEngineeringEntries(raw);
  });

  @override
  Future<Either<Failure, List<PeakHourEntry>>> getPeakHoursReport(
    String startIso,
    String endIso,
  ) => _guard(() async {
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
  });

  @override
  Future<Either<Failure, List<CategorySalesEntry>>> getCategorySalesReport(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final maps = await localDataSource.getCategorySalesReport(startIso, endIso);
    return maps.map(CategorySalesEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<OrderTypeEntry>>> getOrderTypeReport(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final maps = await localDataSource.getOrderTypeReport(startIso, endIso);
    return maps.map(OrderTypeEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<CustomerInsightEntry>>> getCustomerInsightsReport(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final maps = await localDataSource.getCustomerInsightsReport(
      startIso,
      endIso,
    );
    return maps.map(CustomerInsightEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<TablePerformanceEntry>>>
  getTablePerformanceReport(String startIso, String endIso) => _guard(() async {
    final maps = await localDataSource.getTablePerformanceReport(
      startIso,
      endIso,
    );
    return maps.map(TablePerformanceEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<DiscountTaxEntry>>> getDiscountAndTaxReport(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final maps = await localDataSource.getDiscountAndTaxReport(
      startIso,
      endIso,
    );
    return maps.map(DiscountTaxEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, List<StaffAttendanceEntry>>> getStaffAttendanceReport(
    String startIso,
    String endIso,
  ) => _guard(() async {
    final maps = await localDataSource.getStaffAttendanceReport(
      startIso,
      endIso,
    );
    return maps.map(StaffAttendanceEntry.fromMap).toList();
  });

  @override
  Future<Either<Failure, ReportDrillDownResult>> getReportDrillDown(
    ReportDrillDownQuery query,
  ) => _guard(() => _loadDrillDown(query));

  Future<ReportDrillDownResult> _loadDrillDown(
    ReportDrillDownQuery query,
  ) async {
    switch (query) {
      case CategoryDrillDownQuery(
        :final categoryName,
        :final startIso,
        :final endIso,
      ):
        final maps = await localDataSource.getCategoryItemsDrillDown(
          categoryName,
          startIso,
          endIso,
        );
        final items = maps.map(_mapItemBreakdown).toList();
        return CategoryDrillDownResult(
          categoryName: categoryName,
          totalQuantity: items.fold<int>(0, (s, e) => s + e.quantitySold),
          totalRevenue: items.fold<double>(0.0, (s, e) => s + e.totalRevenue),
          totalCost: items.fold<double>(0.0, (s, e) => s + e.totalCost),
          items: items,
        );

      case MenuItemDrillDownQuery(
        :final itemName,
        :final startIso,
        :final endIso,
      ):
        final raw = await localDataSource.getMenuItemDrillDown(
          itemName,
          startIso,
          endIso,
        );
        final summary = _asMap(raw['summary']);
        final lineMaps = _asMapList(raw['lines']);
        return MenuItemDrillDownResult(
          itemName: itemName,
          categoryName: summary['categoryName'] as String? ?? 'Uncategorized',
          totalQuantity: (summary['totalQuantity'] as num?)?.toInt() ?? 0,
          totalRevenue: (summary['totalRevenue'] as num?)?.toDouble() ?? 0.0,
          totalCost: (summary['totalCost'] as num?)?.toDouble() ?? 0.0,
          invoiceCount: (summary['invoiceCount'] as num?)?.toInt() ?? 0,
          recentLines: lineMaps
              .map(
                (m) => DrillDownItemInvoiceLine(
                  invoiceId: (m['invoiceId'] as num?)?.toInt() ?? 0,
                  invoiceHashId: m['invoiceHashId']?.toString() ?? '',
                  createdDate: m['createdDate']?.toString() ?? '',
                  customerName: m['customerName']?.toString() ?? '',
                  orderType: m['orderType']?.toString() ?? '',
                  quantity: (m['quantity'] as num?)?.toInt() ?? 0,
                  sellingPrice: (m['sellingPrice'] as num?)?.toDouble() ?? 0.0,
                  totalPrice: (m['totalPrice'] as num?)?.toDouble() ?? 0.0,
                  unitCost: (m['unitCost'] as num?)?.toDouble() ?? 0.0,
                  taxAmount: (m['taxAmount'] as num?)?.toDouble() ?? 0.0,
                  discountAmount:
                      (m['discountAmount'] as num?)?.toDouble() ?? 0.0,
                ),
              )
              .toList(),
        );

      case PeriodSalesDrillDownQuery(
        :final startIso,
        :final endIso,
        :final kind,
        :final period,
        :final format,
        :final displayLabel,
        :final paymentMethod,
        :final hour,
      ):
        final raw = await localDataSource.getPeriodSalesDrillDown(
          startIso: startIso,
          endIso: endIso,
          period: period,
          format: format.name,
          paymentMethod: paymentMethod,
          hour: hour,
        );
        final summary = _asMap(raw['summary']);
        return PeriodSalesDrillDownResult(
          kind: kind,
          filterLabel: displayLabel ?? paymentMethod ?? period ?? '',
          totalInvoices: (summary['totalInvoices'] as num?)?.toInt() ?? 0,
          grossSales: (summary['grossSales'] as num?)?.toDouble() ?? 0.0,
          totalDiscount: (summary['totalDiscount'] as num?)?.toDouble() ?? 0.0,
          taxableAmount: (summary['taxableAmount'] as num?)?.toDouble() ?? 0.0,
          totalTax: (summary['totalTax'] as num?)?.toDouble() ?? 0.0,
          netTotal: (summary['netTotal'] as num?)?.toDouble() ?? 0.0,
          totalCost: (summary['totalCost'] as num?)?.toDouble() ?? 0.0,
          invoices: _asMapList(raw['invoices']).map(_mapInvoiceRecord).toList(),
          topItems: _asMapList(raw['topItems']).map(_mapItemBreakdown).toList(),
          paymentSplits: _asMapList(raw['paymentSplits'])
              .map(
                (m) => DrillDownPaymentSplit(
                  paymentMethodName: m['paymentMethodName']?.toString() ?? '',
                  transactionCount:
                      (m['transactionCount'] as num?)?.toInt() ?? 0,
                  totalAmount: (m['totalAmount'] as num?)?.toDouble() ?? 0.0,
                ),
              )
              .toList(),
        );

      case OrderChannelDrillDownQuery(
        :final orderType,
        :final startIso,
        :final endIso,
      ):
        final raw = await localDataSource.getOrderChannelDrillDown(
          orderType,
          startIso,
          endIso,
        );
        final summary = _asMap(raw['summary']);
        return OrderChannelDrillDownResult(
          orderType: orderType,
          completedOrders: (summary['completedOrders'] as num?)?.toInt() ?? 0,
          canceledOrders: (summary['canceledOrders'] as num?)?.toInt() ?? 0,
          totalRevenue: (summary['totalRevenue'] as num?)?.toDouble() ?? 0.0,
          canceledAmount:
              (summary['canceledAmount'] as num?)?.toDouble() ?? 0.0,
          orders: _asMapList(raw['orders']).map(_mapOrderRecord).toList(),
          topItems: _asMapList(raw['topItems']).map(_mapItemBreakdown).toList(),
        );

      case CustomerDrillDownQuery(
        :final customerId,
        :final customerName,
        :final phoneNumber,
        :final startIso,
        :final endIso,
      ):
        final raw = await localDataSource.getCustomerDrillDown(
          customerId: customerId,
          customerName: customerName,
          startIso: startIso,
          endIso: endIso,
        );
        final profile = _asMap(raw['profile']);
        final summary = _asMap(raw['summary']);
        final loyaltyHistory = _asMapList(raw['loyaltyHistory'])
            .map(
              (m) => DrillDownLoyaltyRecord(
                transactionType: m['transactionType']?.toString() ?? '',
                points: (m['points'] as num?)?.toInt() ?? 0,
                billAmount: (m['billAmount'] as num?)?.toDouble() ?? 0.0,
                notes: m['notes']?.toString() ?? '',
                createdDate: m['createdDate']?.toString() ?? '',
              ),
            )
            .toList();
        return CustomerDrillDownResult(
          customerId: customerId,
          customerName: profile['customerName']?.toString() ?? customerName,
          phoneNumber: profile['phoneNumber']?.toString() ?? phoneNumber,
          loyaltyTier: profile['loyaltyTier']?.toString() ?? 'Standard',
          pointsBalance: (profile['pointsBalance'] as num?)?.toInt() ?? 0,
          lifetimeEarned: (profile['lifetimeEarned'] as num?)?.toInt() ?? 0,
          lifetimeRedeemed: (profile['lifetimeRedeemed'] as num?)?.toInt() ?? 0,
          allTimeSpent: (profile['allTimeSpent'] as num?)?.toDouble() ?? 0.0,
          allTimeVisits: (profile['allTimeVisits'] as num?)?.toInt() ?? 0,
          lastVisitDate: profile['lastVisitDate']?.toString() ?? '',
          periodOrders: (summary['periodOrders'] as num?)?.toInt() ?? 0,
          periodSpent: (summary['periodSpent'] as num?)?.toDouble() ?? 0.0,
          invoices: _asMapList(raw['invoices']).map(_mapInvoiceRecord).toList(),
          favoriteItems: _asMapList(raw['favoriteItems'])
              .map(_mapItemBreakdown)
              .toList(),
          loyaltyHistory: loyaltyHistory,
        );

      case TableDrillDownQuery(
        :final tableName,
        :final startIso,
        :final endIso,
      ):
        final raw = await localDataSource.getTableDrillDown(
          tableName,
          startIso,
          endIso,
        );
        final summary = _asMap(raw['summary']);
        return TableDrillDownResult(
          tableName: tableName,
          seatCount: (summary['seatCount'] as num?)?.toInt() ?? 0,
          orderCount: (summary['orderCount'] as num?)?.toInt() ?? 0,
          totalRevenue: (summary['totalRevenue'] as num?)?.toDouble() ?? 0.0,
          orders: _asMapList(raw['orders']).map(_mapOrderRecord).toList(),
          topItems: _asMapList(raw['topItems']).map(_mapItemBreakdown).toList(),
        );

      case StaffShiftDrillDownQuery(
        :final employeeId,
        :final employeeName,
        :final startIso,
        :final endIso,
      ):
        final raw = await localDataSource.getStaffShiftDrillDown(
          employeeId,
          startIso,
          endIso,
        );
        final profile = _asMap(raw['profile']);
        final logs = _asMapList(raw['attendanceLogs'])
            .map(
              (m) => DrillDownAttendanceRecord(
                currentStatus: (m['currentStatus'] as num?)?.toInt() ?? 0,
                creationDate: m['creationDate']?.toString() ?? '',
                checkIn: m['checkIn']?.toString() ?? '',
                checkOut: m['checkOut']?.toString() ?? '',
                workedDuration: m['workedDuration']?.toString() ?? '',
              ),
            )
            .toList();
        final leaves = _asMapList(raw['leaves'])
            .map(
              (m) => DrillDownLeaveRecord(
                startDate: m['startDate']?.toString() ?? '',
                endDate: m['endDate']?.toString() ?? '',
                reason: m['reason']?.toString() ?? '',
                currentStatus: (m['currentStatus'] as num?)?.toInt() ?? 0,
              ),
            )
            .toList();
        final attendanceSummary = _asMap(raw['attendanceSummary']);
        final presentDays =
            (attendanceSummary['presentDays'] as num?)?.toInt() ??
            logs.where((l) => l.currentStatus == 1).length;
        final halfDays =
            (attendanceSummary['halfDays'] as num?)?.toInt() ??
            logs.where((l) => l.currentStatus == 2).length;
        final absentDays =
            (attendanceSummary['absentDays'] as num?)?.toInt() ??
            logs.where((l) => l.currentStatus == 3).length;
        final totalRecords =
            (attendanceSummary['totalRecords'] as num?)?.toInt() ?? logs.length;
        return StaffShiftDrillDownResult(
          employeeId: employeeId,
          employeeName: profile['employeeName']?.toString() ?? employeeName,
          position: profile['position']?.toString() ?? 'Staff',
          monthlySalary: (profile['monthlySalary'] as num?)?.toDouble() ?? 0.0,
          joiningDate: profile['joiningDate']?.toString() ?? '',
          workingHours: profile['workingHours']?.toString() ?? '',
          presentDays: presentDays,
          halfDays: halfDays,
          absentDays: absentDays,
          totalRecords: totalRecords,
          attendanceLogs: logs,
          leaves: leaves,
        );

      case InventoryLedgerDrillDownQuery(
        :final inventoryId,
        :final itemName,
        :final startIso,
        :final endIso,
      ):
        final raw = await localDataSource.getInventoryLedgerDrillDown(
          inventoryId: inventoryId,
          itemName: itemName,
          startIso: startIso,
          endIso: endIso,
        );
        final item = _asMap(raw['item']);
        final purchases = _asMapList(raw['purchases'])
            .map(
              (m) => DrillDownPurchaseRecord(
                id: (m['id'] as num?)?.toInt() ?? 0,
                itemName: m['itemName']?.toString() ?? itemName,
                purchaseUnit:
                    m['purchaseUnit']?.toString() ??
                    item['purchaseUnit']?.toString() ??
                    'unit',
                quantity: (m['quantity'] as num?)?.toDouble() ?? 0.0,
                unitPrice: (m['unitPrice'] as num?)?.toDouble() ?? 0.0,
                date: m['date']?.toString() ?? '',
              ),
            )
            .toList();
        final adjustments = _asMapList(raw['adjustments'])
            .map(
              (m) => DrillDownAdjustmentRecord(
                id: (m['id'] as num?)?.toInt() ?? 0,
                adjustmentType: m['adjustmentType']?.toString() ?? 'remove',
                adjustedQty: (m['adjustedQty'] as num?)?.toDouble() ?? 0.0,
                previousStock: (m['previousStock'] as num?)?.toDouble() ?? 0.0,
                newStock: (m['newStock'] as num?)?.toDouble() ?? 0.0,
                reason: m['reason']?.toString() ?? '',
                createdDate: m['createdDate']?.toString() ?? '',
              ),
            )
            .toList();
        return InventoryLedgerDrillDownResult(
          inventoryId: (item['id'] as num?)?.toInt() ?? inventoryId,
          itemName: item['name']?.toString() ?? itemName,
          purchaseUnit: item['purchaseUnit']?.toString() ?? 'unit',
          currentStock: (item['currentStock'] as num?)?.toDouble() ?? 0.0,
          minThreshold: (item['minThreshold'] as num?)?.toDouble() ?? 5.0,
          reorderQuantity:
              (item['reorderQuantity'] as num?)?.toDouble() ?? 20.0,
          preferredSupplier: item['preferredSupplier']?.toString() ?? '',
          activeAlertsCount: (raw['activeAlertsCount'] as num?)?.toInt() ?? 0,
          purchases: purchases,
          adjustments: adjustments,
        );

      case ExpenditureDrillDownQuery(
        :final categoryName,
        :final type,
        :final period,
        :final format,
        :final periodLabel,
        :final startIso,
        :final endIso,
      ):
        final maps = await localDataSource.getExpenditureDrillDown(
          categoryName: categoryName,
          type: type,
          period: period,
          format: format.name,
          startIso: startIso,
          endIso: endIso,
        );
        return ExpenditureDrillDownResult(
          categoryName: categoryName,
          typeFilter: type,
          periodLabel: periodLabel,
          vouchers: maps
              .map(
                (m) => DrillDownExpenditureRecord(
                  id: (m['id'] as num?)?.toInt() ?? 0,
                  type: m['type']?.toString() ?? 'EXPENSE',
                  categoryName: m['categoryName']?.toString() ?? categoryName,
                  amount: (m['amount'] as num?)?.toDouble() ?? 0.0,
                  partyName: m['partyName']?.toString() ?? '',
                  paymentMethod: m['paymentMethod']?.toString() ?? '',
                  referenceType: m['referenceType']?.toString() ?? '',
                  notes: m['notes']?.toString() ?? '',
                  date: m['date']?.toString() ?? '',
                ),
              )
              .toList(),
        );
    }
  }

  static Map<String, dynamic> _asMap(dynamic value) =>
      value is Map<String, dynamic> ? value : const <String, dynamic>{};

  static List<Map<String, dynamic>> _asMapList(dynamic value) => value is List
      ? value.whereType<Map<String, dynamic>>().toList()
      : const [];

  static DrillDownItemBreakdown _mapItemBreakdown(Map<String, dynamic> m) =>
      DrillDownItemBreakdown(
        itemName: m['itemName']?.toString() ?? '',
        quantitySold: (m['quantitySold'] as num?)?.toInt() ?? 0,
        totalRevenue: (m['totalRevenue'] as num?)?.toDouble() ?? 0.0,
        totalCost: (m['totalCost'] as num?)?.toDouble() ?? 0.0,
      );

  static DrillDownInvoiceRecord _mapInvoiceRecord(Map<String, dynamic> m) =>
      DrillDownInvoiceRecord(
        invoiceId: (m['invoiceId'] as num?)?.toInt() ?? 0,
        invoiceHashId: m['invoiceHashId']?.toString() ?? '',
        createdDate: m['createdDate']?.toString() ?? '',
        customerName: m['customerName']?.toString() ?? '',
        paymentMethodName: m['paymentMethodName']?.toString() ?? '',
        orderType: m['orderType']?.toString() ?? '',
        grossAmount: (m['grossAmount'] as num?)?.toDouble() ?? 0.0,
        discountAmount: (m['discountAmount'] as num?)?.toDouble() ?? 0.0,
        taxAmount: (m['taxAmount'] as num?)?.toDouble() ?? 0.0,
        netAmount: (m['netAmount'] as num?)?.toDouble() ?? 0.0,
        totalCost: (m['totalCost'] as num?)?.toDouble() ?? 0.0,
        itemCount: (m['itemCount'] as num?)?.toInt() ?? 0,
        paymentReference: m['paymentReference']?.toString(),
        tenderAmount: (m['tenderAmount'] as num?)?.toDouble(),
      );

  static DrillDownOrderRecord _mapOrderRecord(Map<String, dynamic> m) =>
      DrillDownOrderRecord(
        orderId: (m['orderId'] as num?)?.toInt() ?? 0,
        orderHashId: m['orderHashId']?.toString() ?? '',
        creationDate: m['creationDate']?.toString() ?? '',
        tableName: m['tableName']?.toString() ?? '',
        customerName: m['customerName']?.toString() ?? '',
        orderType: m['orderType']?.toString() ?? '',
        status: m['status']?.toString() ?? '',
        isCanceled:
            (m['isCanceled'] == true) ||
            ((m['isCanceled'] as num?)?.toInt() == 1),
        subtotalAmount: (m['subtotalAmount'] as num?)?.toDouble() ?? 0.0,
        discountAmount: (m['discountAmount'] as num?)?.toDouble() ?? 0.0,
        taxAmount: (m['taxAmount'] as num?)?.toDouble() ?? 0.0,
        grandTotal: (m['grandTotal'] as num?)?.toDouble() ?? 0.0,
        itemCount: (m['itemCount'] as num?)?.toInt() ?? 0,
      );
}
