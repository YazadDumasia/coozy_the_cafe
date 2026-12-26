import 'package:get_it/get_it.dart';
import 'package:coozy_the_cafe/packages/database/src/database.dart';

import 'data/datasources/reports_local_data_source.dart';
import 'data/repositories/reports_repository_impl.dart';
import 'domain/repositories/reports_repository.dart';
import 'domain/usecases/reports_usecases.dart';
import 'presentation/bloc/report_drill_down_cubit/report_drill_down_cubit.dart';
import 'presentation/bloc/reports_cubit/reports_cubit.dart';

void registerReportsDependencies(GetIt sl) {
  // Data Source
  sl.registerLazySingleton<ReportsLocalDataSource>(
    () => ReportsLocalDataSourceImpl(database: sl<CoozyDatabase>()),
  );

  // Repository
  sl.registerLazySingleton<ReportsRepository>(
    () => ReportsRepositoryImpl(localDataSource: sl()),
  );

  // Use Cases
  sl.registerLazySingleton(() => GetSalesTrendsReportUseCase(sl()));
  sl.registerLazySingleton(() => GetDailySalesSummaryUseCase(sl()));
  sl.registerLazySingleton(() => GetMonthlySalesSummaryUseCase(sl()));
  sl.registerLazySingleton(() => GetTopSellingItemsUseCase(sl()));
  sl.registerLazySingleton(() => GetTopSellingItemsAnalyticsUseCase(sl()));
  sl.registerLazySingleton(() => GetPaymentModeReportUseCase(sl()));
  sl.registerLazySingleton(() => GetSalesDashboardUseCase(sl()));
  sl.registerLazySingleton(() => GetMenuItemSalesReportUseCase(sl()));
  sl.registerLazySingleton(() => GetInventoryStockReportUseCase(sl()));
  sl.registerLazySingleton(() => GetPurchaseSummaryReportUseCase(sl()));
  sl.registerLazySingleton(() => GetExpenditureSummaryReportUseCase(sl()));
  sl.registerLazySingleton(() => GetStockAdjustmentsReportUseCase(sl()));
  sl.registerLazySingleton(() => GetAiDemandInsightsUseCase(sl()));
  sl.registerLazySingleton(() => GetBusinessOverviewUseCase(sl()));
  sl.registerLazySingleton(() => GetProfitLossSummaryUseCase(sl()));
  sl.registerLazySingleton(() => GetMenuEngineeringReportUseCase(sl()));
  sl.registerLazySingleton(() => GetPeakHoursReportUseCase(sl()));
  sl.registerLazySingleton(() => GetCategorySalesReportUseCase(sl()));
  sl.registerLazySingleton(() => GetOrderTypeReportUseCase(sl()));
  sl.registerLazySingleton(() => GetCustomerInsightsReportUseCase(sl()));
  sl.registerLazySingleton(() => GetTablePerformanceReportUseCase(sl()));
  sl.registerLazySingleton(() => GetDiscountAndTaxReportUseCase(sl()));
  sl.registerLazySingleton(() => GetStaffAttendanceReportUseCase(sl()));
  sl.registerLazySingleton(() => GetReportDrillDownUseCase(sl()));

  // Cubit
  sl.registerFactory(
    () => ReportsCubit(
      getSalesTrendsReportUseCase: sl(),
      getDailySalesSummaryUseCase: sl(),
      getMonthlySalesSummaryUseCase: sl(),
      getTopSellingItemsUseCase: sl(),
      getTopSellingItemsAnalyticsUseCase: sl(),
      getPaymentModeReportUseCase: sl(),
      getSalesDashboardUseCase: sl(),
      getInventoryStockReportUseCase: sl(),
      getPurchaseSummaryReportUseCase: sl(),
      getExpenditureSummaryReportUseCase: sl(),
      getMenuItemSalesReportUseCase: sl(),
      getStockAdjustmentsReportUseCase: sl(),
      getAiDemandInsightsUseCase: sl(),
      getBusinessOverviewUseCase: sl(),
      getProfitLossSummaryUseCase: sl(),
      getMenuEngineeringReportUseCase: sl(),
      getPeakHoursReportUseCase: sl(),
      getCategorySalesReportUseCase: sl(),
      getOrderTypeReportUseCase: sl(),
      getCustomerInsightsReportUseCase: sl(),
      getTablePerformanceReportUseCase: sl(),
      getDiscountAndTaxReportUseCase: sl(),
      getStaffAttendanceReportUseCase: sl(),
    ),
  );
  sl.registerFactory(
    () => ReportDrillDownCubit(getReportDrillDownUseCase: sl()),
  );
}
