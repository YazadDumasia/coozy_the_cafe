import 'package:coozy_the_cafe/packages/database/src/database.dart';

abstract class ReportsLocalDataSource {
  Future<List<Map<String, dynamic>>> getSalesTrendsReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  });
  Future<List<Map<String, dynamic>>> getDailySalesSummary(
    String startIso,
    String endIso,
  );
  Future<List<Map<String, dynamic>>> getMonthlySalesSummary(
    String startIso,
    String endIso,
  );
  Future<List<Map<String, dynamic>>> getTopSellingItems(
    String startIso,
    String endIso, {
    int limit,
  });
  Future<Map<String, dynamic>> getTopSellingItemsAnalytics(
    String startIso,
    String endIso, {
    int limit,
  });
  Future<List<Map<String, dynamic>>> getPaymentModeReport(
    String startIso,
    String endIso,
  );
  Future<Map<String, dynamic>> getSalesDashboard(
    String startIso,
    String endIso,
  );
  Future<List<Map<String, dynamic>>> getMenuItemSalesReport(
    String startIso,
    String endIso, {
    String? itemName,
    String format = 'daily',
  });
  Future<List<Map<String, dynamic>>> getInventoryStockReport();
  Future<List<Map<String, dynamic>>> getPurchaseSummaryReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  });
  Future<List<Map<String, dynamic>>> getExpenditureSummaryReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  });
  Future<List<Map<String, dynamic>>> getStockAdjustmentsReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  });
  Future<List<Map<String, dynamic>>> getDailySalesHistoryForForecast({
    required String startIso,
    required String endIso,
  });
  Future<List<Map<String, dynamic>>> getHourlyOrderDistribution({
    required String startIso,
    required String endIso,
  });
  Future<List<Map<String, dynamic>>> getRecentInventoryConsumption({
    required String startIso,
    required String endIso,
  });
  Future<List<Map<String, dynamic>>> getMenuEngineeringRawData({
    required String startIso,
    required String endIso,
  });
  Future<List<Map<String, dynamic>>> getMenuItemDailyHistoryForForecast({
    required String startIso,
    required String endIso,
  });
  Future<List<Map<String, dynamic>>> getCoOrderedMenuItemPairs({
    required String startIso,
    required String endIso,
    int limit,
  });
  Future<List<Map<String, dynamic>>> getInventoryWasteConsumption({
    required String startIso,
    required String endIso,
  });
  Future<List<Map<String, dynamic>>> getUpcomingReservationsForForecast({
    required String startIso,
    required String endIso,
  });
  Future<List<Map<String, dynamic>>> getCategorySalesReport(
    String startIso,
    String endIso,
  );
  Future<List<Map<String, dynamic>>> getOrderTypeReport(
    String startIso,
    String endIso,
  );
  Future<List<Map<String, dynamic>>> getCustomerInsightsReport(
    String startIso,
    String endIso,
  );
  Future<List<Map<String, dynamic>>> getTablePerformanceReport(
    String startIso,
    String endIso,
  );
  Future<List<Map<String, dynamic>>> getDiscountAndTaxReport(
    String startIso,
    String endIso,
  );
  Future<List<Map<String, dynamic>>> getStaffAttendanceReport(
    String startIso,
    String endIso,
  );
  Future<List<Map<String, dynamic>>> getCategoryItemsDrillDown(
    String categoryName,
    String startIso,
    String endIso,
  );
  Future<Map<String, dynamic>> getMenuItemDrillDown(
    String itemName,
    String startIso,
    String endIso,
  );
  Future<Map<String, dynamic>> getPeriodSalesDrillDown({
    required String startIso,
    required String endIso,
    String? period,
    String format = 'daily',
    String? paymentMethod,
    int? hour,
  });
  Future<Map<String, dynamic>> getOrderChannelDrillDown(
    String orderType,
    String startIso,
    String endIso,
  );
  Future<Map<String, dynamic>> getCustomerDrillDown({
    required int customerId,
    required String customerName,
    required String startIso,
    required String endIso,
  });
  Future<Map<String, dynamic>> getTableDrillDown(
    String tableName,
    String startIso,
    String endIso,
  );
  Future<Map<String, dynamic>> getStaffShiftDrillDown(
    int employeeId,
    String startIso,
    String endIso,
  );
  Future<Map<String, dynamic>> getInventoryLedgerDrillDown({
    int? inventoryId,
    required String itemName,
    required String startIso,
    required String endIso,
  });
  Future<List<Map<String, dynamic>>> getExpenditureDrillDown({
    required String categoryName,
    String? type,
    String? period,
    String format = 'daily',
    required String startIso,
    required String endIso,
  });
}

class ReportsLocalDataSourceImpl implements ReportsLocalDataSource {
  ReportsLocalDataSourceImpl({required this.database});
  final CoozyDatabase database;

  @override
  Future<List<Map<String, dynamic>>> getSalesTrendsReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) => database.reportsDao.getSalesTrendsReport(
    startIso,
    endIso,
    format: format,
  );

  @override
  Future<List<Map<String, dynamic>>> getDailySalesSummary(
    String startIso,
    String endIso,
  ) => database.reportsDao.getDailySalesSummary(startIso, endIso);

  @override
  Future<List<Map<String, dynamic>>> getMonthlySalesSummary(
    String startIso,
    String endIso,
  ) => database.reportsDao.getMonthlySalesSummary(startIso, endIso);

  @override
  Future<List<Map<String, dynamic>>> getTopSellingItems(
    String startIso,
    String endIso, {
    int limit = 10,
  }) => database.reportsDao.getTopSellingItems(startIso, endIso, limit: limit);

  @override
  Future<Map<String, dynamic>> getTopSellingItemsAnalytics(
    String startIso,
    String endIso, {
    int limit = 15,
  }) => database.reportsDao.getTopSellingItemsAnalytics(
    startIso,
    endIso,
    limit: limit,
  );

  @override
  Future<List<Map<String, dynamic>>> getPaymentModeReport(
    String startIso,
    String endIso,
  ) => database.reportsDao.getPaymentModeReport(startIso, endIso);

  @override
  Future<Map<String, dynamic>> getSalesDashboard(
    String startIso,
    String endIso,
  ) => database.reportsDao.getSalesDashboard(startIso, endIso);

  @override
  Future<List<Map<String, dynamic>>> getMenuItemSalesReport(
    String startIso,
    String endIso, {
    String? itemName,
    String format = 'daily',
  }) => database.reportsDao.getMenuItemSalesReport(
    startIso,
    endIso,
    itemName: itemName,
    format: format,
  );

  @override
  Future<List<Map<String, dynamic>>> getInventoryStockReport() =>
      database.reportsDao.getInventoryStockReport();

  @override
  Future<List<Map<String, dynamic>>> getPurchaseSummaryReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) => database.reportsDao.getPurchaseSummaryReport(
    startIso,
    endIso,
    format: format,
  );

  @override
  Future<List<Map<String, dynamic>>> getExpenditureSummaryReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) => database.reportsDao.getExpenditureSummaryReport(
    startIso,
    endIso,
    format: format,
  );

  @override
  Future<List<Map<String, dynamic>>> getStockAdjustmentsReport(
    String startIso,
    String endIso, {
    String format = 'daily',
  }) => database.reportsDao.getStockAdjustmentsReport(
    startIso,
    endIso,
    format: format,
  );

  @override
  Future<List<Map<String, dynamic>>> getDailySalesHistoryForForecast({
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getDailySalesHistoryForForecast(
    startIso: startIso,
    endIso: endIso,
  );

  @override
  Future<List<Map<String, dynamic>>> getHourlyOrderDistribution({
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getHourlyOrderDistribution(
    startIso: startIso,
    endIso: endIso,
  );

  @override
  Future<List<Map<String, dynamic>>> getRecentInventoryConsumption({
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getRecentInventoryConsumption(
    startIso: startIso,
    endIso: endIso,
  );

  @override
  Future<List<Map<String, dynamic>>> getMenuEngineeringRawData({
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getMenuEngineeringRawData(
    startIso: startIso,
    endIso: endIso,
  );

  @override
  Future<List<Map<String, dynamic>>> getMenuItemDailyHistoryForForecast({
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getMenuItemDailyHistoryForForecast(
    startIso: startIso,
    endIso: endIso,
  );

  @override
  Future<List<Map<String, dynamic>>> getCoOrderedMenuItemPairs({
    required String startIso,
    required String endIso,
    int limit = 12,
  }) => database.reportsDao.getCoOrderedMenuItemPairs(
    startIso: startIso,
    endIso: endIso,
    limit: limit,
  );

  @override
  Future<List<Map<String, dynamic>>> getInventoryWasteConsumption({
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getInventoryWasteConsumption(
    startIso: startIso,
    endIso: endIso,
  );

  @override
  Future<List<Map<String, dynamic>>> getUpcomingReservationsForForecast({
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getUpcomingReservationsForForecast(
    startIso: startIso,
    endIso: endIso,
  );

  @override
  Future<List<Map<String, dynamic>>> getCategorySalesReport(
    String startIso,
    String endIso,
  ) => database.reportsDao.getCategorySalesReport(startIso, endIso);

  @override
  Future<List<Map<String, dynamic>>> getOrderTypeReport(
    String startIso,
    String endIso,
  ) => database.reportsDao.getOrderTypeReport(startIso, endIso);

  @override
  Future<List<Map<String, dynamic>>> getCustomerInsightsReport(
    String startIso,
    String endIso,
  ) => database.reportsDao.getCustomerInsightsReport(startIso, endIso);

  @override
  Future<List<Map<String, dynamic>>> getTablePerformanceReport(
    String startIso,
    String endIso,
  ) => database.reportsDao.getTablePerformanceReport(startIso, endIso);

  @override
  Future<List<Map<String, dynamic>>> getDiscountAndTaxReport(
    String startIso,
    String endIso,
  ) => database.reportsDao.getDiscountAndTaxReport(startIso, endIso);

  @override
  Future<List<Map<String, dynamic>>> getStaffAttendanceReport(
    String startIso,
    String endIso,
  ) => database.reportsDao.getStaffAttendanceReport(startIso, endIso);

  @override
  Future<List<Map<String, dynamic>>> getCategoryItemsDrillDown(
    String categoryName,
    String startIso,
    String endIso,
  ) => database.reportsDao.getCategoryItemsDrillDown(
    categoryName,
    startIso,
    endIso,
  );

  @override
  Future<Map<String, dynamic>> getMenuItemDrillDown(
    String itemName,
    String startIso,
    String endIso,
  ) => database.reportsDao.getMenuItemDrillDown(itemName, startIso, endIso);

  @override
  Future<Map<String, dynamic>> getPeriodSalesDrillDown({
    required String startIso,
    required String endIso,
    String? period,
    String format = 'daily',
    String? paymentMethod,
    int? hour,
  }) => database.reportsDao.getPeriodSalesDrillDown(
    startIso: startIso,
    endIso: endIso,
    period: period,
    format: format,
    paymentMethod: paymentMethod,
    hour: hour,
  );

  @override
  Future<Map<String, dynamic>> getOrderChannelDrillDown(
    String orderType,
    String startIso,
    String endIso,
  ) =>
      database.reportsDao.getOrderChannelDrillDown(orderType, startIso, endIso);

  @override
  Future<Map<String, dynamic>> getCustomerDrillDown({
    required int customerId,
    required String customerName,
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getCustomerDrillDown(
    customerId: customerId,
    customerName: customerName,
    startIso: startIso,
    endIso: endIso,
  );

  @override
  Future<Map<String, dynamic>> getTableDrillDown(
    String tableName,
    String startIso,
    String endIso,
  ) => database.reportsDao.getTableDrillDown(tableName, startIso, endIso);

  @override
  Future<Map<String, dynamic>> getStaffShiftDrillDown(
    int employeeId,
    String startIso,
    String endIso,
  ) => database.reportsDao.getStaffShiftDrillDown(employeeId, startIso, endIso);

  @override
  Future<Map<String, dynamic>> getInventoryLedgerDrillDown({
    int? inventoryId,
    required String itemName,
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getInventoryLedgerDrillDown(
    inventoryId: inventoryId,
    itemName: itemName,
    startIso: startIso,
    endIso: endIso,
  );

  @override
  Future<List<Map<String, dynamic>>> getExpenditureDrillDown({
    required String categoryName,
    String? type,
    String? period,
    String format = 'daily',
    required String startIso,
    required String endIso,
  }) => database.reportsDao.getExpenditureDrillDown(
    categoryName: categoryName,
    type: type,
    period: period,
    format: format,
    startIso: startIso,
    endIso: endIso,
  );
}
