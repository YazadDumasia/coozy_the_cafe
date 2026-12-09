import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:get_it/get_it.dart';

import 'data/datasources/waste_and_shelf_local_data_source.dart';
import 'data/repositories/waste_and_shelf_repository_impl.dart';
import 'domain/repositories/waste_and_shelf_repository.dart';
import 'domain/usecases/waste_and_shelf_count_usecases.dart';
import 'presentation/bloc/waste_shelf_count_cubit/waste_shelf_count_cubit.dart';

void registerWasteAndShelfDependencies(GetIt sl) {
  // Data sources
  if (!sl.isRegistered<WasteAndShelfLocalDataSource>()) {
    sl.registerLazySingleton<WasteAndShelfLocalDataSource>(
      () => WasteAndShelfLocalDataSourceImpl(database: sl<CoozyDatabase>()),
    );
  }

  // Repositories
  if (!sl.isRegistered<WasteAndShelfRepository>()) {
    sl.registerLazySingleton<WasteAndShelfRepository>(
      () => WasteAndShelfRepositoryImpl(localDataSource: sl()),
    );
  }

  // Use cases
  if (!sl.isRegistered<GetWasteShelfIngredientsUseCase>()) {
    sl.registerLazySingleton(() => GetWasteShelfIngredientsUseCase(sl()));
  }
  if (!sl.isRegistered<GetWasteShelfAdjustmentsUseCase>()) {
    sl.registerLazySingleton(() => GetWasteShelfAdjustmentsUseCase(sl()));
  }
  if (!sl.isRegistered<LogFoodWasteUseCase>()) {
    sl.registerLazySingleton(() => LogFoodWasteUseCase(sl()));
  }
  if (!sl.isRegistered<SubmitShelfCountUseCase>()) {
    sl.registerLazySingleton(() => SubmitShelfCountUseCase(sl()));
  }

  // Cubit
  sl.registerFactory(
    () => WasteShelfCountCubit(
      getInventoryItemsUseCase: sl(),
      getStockAdjustmentsUseCase: sl(),
      logFoodWasteUseCase: sl(),
      submitShelfCountUseCase: sl(),
    ),
  );
}
