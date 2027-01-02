import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/reports/domain/repositories/reports_repository.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/synchronise/data/datasources/sync_local_data_source.dart';
import 'package:coozy_the_cafe/packages/synchronise/domain/repositories/sync_repository.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'data/datasources/ai_cafe_tool_registry.dart';
import 'data/datasources/ai_chat_local_datasource.dart';
import 'data/datasources/ai_device_capability_datasource.dart';
import 'data/datasources/ai_engine_datasource.dart';
import 'data/datasources/ai_engine_datasource_factory.dart';
import 'data/datasources/ai_image_attachment_helper.dart';
import 'data/datasources/ai_model_download_notifier.dart';
import 'data/datasources/mcp_backend_data_source.dart';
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
  if (!sl.isRegistered<AiImageAttachmentHelper>()) {
    sl.registerLazySingleton<AiImageAttachmentHelper>(
      createAiImageAttachmentHelper,
    );
  }
  if (!sl.isRegistered<McpBackendDataSource>() &&
      sl.isRegistered<BackendConnectionService>()) {
    sl.registerLazySingleton<McpBackendDataSource>(
      () => McpBackendDataSource(
        connectionService: sl<BackendConnectionService>(),
        httpClient: sl.isRegistered<http.Client>() ? sl<http.Client>() : null,
      ),
      dispose: (ds) => ds.dispose(),
    );
  }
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
        mcpDataSource: sl.isRegistered<McpBackendDataSource>()
            ? sl<McpBackendDataSource>()
            : null,
        syncLocalDataSource: sl.isRegistered<SyncLocalDataSource>()
            ? sl<SyncLocalDataSource>()
            : null,
        syncRepository: sl.isRegistered<SyncRepository>()
            ? sl<SyncRepository>()
            : null,
        sharedPreferences: sl.isRegistered<SharedPreferences>()
            ? sl<SharedPreferences>()
            : null,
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
        imageAttachmentHelper: sl.isRegistered<AiImageAttachmentHelper>()
            ? sl<AiImageAttachmentHelper>()
            : null,
        mcpDataSource: sl.isRegistered<McpBackendDataSource>()
            ? sl<McpBackendDataSource>()
            : null,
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
  sl.registerLazySingleton(() => ExtractStructuredMenuUseCase(sl()));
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
      imageAttachmentHelper: sl.isRegistered<AiImageAttachmentHelper>()
          ? sl<AiImageAttachmentHelper>()
          : null,
    ),
  );
}
