import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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

import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

part 'reports_state.dart';

class ReportsCubit extends Cubit<ReportsState> {
  ReportsCubit({
    required this.getSalesTrendsReportUseCase,
    required this.getDailySalesSummaryUseCase,
    required this.getMonthlySalesSummaryUseCase,
    required this.getTopSellingItemsUseCase,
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
  }) : super(ReportsInitial());

  final GetSalesTrendsReportUseCase getSalesTrendsReportUseCase;
  final GetDailySalesSummaryUseCase getDailySalesSummaryUseCase;
  final GetMonthlySalesSummaryUseCase getMonthlySalesSummaryUseCase;
  final GetTopSellingItemsUseCase getTopSellingItemsUseCase;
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

  SalesPeriodFormat get currentPeriodFormat => _currentPeriodFormat;
  ReportType get currentReportType => _currentReportType;

  void loadReport(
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
        _loadSalesTrends();
      case ReportType.dailySales:
        _currentPeriodFormat = SalesPeriodFormat.daily;
        _loadSalesTrends();
      case ReportType.monthlySales:
        _currentPeriodFormat = SalesPeriodFormat.monthly;
        _loadSalesTrends();
      case ReportType.topSellingItems:
        _loadTopItems();
      case ReportType.paymentModes:
        _loadPaymentModes();
      case ReportType.salesDashboard:
        _loadDashboard();
      case ReportType.inventoryStock:
        _loadInventoryStock();
      case ReportType.purchases:
        _loadPurchases();
      case ReportType.expenditure:
        _loadExpenditure();
      case ReportType.menuItemSales:
        _loadMenuItemSales();
      case ReportType.stockAdjustments:
        _loadStockAdjustments();
      case ReportType.aiDemandInsights:
        _loadAiDemandInsights();
      case ReportType.profitAndLoss:
        _loadProfitLoss();
      case ReportType.menuEngineering:
        _loadMenuEngineering();
      case ReportType.peakHours:
        _loadPeakHours();
      case ReportType.categorySales:
        _loadCategorySales();
      case ReportType.orderTypes:
        _loadOrderTypes();
      case ReportType.customerInsights:
        _loadCustomerInsights();
      case ReportType.tablePerformance:
        _loadTablePerformance();
      case ReportType.discountAndTax:
        _loadDiscountAndTax();
      case ReportType.staffSummary:
        _loadStaffAttendance();
    }
  }

  void changeSalesPeriodFormat(SalesPeriodFormat format) {
    _currentPeriodFormat = format;
    refresh(_currentReportType);
  }

  void refresh(ReportType type) =>
      loadReport(type, _currentRange, itemName: _currentItemNameFilter);

  String _startIso() =>
      DateUtil.startOfDay(_currentRange.start).toIso8601String();
  String _endIso() => DateUtil.endOfDay(_currentRange.end).toIso8601String();

  Future<void> _loadSalesTrends() async {
    emit(ReportsLoading());
    try {
      final entries = await getSalesTrendsReportUseCase(
        _startIso(),
        _endIso(),
        format: _currentPeriodFormat,
      );
      emit(ReportsSalesTrendsLoaded(entries, _currentPeriodFormat));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadTopItems() async {
    emit(ReportsLoading());
    try {
      final items = await getTopSellingItemsUseCase(
        _startIso(),
        _endIso(),
        limit: 15,
      );
      emit(ReportsTopItemsLoaded(items, _currentPeriodFormat));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadPaymentModes() async {
    emit(ReportsLoading());
    try {
      final entries = await getPaymentModeReportUseCase(_startIso(), _endIso());
      emit(ReportsPaymentModesLoaded(entries, _currentPeriodFormat));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadDashboard() async {
    emit(ReportsLoading());
    try {
      final dashboard = await getSalesDashboardUseCase(_startIso(), _endIso());
      emit(ReportsDashboardLoaded(dashboard, _currentPeriodFormat));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadInventoryStock() async {
    emit(ReportsLoading());
    try {
      final entries = await getInventoryStockReportUseCase();
      emit(ReportsInventoryStockLoaded(entries));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadPurchases() async {
    emit(ReportsLoading());
    try {
      final entries = await getPurchaseSummaryReportUseCase(
        _startIso(),
        _endIso(),
        format: _currentPeriodFormat,
      );
      emit(ReportsPurchasesLoaded(entries, _currentPeriodFormat));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadExpenditure() async {
    emit(ReportsLoading());
    try {
      final entries = await getExpenditureSummaryReportUseCase(
        _startIso(),
        _endIso(),
        format: _currentPeriodFormat,
      );
      emit(ReportsExpenditureLoaded(entries, _currentPeriodFormat));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadMenuItemSales() async {
    emit(ReportsLoading());
    try {
      final entries = await getMenuItemSalesReportUseCase(
        _startIso(),
        _endIso(),
        itemName: _currentItemNameFilter,
        format: _currentPeriodFormat,
      );
      emit(ReportsMenuItemSalesLoaded(entries, _currentPeriodFormat));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadStockAdjustments() async {
    emit(ReportsLoading());
    try {
      final entries = await getStockAdjustmentsReportUseCase(
        _startIso(),
        _endIso(),
        format: _currentPeriodFormat,
      );
      emit(ReportsStockAdjustmentsLoaded(entries, _currentPeriodFormat));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadAiDemandInsights() async {
    emit(ReportsLoading());
    try {
      final insights = await getAiDemandInsightsUseCase(_startIso(), _endIso());
      emit(ReportsAiInsightsLoaded(insights, _currentPeriodFormat));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> loadBusinessOverview() async {
    emit(ReportsLoading());
    try {
      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));
      final overview = await getBusinessOverviewUseCase(
        todayStartIso: DateUtil.startOfDay(now).toIso8601String(),
        todayEndIso: DateUtil.endOfDay(now).toIso8601String(),
        yesterdayStartIso: DateUtil.startOfDay(yesterday).toIso8601String(),
        yesterdayEndIso: DateUtil.endOfDay(yesterday).toIso8601String(),
      );
      emit(ReportsBusinessOverviewLoaded(overview));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadProfitLoss() async {
    emit(ReportsLoading());
    try {
      final summary = await getProfitLossSummaryUseCase(_startIso(), _endIso());
      emit(ReportsProfitLossLoaded(summary));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadMenuEngineering() async {
    emit(ReportsLoading());
    try {
      final entries = await getMenuEngineeringReportUseCase(
        _startIso(),
        _endIso(),
      );
      emit(ReportsMenuEngineeringLoaded(entries));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadPeakHours() async {
    emit(ReportsLoading());
    try {
      final entries = await getPeakHoursReportUseCase(_startIso(), _endIso());
      emit(ReportsPeakHoursLoaded(entries));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadCategorySales() async {
    emit(ReportsLoading());
    try {
      final entries = await getCategorySalesReportUseCase(
        _startIso(),
        _endIso(),
      );
      emit(ReportsCategorySalesLoaded(entries));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadOrderTypes() async {
    emit(ReportsLoading());
    try {
      final entries = await getOrderTypeReportUseCase(_startIso(), _endIso());
      emit(ReportsOrderTypesLoaded(entries));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadCustomerInsights() async {
    emit(ReportsLoading());
    try {
      final entries = await getCustomerInsightsReportUseCase(
        _startIso(),
        _endIso(),
      );
      emit(ReportsCustomerInsightsLoaded(entries));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadTablePerformance() async {
    emit(ReportsLoading());
    try {
      final entries = await getTablePerformanceReportUseCase(
        _startIso(),
        _endIso(),
      );
      emit(ReportsTablePerformanceLoaded(entries));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadDiscountAndTax() async {
    emit(ReportsLoading());
    try {
      final entries = await getDiscountAndTaxReportUseCase(
        _startIso(),
        _endIso(),
      );
      emit(ReportsDiscountTaxLoaded(entries));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }

  Future<void> _loadStaffAttendance() async {
    emit(ReportsLoading());
    try {
      final entries = await getStaffAttendanceReportUseCase(
        _startIso(),
        _endIso(),
      );
      emit(ReportsStaffAttendanceLoaded(entries));
    } catch (e) {
      emit(ReportsError(e.toString()));
    }
  }
}
