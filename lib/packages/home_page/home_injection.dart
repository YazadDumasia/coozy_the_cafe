import 'package:get_it/get_it.dart';

import '../auth/coozy_auth.dart';
import '../auth/data/datasources/auth_local_data_source.dart';
import '../core/coozy_core.dart';
import '../synchronise/coozy_synchronise.dart';
import 'data/datasources/home_remote_data_source.dart';
import 'data/repositories/home_repository_impl.dart';
import 'domain/repositories/home_repository.dart';
import 'domain/usecases/get_home_data_usecase.dart';
import 'presentation/cubit/home_cubit.dart';
import 'presentation/cubit/today_invoices_cubit.dart';

void registerHomeDependencies(GetIt sl) {
  // Data sources
  sl.registerLazySingleton<HomeRemoteDataSource>(
    () => HomeRemoteDataSourceImpl(),
  );

  // Repositories
  sl.registerLazySingleton<HomeRepository>(
    () => HomeRepositoryImpl(remoteDataSource: sl()),
  );

  // Use cases
  sl.registerLazySingleton(() => GetHomeDataUseCase(sl()));

  // Cubits
  sl.registerFactory(
    () => HomeCubit(
      getHomeDataUseCase: sl(),
      authLocalDataSource: sl.isRegistered<AuthLocalDataSource>()
          ? sl<AuthLocalDataSource>()
          : null,
      registerSuperUserUseCase: sl.isRegistered<RegisterSuperUserUseCase>()
          ? sl<RegisterSuperUserUseCase>()
          : null,
      syncBloc: sl.isRegistered<SyncBloc>() ? sl<SyncBloc>() : null,
      deviceInfoService: sl.isRegistered<AuthDeviceInfoService>()
          ? sl<AuthDeviceInfoService>()
          : null,
      networkInfo: sl.isRegistered<NetworkInfo>() ? sl<NetworkInfo>() : null,
    ),
  );

  sl.registerFactory(
    () => TodayInvoicesCubit(
      getInvoicesCursorFeedUseCase: sl(),
      getDailyInvoiceSummariesUseCase: sl(),
      getInvoiceDetailsUseCase: sl(),
      authLocalDataSource: sl.isRegistered<AuthLocalDataSource>()
          ? sl<AuthLocalDataSource>()
          : null,
    ),
  );
}
