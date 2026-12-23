import 'dart:async';

import 'package:coozy_the_cafe/packages/ai_assistant/coozy_ai_assistant.dart';
import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDeviceCapabilityDataSource implements AiDeviceCapabilityDataSource {
  AiDeviceCapability capability = const AiDeviceCapability(
    isSupportedPlatform: true,
    isWeb: false,
    physicalRamMb: 8192,
    detectedRamTier: AiRamTier.ram8Gb,
    supportsGpu: false,
    deviceSummary: 'Android 15 • Test Device',
    availableRamMb: 3200,
    freeDiskSpaceMb: 4000,
    totalDiskSpaceMb: 64000,
  );

  @override
  AiDeviceCapability? get cachedCapability => capability;

  @override
  Future<AiDeviceCapability> detectCapability() async => capability;
}

class _FakeEngineDataSource implements AiEngineDataSource {
  List<AiInstalledModelInfo> installed = const [];
  String? runtimeActive;
  int listCallCount = 0;
  int activateCallCount = 0;
  int disposeCallCount = 0;
  int stopCallCount = 0;
  bool? lastSupportsGpu;
  AiModelPreset? lastActivePreset;
  bool failNextTurn = false;
  bool emitPartialBeforeFail = false;
  bool closeManualOnStop = true;
  Future<void> Function()? onBeforeStop;
  StreamController<AiChatTurnEvent>? manualTurnController;
  StreamController<AiModelDownloadProgress>? manualDownloadController;

  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<List<AiInstalledModelInfo>> listInstalledModels() async {
    listCallCount++;
    return installed;
  }

  @override
  Future<String?> getActiveModelIdentifier() async => runtimeActive;

  @override
  Stream<AiModelDownloadProgress> installPresetModel(AiModelPreset preset) {
    final c = StreamController<AiModelDownloadProgress>();
    manualDownloadController = c;
    return c.stream;
  }

  @override
  Future<void> cancelActiveDownload() async {
    manualDownloadController?.add(
      const AiModelDownloadProgress(
        modelId: 'cancelled',
        percent: 0,
        isCancelled: true,
      ),
    );
    await manualDownloadController?.close();
  }

  @override
  Future<AiInstalledModelInfo> importLocalModel({
    required String filePath,
    required AiModelFamily modelFamily,
  }) async {
    final info = AiInstalledModelInfo(
      id: 'inst_sideload',
      displayName: filePath.split('/').last,
      isActive: true,
      sizeBytes: 500000000,
      files: [filePath.split('/').last],
      modelFamily: modelFamily,
    );
    installed = [info];
    runtimeActive = filePath.split('/').last;
    return info;
  }

  @override
  Future<void> activateInstalledModel(String installationOrFileId) async {
    activateCallCount++;
    runtimeActive = installationOrFileId;
    installed = installed
        .map(
          (m) => AiInstalledModelInfo(
            id: m.id,
            displayName: m.displayName,
            isActive:
                m.id == installationOrFileId ||
                m.presetId == installationOrFileId ||
                m.files.contains(installationOrFileId),
            sizeBytes: m.sizeBytes,
            presetId: m.presetId,
            catalogVariant: m.catalogVariant,
            files: m.files,
            modelFamily: m.modelFamily,
          ),
        )
        .toList();
  }

  @override
  Future<void> uninstallModel(String installationOrFileId) async {
    installed = installed
        .where(
          (m) =>
              m.id != installationOrFileId &&
              m.presetId != installationOrFileId,
        )
        .toList();
    if (installed.isEmpty) runtimeActive = null;
  }

  @override
  Stream<AiChatTurnEvent> runChatTurn({
    required int sessionId,
    required String userPrompt,
    required String userRole,
    required String systemInstruction,
    required AiInferenceBackend preferredBackend,
    required AiCafeToolExecutor toolExecutor,
    required AiModelPreset? activePreset,
    bool supportsGpu = true,
  }) async* {
    lastSupportsGpu = supportsGpu;
    lastActivePreset = activePreset;
    if (manualTurnController != null) {
      yield* manualTurnController!.stream;
      return;
    }
    if (failNextTurn) {
      if (emitPartialBeforeFail) {
        yield const AiTurnTextDelta('Partial revenue');
      }
      yield const AiTurnFailed('Engine error');
      return;
    }
    final res = await toolExecutor.execute('get_business_overview', const {});
    yield const AiTurnToolRunning('get_business_overview');
    yield AiTurnToolCompleted(res.uiSummary);
    yield const AiTurnTextDelta('Today revenue is ');
    yield const AiTurnTextDelta('\$0.00.');
  }

  @override
  Future<void> stopGeneration() async {
    stopCallCount++;
    if (onBeforeStop != null) {
      await onBeforeStop!();
    }
    if (closeManualOnStop) {
      final ctrl = manualTurnController;
      manualTurnController = null;
      if (ctrl != null && !ctrl.isClosed) {
        await ctrl.close();
      }
    }
  }

  @override
  Future<void> disposeSession() async {
    disposeCallCount++;
    runtimeActive = null;
  }
}

class _FakeToolExecutor implements AiCafeToolExecutor {
  @override
  List<AiToolSchema> get toolSchemas => const [];

  @override
  Future<AiToolExecutionResult> execute(
    String name,
    Map<String, dynamic> args,
  ) async {
    return AiToolExecutionResult(
      modelPayload: {'tool': name, 'today_orders': 4},
      uiSummary: AiToolExecutionSummary(
        toolName: name,
        title: 'Business Overview',
        metrics: const [AiToolMetricItem(label: 'Today Orders', value: '4')],
      ),
    );
  }
}

class _FakeAuthLocalDataSource implements AuthLocalDataSource {
  String? userRole = 'owner';
  bool superUser = false;

  @override
  String? getUserRole() => userRole;

  @override
  bool getSuperUserFlag() => superUser;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late CoozyDatabase db;
  late _FakeDeviceCapabilityDataSource capDs;
  late _FakeEngineDataSource engineDs;
  late AiChatLocalDataSource localDs;
  late AiAssistantRepositoryImpl repository;
  late _FakeAuthLocalDataSource authDs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      shared.PreferencesKeys.token.toString(): 'secret_token_value',
      shared.PreferencesKeys.isLoggedIn.toString(): true,
      shared.PreferencesKeys.aiPolicyConsentVersion.toString():
          AiPolicyConstants.currentPolicyVersion,
      'fea_v2_manifest_1': '{"id":"inst_1"}',
      'model_index': '["m1"]',
      'model_m1': 'meta',
      'protected_files': '["gemma.litertlm"]',
      'external_paths': '[]',
      'active_inference_identity': 'gemma-4-e2b-it',
      'active_installation_id': 'inst_1',
      'installed_model_file_name': 'gemma-4-E2B-it.litertlm',
      'pending_copy_releases': '[]',
    });
    await shared.LocalManager.preferencesInit();

    db = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
    capDs = _FakeDeviceCapabilityDataSource();
    engineDs = _FakeEngineDataSource();
    localDs = AiChatLocalDataSource(
      dao: db.aiAssistantDao,
      localManager: shared.LocalManager.instance,
    );
    repository = AiAssistantRepositoryImpl(
      capabilityDataSource: capDs,
      engineDataSource: engineDs,
      localDataSource: localDs,
      toolExecutor: _FakeToolExecutor(),
      ramCatalogService: const AiRamCatalogService(),
    );
    authDs = _FakeAuthLocalDataSource();
  });

  tearDown(() async {
    await db.close();
  });

  AiAssistantBloc createBloc() {
    return AiAssistantBloc(
      manageAiPolicyConsentUseCase: ManageAiPolicyConsentUseCase(repository),
      detectCapabilityUseCase: DetectAiDeviceCapabilityUseCase(repository),
      getAiModelsUseCase: GetAiModelsUseCase(repository),
      downloadAiModelUseCase: DownloadAiModelUseCase(repository),
      importLocalAiModelUseCase: ImportLocalAiModelUseCase(repository),
      selectAiModelUseCase: SelectAiModelUseCase(repository),
      setPreferredBackendUseCase: SetAiPreferredBackendUseCase(repository),
      deleteAiModelUseCase: DeleteAiModelUseCase(repository),
      watchAiSessionsUseCase: WatchAiSessionsUseCase(repository),
      createAiSessionUseCase: CreateAiSessionUseCase(repository),
      deleteAiSessionUseCase: DeleteAiSessionUseCase(repository),
      getAiMessagesUseCase: GetAiMessagesUseCase(repository),
      sendAiMessageUseCase: SendAiMessageUseCase(repository),
      authLocalDataSource: authDs,
    );
  }

  group('AiAssistantDao & LocalManager persistence contracts', () {
    test(
      'getMessagesForSession returns newest 200 messages chronologically',
      () async {
        final sessionId = await localDs.createSession(
          title: 'Long Thread',
          userRole: 'owner',
        );
        for (var i = 1; i <= 250; i++) {
          await localDs.insertMessage(
            sessionId: sessionId,
            role: i.isOdd ? 'user' : 'assistant',
            content: 'Message #$i',
          );
        }

        final msgs = await localDs.getSessionMessages(sessionId);
        expect(msgs.length, 200);
        expect(msgs.first.content, 'Message #51');
        expect(msgs.last.content, 'Message #250');
      },
    );

    test('clearAllChatHistory + LocalManager.clearAll purge Drift chat but preserve SDK keys', () async {
      final sessionId = await localDs.createSession(
        title: 'Sales Thread',
        userRole: 'owner',
      );
      await localDs.insertMessage(
        sessionId: sessionId,
        role: 'user',
        content: 'Hello',
      );

      await repository.clearAllChatHistory();
      await shared.LocalManager.instance.clearAll();

      expect(engineDs.disposeCallCount, 1);
      expect(await db.aiAssistantDao.getSessions(), isEmpty);
      expect(await localDs.getSessionMessages(sessionId), isEmpty);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(shared.PreferencesKeys.token.toString()), isNull);
      expect(prefs.getString('fea_v2_manifest_1'), '{"id":"inst_1"}');
      expect(prefs.getString('model_index'), '["m1"]');
      expect(prefs.getString('model_m1'), 'meta');
      expect(prefs.getString('protected_files'), '["gemma.litertlm"]');
      expect(prefs.getString('external_paths'), '[]');
      expect(prefs.getString('active_inference_identity'), 'gemma-4-e2b-it');
      expect(prefs.getString('active_installation_id'), 'inst_1');
      expect(
        prefs.getString('installed_model_file_name'),
        'gemma-4-E2B-it.litertlm',
      );
      expect(prefs.getString('pending_copy_releases'), '[]');
    });
  });

  group('AiAssistantRepositoryImpl lifecycle & bug-fix contracts', () {
    test('getModelsSnapshot and getInstalledModels are read-only (no activateInstalledModel)', () async {
      engineDs.installed = const [
        AiInstalledModelInfo(
          id: 'inst_fg',
          displayName: 'FunctionGemma 270M IT',
          isActive: false,
          presetId: 'functiongemma-270m-it',
        ),
      ];
      engineDs.runtimeActive = null;

      final snapshot = await repository.getModelsSnapshot();
      expect(snapshot.isRight(), isTrue);
      expect(engineDs.listCallCount, 1);
      expect(engineDs.activateCallCount, 0);

      final installed = await repository.getInstalledModels();
      expect(installed.isRight(), isTrue);
      expect(engineDs.activateCallCount, 0);
    });

    test('sendMessage aborts before writing Drift prompt when no model is installed', () async {
      final session = (await repository.createSession(
        title: 'Test',
        userRole: 'owner',
      )).getOrElse(() => throw StateError('failed'));

      final events = await repository
          .sendMessage(
            sessionId: session.id,
            userPrompt: 'Sales today?',
            userRole: 'owner',
          )
          .toList();

      expect(events.length, 1);
      expect(events.first, isA<AiTurnFailed>());
      expect(await localDs.getSessionMessages(session.id), isEmpty);
    });

    test('sendMessage activates first disk model post-clear, forwards supportsGpu, and preserves mid-stream errors', () async {
      engineDs.installed = const [
        AiInstalledModelInfo(
          id: 'inst_fg',
          displayName: 'FunctionGemma 270M IT',
          isActive: false,
          presetId: 'functiongemma-270m-it',
          catalogVariant: 'functiongemma-270m-it/generic',
          files: ['functiongemma-270M-it.litertlm'],
        ),
      ];
      engineDs.runtimeActive = null;
      capDs.capability = const AiDeviceCapability(
        isSupportedPlatform: true,
        isWeb: false,
        physicalRamMb: 4096,
        detectedRamTier: AiRamTier.ram4Gb,
        supportsGpu: false,
        deviceSummary: 'Low-RAM Android',
      );

      final session = (await repository.createSession(
        title: 'Real Hash Check',
        userRole: 'owner',
      )).getOrElse(() => throw StateError('failed'));
      expect(session.hashId.startsWith('session_'), isFalse);

      engineDs.failNextTurn = true;
      engineDs.emitPartialBeforeFail = true;

      final events = await repository
          .sendMessage(
            sessionId: session.id,
            userPrompt: 'How many orders?',
            userRole: 'owner',
          )
          .toList();

      expect(engineDs.activateCallCount, 1);
      expect(engineDs.lastSupportsGpu, isFalse);
      final completed = events.whereType<AiTurnCompleted>().single;
      expect(completed.message.isError, isTrue);
      expect(completed.message.content, contains('Partial revenue'));
      expect(completed.message.content, contains('[Error: Engine error]'));
      expect(completed.message.hashId.startsWith('msg_'), isFalse);
    });

    test('deleteInstalledModel clears aiSelectedModelId matched via sideload filename', () async {
      engineDs.installed = const [
        AiInstalledModelInfo(
          id: 'inst_custom',
          displayName: 'Custom Renamed Display',
          isActive: true,
          files: ['custom-weights.litertlm'],
        ),
      ];
      await localDs.saveSelectedModelId('custom-weights.litertlm');

      await repository.deleteInstalledModel('inst_custom');
      expect(localDs.getSavedSelectedModelId(), isNull);
    });
  });

  group('AiAssistantBloc state transitions & concurrency', () {
    test(
      'emits AiAssistantUnsupported for unauthorized role or Web platform',
      () async {
        authDs.userRole = 'waiter';
        final bloc = createBloc();
        final unauthFuture = bloc.stream.firstWhere(
          (s) => s is AiAssistantUnsupported,
        );
        bloc.add(const InitializeAiAssistantEvent());
        final unauthState = await unauthFuture as AiAssistantUnsupported;
        expect(unauthState.reasonKey, 'ai_assistant_unauthorized_msg');
        await bloc.close();

        authDs.userRole = 'owner';
        capDs.capability = const AiDeviceCapability(
          isSupportedPlatform: false,
          isWeb: true,
          unsupportedReasonKey: 'ai_assistant_unsupported_web',
          physicalRamMb: 0,
          detectedRamTier: AiRamTier.ram2Gb,
          supportsGpu: false,
          deviceSummary: 'Web',
        );
        final webBloc = createBloc();
        final webFuture = webBloc.stream.firstWhere(
          (s) => s is AiAssistantUnsupported,
        );
        webBloc.add(const InitializeAiAssistantEvent());
        final webState = await webFuture as AiAssistantUnsupported;
        expect(webState.reasonKey, 'ai_assistant_unsupported_web');
        await webBloc.close();
      },
    );

    Future<T> waitForState<T extends AiAssistantState>(
      AiAssistantBloc bloc,
      String step,
      bool Function(AiAssistantState) predicate,
    ) {
      return bloc.stream
          .firstWhere(predicate)
          .timeout(
            const Duration(seconds: 2),
            onTimeout: () =>
                fail('Timed out waiting for: $step (state=${bloc.state})'),
          )
          .then((s) => s as T);
    }

    test('initializes single-snapshot telemetry, runs turn, stops cleanly, and drops stale session events', () async {
      engineDs.installed = const [
        AiInstalledModelInfo(
          id: 'inst_fg',
          displayName: 'FunctionGemma 270M IT',
          isActive: true,
          presetId: 'functiongemma-270m-it',
        ),
      ];
      engineDs.runtimeActive = 'functiongemma-270m-it/generic';

      final bloc = createBloc();
      final initFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'init',
        (s) => s is AiAssistantLoaded,
      );
      bloc.add(const InitializeAiAssistantEvent());
      final initState = await initFuture;

      expect(initState.activePresetId, 'functiongemma-270m-it');
      expect(initState.capability.availableRamMb, 3200);
      expect(initState.capability.freeDiskSpaceMb, 4000);
      expect(engineDs.listCallCount, 1);

      // Update hardware telemetry via RefreshAiDeviceMetricsEvent
      capDs.capability = const AiDeviceCapability(
        isSupportedPlatform: true,
        isWeb: false,
        physicalRamMb: 8192,
        detectedRamTier: AiRamTier.ram8Gb,
        supportsGpu: false,
        deviceSummary: 'Android 15',
        availableRamMb: 900,
        freeDiskSpaceMb: 250,
        isLowMemoryNow: true,
      );
      final refreshFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'refresh metrics',
        (s) => s is AiAssistantLoaded && s.capability.isLowMemoryNow,
      );
      bloc.add(const RefreshAiDeviceMetricsEvent());
      final lowMemState = await refreshFuture;
      expect(
        lowMemState.evaluatedPresets
            .firstWhere((e) => e.preset.id == 'gemma-4-e2b-it')
            .compatibility,
        AiModelCompatibility.heavyWarning,
      );
      expect(
        lowMemState.evaluatedPresets
            .firstWhere((e) => e.preset.id == 'qwen2.5-1.5b-instruct-q8')
            .compatibility,
        AiModelCompatibility.heavyWarning,
      );

      // Update live telemetry to 8 GB phone with ~3.8 GB (3,891 MB) free
      capDs.capability = const AiDeviceCapability(
        isSupportedPlatform: true,
        isWeb: false,
        physicalRamMb: 8192,
        detectedRamTier: AiRamTier.ram8Gb,
        supportsGpu: true,
        deviceSummary: 'Android 15',
        availableRamMb: 3891,
        freeDiskSpaceMb: 8000,
        isLowMemoryNow: false,
      );
      final busy8GbFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'refresh 8GB 3.8GB free metrics',
        (s) => s is AiAssistantLoaded && s.capability.availableRamMb == 3891,
      );
      bloc.add(const RefreshAiDeviceMetricsEvent());
      final busy8GbState = await busy8GbFuture;
      expect(
        busy8GbState.evaluatedPresets
            .firstWhere((e) => e.preset.id == 'qwen2.5-1.5b-instruct-q8')
            .compatibility,
        AiModelCompatibility.recommended,
      );
      expect(
        busy8GbState.evaluatedPresets
            .firstWhere((e) => e.preset.id == 'gemma-4-e2b-it')
            .compatibility,
        AiModelCompatibility.compatible,
      );

      // Switch RAM tier to 24 GB then 32 GB
      final tier24Future = waitForState<AiAssistantLoaded>(
        bloc,
        'switch RAM tier 24 GB',
        (s) => s is AiAssistantLoaded && s.selectedRamTier == AiRamTier.ram24Gb,
      );
      bloc.add(const SelectAiRamTierEvent(AiRamTier.ram24Gb));
      final tier24State = await tier24Future;
      expect(
        tier24State.evaluatedPresets
            .firstWhere((e) => e.preset.id == 'gemma-4-26b-a4b-it-gpu')
            .compatibility,
        AiModelCompatibility.heavyWarning,
      );

      final tierFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'switch RAM tier 32 GB',
        (s) => s is AiAssistantLoaded && s.selectedRamTier == AiRamTier.ram32Gb,
      );
      bloc.add(const SelectAiRamTierEvent(AiRamTier.ram32Gb));
      await tierFuture;

      // Complete real tool + text turn
      final turnFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'first turn complete',
        (s) =>
            s is AiAssistantLoaded && !s.isGenerating && s.messages.length == 2,
      );
      bloc.add(const SendAiPromptEvent('Sales overview please'));
      final loadedAfterTurn = await turnFuture;

      expect(loadedAfterTurn.messages.first.role, AiMessageRole.user);
      expect(loadedAfterTurn.messages.last.role, AiMessageRole.assistant);
      expect(loadedAfterTurn.messages.last.toolSummaries, isNotEmpty);

      // Manual controlled turn to test StopAiGenerationEvent persists partial text
      // and drops any in-flight token arriving while stopGeneration runs.
      final manualStream = StreamController<AiChatTurnEvent>();
      engineDs.manualTurnController = manualStream;
      engineDs.onBeforeStop = () async {
        if (!manualStream.isClosed) {
          manualStream.add(const AiTurnTextDelta('Stale native delta'));
        }
      };
      final streamingStartFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'partial start',
        (s) => s is AiAssistantLoaded && s.isGenerating,
      );
      bloc.add(const SendAiPromptEvent('Partial check'));
      await streamingStartFuture;

      final deltaFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'partial delta',
        (s) => s is AiAssistantLoaded && s.streamingText == 'Halfway answer',
      );
      manualStream.add(const AiTurnTextDelta('Halfway answer'));
      await deltaFuture;

      final stopFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'stop persist Halfway answer',
        (s) =>
            s is AiAssistantLoaded &&
            !s.isGenerating &&
            s.messages.any((m) => m.content == 'Halfway answer'),
      );
      bloc.add(const StopAiGenerationEvent());
      final stoppedState = await stopFuture;
      engineDs.onBeforeStop = null;
      expect(stoppedState.streamingText, isEmpty);
      expect(
        stoppedState.messages
            .where((m) => m.content == 'Halfway answer')
            .length,
        1,
      );
      expect(
        stoppedState.messages.any(
          (m) => m.content.contains('Stale native delta'),
        ),
        isFalse,
      );
      await manualStream.close().timeout(
        const Duration(seconds: 2),
        onTimeout: () => fail('Timed out closing manualStream'),
      );

      // Switch to a brand new session while slow turn is still in flight; stale
      // deltas for the old sessionId/turnToken must not pollute the new session.
      final slowStream = StreamController<AiChatTurnEvent>();
      engineDs.manualTurnController = slowStream;
      engineDs.closeManualOnStop = false;
      final slowStartFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'slow turn start',
        (s) => s is AiAssistantLoaded && s.isGenerating,
      );
      bloc.add(const SendAiPromptEvent('Slow turn'));
      await slowStartFuture;

      final newSessionFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'new session created',
        (s) => s is AiAssistantLoaded && !s.isGenerating && s.messages.isEmpty,
      );
      slowStream.add(const AiTurnTextDelta('Stale pre-switch delta'));
      bloc.add(const CreateNewAiSessionEvent());
      final freshState = await newSessionFuture;
      expect(
        freshState.activeSessionId,
        isNot(loadedAfterTurn.activeSessionId),
      );
      slowStream.add(const AiTurnTextDelta('Stale post-switch delta'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final settledFresh = bloc.state as AiAssistantLoaded;
      expect(settledFresh.messages, isEmpty);
      expect(settledFresh.streamingText, isEmpty);
      expect(settledFresh.isGenerating, isFalse);

      engineDs.closeManualOnStop = true;
      engineDs.manualTurnController = null;
      await slowStream.close().timeout(
        const Duration(seconds: 2),
        onTimeout: () => fail('Timed out closing slowStream'),
      );
      await bloc.close();
    });
  });
}
