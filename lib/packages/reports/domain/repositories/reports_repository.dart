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
import '../entities/staff_attendance_entry.dart';

abstract class ReportsRepository {
  Future<List<SalesTrendEntry>> getSalesTrendsReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  });

  Future<List<DailySalesEntry>> getDailySalesSummary(
    String startIso,
    String endIso,
  );

  Future<List<MonthlySalesEntry>> getMonthlySalesSummary(
    String startIso,
    String endIso,
  );

  Future<List<TopItemEntry>> getTopSellingItems(
    String startIso,
    String endIso, {
    int limit,
  });

  Future<List<PaymentModeEntry>> getPaymentModeReport(
    String startIso,
    String endIso,
  );

  Future<SalesDashboard> getSalesDashboard(String startIso, String endIso);

  Future<List<MenuItemSalesEntry>> getMenuItemSalesReport(
    String startIso,
    String endIso, {
    String? itemName,
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  });

  Future<List<InventoryStockEntry>> getInventoryStockReport();

  Future<List<PurchaseSummaryEntry>> getPurchaseSummaryReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  });

  Future<List<ExpenditureSummaryEntry>> getExpenditureSummaryReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  });

  Future<List<StockAdjustmentEntry>> getStockAdjustmentsReport(
    String startIso,
    String endIso, {
    SalesPeriodFormat format = SalesPeriodFormat.daily,
  });

  Future<AiDemandInsights> getAiDemandInsights({
    required String startIso,
    required String endIso,
  });

  Future<BusinessOverview> getBusinessOverview({
    required String todayStartIso,
    required String todayEndIso,
    required String yesterdayStartIso,
    required String yesterdayEndIso,
  });

  Future<ProfitLossSummary> getProfitLossSummary(
    String startIso,
    String endIso,
  );

  Future<List<MenuEngineeringEntry>> getMenuEngineeringReport(
    String startIso,
    String endIso,
  );

  Future<List<PeakHourEntry>> getPeakHoursReport(
    String startIso,
    String endIso,
  );

  Future<List<CategorySalesEntry>> getCategorySalesReport(
    String startIso,
    String endIso,
  );

  Future<List<OrderTypeEntry>> getOrderTypeReport(
    String startIso,
    String endIso,
  );

  Future<List<CustomerInsightEntry>> getCustomerInsightsReport(
    String startIso,
    String endIso,
  );

  Future<List<TablePerformanceEntry>> getTablePerformanceReport(
    String startIso,
    String endIso,
  );

  Future<List<DiscountTaxEntry>> getDiscountAndTaxReport(
    String startIso,
    String endIso,
  );

  Future<List<StaffAttendanceEntry>> getStaffAttendanceReport(
    String startIso,
    String endIso,
  );
}
