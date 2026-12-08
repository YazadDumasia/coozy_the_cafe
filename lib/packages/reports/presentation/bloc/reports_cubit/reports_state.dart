part of 'reports_cubit.dart';

sealed class ReportsState {}

final class ReportsInitial extends ReportsState {}

final class ReportsLoading extends ReportsState {}

final class ReportsSalesTrendsLoaded extends ReportsState {
  ReportsSalesTrendsLoaded(this.entries, this.format);
  final List<SalesTrendEntry> entries;
  final SalesPeriodFormat format;
}

final class ReportsDailySalesLoaded extends ReportsState {
  ReportsDailySalesLoaded(this.entries);
  final List<DailySalesEntry> entries;
}

final class ReportsMonthlySalesLoaded extends ReportsState {
  ReportsMonthlySalesLoaded(this.entries);
  final List<MonthlySalesEntry> entries;
}

final class ReportsTopItemsLoaded extends ReportsState {
  ReportsTopItemsLoaded(this.items, [this.format = SalesPeriodFormat.daily]);
  final List<TopItemEntry> items;
  final SalesPeriodFormat format;
}

final class ReportsPaymentModesLoaded extends ReportsState {
  ReportsPaymentModesLoaded(
    this.entries, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final List<PaymentModeEntry> entries;
  final SalesPeriodFormat format;
}

final class ReportsDashboardLoaded extends ReportsState {
  ReportsDashboardLoaded(
    this.dashboard, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final SalesDashboard dashboard;
  final SalesPeriodFormat format;
}

final class ReportsInventoryStockLoaded extends ReportsState {
  ReportsInventoryStockLoaded(this.entries);
  final List<InventoryStockEntry> entries;
}

final class ReportsPurchasesLoaded extends ReportsState {
  ReportsPurchasesLoaded(this.entries, [this.format = SalesPeriodFormat.daily]);
  final List<PurchaseSummaryEntry> entries;
  final SalesPeriodFormat format;
}

final class ReportsExpenditureLoaded extends ReportsState {
  ReportsExpenditureLoaded(
    this.entries, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final List<ExpenditureSummaryEntry> entries;
  final SalesPeriodFormat format;
}

final class ReportsMenuItemSalesLoaded extends ReportsState {
  ReportsMenuItemSalesLoaded(
    this.entries, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final List<MenuItemSalesEntry> entries;
  final SalesPeriodFormat format;
}

final class ReportsStockAdjustmentsLoaded extends ReportsState {
  ReportsStockAdjustmentsLoaded(
    this.entries, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final List<StockAdjustmentEntry> entries;
  final SalesPeriodFormat format;
}

final class ReportsAiInsightsLoaded extends ReportsState {
  ReportsAiInsightsLoaded(
    this.insights, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final AiDemandInsights insights;
  final SalesPeriodFormat format;
}

final class ReportsBusinessOverviewLoaded extends ReportsState {
  ReportsBusinessOverviewLoaded(this.overview);
  final BusinessOverview overview;
}

final class ReportsProfitLossLoaded extends ReportsState {
  ReportsProfitLossLoaded(this.summary);
  final ProfitLossSummary summary;
}

final class ReportsMenuEngineeringLoaded extends ReportsState {
  ReportsMenuEngineeringLoaded(this.entries);
  final List<MenuEngineeringEntry> entries;
}

final class ReportsPeakHoursLoaded extends ReportsState {
  ReportsPeakHoursLoaded(this.entries);
  final List<PeakHourEntry> entries;
}

final class ReportsCategorySalesLoaded extends ReportsState {
  ReportsCategorySalesLoaded(this.entries);
  final List<CategorySalesEntry> entries;
}

final class ReportsOrderTypesLoaded extends ReportsState {
  ReportsOrderTypesLoaded(this.entries);
  final List<OrderTypeEntry> entries;
}

final class ReportsCustomerInsightsLoaded extends ReportsState {
  ReportsCustomerInsightsLoaded(this.entries);
  final List<CustomerInsightEntry> entries;
}

final class ReportsTablePerformanceLoaded extends ReportsState {
  ReportsTablePerformanceLoaded(this.entries);
  final List<TablePerformanceEntry> entries;
}

final class ReportsDiscountTaxLoaded extends ReportsState {
  ReportsDiscountTaxLoaded(this.entries);
  final List<DiscountTaxEntry> entries;
}

final class ReportsStaffAttendanceLoaded extends ReportsState {
  ReportsStaffAttendanceLoaded(this.entries);
  final List<StaffAttendanceEntry> entries;
}

final class ReportsError extends ReportsState {
  ReportsError(this.message);
  final String message;
}
