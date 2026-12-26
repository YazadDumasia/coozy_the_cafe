import 'package:dartz/dartz.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../entities/daily_sales_entry.dart';
import '../entities/sales_trend_entry.dart';
import '../entities/menu_item_sales_entry.dart';
import '../entities/monthly_sales_entry.dart';
import '../entities/top_item_entry.dart';
import '../entities/payment_mode_entry.dart';
import '../entities/sales_dashboard.dart';
import '../entities/inventory_stock_entry.dart';
import '../entities/purchase_summary_entry.dart';
import '../entities/expenditure_summary_entry.dart';
import '../entities/stock_adjustment_entry.dart';
import '../entities/demand_insights.dart';
import '../entities/business_overview.dart';
import '../entities/profit_loss_summary.dart';
import '../entities/menu_engineering_entry.dart';
import '../entities/peak_hour_entry.dart';
import '../entities/category_sales_entry.dart';
import '../entities/order_type_entry.dart';
import '../entities/customer_insight_entry.dart';
import '../entities/table_performance_entry.dart';
import '../entities/discount_tax_entry.dart';
import '../entities/report_drill_down.dart';
import '../entities/staff_attendance_entry.dart';
import '../repositories/reports_repository.dart';

class GetSalesTrendsReportUseCase {
  GetSalesTrendsReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<SalesTrendEntry>>> call(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) => repository.getSalesTrendsReport(startIso, endIso, format: format);
}

class GetDailySalesSummaryUseCase {
  GetDailySalesSummaryUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<DailySalesEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getDailySalesSummary(startIso, endIso);
}

class GetMonthlySalesSummaryUseCase {
  GetMonthlySalesSummaryUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<MonthlySalesEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getMonthlySalesSummary(startIso, endIso);
}

class GetTopSellingItemsUseCase {
  GetTopSellingItemsUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<TopItemEntry>>> call(
    String startIso,
    String endIso, {
    int limit = 10,
  }) => repository.getTopSellingItems(startIso, endIso, limit: limit);
}

class GetTopSellingItemsAnalyticsUseCase {
  GetTopSellingItemsAnalyticsUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, TopSellingItemsAnalytics>> call(
    String startIso,
    String endIso, {
    int limit = 15,
  }) => repository.getTopSellingItemsAnalytics(startIso, endIso, limit: limit);
}

class GetPaymentModeReportUseCase {
  GetPaymentModeReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<PaymentModeEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getPaymentModeReport(startIso, endIso);
}

class GetSalesDashboardUseCase {
  GetSalesDashboardUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, SalesDashboard>> call(
    String startIso,
    String endIso,
  ) => repository.getSalesDashboard(startIso, endIso);
}

class GetMenuItemSalesReportUseCase {
  GetMenuItemSalesReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<MenuItemSalesEntry>>> call(
    String startIso,
    String endIso, {
    String? itemName,
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) => repository.getMenuItemSalesReport(
    startIso,
    endIso,
    itemName: itemName,
    format: format,
  );
}

class GetInventoryStockReportUseCase {
  GetInventoryStockReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<InventoryStockEntry>>> call() =>
      repository.getInventoryStockReport();
}

class GetPurchaseSummaryReportUseCase {
  GetPurchaseSummaryReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<PurchaseSummaryEntry>>> call(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) => repository.getPurchaseSummaryReport(startIso, endIso, format: format);
}

class GetExpenditureSummaryReportUseCase {
  GetExpenditureSummaryReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<ExpenditureSummaryEntry>>> call(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) =>
      repository.getExpenditureSummaryReport(startIso, endIso, format: format);
}

class GetStockAdjustmentsReportUseCase {
  GetStockAdjustmentsReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<StockAdjustmentEntry>>> call(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  }) => repository.getStockAdjustmentsReport(startIso, endIso, format: format);
}

class GetAiDemandInsightsUseCase {
  GetAiDemandInsightsUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, AiDemandInsights>> call(
    String startIso,
    String endIso,
  ) => repository.getAiDemandInsights(startIso: startIso, endIso: endIso);
}

class GetBusinessOverviewUseCase {
  GetBusinessOverviewUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, BusinessOverview>> call({
    required String todayStartIso,
    required String todayEndIso,
    required String yesterdayStartIso,
    required String yesterdayEndIso,
  }) => repository.getBusinessOverview(
    todayStartIso: todayStartIso,
    todayEndIso: todayEndIso,
    yesterdayStartIso: yesterdayStartIso,
    yesterdayEndIso: yesterdayEndIso,
  );
}

class GetProfitLossSummaryUseCase {
  GetProfitLossSummaryUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, ProfitLossSummary>> call(
    String startIso,
    String endIso,
  ) => repository.getProfitLossSummary(startIso, endIso);
}

class GetMenuEngineeringReportUseCase {
  GetMenuEngineeringReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<MenuEngineeringEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getMenuEngineeringReport(startIso, endIso);
}

class GetPeakHoursReportUseCase {
  GetPeakHoursReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<PeakHourEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getPeakHoursReport(startIso, endIso);
}

class GetCategorySalesReportUseCase {
  GetCategorySalesReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<CategorySalesEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getCategorySalesReport(startIso, endIso);
}

class GetOrderTypeReportUseCase {
  GetOrderTypeReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<OrderTypeEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getOrderTypeReport(startIso, endIso);
}

class GetCustomerInsightsReportUseCase {
  GetCustomerInsightsReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<CustomerInsightEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getCustomerInsightsReport(startIso, endIso);
}

class GetTablePerformanceReportUseCase {
  GetTablePerformanceReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<TablePerformanceEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getTablePerformanceReport(startIso, endIso);
}

class GetDiscountAndTaxReportUseCase {
  GetDiscountAndTaxReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<DiscountTaxEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getDiscountAndTaxReport(startIso, endIso);
}

class GetStaffAttendanceReportUseCase {
  GetStaffAttendanceReportUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, List<StaffAttendanceEntry>>> call(
    String startIso,
    String endIso,
  ) => repository.getStaffAttendanceReport(startIso, endIso);
}

class GetReportDrillDownUseCase {
  GetReportDrillDownUseCase(this.repository);
  final ReportsRepository repository;

  Future<Either<Failure, ReportDrillDownResult>> call(
    ReportDrillDownQuery query,
  ) => repository.getReportDrillDown(query);
}
