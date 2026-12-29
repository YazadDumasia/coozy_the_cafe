import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';

import 'data/datasources/configurable_sync_remote_data_source_impl.dart';
import 'data/datasources/sync_local_data_source.dart';
import 'data/datasources/sync_mock_remote_data_source_impl.dart';
import 'data/datasources/sync_remote_data_source.dart';
import 'data/repositories/sync_repository_impl.dart';
import 'domain/repositories/sync_repository.dart';
import 'domain/usecases/enqueue_mutation_usecase.dart';
import 'domain/usecases/flush_sync_queue_usecase.dart';
import 'domain/usecases/get_sync_status_stream_usecase.dart';
import 'domain/usecases/perform_full_sync_usecase.dart';
import 'presentation/bloc/sync_bloc.dart';

Future<void> initSynchroniseInjection() async {
  // Ensure SharedPreferences is available
  if (!sl.isRegistered<SharedPreferences>()) {
    final sharedPreferences = await SharedPreferences.getInstance();
    sl.registerSingleton<SharedPreferences>(sharedPreferences);
  }

  // 1. Data Sources
  sl.registerLazySingleton<SyncLocalDataSource>(
    () => SyncLocalDataSource(sl<CoozyDatabase>()),
  );

  sl.registerLazySingleton<SyncRemoteDataSource>(
    () => sl.isRegistered<BackendConnectionService>()
        ? ConfigurableSyncRemoteDataSource(
            connectionService: sl<BackendConnectionService>(),
            httpClient: sl.isRegistered<http.Client>()
                ? sl<http.Client>()
                : http.Client(),
          )
        : SyncMockRemoteDataSourceImpl(),
  );

  // 2. Repository
  sl.registerLazySingleton<SyncRepository>(
    () => SyncRepositoryImpl(
      localDataSource: sl<SyncLocalDataSource>(),
      remoteDataSource: sl<SyncRemoteDataSource>(),
      networkInfo: sl<NetworkInfo>(),
      sharedPreferences: sl<SharedPreferences>(),
    ),
  );

  // 3. Use Cases
  sl.registerLazySingleton<PerformFullSyncUseCase>(
    () => PerformFullSyncUseCase(sl<SyncRepository>()),
  );
  sl.registerLazySingleton<FlushSyncQueueUseCase>(
    () => FlushSyncQueueUseCase(sl<SyncRepository>()),
  );
  sl.registerLazySingleton<EnqueueMutationUseCase>(
    () => EnqueueMutationUseCase(sl<SyncRepository>()),
  );
  sl.registerLazySingleton<GetSyncStatusStreamUseCase>(
    () => GetSyncStatusStreamUseCase(sl<SyncRepository>()),
  );

  // 4. BLoC (Singleton so background timers and events remain active across the app)
  sl.registerLazySingleton<SyncBloc>(
    () => SyncBloc(
      performFullSyncUseCase: sl<PerformFullSyncUseCase>(),
      flushSyncQueueUseCase: sl<FlushSyncQueueUseCase>(),
      getSyncStatusStreamUseCase: sl<GetSyncStatusStreamUseCase>(),
      syncRepository: sl<SyncRepository>(),
    ),
  );
}
