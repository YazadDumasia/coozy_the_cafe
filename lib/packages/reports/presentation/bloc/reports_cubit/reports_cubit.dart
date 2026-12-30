import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../../../domain/entities/daily_sales_entry.dart';
import '../../../domain/entities/monthly_sales_entry.dart';
import '../../../domain/entities/sales_trend_entry.dart';
import '../../../domain/entities/top_item_entry.dart';
import '../../../domain/entities/payment_mode_entry.dart';
import '../../../domain/entities/sales_dashboard.dart';
import '../../../domain/entities/inventory_stock_entry.dart';
import '../../../domain/entities/purchase_summary_entry.dart';
import '../../../domain/entities/expenditure_summary_entry.dart';
import '../../../domain/entities/menu_item_sales_entry.dart';
import '../../../domain/entities/stock_adjustment_entry.dart';
import '../../../domain/entities/demand_insights.dart';
import '../../../domain/entities/business_overview.dart';
import '../../../domain/entities/profit_loss_summary.dart';
import '../../../domain/entities/menu_engineering_entry.dart';
import '../../../domain/entities/peak_hour_entry.dart';
import '../../../domain/entities/category_sales_entry.dart';
import '../../../domain/entities/order_type_entry.dart';
import '../../../domain/entities/customer_insight_entry.dart';
import '../../../domain/entities/table_performance_entry.dart';
import '../../../domain/entities/discount_tax_entry.dart';
import '../../../domain/entities/staff_attendance_entry.dart';
import '../../../domain/entities/report_category.dart';
import '../../../domain/usecases/reports_usecases.dart';

part 'reports_state.dart';

class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit({
    required this.getSalesTrendsReportUseCase,
    required this.getDailySalesSummaryUseCase,
    required this.getMonthlySalesSummaryUseCase,
    required this.getTopSellingItemsUseCase,
    this.getTopSellingItemsAnalyticsUseCase,
    required this.getPaymentModeReportUseCase,
    required this.getSalesDashboardUseCase,
    required this.getInventoryStockReportUseCase,
    required this.getPurchaseSummaryReportUseCase,
    required this.getExpenditureSummaryReportUseCase,
    required this.getMenuItemSalesReportUseCase,
    required this.getStockAdjustmentsReportUseCase,
    required this.getAiDemandInsightsUseCase,
    required this.getBusinessOverviewUseCase,
    required this.getProfitLossSummaryUseCase,
    required this.getMenuEngineeringReportUseCase,
    required this.getPeakHoursReportUseCase,
    required this.getCategorySalesReportUseCase,
    required this.getOrderTypeReportUseCase,
    required this.getCustomerInsightsReportUseCase,
    required this.getTablePerformanceReportUseCase,
    required this.getDiscountAndTaxReportUseCase,
    required this.getStaffAttendanceReportUseCase,
  }) : super(const ReportsInitial());

  final GetSalesTrendsReportUseCase getSalesTrendsReportUseCase;
  final GetDailySalesSummaryUseCase getDailySalesSummaryUseCase;
  final GetMonthlySalesSummaryUseCase getMonthlySalesSummaryUseCase;
  final GetTopSellingItemsUseCase getTopSellingItemsUseCase;
  final GetTopSellingItemsAnalyticsUseCase? getTopSellingItemsAnalyticsUseCase;
  final GetPaymentModeReportUseCase getPaymentModeReportUseCase;
  final GetSalesDashboardUseCase getSalesDashboardUseCase;
  final GetInventoryStockReportUseCase getInventoryStockReportUseCase;
  final GetPurchaseSummaryReportUseCase getPurchaseSummaryReportUseCase;
  final GetExpenditureSummaryReportUseCase getExpenditureSummaryReportUseCase;
  final GetMenuItemSalesReportUseCase getMenuItemSalesReportUseCase;
  final GetStockAdjustmentsReportUseCase getStockAdjustmentsReportUseCase;
  final GetAiDemandInsightsUseCase getAiDemandInsightsUseCase;
  final GetBusinessOverviewUseCase getBusinessOverviewUseCase;
  final GetProfitLossSummaryUseCase getProfitLossSummaryUseCase;
  final GetMenuEngineeringReportUseCase getMenuEngineeringReportUseCase;
  final GetPeakHoursReportUseCase getPeakHoursReportUseCase;
  final GetCategorySalesReportUseCase getCategorySalesReportUseCase;
  final GetOrderTypeReportUseCase getOrderTypeReportUseCase;
  final GetCustomerInsightsReportUseCase getCustomerInsightsReportUseCase;
  final GetTablePerformanceReportUseCase getTablePerformanceReportUseCase;
  final GetDiscountAndTaxReportUseCase getDiscountAndTaxReportUseCase;
  final GetStaffAttendanceReportUseCase getStaffAttendanceReportUseCase;

  DateTimeRange _currentRange = DateTimeRange(
    start: DateUtil.startOfDay(
      DateTime.now().subtract(const Duration(days: 29)),
    ),
    end: DateUtil.endOfDay(DateTime.now()),
  );
  String? _currentItemNameFilter;
  SalesPeriodFormat _currentPeriodFormat = SalesPeriodFormat.daily;
  ReportType _currentReportType = ReportType.salesTrends;
  int _requestToken = 0;

  DateTimeRange get currentRange => _currentRange;
  String? get currentItemNameFilter => _currentItemNameFilter;
  SalesPeriodFormat get currentPeriodFormat => _currentPeriodFormat;
  ReportType get currentReportType => _currentReportType;
  String get startIso => _startIso();
  String get endIso => _endIso();

  Future<void> loadReport(
    ReportType type,
    DateTimeRange dateRange, {
    String? itemName,
    SalesPeriodFormat? periodFormat,
  }) {
    _currentReportType = type;
    _currentRange = dateRange;
    _currentItemNameFilter = itemName;
    if (periodFormat != null) {
      _currentPeriodFormat = periodFormat;
    }

    switch (type) {
      case ReportType.salesTrends:
        return _execute<List<SalesTrendEntry>>(
          () => getSalesTrendsReportUseCase(
            _startIso(),
            _endIso(),
            format: _currentPeriodFormat,
          ),
          (entries) => ReportsSalesTrendsLoaded(entries, _currentPeriodFormat),
        );
      case ReportType.dailySales:
        _currentPeriodFormat = SalesPeriodFormat.daily;
        return _execute<List<SalesTrendEntry>>(
          () => getSalesTrendsReportUseCase(
            _startIso(),
            _endIso(),
            format: _currentPeriodFormat,
          ),
          (entries) => ReportsSalesTrendsLoaded(entries, _currentPeriodFormat),
        );
      case ReportType.monthlySales:
        _currentPeriodFormat = SalesPeriodFormat.monthly;
        return _execute<List<SalesTrendEntry>>(
          () => getSalesTrendsReportUseCase(
            _startIso(),
            _endIso(),
            format: _currentPeriodFormat,
          ),
          (entries) => ReportsSalesTrendsLoaded(entries, _currentPeriodFormat),
        );
      case ReportType.topSellingItems:
        if (getTopSellingItemsAnalyticsUseCase != null) {
          return _execute<TopSellingItemsAnalytics>(
            () => getTopSellingItemsAnalyticsUseCase!(
              _startIso(),
              _endIso(),
              limit: 15,
            ),
            (analytics) => ReportsTopItemsLoaded(
              analytics.topByQuantity,
              _currentPeriodFormat,
              analytics.topByRevenue,
              analytics.totalMenuQuantity,
              analytics.totalMenuRevenue,
            ),
          );
        }
        return _execute<List<TopItemEntry>>(
          () => getTopSellingItemsUseCase(_startIso(), _endIso(), limit: 15),
          (items) => ReportsTopItemsLoaded(items, _currentPeriodFormat),
        );
      case ReportType.paymentModes:
        return _execute<List<PaymentModeEntry>>(
          () => getPaymentModeReportUseCase(_startIso(), _endIso()),
          (entries) => ReportsPaymentModesLoaded(entries, _currentPeriodFormat),
        );
      case ReportType.salesDashboard:
        return _loadSalesDashboardWithCompanions();
      case ReportType.inventoryStock:
        return _execute<List<InventoryStockEntry>>(
          () => getInventoryStockReportUseCase(),
          ReportsInventoryStockLoaded.new,
        );
      case ReportType.purchases:
        return _execute<List<PurchaseSummaryEntry>>(
          () => getPurchaseSummaryReportUseCase(
            _startIso(),
            _endIso(),
            format: _currentPeriodFormat,
          ),
          (entries) => ReportsPurchasesLoaded(entries, _currentPeriodFormat),
        );
      case ReportType.expenditure:
        return _execute<List<ExpenditureSummaryEntry>>(
          () => getExpenditureSummaryReportUseCase(
            _startIso(),
            _endIso(),
            format: _currentPeriodFormat,
          ),
          (entries) => ReportsExpenditureLoaded(entries, _currentPeriodFormat),
        );
      case ReportType.menuItemSales:
        return _execute<List<MenuItemSalesEntry>>(
          () => getMenuItemSalesReportUseCase(
            _startIso(),
            _endIso(),
            itemName: _currentItemNameFilter,
            format: _currentPeriodFormat,
          ),
          (entries) =>
              ReportsMenuItemSalesLoaded(entries, _currentPeriodFormat),
        );
      case ReportType.stockAdjustments:
        return _execute<List<StockAdjustmentEntry>>(
          () => getStockAdjustmentsReportUseCase(
            _startIso(),
            _endIso(),
            format: _currentPeriodFormat,
          ),
          (entries) =>
              ReportsStockAdjustmentsLoaded(entries, _currentPeriodFormat),
        );
      case ReportType.aiDemandInsights:
        return _execute<AiDemandInsights>(
          () => getAiDemandInsightsUseCase(_startIso(), _endIso()),
          (insights) => ReportsAiInsightsLoaded(insights, _currentPeriodFormat),
        );
      case ReportType.profitAndLoss:
        return _loadProfitLossWithCompanions();
      case ReportType.menuEngineering:
        return _execute<List<MenuEngineeringEntry>>(
          () => getMenuEngineeringReportUseCase(_startIso(), _endIso()),
          ReportsMenuEngineeringLoaded.new,
        );
      case ReportType.peakHours:
        return _execute<List<PeakHourEntry>>(
          () => getPeakHoursReportUseCase(_startIso(), _endIso()),
          ReportsPeakHoursLoaded.new,
        );
      case ReportType.categorySales:
        return _execute<List<CategorySalesEntry>>(
          () => getCategorySalesReportUseCase(_startIso(), _endIso()),
          ReportsCategorySalesLoaded.new,
        );
      case ReportType.orderTypes:
        return _execute<List<OrderTypeEntry>>(
          () => getOrderTypeReportUseCase(_startIso(), _endIso()),
          ReportsOrderTypesLoaded.new,
        );
      case ReportType.customerInsights:
        return _execute<List<CustomerInsightEntry>>(
          () => getCustomerInsightsReportUseCase(_startIso(), _endIso()),
          ReportsCustomerInsightsLoaded.new,
        );
      case ReportType.tablePerformance:
        return _execute<List<TablePerformanceEntry>>(
          () => getTablePerformanceReportUseCase(_startIso(), _endIso()),
          ReportsTablePerformanceLoaded.new,
        );
      case ReportType.discountAndTax:
        return _execute<List<DiscountTaxEntry>>(
          () => getDiscountAndTaxReportUseCase(_startIso(), _endIso()),
          ReportsDiscountTaxLoaded.new,
        );
      case ReportType.staffSummary:
        return _execute<List<StaffAttendanceEntry>>(
          () => getStaffAttendanceReportUseCase(_startIso(), _endIso()),
          ReportsStaffAttendanceLoaded.new,
        );
    }
  }

  Future<void> changeSalesPeriodFormat(SalesPeriodFormat format) {
    _currentPeriodFormat = format;
    return refresh(_currentReportType);
  }

  Future<void> refresh(ReportType type) =>
      loadReport(type, _currentRange, itemName: _currentItemNameFilter);

  Future<void> loadBusinessOverview() {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    return _execute<BusinessOverview>(
      () => getBusinessOverviewUseCase(
        todayStartIso: DateUtil.startOfDay(now).toIso8601String(),
        todayEndIso: DateUtil.endOfDay(now).toIso8601String(),
        yesterdayStartIso: DateUtil.startOfDay(yesterday).toIso8601String(),
        yesterdayEndIso: DateUtil.endOfDay(yesterday).toIso8601String(),
      ),
      ReportsBusinessOverviewLoaded.new,
    );
  }

  Future<void> _loadSalesDashboardWithCompanions() async {
    final token = ++_requestToken;
    if (!isClosed) emit(const ReportsLoading());
    try {
      final start = _startIso();
      final end = _endIso();
      final results = await Future.wait<dynamic>([
        getSalesDashboardUseCase(start, end),
        getSalesTrendsReportUseCase(
          start,
          end,
          format: SalesPeriodFormat.daily,
        ).catchError((_) => const Right<Failure, List<SalesTrendEntry>>([])),
        getTopSellingItemsUseCase(
          start,
          end,
          limit: 5,
        ).catchError((_) => const Right<Failure, List<TopItemEntry>>([])),
        getPaymentModeReportUseCase(
          start,
          end,
        ).catchError((_) => const Right<Failure, List<PaymentModeEntry>>([])),
      ]);
      if (isClosed || token != _requestToken) return;
      final dashResult = results[0] as Either<Failure, SalesDashboard>;
      dashResult.fold((failure) => emit(ReportsError(failure.message)), (
        dashboard,
      ) {
        final trends = (results[1] as Either<Failure, List<SalesTrendEntry>>)
            .getOrElse(() => const []);
        final topItems = (results[2] as Either<Failure, List<TopItemEntry>>)
            .getOrElse(() => const []);
        final payments = (results[3] as Either<Failure, List<PaymentModeEntry>>)
            .getOrElse(() => const []);
        emit(
          ReportsDashboardLoaded(
            dashboard,
            _currentPeriodFormat,
            trends,
            topItems,
            payments,
          ),
        );
      });
    } catch (e) {
      if (isClosed || token != _requestToken) return;
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadProfitLossWithCompanions() async {
    final token = ++_requestToken;
    if (!isClosed) emit(const ReportsLoading());
    try {
      final start = _startIso();
      final end = _endIso();
      final results = await Future.wait<dynamic>([
        getProfitLossSummaryUseCase(start, end),
        getSalesTrendsReportUseCase(
          start,
          end,
          format: SalesPeriodFormat.daily,
        ).catchError((_) => const Right<Failure, List<SalesTrendEntry>>([])),
        getExpenditureSummaryReportUseCase(
          start,
          end,
          format: SalesPeriodFormat.daily,
        ).catchError(
          (_) => const Right<Failure, List<ExpenditureSummaryEntry>>([]),
        ),
      ]);
      if (isClosed || token != _requestToken) return;
      final pnlResult = results[0] as Either<Failure, ProfitLossSummary>;
      pnlResult.fold((failure) => emit(ReportsError(failure.message)), (
        summary,
      ) {
        final trends = (results[1] as Either<Failure, List<SalesTrendEntry>>)
            .getOrElse(() => const []);
        final expenditures =
            (results[2] as Either<Failure, List<ExpenditureSummaryEntry>>)
                .getOrElse(() => const []);
        emit(
          ReportsProfitLossLoaded(
            summary,
            trendEntries: trends,
            expenditureEntries: expenditures,
          ),
        );
      });
    } catch (e) {
      if (isClosed || token != _requestToken) return;
      emit(ReportsError(e.toString()));
    }
  }

  String _startIso() =>
      DateUtil.startOfDay(_currentRange.start).toIso8601String();

  String _endIso() => DateUtil.endOfDay(_currentRange.end).toIso8601String();

  Future<void> _execute<T>(
    Future<Either<Failure, T>> Function() call,
    ReportsState Function(T data) onSuccess,
  ) async {
    final token = ++_requestToken;
    if (!isClosed) emit(const ReportsLoading());
    try {
      final result = await call();
      if (isClosed || token != _requestToken) return;
      result.fold(
        (failure) => emit(ReportsError(failure.message)),
        (data) => emit(onSuccess(data)),
      );
    } catch (e) {
      if (isClosed || token != _requestToken) return;
      emit(ReportsError(e.toString()));
    }
  }
}
