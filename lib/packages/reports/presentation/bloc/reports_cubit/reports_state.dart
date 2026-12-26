part of 'reports_cubit.dart';

sealed class ReportsState extends Equatable {
  const ReportsState();

  @override
  List<Object?> get props => const [];
}

final class ReportsInitial extends ReportsState {
  const ReportsInitial();
}

final class ReportsLoading extends ReportsState {
  const ReportsLoading();
}

final class ReportsSalesTrendsLoaded extends ReportsState {
  const ReportsSalesTrendsLoaded(this.entries, this.format);
  final List<SalesTrendEntry> entries;
  final SalesPeriodFormat format;

  @override
  List<Object?> get props => [entries, format];
}

final class ReportsDailySalesLoaded extends ReportsState {
  const ReportsDailySalesLoaded(this.entries);
  final List<DailySalesEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsMonthlySalesLoaded extends ReportsState {
  const ReportsMonthlySalesLoaded(this.entries);
  final List<MonthlySalesEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsTopItemsLoaded extends ReportsState {
  const ReportsTopItemsLoaded(
    this.items, [
    this.format = SalesPeriodFormat.daily,
    this.topByRevenue = const [],
    this.totalMenuQuantity = 0,
    this.totalMenuRevenue = 0.0,
  ]);
  final List<TopItemEntry> items;
  final SalesPeriodFormat format;
  final List<TopItemEntry> topByRevenue;
  final int totalMenuQuantity;
  final double totalMenuRevenue;

  @override
  List<Object?> get props => [
    items,
    format,
    topByRevenue,
    totalMenuQuantity,
    totalMenuRevenue,
  ];
}

final class ReportsPaymentModesLoaded extends ReportsState {
  const ReportsPaymentModesLoaded(
    this.entries, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final List<PaymentModeEntry> entries;
  final SalesPeriodFormat format;

  @override
  List<Object?> get props => [entries, format];
}

final class ReportsDashboardLoaded extends ReportsState {
  const ReportsDashboardLoaded(
    this.dashboard, [
    this.format = SalesPeriodFormat.daily,
    this.trendEntries = const [],
    this.topItems = const [],
    this.paymentModes = const [],
  ]);
  final SalesDashboard dashboard;
  final SalesPeriodFormat format;
  final List<SalesTrendEntry> trendEntries;
  final List<TopItemEntry> topItems;
  final List<PaymentModeEntry> paymentModes;

  @override
  List<Object?> get props => [
    dashboard,
    format,
    trendEntries,
    topItems,
    paymentModes,
  ];
}

final class ReportsInventoryStockLoaded extends ReportsState {
  const ReportsInventoryStockLoaded(this.entries);
  final List<InventoryStockEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsPurchasesLoaded extends ReportsState {
  const ReportsPurchasesLoaded(
    this.entries, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final List<PurchaseSummaryEntry> entries;
  final SalesPeriodFormat format;

  @override
  List<Object?> get props => [entries, format];
}

final class ReportsExpenditureLoaded extends ReportsState {
  const ReportsExpenditureLoaded(
    this.entries, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final List<ExpenditureSummaryEntry> entries;
  final SalesPeriodFormat format;

  @override
  List<Object?> get props => [entries, format];
}

final class ReportsMenuItemSalesLoaded extends ReportsState {
  const ReportsMenuItemSalesLoaded(
    this.entries, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final List<MenuItemSalesEntry> entries;
  final SalesPeriodFormat format;

  @override
  List<Object?> get props => [entries, format];
}

final class ReportsStockAdjustmentsLoaded extends ReportsState {
  const ReportsStockAdjustmentsLoaded(
    this.entries, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final List<StockAdjustmentEntry> entries;
  final SalesPeriodFormat format;

  @override
  List<Object?> get props => [entries, format];
}

final class ReportsAiInsightsLoaded extends ReportsState {
  const ReportsAiInsightsLoaded(
    this.insights, [
    this.format = SalesPeriodFormat.daily,
  ]);
  final AiDemandInsights insights;
  final SalesPeriodFormat format;

  @override
  List<Object?> get props => [insights, format];
}

final class ReportsBusinessOverviewLoaded extends ReportsState {
  const ReportsBusinessOverviewLoaded(this.overview);
  final BusinessOverview overview;

  @override
  List<Object?> get props => [overview];
}

final class ReportsProfitLossLoaded extends ReportsState {
  const ReportsProfitLossLoaded(
    this.summary, {
    this.trendEntries = const [],
    this.expenditureEntries = const [],
  });
  final ProfitLossSummary summary;
  final List<SalesTrendEntry> trendEntries;
  final List<ExpenditureSummaryEntry> expenditureEntries;

  @override
  List<Object?> get props => [summary, trendEntries, expenditureEntries];
}

final class ReportsMenuEngineeringLoaded extends ReportsState {
  const ReportsMenuEngineeringLoaded(this.entries);
  final List<MenuEngineeringEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsPeakHoursLoaded extends ReportsState {
  const ReportsPeakHoursLoaded(this.entries);
  final List<PeakHourEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsCategorySalesLoaded extends ReportsState {
  const ReportsCategorySalesLoaded(this.entries);
  final List<CategorySalesEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsOrderTypesLoaded extends ReportsState {
  const ReportsOrderTypesLoaded(this.entries);
  final List<OrderTypeEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsCustomerInsightsLoaded extends ReportsState {
  const ReportsCustomerInsightsLoaded(this.entries);
  final List<CustomerInsightEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsTablePerformanceLoaded extends ReportsState {
  const ReportsTablePerformanceLoaded(this.entries);
  final List<TablePerformanceEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsDiscountTaxLoaded extends ReportsState {
  const ReportsDiscountTaxLoaded(this.entries);
  final List<DiscountTaxEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsStaffAttendanceLoaded extends ReportsState {
  const ReportsStaffAttendanceLoaded(this.entries);
  final List<StaffAttendanceEntry> entries;

  @override
  List<Object?> get props => [entries];
}

final class ReportsError extends ReportsState {
  const ReportsError(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}
