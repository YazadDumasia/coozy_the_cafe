import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:get_it/get_it.dart';

import 'data/datasources/sold_out_board_local_data_source.dart';
import 'data/repositories/sold_out_board_repository_impl.dart';
import 'domain/repositories/sold_out_board_repository.dart';
import 'domain/usecases/sold_out_board_usecases.dart';
import 'presentation/bloc/sold_out_board_cubit.dart';

void registerSoldOutBoardDependencies(GetIt sl) {
  if (!sl.isRegistered<SoldOutBoardLocalDataSource>()) {
    sl.registerLazySingleton<SoldOutBoardLocalDataSource>(
      () => SoldOutBoardLocalDataSourceImpl(database: sl<CoozyDatabase>()),
    );
  }

  if (!sl.isRegistered<SoldOutBoardRepository>()) {
    sl.registerLazySingleton<SoldOutBoardRepository>(
      () => SoldOutBoardRepositoryImpl(localDataSource: sl()),
    );
  }

  if (!sl.isRegistered<GetSoldOutCatalogUseCase>()) {
    sl.registerLazySingleton(() => GetSoldOutCatalogUseCase(sl()));
  }
  if (!sl.isRegistered<SetMenuItemAvailabilityUseCase>()) {
    sl.registerLazySingleton(() => SetMenuItemAvailabilityUseCase(sl()));
  }
  if (!sl.isRegistered<SetVariationAvailabilityUseCase>()) {
    sl.registerLazySingleton(() => SetVariationAvailabilityUseCase(sl()));
  }
  if (!sl.isRegistered<MarkAllMenuItemsAvailableUseCase>()) {
    sl.registerLazySingleton(() => MarkAllMenuItemsAvailableUseCase(sl()));
  }

  sl.registerFactory(
    () => SoldOutBoardCubit(
      getCatalogUseCase: sl(),
      setMenuItemAvailabilityUseCase: sl(),
      setVariationAvailabilityUseCase: sl(),
      markAllMenuItemsAvailableUseCase: sl(),
    ),
  );
}
