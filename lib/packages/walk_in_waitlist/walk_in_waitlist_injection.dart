import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:get_it/get_it.dart';

import 'data/datasources/walk_in_waitlist_local_data_source.dart';
import 'data/repositories/walk_in_waitlist_repository_impl.dart';
import 'domain/repositories/walk_in_waitlist_repository.dart';
import 'domain/usecases/walk_in_waitlist_usecases.dart';
import 'presentation/bloc/walk_in_waitlist_cubit.dart';

void registerWalkInWaitlistDependencies(GetIt sl) {
  if (!sl.isRegistered<WalkInWaitlistLocalDataSource>()) {
    sl.registerLazySingleton<WalkInWaitlistLocalDataSource>(
      () => WalkInWaitlistLocalDataSourceImpl(database: sl<CoozyDatabase>()),
    );
  }

  if (!sl.isRegistered<WalkInWaitlistRepository>()) {
    sl.registerLazySingleton<WalkInWaitlistRepository>(
      () => WalkInWaitlistRepositoryImpl(localDataSource: sl()),
    );
  }

  if (!sl.isRegistered<WatchWaitlistEntriesUseCase>()) {
    sl.registerLazySingleton(() => WatchWaitlistEntriesUseCase(sl()));
  }
  if (!sl.isRegistered<GetWaitlistEntriesUseCase>()) {
    sl.registerLazySingleton(() => GetWaitlistEntriesUseCase(sl()));
  }
  if (!sl.isRegistered<AddWaitlistGuestUseCase>()) {
    sl.registerLazySingleton(() => AddWaitlistGuestUseCase(sl()));
  }
  if (!sl.isRegistered<UpdateWaitlistGuestUseCase>()) {
    sl.registerLazySingleton(() => UpdateWaitlistGuestUseCase(sl()));
  }
  if (!sl.isRegistered<SeatWaitlistGuestUseCase>()) {
    sl.registerLazySingleton(() => SeatWaitlistGuestUseCase(sl()));
  }
  if (!sl.isRegistered<UpdateWaitlistStatusUseCase>()) {
    sl.registerLazySingleton(() => UpdateWaitlistStatusUseCase(sl()));
  }
  if (!sl.isRegistered<ClearPastWaitlistEntriesUseCase>()) {
    sl.registerLazySingleton(() => ClearPastWaitlistEntriesUseCase(sl()));
  }

  sl.registerFactory(
    () => WalkInWaitlistCubit(
      watchWaitlistEntriesUseCase: sl(),
      watchTablesUseCase: sl(),
      addWaitlistGuestUseCase: sl(),
      updateWaitlistGuestUseCase: sl(),
      seatWaitlistGuestUseCase: sl(),
      updateWaitlistStatusUseCase: sl(),
      clearPastWaitlistEntriesUseCase: sl(),
    ),
  );
}
