import 'package:get_it/get_it.dart';
import 'package:coozy_the_cafe/packages/database/src/database.dart';

import 'data/datasources/inventory_local_data_source.dart';
import 'data/repositories/inventory_repository_impl.dart';
import 'domain/repositories/inventory_repository.dart';
import 'domain/usecases/inventory_usecases.dart';
import 'domain/usecases/waste_and_shelf_count_usecases.dart';
import 'presentation/bloc/inventroy_bloc/inventory_bloc.dart';
import 'presentation/bloc/inventory_picker_bloc/inventory_picker_bloc.dart';
import 'presentation/bloc/waste_shelf_count_cubit/waste_shelf_count_cubit.dart';

void registerInventoryDependencies(GetIt sl) {
  // Data sources
  sl.registerLazySingleton<InventoryLocalDataSource>(
    () => InventoryLocalDataSourceImpl(database: sl<CoozyDatabase>()),
  );

  // Repositories
  sl.registerLazySingleton<InventoryRepository>(
    () => InventoryRepositoryImpl(localDataSource: sl()),
  );

  // Use cases
  sl.registerLazySingleton(() => GetInventoryItemsUseCase(sl()));
  sl.registerLazySingleton(() => GetInventoryItemsPagedUseCase(sl()));
  sl.registerLazySingleton(() => AddInventoryItemUseCase(sl()));
  sl.registerLazySingleton(() => UpdateInventoryItemUseCase(sl()));
  sl.registerLazySingleton(() => DeleteInventoryItemUseCase(sl()));
  sl.registerLazySingleton(() => AdjustInventoryStockUseCase(sl()));
  sl.registerLazySingleton(() => GetStockAdjustmentsUseCase(sl()));
  sl.registerLazySingleton(() => LogFoodWasteUseCase(sl()));
  sl.registerLazySingleton(() => SubmitShelfCountUseCase(sl()));

  // Bloc
  sl.registerFactory(
    () => InventoryBloc(
      getInventoryItemsUseCase: sl(),
      addInventoryItemUseCase: sl(),
      updateInventoryItemUseCase: sl(),
      deleteInventoryItemUseCase: sl(),
      adjustInventoryStockUseCase: sl(),
    ),
  );

  sl.registerFactory(
    () => InventoryPickerBloc(getInventoryItemsPagedUseCase: sl()),
  );

  sl.registerFactory(
    () => WasteShelfCountCubit(
      getInventoryItemsUseCase: sl(),
      getStockAdjustmentsUseCase: sl(),
      logFoodWasteUseCase: sl(),
      submitShelfCountUseCase: sl(),
    ),
  );
}
