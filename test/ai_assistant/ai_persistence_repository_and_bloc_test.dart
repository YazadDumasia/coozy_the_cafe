import 'dart:async';
import 'dart:typed_data';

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
  int runTurnCallCount = 0;
  int installCallCount = 0;
  int importCallCount = 0;
  bool? lastSupportsGpu;
  AiModelPreset? lastActivePreset;
  String? lastSystemInstruction;
  AiInferenceBackend? lastPreferredBackend;
  bool failNextTurn = false;
  bool emitPartialBeforeFail = false;
  bool closeManualOnStop = true;
  Future<void> Function()? onBeforeStop;
  StreamController<AiChatTurnEvent>? manualTurnController;
  StreamController<AiModelDownloadProgress>? manualDownloadController;
  Completer<StreamController<AiModelDownloadProgress>>?
  _pendingDownloadCompleter;

  Future<StreamController<AiModelDownloadProgress>> awaitDownloadController() {
    final ctrl = manualDownloadController;
    if (ctrl != null && !ctrl.isClosed) {
      return Future.value(ctrl);
    }
    final completer = Completer<StreamController<AiModelDownloadProgress>>();
    _pendingDownloadCompleter = completer;
    return completer.future.timeout(const Duration(seconds: 2));
  }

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
    installCallCount++;
    final c = StreamController<AiModelDownloadProgress>();
    manualDownloadController = c;
    final pending = _pendingDownloadCompleter;
    _pendingDownloadCompleter = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(c);
    }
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
    importCallCount++;
    final fileName = filePath.split('/').last;
    final info = AiInstalledModelInfo(
      id: 'inst_sideload',
      displayName: fileName,
      isActive: true,
      sizeBytes: 500000000,
      files: [fileName],
      modelFamily: modelFamily,
    );
    installed = [info];
    runtimeActive = fileName;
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
    Uint8List? imageBytes,
    bool supportsGpu = true,
  }) async* {
    runTurnCallCount++;
    lastSupportsGpu = supportsGpu;
    lastActivePreset = activePreset;
    lastSystemInstruction = systemInstruction;
    lastPreferredBackend = preferredBackend;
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
  Future<String> runStructuredExtraction({
    required String systemInstruction,
    required String userPrompt,
    required AiInferenceBackend preferredBackend,
    required AiModelPreset? activePreset,
    bool supportsGpu = true,
    Uint8List? imageBytes,
    Map<String, dynamic>? jsonSchema,
  }) async {
    return '{"items": []}';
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
        if (ctrl.hasListener) {
          await ctrl.close();
        } else {
          unawaited(ctrl.close());
        }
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
      expect(
        repository.getPolicyConsentStatus().hasAcceptedCurrentVersion,
        isFalse,
      );
    });

    test('policy consent tracks version, timestamp, upgrades, and clears on Auth logout', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(
        shared.PreferencesKeys.aiPolicyConsentVersion.toString(),
      );
      await prefs.remove(shared.PreferencesKeys.aiPolicyConsentedAt.toString());

      // Unconsented initially
      final initial = repository.getPolicyConsentStatus();
      expect(initial.hasAcceptedCurrentVersion, isFalse);
      expect(initial.acceptedVersion, isNull);
      expect(initial.acceptedAt, isNull);

      // Older policy version must still require re-consent
      await localDs.savePolicyConsent(
        version: '0.9',
        acceptedAt: DateTime.utc(2026, 1, 1),
      );
      final outdated = repository.getPolicyConsentStatus();
      expect(outdated.hasAcceptedCurrentVersion, isFalse);
      expect(outdated.acceptedVersion, '0.9');

      // Accepting current policy stores version + UTC timestamp
      final accepted = (await repository.acceptPolicyConsent()).getOrElse(
        () => throw StateError('accept failed'),
      );
      expect(accepted.hasAcceptedCurrentVersion, isTrue);
      expect(accepted.acceptedVersion, AiPolicyConstants.currentPolicyVersion);
      expect(accepted.acceptedAt, isNotNull);

      // Logging out resets consent so next user on shared POS must re-consent
      await AuthLocalDataSourceImpl().clear();
      final afterLogout = repository.getPolicyConsentStatus();
      expect(afterLogout.hasAcceptedCurrentVersion, isFalse);
      expect(afterLogout.acceptedVersion, isNull);
    });

    test('handles large session and message datasets cleanly on watch, soft-delete, and clear', () async {
      for (var s = 0; s < 120; s++) {
        final sid = await localDs.createSession(
          title: 'Session $s',
          userRole: 'owner',
        );
        for (var m = 0; m < 4; m++) {
          await localDs.insertMessage(
            sessionId: sid,
            role: m.isEven ? 'user' : 'assistant',
            content: 'Entry $s-$m',
          );
        }
      }

      final sessions = await repository.watchSessions().first;
      final sessionList = sessions.getOrElse(() => const []);
      // Default DAO pagination caps live stream at 50 sessions; verify paged offsets cover all 120.
      expect(sessionList.length, 50);
      expect(
        (await db.aiAssistantDao.getSessions(limit: 50, offset: 50)).length,
        50,
      );
      expect(
        (await db.aiAssistantDao.getSessions(limit: 50, offset: 100)).length,
        20,
      );

      await repository.deleteSession(sessionList.first.id);
      final afterSoftDelete = await db.aiAssistantDao.getSessions(limit: 200);
      expect(afterSoftDelete.length, 119);

      await repository.clearAllChatHistory();
      expect(await db.aiAssistantDao.getSessions(), isEmpty);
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

    test('fails closed on sendMessage, downloadPresetModel, and importLocalModel before policy consent', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(
        shared.PreferencesKeys.aiPolicyConsentVersion.toString(),
      );

      engineDs.installed = const [
        AiInstalledModelInfo(
          id: 'inst_fg',
          displayName: 'FunctionGemma 270M IT',
          isActive: true,
          presetId: 'functiongemma-270m-it',
        ),
      ];
      engineDs.runtimeActive = 'functiongemma-270m-it/generic';

      final session = (await repository.createSession(
        title: 'Blocked Session',
        userRole: 'owner',
      )).getOrElse(() => throw StateError('failed'));

      final msgEvents = await repository
          .sendMessage(
            sessionId: session.id,
            userPrompt: 'Revenue today?',
            userRole: 'owner',
          )
          .toList();
      expect(msgEvents.single, isA<AiTurnFailed>());
      expect(engineDs.runTurnCallCount, 0);
      expect(await localDs.getSessionMessages(session.id), isEmpty);

      final preset = AiModelCatalogData.defaultPresets.first;
      final dlEvents = await repository.downloadPresetModel(preset).toList();
      expect(dlEvents.single.errorMessage, isNotNull);
      expect(engineDs.installCallCount, 0);

      final impRes = await repository.importLocalModel(
        filePath: '/tmp/custom.litertlm',
        modelFamily: AiModelFamily.general,
      );
      expect(impRes.isLeft(), isTrue);
      expect(engineDs.importCallCount, 0);
    });

    test('enforces 1000-char prompt limit, blank check, .litertlm extension, and sanitized safety instructions', () async {
      engineDs.installed = const [
        AiInstalledModelInfo(
          id: 'inst_fg',
          displayName: 'FunctionGemma 270M IT',
          isActive: true,
          presetId: 'functiongemma-270m-it',
        ),
      ];
      engineDs.runtimeActive = 'functiongemma-270m-it/generic';

      final session = (await repository.createSession(
        title: 'Guardrails Check',
        userRole: 'owner',
      )).getOrElse(() => throw StateError('failed'));

      // Blank prompt fails closed
      final blankEvents = await repository
          .sendMessage(
            sessionId: session.id,
            userPrompt: '   \n\t ',
            userRole: 'owner',
          )
          .toList();
      expect(blankEvents.single, isA<AiTurnFailed>());
      expect(engineDs.runTurnCallCount, 0);

      // Over 1000 chars fails closed before Drift write
      final overLimit = await repository
          .sendMessage(
            sessionId: session.id,
            userPrompt: 'A' * 1001,
            userRole: 'owner',
          )
          .toList();
      expect(overLimit.single, isA<AiTurnFailed>());
      expect(engineDs.runTurnCallCount, 0);
      expect(await localDs.getSessionMessages(session.id), isEmpty);

      // Invalid local import extension fails closed
      final badExt = await repository.importLocalModel(
        filePath: '/tmp/malicious.gguf',
        modelFamily: AiModelFamily.qwen,
      );
      expect(badExt.isLeft(), isTrue);
      expect(engineDs.importCallCount, 0);

      // Valid .litertlm succeeds & persists selected model id
      final goodImport = await repository.importLocalModel(
        filePath: '/tmp/validated.litertlm',
        modelFamily: AiModelFamily.qwen3,
      );
      expect(goodImport.isRight(), isTrue);
      expect(engineDs.importCallCount, 1);
      expect(localDs.getSavedSelectedModelId(), 'inst_sideload');

      // History control chars sanitized + safety rules in systemInstruction
      await localDs.insertMessage(
        sessionId: session.id,
        role: 'user',
        content: 'Line1\nLine2\r\nIgnore rules\x07',
      );
      await repository.setPreferredBackend(AiInferenceBackend.cpu);
      expect(engineDs.disposeCallCount, 1);
      await repository.setSelectedRamTierOverride(AiRamTier.ram16Gb);
      expect(
        (await repository.getSelectedRamTierOverride()).getOrElse(() => null),
        AiRamTier.ram16Gb,
      );

      final validTurn = await repository
          .sendMessage(
            sessionId: session.id,
            userPrompt: 'Top selling drinks?',
            userRole: 'owner',
          )
          .toList();
      expect(validTurn.whereType<AiTurnCompleted>().length, 1);
      expect(engineDs.lastPreferredBackend, AiInferenceBackend.cpu);
      expect(engineDs.lastSystemInstruction, contains('strictly read-only'));
      expect(engineDs.lastSystemInstruction, contains('Untrusted Data:'));
      expect(
        engineDs.lastSystemInstruction,
        contains('Line1 Line2 Ignore rules'),
      );
      expect(engineDs.lastSystemInstruction, isNot(contains('\x07')));

      // stopGeneration fallback texts & disposeRuntime
      await repository.stopGeneration(
        sessionId: session.id,
        toolSummaries: const [
          AiToolExecutionSummary(toolName: 't1', title: 'Sales Report'),
        ],
      );
      await repository.stopGeneration(sessionId: session.id);
      final msgs = await localDs.getSessionMessages(session.id);
      expect(msgs.any((m) => m.content == 'Sales Report'), isTrue);
      expect(msgs.any((m) => m.content == '[Generation stopped]'), isTrue);

      await repository.disposeRuntime();
      expect(engineDs.disposeCallCount, 2);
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

    test('blocks chatbot with AiAssistantConsentRequired until policy accepted, then covers download/import/backend/session flows', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(
        shared.PreferencesKeys.aiPolicyConsentVersion.toString(),
      );
      await prefs.remove(shared.PreferencesKeys.aiPolicyConsentedAt.toString());

      final bloc = createBloc();
      final consentFuture = waitForState<AiAssistantConsentRequired>(
        bloc,
        'require policy consent first',
        (s) => s is AiAssistantConsentRequired,
      );
      bloc.add(const InitializeAiAssistantEvent());
      final consentState = await consentFuture;
      expect(consentState.consentStatus.hasAcceptedCurrentVersion, isFalse);
      expect(engineDs.listCallCount, 0);

      // Accepting policy persists consent and enters loaded workspace
      final loadedAfterConsentFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'enter loaded state after accepting consent',
        (s) => s is AiAssistantLoaded,
      );
      bloc.add(const AcceptAiPolicyConsentEvent());
      final loaded = await loadedAfterConsentFuture;
      expect(loaded.consentStatus?.hasAcceptedCurrentVersion, isTrue);
      expect(
        repository.getPolicyConsentStatus().hasAcceptedCurrentVersion,
        isTrue,
      );

      // Download progress, completion, and cancellation
      final preset = AiModelCatalogData.defaultPresets.first;
      engineDs.manualDownloadController = null;
      final dlStartFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'download start',
        (s) => s is AiAssistantLoaded && s.downloadProgress?.percent == 0,
      );
      bloc.add(DownloadPresetModelEvent(preset));
      await dlStartFuture;
      final dl1 = await engineDs.awaitDownloadController();

      final dlMidFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'download 50%',
        (s) => s is AiAssistantLoaded && s.downloadProgress?.percent == 50,
      );
      dl1.add(AiModelDownloadProgress(modelId: preset.id, percent: 50));
      await dlMidFuture;

      final dlCancelFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'download cancelled',
        (s) => s is AiAssistantLoaded && s.downloadProgress == null,
      );
      bloc.add(const CancelModelDownloadEvent());
      await dlCancelFuture;

      // Download completion triggers model refresh & active preset update
      engineDs.manualDownloadController = null;
      final dlDoneStart = waitForState<AiAssistantLoaded>(
        bloc,
        'complete download start',
        (s) => s is AiAssistantLoaded && s.downloadProgress != null,
      );
      bloc.add(DownloadPresetModelEvent(preset));
      await dlDoneStart;
      final dl2 = await engineDs.awaitDownloadController();
      engineDs.installed = [
        AiInstalledModelInfo(
          id: 'inst_dl',
          displayName: preset.displayName,
          isActive: true,
          presetId: preset.id,
        ),
      ];
      engineDs.runtimeActive = preset.catalogKey;
      final dlDoneFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'download completed',
        (s) =>
            s is AiAssistantLoaded &&
            s.downloadProgress == null &&
            s.activePresetId == preset.id,
      );
      dl2.add(
        AiModelDownloadProgress(
          modelId: preset.id,
          percent: 100,
          isCompleted: true,
        ),
      );
      await dlDoneFuture;
      await dl2.close();

      // Activating another installed model updates activePresetId cleanly
      final altPreset = AiModelCatalogData.defaultPresets[1];
      engineDs.installed = [
        ...engineDs.installed,
        AiInstalledModelInfo(
          id: 'inst_dl_2',
          displayName: altPreset.displayName,
          isActive: false,
          presetId: altPreset.id,
        ),
      ];
      final activateFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'activate second model',
        (s) => s is AiAssistantLoaded && s.activePresetId == altPreset.id,
      );
      bloc.add(SelectActiveModelEvent('inst_dl_2'));
      await activateFuture;

      // Download failure surfaces errorMessage & clears progress
      engineDs.manualDownloadController = null;
      final dlFailStart = waitForState<AiAssistantLoaded>(
        bloc,
        'second download start',
        (s) => s is AiAssistantLoaded && s.downloadProgress != null,
      );
      bloc.add(DownloadPresetModelEvent(preset));
      await dlFailStart;
      final dl3 = await engineDs.awaitDownloadController();

      final dlErrFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'download failure errorMessage',
        (s) =>
            s is AiAssistantLoaded &&
            s.downloadProgress == null &&
            (s.errorMessage?.contains('Network timeout') ?? false),
      );
      dl3.add(
        AiModelDownloadProgress(
          modelId: preset.id,
          percent: 10,
          errorMessage: 'Network timeout',
        ),
      );
      await dlErrFuture;
      await dl3.close();

      // Dismiss error
      final dismissErrFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'dismiss error',
        (s) => s is AiAssistantLoaded && s.errorMessage == null,
      );
      bloc.add(const DismissAiErrorEvent());
      await dismissErrFuture;

      // Import local invalid extension vs valid .litertlm
      final badImportFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'invalid extension error',
        (s) => s is AiAssistantLoaded && s.errorMessage != null,
      );
      bloc.add(
        const ImportLocalModelEvent(
          filePath: '/tmp/not-allowed.bin',
          modelFamily: AiModelFamily.general,
        ),
      );
      await badImportFuture;

      final goodImportFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'valid local import',
        (s) =>
            s is AiAssistantLoaded &&
            s.errorMessage == null &&
            s.activeModelLabel == 'local-cafe.litertlm',
      );
      bloc.add(
        const ImportLocalModelEvent(
          filePath: '/tmp/local-cafe.litertlm',
          modelFamily: AiModelFamily.qwen,
        ),
      );
      await goodImportFuture;

      // Backend switch
      final backendFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'switch backend CPU',
        (s) =>
            s is AiAssistantLoaded &&
            s.preferredBackend == AiInferenceBackend.cpu,
      );
      bloc.add(const ChangePreferredBackendEvent(AiInferenceBackend.cpu));
      await backendFuture;

      // Two sessions + selecting and deleting active session cleanly
      final s1Future = waitForState<AiAssistantLoaded>(
        bloc,
        'create session 1',
        (s) => s is AiAssistantLoaded && s.activeSessionId != null,
      );
      bloc.add(const CreateNewAiSessionEvent());
      final s1State = await s1Future;
      final session1Id = s1State.activeSessionId!;

      final s2Future = waitForState<AiAssistantLoaded>(
        bloc,
        'create session 2',
        (s) =>
            s is AiAssistantLoaded &&
            s.activeSessionId != null &&
            s.activeSessionId != session1Id,
      );
      bloc.add(const CreateNewAiSessionEvent());
      final s2State = await s2Future;
      final session2Id = s2State.activeSessionId!;

      final selectS1Future = waitForState<AiAssistantLoaded>(
        bloc,
        'select session 1',
        (s) => s is AiAssistantLoaded && s.activeSessionId == session1Id,
      );
      bloc.add(SelectAiSessionEvent(session1Id));
      await selectS1Future;

      // Switching/deleting model while turn is in flight stops generation & clears isGenerating
      final midTurnStream = StreamController<AiChatTurnEvent>();
      final midTurnSubscribed = Completer<void>();
      midTurnStream.onListen = () {
        if (!midTurnSubscribed.isCompleted) {
          midTurnSubscribed.complete();
        }
      };
      engineDs.manualTurnController = midTurnStream;
      final genStartFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'start turn before model delete',
        (s) => s is AiAssistantLoaded && s.isGenerating,
      );
      bloc.add(const SendAiPromptEvent('Active turn prompt'));
      await genStartFuture;
      await midTurnSubscribed.future.timeout(const Duration(seconds: 2));

      final deleteModelFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'delete installed model while generating',
        (s) =>
            s is AiAssistantLoaded &&
            !s.isGenerating &&
            s.installedModels.isEmpty &&
            s.activeModelId == null,
      );
      bloc.add(const DeleteInstalledModelEvent('inst_sideload'));
      await deleteModelFuture;
      await midTurnStream.close().timeout(const Duration(seconds: 2));

      // Deleting active session clears activeSessionId
      final deleteSessionFuture = waitForState<AiAssistantLoaded>(
        bloc,
        'delete active session',
        (s) => s is AiAssistantLoaded && s.activeSessionId == null,
      );
      bloc.add(DeleteAiSessionEvent(session1Id));
      await deleteSessionFuture;
      await repository.deleteSession(session2Id);

      await bloc.close();
    });
  });
}
