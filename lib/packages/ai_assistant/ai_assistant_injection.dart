import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/reports/domain/repositories/reports_repository.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:get_it/get_it.dart';

import 'data/datasources/ai_cafe_tool_registry.dart';
import 'data/datasources/ai_chat_local_datasource.dart';
import 'data/datasources/ai_device_capability_datasource.dart';
import 'data/datasources/ai_engine_datasource.dart';
import 'data/datasources/ai_engine_datasource_factory.dart';
import 'data/datasources/ai_model_download_notifier.dart';
import 'data/repositories/ai_assistant_repository_impl.dart';
import 'domain/repositories/ai_assistant_repository.dart';
import 'domain/services/ai_cafe_tool_executor.dart';
import 'domain/services/ai_ram_catalog_service.dart';
import 'domain/usecases/ai_assistant_usecases.dart';
import 'presentation/bloc/ai_assistant_bloc.dart';

/// Pre-warms cached hardware capability during app startup for sync route guards.
Future<void> warmUpAiCapabilityCache(GetIt sl) async {
  if (!sl.isRegistered<AiDeviceCapabilityDataSource>()) return;
  try {
    await sl<AiDeviceCapabilityDataSource>().detectCapability();
  } catch (_) {}
}

/// Registers all dependencies for the local `ai_assistant` feature module.
void registerAiAssistantDependencies(GetIt sl) {
  if (sl.isRegistered<AiAssistantBloc>()) return;

  // Services
  if (!sl.isRegistered<AiRamCatalogService>()) {
    sl.registerLazySingleton<AiRamCatalogService>(
      () => const AiRamCatalogService(),
    );
  }

  // DAOs & Scoped Tool Executor
  if (!sl.isRegistered<AiAssistantDao>()) {
    sl.registerLazySingleton<AiAssistantDao>(
      () => sl<CoozyDatabase>().aiAssistantDao,
    );
  }
  if (!sl.isRegistered<AiCafeToolExecutor>()) {
    sl.registerLazySingleton<AiCafeToolExecutor>(
      () => AiCafeToolRegistry(
        reportsRepository: sl<ReportsRepository>(),
        stockAlertsDao: sl.isRegistered<StockAlertsDao>()
            ? sl<StockAlertsDao>()
            : sl<CoozyDatabase>().stockAlertsDao,
        ordersDao: sl.isRegistered<OrdersDao>()
            ? sl<OrdersDao>()
            : sl<CoozyDatabase>().ordersDao,
        walkInWaitlistDao: sl.isRegistered<WalkInWaitlistDao>()
            ? sl<WalkInWaitlistDao>()
            : sl<CoozyDatabase>().walkInWaitlistDao,
        reservationsDao: sl.isRegistered<ReservationsDao>()
            ? sl<ReservationsDao>()
            : sl<CoozyDatabase>().reservationsDao,
        menuItemsDao: sl.isRegistered<MenuItemsDao>()
            ? sl<MenuItemsDao>()
            : sl<CoozyDatabase>().menuItemsDao,
      ),
    );
  }

  // Data sources
  if (!sl.isRegistered<AiDeviceCapabilityDataSource>()) {
    sl.registerLazySingleton<AiDeviceCapabilityDataSource>(
      () => createAiDeviceCapabilityDataSource(sl<AiRamCatalogService>()),
    );
  }
  if (!sl.isRegistered<AiEngineDataSource>()) {
    sl.registerLazySingleton<AiEngineDataSource>(createAiEngineDataSource);
  }
  if (!sl.isRegistered<AiChatLocalDataSource>()) {
    sl.registerLazySingleton<AiChatLocalDataSource>(
      () => AiChatLocalDataSource(
        dao: sl<AiAssistantDao>(),
        localManager: sl.isRegistered<shared.LocalManager>()
            ? sl<shared.LocalManager>()
            : shared.LocalManager.instance,
      ),
    );
  }

  // Repository
  if (!sl.isRegistered<AiModelDownloadNotifier>()) {
    sl.registerLazySingleton<AiModelDownloadNotifier>(
      () => const LocalAiModelDownloadNotifier(),
    );
  }
  if (!sl.isRegistered<AiAssistantRepository>()) {
    sl.registerLazySingleton<AiAssistantRepository>(
      () => AiAssistantRepositoryImpl(
        capabilityDataSource: sl<AiDeviceCapabilityDataSource>(),
        engineDataSource: sl<AiEngineDataSource>(),
        localDataSource: sl<AiChatLocalDataSource>(),
        toolExecutor: sl<AiCafeToolExecutor>(),
        ramCatalogService: sl<AiRamCatalogService>(),
        downloadNotifier: sl<AiModelDownloadNotifier>(),
      ),
      dispose: (repo) async {
        if (repo is AiAssistantRepositoryImpl) {
          await repo.dispose();
        }
      },
    );
  }

  // Use cases
  sl.registerLazySingleton(() => ManageAiPolicyConsentUseCase(sl()));
  sl.registerLazySingleton(() => DetectAiDeviceCapabilityUseCase(sl()));
  sl.registerLazySingleton(() => GetAiModelsUseCase(sl()));
  sl.registerLazySingleton(() => DownloadAiModelUseCase(sl()));
  sl.registerLazySingleton(() => ImportLocalAiModelUseCase(sl()));
  sl.registerLazySingleton(() => SelectAiModelUseCase(sl()));
  sl.registerLazySingleton(() => SetAiPreferredBackendUseCase(sl()));
  sl.registerLazySingleton(() => DeleteAiModelUseCase(sl()));
  sl.registerLazySingleton(() => WatchAiSessionsUseCase(sl()));
  sl.registerLazySingleton(() => CreateAiSessionUseCase(sl()));
  sl.registerLazySingleton(() => DeleteAiSessionUseCase(sl()));
  sl.registerLazySingleton(() => GetAiMessagesUseCase(sl()));
  sl.registerLazySingleton(() => SendAiMessageUseCase(sl()));
  sl.registerLazySingleton(() => ClearAiChatHistoryUseCase(sl()));
  sl.registerLazySingleton(() => DisposeAiRuntimeUseCase(sl()));

  // BLoC
  sl.registerFactory<AiAssistantBloc>(
    () => AiAssistantBloc(
      manageAiPolicyConsentUseCase: sl(),
      detectCapabilityUseCase: sl(),
      getAiModelsUseCase: sl(),
      downloadAiModelUseCase: sl(),
      importLocalAiModelUseCase: sl(),
      selectAiModelUseCase: sl(),
      setPreferredBackendUseCase: sl(),
      deleteAiModelUseCase: sl(),
      watchAiSessionsUseCase: sl(),
      createAiSessionUseCase: sl(),
      deleteAiSessionUseCase: sl(),
      getAiMessagesUseCase: sl(),
      sendAiMessageUseCase: sl(),
      authLocalDataSource: sl<AuthLocalDataSource>(),
    ),
  );
}
