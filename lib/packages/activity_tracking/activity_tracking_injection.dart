import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import 'data/datasources/activity_local_data_source.dart';
import 'data/datasources/activity_remote_data_source.dart';
import 'data/repositories/activity_repository_impl.dart';
import 'domain/repositories/activity_repository.dart';
import 'domain/services/activity_actor_resolver.dart';
import 'domain/services/activity_tracker.dart';
import 'domain/services/sync_activity_mapper.dart';
import 'domain/usecases/activity_usecases.dart';
import 'presentation/bloc/activity_timeline_cubit.dart';

void registerActivityTrackingDependencies(GetIt sl) {
  if (!sl.isRegistered<ActivityActorResolver>()) {
    sl.registerLazySingleton<ActivityActorResolver>(
      () => ActivityActorResolver(
        database: sl<CoozyDatabase>(),
        authLocalDataSource: sl<AuthLocalDataSource>(),
      ),
    );
  }

  if (!sl.isRegistered<UserActivityLogsDao>()) {
    sl.registerLazySingleton<UserActivityLogsDao>(
      () => sl<CoozyDatabase>().userActivityLogsDao,
    );
  }

  if (!sl.isRegistered<ActivityLocalDataSource>()) {
    sl.registerLazySingleton<ActivityLocalDataSource>(
      () => ActivityLocalDataSourceImpl(
        database: sl<CoozyDatabase>(),
        activityLogsDao: sl<UserActivityLogsDao>(),
      ),
    );
  }

  if (!sl.isRegistered<ActivityRemoteDataSource>()) {
    sl.registerLazySingleton<ActivityRemoteDataSource>(
      () => ActivityRemoteDataSourceImpl(
        connectionService: sl<BackendConnectionService>(),
        httpClient: sl<http.Client>(),
      ),
    );
  }

  if (!sl.isRegistered<ActivityRepository>()) {
    sl.registerLazySingleton<ActivityRepository>(
      () => ActivityRepositoryImpl(
        localDataSource: sl<ActivityLocalDataSource>(),
        remoteDataSource: sl<ActivityRemoteDataSource>(),
        actorResolver: sl<ActivityActorResolver>(),
      ),
    );
  }

  if (!sl.isRegistered<WatchActivityTickerUseCase>()) {
    sl.registerLazySingleton(() => WatchActivityTickerUseCase(sl()));
  }
  if (!sl.isRegistered<ResolveActivityActorUseCase>()) {
    sl.registerLazySingleton(() => ResolveActivityActorUseCase(sl()));
  }
  if (!sl.isRegistered<GetSelectableActivityUsersUseCase>()) {
    sl.registerLazySingleton(() => GetSelectableActivityUsersUseCase(sl()));
  }
  if (!sl.isRegistered<GetActivityLogsPageUseCase>()) {
    sl.registerLazySingleton(() => GetActivityLogsPageUseCase(sl()));
  }
  if (!sl.isRegistered<RecordUserActivityUseCase>()) {
    sl.registerLazySingleton(() => RecordUserActivityUseCase(sl()));
  }
  if (!sl.isRegistered<DeleteActivityLogUseCase>()) {
    sl.registerLazySingleton(() => DeleteActivityLogUseCase(sl()));
  }
  if (!sl.isRegistered<PurgeActivityLogsUseCase>()) {
    sl.registerLazySingleton(() => PurgeActivityLogsUseCase(sl()));
  }
  if (!sl.isRegistered<SyncActivityLogsUseCase>()) {
    sl.registerLazySingleton(() => SyncActivityLogsUseCase(sl()));
  }

  if (!sl.isRegistered<ActivityTracker>()) {
    sl.registerLazySingleton(
      () => ActivityTracker(recordUserActivityUseCase: sl()),
    );
  }

  SyncDispatcher.onMutationDispatched = SyncActivityMapper.handleMutation;

  sl.registerFactory(
    () => ActivityTimelineCubit(
      watchTickerUseCase: sl(),
      resolveActorUseCase: sl(),
      getSelectableUsersUseCase: sl(),
      getLogsPageUseCase: sl(),
      deleteActivityLogUseCase: sl(),
      purgeActivityLogsUseCase: sl(),
    ),
  );
}
