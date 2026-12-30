import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dartz/dartz.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/reports/data/datasources/reports_local_data_source.dart';
import 'package:coozy_the_cafe/packages/reports/data/repositories/reports_repository_impl.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/business_overview.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/category_sales_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/customer_insight_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/daily_sales_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/demand_insights.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/discount_tax_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/expenditure_summary_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/inventory_stock_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/menu_engineering_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/menu_item_sales_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/monthly_sales_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/order_type_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/payment_mode_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/peak_hour_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/profit_loss_summary.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/purchase_summary_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/report_category.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/report_drill_down.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/sales_dashboard.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/sales_trend_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/staff_attendance_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/stock_adjustment_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/table_performance_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/entities/top_item_entry.dart';
import 'package:coozy_the_cafe/packages/reports/domain/repositories/reports_repository.dart';
import 'package:coozy_the_cafe/packages/reports/domain/usecases/reports_usecases.dart';
import 'package:coozy_the_cafe/packages/reports/presentation/bloc/reports_cubit/reports_cubit.dart';

class FakeReportsLocalDataSource implements ReportsLocalDataSource {
  Map<String, dynamic> Function(String startIso, String endIso)?
  onGetSalesDashboard;
  List<Map<String, dynamic>> expenditureSummaryData = [];
  List<Map<String, dynamic>> purchaseSummaryData = [];
  List<Map<String, dynamic>> inventoryStockData = [];
  List<Map<String, dynamic>> menuEngineeringRawData = [];
  List<Map<String, dynamic>> hourlyDistributionData = [];
  List<Map<String, dynamic>> categorySalesData = [];
  List<Map<String, dynamic>> orderTypeData = [];
  List<Map<String, dynamic>> customerInsightsData = [];
  List<Map<String, dynamic>> tablePerformanceData = [];
  List<Map<String, dynamic>> discountAndTaxData = [];
  List<Map<String, dynamic>> staffAttendanceData = [];

  @override
  Future<Map<String, dynamic>> getSalesDashboard(
    String startIso,
    String endIso,
  ) async => onGetSalesDashboard?.call(startIso, endIso) ?? <String, dynamic>{};

  @override
  Future<List<Map<String, dynamic>>> getExpenditureSummaryReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) async => expenditureSummaryData;

  @override
  Future<List<Map<String, dynamic>>> getPurchaseSummaryReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) async => purchaseSummaryData;

  @override
  Future<List<Map<String, dynamic>>> getInventoryStockReport() async =>
      inventoryStockData;

  @override
  Future<List<Map<String, dynamic>>> getMenuEngineeringRawData({
    required String startIso,
    required String endIso,
  }) async => menuEngineeringRawData;

  @override
  Future<List<Map<String, dynamic>>> getHourlyOrderDistribution({
    required String startIso,
    required String endIso,
  }) async => hourlyDistributionData;

  @override
  Future<List<Map<String, dynamic>>> getCategorySalesReport(
    String startIso,
    String endIso,
  ) async => categorySalesData;

  @override
  Future<List<Map<String, dynamic>>> getOrderTypeReport(
    String startIso,
    String endIso,
  ) async => orderTypeData;

  @override
  Future<List<Map<String, dynamic>>> getCustomerInsightsReport(
    String startIso,
    String endIso,
  ) async => customerInsightsData;

  @override
  Future<List<Map<String, dynamic>>> getTablePerformanceReport(
    String startIso,
    String endIso,
  ) async => tablePerformanceData;

  @override
  Future<List<Map<String, dynamic>>> getDiscountAndTaxReport(
    String startIso,
    String endIso,
  ) async => discountAndTaxData;

  @override
  Future<List<Map<String, dynamic>>> getStaffAttendanceReport(
    String startIso,
    String endIso,
  ) async => staffAttendanceData;

  @override
  Future<List<Map<String, dynamic>>> getDailySalesHistoryForForecast({
    required String startIso,
    required String endIso,
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getDailySalesSummary(
    String startIso,
    String endIso,
  ) async => [];

  @override
  Future<List<Map<String, dynamic>>> getMenuItemSalesReport(
    String startIso,
    String endIso, {
    String? itemName,
    String format = 'daily',
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getMonthlySalesSummary(
    String startIso,
    String endIso,
  ) async => [];

  @override
  Future<List<Map<String, dynamic>>> getPaymentModeReport(
    String startIso,
    String endIso,
  ) async => [];

  @override
  Future<List<Map<String, dynamic>>> getRecentInventoryConsumption({
    required String startIso,
    required String endIso,
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getMenuItemDailyHistoryForForecast({
    required String startIso,
    required String endIso,
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getCoOrderedMenuItemPairs({
    required String startIso,
    required String endIso,
    int limit = 12,
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getInventoryWasteConsumption({
    required String startIso,
    required String endIso,
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getUpcomingReservationsForForecast({
    required String startIso,
    required String endIso,
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getSalesTrendsReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getStockAdjustmentsReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) async => [];

  @override
  Future<List<Map<String, dynamic>>> getTopSellingItems(
    String startIso,
    String endIso, {
    int limit = 10,
  }) async => [];

  @override
  Future<Map<String, dynamic>> getTopSellingItemsAnalytics(
    String startIso,
    String endIso, {
    int limit = 15,
  }) async => {
    'topByQuantity': <Map<String, dynamic>>[],
    'topByRevenue': <Map<String, dynamic>>[],
    'totalMenuQuantity': 0,
    'totalMenuRevenue': 0.0,
  };

  @override
  Future<List<Map<String, dynamic>>> getCategoryItemsDrillDown(
    String categoryName,
    String startIso,
    String endIso,
  ) async => [];

  @override
  Future<Map<String, dynamic>> getMenuItemDrillDown(
    String itemName,
    String startIso,
    String endIso,
  ) async => {};

  @override
  Future<Map<String, dynamic>> getPeriodSalesDrillDown({
    required String startIso,
    required String endIso,
    String? period,
    String format = 'daily',
    String? paymentMethod,
    int? hour,
  }) async => {};

  @override
  Future<Map<String, dynamic>> getOrderChannelDrillDown(
    String orderType,
    String startIso,
    String endIso,
  ) async => {};

  @override
  Future<Map<String, dynamic>> getCustomerDrillDown({
    required int customerId,
    required String customerName,
    required String startIso,
    required String endIso,
  }) async => {};

  @override
  Future<Map<String, dynamic>> getTableDrillDown(
    String tableName,
    String startIso,
    String endIso,
  ) async => {};

  @override
  Future<Map<String, dynamic>> getStaffShiftDrillDown(
    int employeeId,
    String startIso,
    String endIso,
  ) async => {};

  @override
  Future<Map<String, dynamic>> getInventoryLedgerDrillDown({
    int? inventoryId,
    required String itemName,
    required String startIso,
    required String endIso,
  }) async => {};

  @override
  Future<List<Map<String, dynamic>>> getExpenditureDrillDown({
    required String categoryName,
    String? type,
    String? period,
    String format = 'daily',
    required String startIso,
    required String endIso,
  }) async => [];
}

class FakeReportsRepository implements ReportsRepository {
  bool shouldThrow = false;
  BusinessOverview overview = BusinessOverview.empty();
  ProfitLossSummary profitLoss = ProfitLossSummary.empty();
  List<MenuEngineeringEntry> menuEngineering = [];
  List<PeakHourEntry> peakHours = [];
  List<CategorySalesEntry> categorySales = [];
  List<OrderTypeEntry> orderTypes = [];
  List<CustomerInsightEntry> customerInsights = [];
  List<TablePerformanceEntry> tablePerformance = [];
  List<DiscountTaxEntry> discountAndTax = [];
  List<StaffAttendanceEntry> staffAttendance = [];

  Either<Failure, T> _wrap<T>(T value) {
    if (shouldThrow) {
      return const Left(DatabaseFailure(message: 'Database query failed'));
    }
    return Right(value);
  }

  @override
  Future<Either<Failure, BusinessOverview>> getBusinessOverview({
    required String todayStartIso,
    required String todayEndIso,
    required String yesterdayStartIso,
    required String yesterdayEndIso,
  }) async => _wrap(overview);

  @override
  Future<Either<Failure, ProfitLossSummary>> getProfitLossSummary(
    String startIso,
    String endIso,
  ) async => _wrap(profitLoss);

  @override
  Future<Either<Failure, List<MenuEngineeringEntry>>> getMenuEngineeringReport(
    String startIso,
    String endIso,
  ) async => _wrap(menuEngineering);

  @override
  Future<Either<Failure, List<PeakHourEntry>>> getPeakHoursReport(
    String startIso,
    String endIso,
  ) async => _wrap(peakHours);

  @override
  Future<Either<Failure, List<CategorySalesEntry>>> getCategorySalesReport(
    String startIso,
    String endIso,
  ) async => _wrap(categorySales);

  @override
  Future<Either<Failure, List<OrderTypeEntry>>> getOrderTypeReport(
    String startIso,
    String endIso,
  ) async => _wrap(orderTypes);

  @override
  Future<Either<Failure, List<CustomerInsightEntry>>> getCustomerInsightsReport(
    String startIso,
    String endIso,
  ) async => _wrap(customerInsights);

  @override
  Future<Either<Failure, List<TablePerformanceEntry>>>
  getTablePerformanceReport(String startIso, String endIso) async =>
      _wrap(tablePerformance);

  @override
  Future<Either<Failure, List<DiscountTaxEntry>>> getDiscountAndTaxReport(
    String startIso,
    String endIso,
  ) async => _wrap(discountAndTax);

  @override
  Future<Either<Failure, List<StaffAttendanceEntry>>> getStaffAttendanceReport(
    String startIso,
    String endIso,
  ) async => _wrap(staffAttendance);

  @override
  Future<Either<Failure, AiDemandInsights>> getAiDemandInsights({
    required String startIso,
    required String endIso,
  }) async => const Left(DatabaseFailure(message: 'Not implemented in fake'));

  @override
  Future<Either<Failure, List<DailySalesEntry>>> getDailySalesSummary(
    String startIso,
    String endIso,
  ) async => const Right([]);

  @override
  Future<Either<Failure, List<ExpenditureSummaryEntry>>>
  getExpenditureSummaryReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async => const Right([]);

  @override
  Future<Either<Failure, List<InventoryStockEntry>>>
  getInventoryStockReport() async => const Right([]);

  @override
  Future<Either<Failure, List<MenuItemSalesEntry>>> getMenuItemSalesReport(
    String startIso,
    String endIso, {
    String? itemName,
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async => const Right([]);

  @override
  Future<Either<Failure, List<MonthlySalesEntry>>> getMonthlySalesSummary(
    String startIso,
    String endIso,
  ) async => const Right([]);

  @override
  Future<Either<Failure, List<PaymentModeEntry>>> getPaymentModeReport(
    String startIso,
    String endIso,
  ) async => const Right([]);

  @override
  Future<Either<Failure, List<PurchaseSummaryEntry>>> getPurchaseSummaryReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async => const Right([]);

  @override
  Future<Either<Failure, SalesDashboard>> getSalesDashboard(
    String startIso,
    String endIso,
  ) async => Right(SalesDashboard.empty());

  @override
  Future<Either<Failure, List<SalesTrendEntry>>> getSalesTrendsReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async => const Right([]);

  @override
  Future<Either<Failure, List<StockAdjustmentEntry>>> getStockAdjustmentsReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) async => const Right([]);

  @override
  Future<Either<Failure, List<TopItemEntry>>> getTopSellingItems(
    String startIso,
    String endIso, {
    int limit = 10,
  }) async => const Right([]);

  @override
  Future<Either<Failure, TopSellingItemsAnalytics>> getTopSellingItemsAnalytics(
    String startIso,
    String endIso, {
    int limit = 15,
  }) async => const Right(TopSellingItemsAnalytics());

  @override
  Future<Either<Failure, ReportDrillDownResult>> getReportDrillDown(
    ReportDrillDownQuery query,
  ) async => const Left(DatabaseFailure(message: 'Not implemented in fake'));
}

ReportsCubit _createCubit(ReportsRepository repo) {
  return ReportsCubit(
    getSalesTrendsReportUseCase: GetSalesTrendsReportUseCase(repo),
    getDailySalesSummaryUseCase: GetDailySalesSummaryUseCase(repo),
    getMonthlySalesSummaryUseCase: GetMonthlySalesSummaryUseCase(repo),
    getTopSellingItemsUseCase: GetTopSellingItemsUseCase(repo),
    getPaymentModeReportUseCase: GetPaymentModeReportUseCase(repo),
    getSalesDashboardUseCase: GetSalesDashboardUseCase(repo),
    getInventoryStockReportUseCase: GetInventoryStockReportUseCase(repo),
    getPurchaseSummaryReportUseCase: GetPurchaseSummaryReportUseCase(repo),
    getExpenditureSummaryReportUseCase: GetExpenditureSummaryReportUseCase(
      repo,
    ),
    getMenuItemSalesReportUseCase: GetMenuItemSalesReportUseCase(repo),
    getStockAdjustmentsReportUseCase: GetStockAdjustmentsReportUseCase(repo),
    getAiDemandInsightsUseCase: GetAiDemandInsightsUseCase(repo),
    getBusinessOverviewUseCase: GetBusinessOverviewUseCase(repo),
    getProfitLossSummaryUseCase: GetProfitLossSummaryUseCase(repo),
    getMenuEngineeringReportUseCase: GetMenuEngineeringReportUseCase(repo),
    getPeakHoursReportUseCase: GetPeakHoursReportUseCase(repo),
    getCategorySalesReportUseCase: GetCategorySalesReportUseCase(repo),
    getOrderTypeReportUseCase: GetOrderTypeReportUseCase(repo),
    getCustomerInsightsReportUseCase: GetCustomerInsightsReportUseCase(repo),
    getTablePerformanceReportUseCase: GetTablePerformanceReportUseCase(repo),
    getDiscountAndTaxReportUseCase: GetDiscountAndTaxReportUseCase(repo),
    getStaffAttendanceReportUseCase: GetStaffAttendanceReportUseCase(repo),
  );
}

void main() {
  group('ReportsRepositoryImpl Business Logic Tests', () {
    late FakeReportsLocalDataSource dataSource;
    late ReportsRepositoryImpl repository;

    setUp(() {
      dataSource = FakeReportsLocalDataSource();
      repository = ReportsRepositoryImpl(localDataSource: dataSource);
    });

    test(
      'getBusinessOverview separates INCOME vs EXPENSE and counts stock alerts',
      () async {
        dataSource.onGetSalesDashboard = (start, end) {
          if (start.startsWith('2026-12-09')) {
            return {
              'totalInvoices': 20,
              'netTotal': 6000.0,
              'averageOrderValue': 300.0,
              'totalCost': 2000.0,
              'totalProfit': 4000.0,
            };
          }
          return {
            'totalInvoices': 10,
            'netTotal': 4000.0,
            'averageOrderValue': 400.0,
            'totalCost': 1500.0,
            'totalProfit': 2500.0,
          };
        };
        dataSource.expenditureSummaryData = [
          {'type': 'INCOME', 'totalAmount': 5000.0},
          {'type': 'EXPENSE', 'totalAmount': 2000.0},
        ];
        dataSource.inventoryStockData = [
          {'currentStock': 0.0, 'minThreshold': 5.0},
          {'currentStock': 2.0, 'minThreshold': 5.0},
          {'currentStock': 5.0, 'minThreshold': 5.0},
          {'currentStock': 25.0, 'minThreshold': 5.0},
        ];

        final overviewResult = await repository.getBusinessOverview(
          todayStartIso: '2026-12-09T00:00:00',
          todayEndIso: '2026-12-09T23:59:59',
          yesterdayStartIso: '2026-12-08T00:00:00',
          yesterdayEndIso: '2026-12-08T23:59:59',
        );
        expect(overviewResult.isRight(), isTrue);
        final overview = overviewResult.getOrElse(
          () => throw AssertionError('Expected Right'),
        );

        expect(overview.todayRevenue, 6000.0);
        expect(overview.revenueChangePct, closeTo(50.0, 0.01));
        expect(overview.todayOrders, 20);
        expect(overview.ordersChangePct, closeTo(100.0, 0.01));
        expect(overview.todayAov, 300.0);
        expect(overview.aovChangePct, closeTo(-25.0, 0.01));
        expect(overview.todayOtherIncome, 5000.0);
        expect(overview.todayExpenses, 2000.0);
        expect(overview.todayNetProfit, 7000.0); // 4000 + 5000 - 2000
        expect(
          overview.todayNetMarginPct,
          closeTo(7000.0 / 11000.0 * 100, 0.01),
        );
        expect(overview.outOfStockCount, 1);
        expect(overview.lowStockCount, 2);
      },
    );

    test('getBusinessOverview handles empty dataset gracefully', () async {
      final overviewResult = await repository.getBusinessOverview(
        todayStartIso: '2026-12-09T00:00:00',
        todayEndIso: '2026-12-09T23:59:59',
        yesterdayStartIso: '2026-12-08T00:00:00',
        yesterdayEndIso: '2026-12-08T23:59:59',
      );
      expect(overviewResult.isRight(), isTrue);
      final overview = overviewResult.getOrElse(
        () => throw AssertionError('Expected Right'),
      );

      expect(overview.todayRevenue, 0.0);
      expect(overview.todayNetProfit, 0.0);
      expect(overview.todayNetMarginPct, isNull);
      expect(overview.revenueChangePct, isNull);
      expect(overview.outOfStockCount, 0);
      expect(overview.lowStockCount, 0);
    });

    test('getProfitLossSummary computes Gross Profit, Other Income, Purchases and Net Profit', () async {
      dataSource.onGetSalesDashboard = (_, _) => {
        'totalInvoices': 50,
        'totalSales': 25000.0,
        'totalDiscount': 2000.0,
        'totalTax': 1150.0,
        'netTotal': 24150.0,
        'totalCost': 10000.0,
      };
      dataSource.purchaseSummaryData = [
        {'totalCost': 3500.0},
        {'totalCost': 1500.0},
      ];
      dataSource.expenditureSummaryData = [
        {'type': 'INCOME', 'totalAmount': 3000.0},
        {'type': 'EXPENSE', 'totalAmount': 4000.0},
      ];

      final pnlResult = await repository.getProfitLossSummary('start', 'end');
      expect(pnlResult.isRight(), isTrue);
      final pnl = pnlResult.getOrElse(
        () => throw AssertionError('Expected Right'),
      );

      expect(pnl.totalInvoices, 50);
      expect(pnl.grossProfit, 14150.0);
      expect(pnl.totalPurchases, 5000.0);
      expect(pnl.otherIncome, 3000.0);
      expect(pnl.totalExpenditure, 4000.0);
      expect(pnl.netProfit, 13150.0); // 14150 + 3000 - 4000
      expect(pnl.netMarginPct, closeTo(13150.0 / 27150.0 * 100, 0.01));
    });

    test('getMenuEngineeringReport classifies Stars, Plowhorses, Puzzles, and Dogs', () async {
      dataSource.menuEngineeringRawData = [
        {
          'itemName': 'Cappuccino',
          'totalQuantity': 100,
          'totalRevenue': 15000.0,
          'totalCost': 3000.0,
        }, // 80% margin -> Star
        {
          'itemName': 'Plain Fries',
          'totalQuantity': 100,
          'totalRevenue': 8000.0,
          'totalCost': 5600.0,
        }, // 30% margin -> Plowhorse
        {
          'itemName': 'Saffron Latte',
          'totalQuantity': 10,
          'totalRevenue': 3000.0,
          'totalCost': 600.0,
        }, // 80% margin -> Puzzle
        {
          'itemName': 'Cold Soda',
          'totalQuantity': 10,
          'totalRevenue': 500.0,
          'totalCost': 400.0,
        }, // 20% margin -> Dog
      ];

      final entriesResult = await repository.getMenuEngineeringReport(
        'start',
        'end',
      );
      expect(entriesResult.isRight(), isTrue);
      final entries = entriesResult.getOrElse(
        () => throw AssertionError('Expected Right'),
      );

      expect(entries.length, 4);
      expect(entries[0].quadrant, MenuQuadrant.star);
      expect(entries[1].quadrant, MenuQuadrant.plowhorse);
      expect(entries[2].quadrant, MenuQuadrant.puzzle);
      expect(entries[3].quadrant, MenuQuadrant.dog);
    });

    test(
      'getPeakHoursReport maps orders/sales and sorts ascending by hour',
      () async {
        dataSource.hourlyDistributionData = [
          {'hour': 19, 'orders': 40, 'sales': 12000.0},
          {'hour': 9, 'orders': 10, 'sales': 2500.0},
        ];

        final hoursResult = await repository.getPeakHoursReport('start', 'end');
        expect(hoursResult.isRight(), isTrue);
        final hours = hoursResult.getOrElse(
          () => throw AssertionError('Expected Right'),
        );

        expect(hours.length, 2);
        expect(hours[0].hour, 9);
        expect(hours[0].averageOrderValue, 250.0);
        expect(hours[1].hour, 19);
        expect(hours[1].averageOrderValue, 300.0);
      },
    );

    test('handles 10,000 menu & customer records cleanly', () async {
      dataSource.menuEngineeringRawData = List.generate(
        10000,
        (i) => {
          'itemName': 'Item $i',
          'totalQuantity': (i % 50) + 1,
          'totalRevenue': ((i % 50) + 1) * 150.0,
          'totalCost': ((i % 50) + 1) * 60.0,
        },
      );

      final entriesResult = await repository.getMenuEngineeringReport(
        'start',
        'end',
      );
      expect(entriesResult.isRight(), isTrue);
      final entries = entriesResult.getOrElse(
        () => throw AssertionError('Expected Right'),
      );
      expect(entries.length, 10000);
    });

    test(
      'entity rate calculations for DiscountTaxEntry and StaffAttendanceEntry',
      () {
        final discountEntry = DiscountTaxEntry.fromMap({
          'period': '2026-12-08',
          'invoiceCount': 10,
          'grossSales': 2000.0,
          'totalDiscount': 200.0,
          'taxableAmount': 1800.0,
          'totalTax': 90.0,
          'netTotal': 1890.0,
        });
        expect(discountEntry.discountRatePct, closeTo(10.0, 0.01));

        final staffEntry = StaffAttendanceEntry.fromMap({
          'employeeId': 1,
          'employeeName': 'Rajesh',
          'position': 'Barista',
          'monthlySalary': 18000.0,
          'presentDays': 8,
          'halfDays': 2,
          'absentDays': 0,
          'totalRecords': 10,
        });
        expect(staffEntry.attendanceRatePct, closeTo(90.0, 0.01));
      },
    );
  });

  group('ReportsCubit Business Logic Tests', () {
    late FakeReportsRepository repo;
    late ReportsCubit cubit;
    final range = DateTimeRange(
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 9),
    );

    setUp(() {
      repo = FakeReportsRepository();
      cubit = _createCubit(repo);
    });

    tearDown(() async {
      await cubit.close();
    });

    test('loadBusinessOverview emits Loading then Loaded', () async {
      repo.overview = const BusinessOverview(
        todayRevenue: 5423.6,
        todayOrders: 16,
      );

      final states = <ReportsState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.loadBusinessOverview();
      await Future.delayed(Duration.zero);
      await sub.cancel();

      expect(states.length, 2);
      expect(states[0], isA<ReportsLoading>());
      expect(states[1], isA<ReportsBusinessOverviewLoaded>());
      expect(
        (states[1] as ReportsBusinessOverviewLoaded).overview.todayOrders,
        16,
      );
    });

    test('loadReport emits Loaded for all owner report types', () async {
      repo.profitLoss = const ProfitLossSummary(netProfit: 12000.0);
      repo.categorySales = [
        const CategorySalesEntry(
          categoryName: 'Coffee',
          quantitySold: 42,
          totalAmount: 6300,
          totalCost: 2100,
          profit: 4200,
        ),
      ];
      repo.orderTypes = [
        const OrderTypeEntry(
          orderType: 'Dine-In',
          completedOrders: 15,
          canceledOrders: 1,
          totalRevenue: 4500,
          canceledAmount: 250,
          averageOrderValue: 300,
        ),
      ];

      cubit.loadReport(ReportType.profitAndLoss, range);
      await Future.delayed(Duration.zero);
      expect(cubit.state, isA<ReportsProfitLossLoaded>());

      cubit.loadReport(ReportType.categorySales, range);
      await Future.delayed(Duration.zero);
      expect(cubit.state, isA<ReportsCategorySalesLoaded>());

      cubit.loadReport(ReportType.orderTypes, range);
      await Future.delayed(Duration.zero);
      expect(cubit.state, isA<ReportsOrderTypesLoaded>());

      cubit.loadReport(ReportType.customerInsights, range);
      await Future.delayed(Duration.zero);
      expect(cubit.state, isA<ReportsCustomerInsightsLoaded>());

      cubit.loadReport(ReportType.tablePerformance, range);
      await Future.delayed(Duration.zero);
      expect(cubit.state, isA<ReportsTablePerformanceLoaded>());

      cubit.loadReport(ReportType.discountAndTax, range);
      await Future.delayed(Duration.zero);
      expect(cubit.state, isA<ReportsDiscountTaxLoaded>());

      cubit.loadReport(ReportType.staffSummary, range);
      await Future.delayed(Duration.zero);
      expect(cubit.state, isA<ReportsStaffAttendanceLoaded>());
    });

    test('emits ReportsError when repository throws', () async {
      repo.shouldThrow = true;

      await cubit.loadBusinessOverview();
      expect(cubit.state, isA<ReportsError>());
    });
  });
}
