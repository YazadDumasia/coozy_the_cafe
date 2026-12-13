import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:get_it/get_it.dart';

import 'data/datasources/void_refund_log_local_data_source.dart';
import 'data/repositories/void_refund_log_repository_impl.dart';
import 'domain/repositories/void_refund_log_repository.dart';
import 'domain/usecases/void_refund_log_usecases.dart';
import 'presentation/bloc/void_refund_log_cubit.dart';

void registerVoidRefundLogDependencies(GetIt sl) {
  if (!sl.isRegistered<VoidRefundLogLocalDataSource>()) {
    sl.registerLazySingleton<VoidRefundLogLocalDataSource>(
      () => VoidRefundLogLocalDataSourceImpl(database: sl<CoozyDatabase>()),
    );
  }

  if (!sl.isRegistered<VoidRefundLogRepository>()) {
    sl.registerLazySingleton<VoidRefundLogRepository>(
      () => VoidRefundLogRepositoryImpl(localDataSource: sl()),
    );
  }

  if (!sl.isRegistered<WatchVoidRefundLogsUseCase>()) {
    sl.registerLazySingleton(() => WatchVoidRefundLogsUseCase(sl()));
  }
  if (!sl.isRegistered<GetVoidRefundLogsUseCase>()) {
    sl.registerLazySingleton(() => GetVoidRefundLogsUseCase(sl()));
  }
  if (!sl.isRegistered<LogVoidRefundUseCase>()) {
    sl.registerLazySingleton(() => LogVoidRefundUseCase(sl()));
  }

  sl.registerFactory(() => VoidRefundLogCubit(watchLogsUseCase: sl()));
}
