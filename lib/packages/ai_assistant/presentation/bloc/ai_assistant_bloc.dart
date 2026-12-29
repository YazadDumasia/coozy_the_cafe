import 'dart:async';
import 'dart:typed_data';

import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/ai_image_attachment_helper.dart';

import '../../domain/entities/ai_chat_models.dart';
import '../../domain/entities/ai_device_capability.dart';
import '../../domain/entities/ai_model_preset.dart';
import '../../domain/entities/ai_policy_consent.dart';
import '../../domain/entities/ai_ram_tier.dart';
import '../../domain/services/ai_access_policy.dart';
import '../../domain/usecases/ai_assistant_usecases.dart';

part 'ai_assistant_event.dart';
part 'ai_assistant_state.dart';

class AiAssistantBloc extends Bloc<AiAssistantEvent, AiAssistantState> {
  AiAssistantBloc({
    required this.manageAiPolicyConsentUseCase,
    required this.detectCapabilityUseCase,
    required this.getAiModelsUseCase,
    required this.downloadAiModelUseCase,
    required this.importLocalAiModelUseCase,
    required this.selectAiModelUseCase,
    required this.setPreferredBackendUseCase,
    required this.deleteAiModelUseCase,
    required this.watchAiSessionsUseCase,
    required this.createAiSessionUseCase,
    required this.deleteAiSessionUseCase,
    required this.getAiMessagesUseCase,
    required this.sendAiMessageUseCase,
    required this.authLocalDataSource,
    this.imageAttachmentHelper,
  }) : super(const AiAssistantInitial()) {
    on<InitializeAiAssistantEvent>(_onInitialize);
    on<AcceptAiPolicyConsentEvent>(_onAcceptPolicyConsent);
    on<RefreshAiDeviceMetricsEvent>(_onRefreshDeviceMetrics);
    on<SelectAiRamTierEvent>(_onSelectRamTier);
    on<DownloadPresetModelEvent>(_onDownloadPresetModel);
    on<CancelModelDownloadEvent>(_onCancelModelDownload);
    on<ImportLocalModelEvent>(_onImportLocalModel);
    on<SelectActiveModelEvent>(_onSelectActiveModel);
    on<ChangePreferredBackendEvent>(_onChangePreferredBackend);
    on<DeleteInstalledModelEvent>(_onDeleteInstalledModel);
    on<SelectAiSessionEvent>(_onSelectSession);
    on<CreateNewAiSessionEvent>(_onCreateNewSession);
    on<DeleteAiSessionEvent>(_onDeleteSession);
    on<SendAiPromptEvent>(_onSendPrompt);
    on<StopAiGenerationEvent>(_onStopGeneration);
    on<DismissAiErrorEvent>(_onDismissError);
    on<_AiSessionsUpdatedEvent>(_onSessionsUpdated);
    on<_AiDownloadProgressUpdatedEvent>(_onDownloadProgressUpdated);
    on<_AiChatTurnEventReceived>(_onChatTurnEvent);
  }

  final ManageAiPolicyConsentUseCase manageAiPolicyConsentUseCase;
  final DetectAiDeviceCapabilityUseCase detectCapabilityUseCase;
  final GetAiModelsUseCase getAiModelsUseCase;
  final DownloadAiModelUseCase downloadAiModelUseCase;
  final ImportLocalAiModelUseCase importLocalAiModelUseCase;
  final SelectAiModelUseCase selectAiModelUseCase;
  final SetAiPreferredBackendUseCase setPreferredBackendUseCase;
  final DeleteAiModelUseCase deleteAiModelUseCase;
  final WatchAiSessionsUseCase watchAiSessionsUseCase;
  final CreateAiSessionUseCase createAiSessionUseCase;
  final DeleteAiSessionUseCase deleteAiSessionUseCase;
  final GetAiMessagesUseCase getAiMessagesUseCase;
  final SendAiMessageUseCase sendAiMessageUseCase;
  final AuthLocalDataSource authLocalDataSource;
  final AiImageAttachmentHelper? imageAttachmentHelper;

  StreamSubscription<Either<dynamic, List<AiChatSession>>>? _sessionsSub;
  StreamSubscription<AiModelDownloadProgress>? _downloadSub;
  StreamSubscription<AiChatTurnEvent>? _turnSub;
  int _activeTurnToken = 0;
  bool _creatingSessionInFlight = false;

  Future<void> _cancelActiveTurn({
    bool stopEngine = true,
    int? persistSessionId,
    String partialText = '',
    String partialThinking = '',
    List<AiToolExecutionSummary> partialSummaries = const [],
  }) async {
    _activeTurnToken++;
    final sub = _turnSub;
    _turnSub = null;
    if (stopEngine && (sub != null || persistSessionId != null)) {
      await sendAiMessageUseCase.stopGeneration(
        sessionId: persistSessionId,
        partialText: partialText,
        partialThinking: partialThinking,
        toolSummaries: partialSummaries,
      );
    }
    if (sub != null) {
      try {
        await sub.cancel().timeout(const Duration(milliseconds: 500));
      } catch (_) {}
    }
  }

  Future<void> _onInitialize(
    InitializeAiAssistantEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    emit(const AiAssistantLoading());
    final capRes = await detectCapabilityUseCase();
    final capability = capRes.fold((_) => null, (c) => c);
    if (capability == null) {
      emit(
        const AiAssistantUnsupported(
          reasonKey: 'ai_assistant_unsupported_platform',
        ),
      );
      return;
    }

    final roleStr = authLocalDataSource.getUserRole() ?? 'staff';
    final isSuperUser = authLocalDataSource.getSuperUserFlag();
    final allowed = AiAccessPolicy.canAccess(
      capability: capability,
      userRole: roleStr,
      isSuperUser: isSuperUser,
    );
    if (!allowed) {
      final reason = (!capability.isSupportedPlatform || capability.isWeb)
          ? (capability.unsupportedReasonKey ??
                'ai_assistant_unsupported_platform')
          : 'ai_assistant_unauthorized_msg';
      emit(AiAssistantUnsupported(reasonKey: reason, capability: capability));
      return;
    }

    final consentStatus = manageAiPolicyConsentUseCase.getStatus();
    if (!consentStatus.hasAcceptedCurrentVersion) {
      emit(
        AiAssistantConsentRequired(
          capability: capability,
          userRole: roleStr,
          consentStatus: consentStatus,
        ),
      );
      return;
    }

    await _loadAuthorizedWorkspace(
      emit,
      capability: capability,
      userRole: roleStr,
      consentStatus: consentStatus,
    );
  }

  Future<void> _onAcceptPolicyConsent(
    AcceptAiPolicyConsentEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantConsentRequired) return;

    final res = await manageAiPolicyConsentUseCase.accept();
    await res.fold(
      (failure) async => emit(
        AiAssistantConsentRequired(
          capability: current.capability,
          userRole: current.userRole,
          consentStatus: current.consentStatus,
          errorMessage: failure.message,
        ),
      ),
      (consentStatus) => _loadAuthorizedWorkspace(
        emit,
        capability: current.capability,
        userRole: current.userRole,
        consentStatus: consentStatus,
      ),
    );
  }

  Future<void> _loadAuthorizedWorkspace(
    Emitter<AiAssistantState> emit, {
    required AiDeviceCapability capability,
    required String userRole,
    required AiPolicyConsentStatus consentStatus,
  }) async {
    emit(const AiAssistantLoading());
    final ramOverride = (await setPreferredBackendUseCase.getRamOverride())
        .fold((_) => null, (v) => v);
    final selectedTier = ramOverride ?? capability.detectedRamTier;
    final backend = (await setPreferredBackendUseCase.getBackend()).fold(
      (_) => AiInferenceBackend.auto,
      (v) => v,
    );

    final snapshot =
        (await getAiModelsUseCase.getSnapshot(overrideTier: selectedTier)).fold(
          (_) => (
            capability: capability,
            presets: const <AiEvaluatedModelPreset>[],
            installed: const <AiInstalledModelInfo>[],
          ),
          (v) => v,
        );
    final presets = snapshot.presets;
    final installed = snapshot.installed;
    final activeInfo = _findActiveModel(installed);

    emit(
      AiAssistantLoaded(
        capability: snapshot.capability,
        userRole: userRole,
        selectedRamTier: selectedTier,
        preferredBackend: backend,
        evaluatedPresets: presets,
        installedModels: installed,
        consentStatus: consentStatus,
        activeModelId: activeInfo?.id,
        activePresetId: activeInfo?.presetId,
        activeModelLabel: activeInfo?.displayName,
        downloadProgress: downloadAiModelUseCase.currentProgress,
      ),
    );

    await _downloadSub?.cancel();
    _downloadSub = downloadAiModelUseCase.progressStream.listen(
      (progress) => add(_AiDownloadProgressUpdatedEvent(progress)),
    );

    await _sessionsSub?.cancel();
    _sessionsSub = watchAiSessionsUseCase().listen((res) {
      res.fold((_) {}, (sessions) => add(_AiSessionsUpdatedEvent(sessions)));
    });
  }

  Future<void> _onRefreshDeviceMetrics(
    RefreshAiDeviceMetricsEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;

    final snapshotRes = await getAiModelsUseCase.getSnapshot(
      overrideTier: current.selectedRamTier,
    );
    snapshotRes.fold((_) {}, (snapshot) {
      final activeInfo = _findActiveModel(snapshot.installed);
      emit(
        current.copyWith(
          capability: snapshot.capability,
          evaluatedPresets: snapshot.presets,
          installedModels: snapshot.installed,
          activeModelId: activeInfo?.id,
          activePresetId: activeInfo?.presetId,
          activeModelLabel: activeInfo?.displayName,
          clearActiveModel: activeInfo == null,
        ),
      );
    });
  }

  Future<void> _onSelectRamTier(
    SelectAiRamTierEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;

    await setPreferredBackendUseCase.setRamOverride(event.tier);
    final snapshotRes = await getAiModelsUseCase.getSnapshot(
      overrideTier: event.tier,
    );
    snapshotRes.fold(
      (_) =>
          emit(current.copyWith(selectedRamTier: event.tier, clearError: true)),
      (snapshot) => emit(
        current.copyWith(
          capability: snapshot.capability,
          selectedRamTier: event.tier,
          evaluatedPresets: snapshot.presets,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onDownloadPresetModel(
    DownloadPresetModelEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;

    await _downloadSub?.cancel();
    emit(
      current.copyWith(
        downloadProgress: AiModelDownloadProgress(
          modelId: event.preset.id,
          percent: 0,
        ),
        clearError: true,
      ),
    );

    _downloadSub = downloadAiModelUseCase(
      event.preset,
      notificationLabels: event.notificationLabels,
    ).listen((progress) => add(_AiDownloadProgressUpdatedEvent(progress)));
  }

  Future<void> _onDownloadProgressUpdated(
    _AiDownloadProgressUpdatedEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;

    final progress = event.progress;
    if (progress.errorMessage != null) {
      emit(
        current.copyWith(
          clearDownloadProgress: true,
          errorMessage: progress.errorMessage,
        ),
      );
      return;
    }
    if (progress.isCancelled) {
      emit(current.copyWith(clearDownloadProgress: true));
      return;
    }
    if (progress.isCompleted) {
      await _refreshModels(
        emit,
        current.copyWith(clearDownloadProgress: true, clearError: true),
      );
      return;
    }
    emit(current.copyWith(downloadProgress: progress));
  }

  Future<void> _onCancelModelDownload(
    CancelModelDownloadEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    await downloadAiModelUseCase.cancel();
  }

  Future<void> _onImportLocalModel(
    ImportLocalModelEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;

    final res = await importLocalAiModelUseCase(
      filePath: event.filePath,
      modelFamily: event.modelFamily,
    );
    await res.fold(
      (failure) async {
        emit(current.copyWith(errorMessage: failure.message));
      },
      (_) async {
        await _refreshModels(emit, current.copyWith(clearError: true));
      },
    );
  }

  Future<void> _onSelectActiveModel(
    SelectActiveModelEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;

    var base = current;
    if (current.isGenerating) {
      await _cancelActiveTurn();
      base = current.copyWith(
        isGenerating: false,
        streamingText: '',
        streamingThinking: '',
        clearRunningTool: true,
        streamingToolSummaries: const [],
      );
    }

    final res = await selectAiModelUseCase(event.modelId);
    await res.fold(
      (failure) async => emit(base.copyWith(errorMessage: failure.message)),
      (_) async => _refreshModels(emit, base.copyWith(clearError: true)),
    );
  }

  Future<void> _onChangePreferredBackend(
    ChangePreferredBackendEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;

    final res = await setPreferredBackendUseCase(event.backend);
    res.fold(
      (failure) => emit(current.copyWith(errorMessage: failure.message)),
      (_) => emit(
        current.copyWith(preferredBackend: event.backend, clearError: true),
      ),
    );
  }

  Future<void> _onDeleteInstalledModel(
    DeleteInstalledModelEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;

    var base = current;
    if (current.isGenerating) {
      await _cancelActiveTurn();
      base = current.copyWith(
        isGenerating: false,
        streamingText: '',
        streamingThinking: '',
        clearRunningTool: true,
        streamingToolSummaries: const [],
      );
    }

    final res = await deleteAiModelUseCase(event.modelId);
    await res.fold(
      (failure) async => emit(base.copyWith(errorMessage: failure.message)),
      (_) async => _refreshModels(emit, base.copyWith(clearError: true)),
    );
  }

  Future<void> _onSessionsUpdated(
    _AiSessionsUpdatedEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;

    final sessions = event.sessions;
    if (current.isGenerating || _creatingSessionInFlight) {
      emit(current.copyWith(sessions: sessions));
      return;
    }

    int? activeId = current.activeSessionId;
    var messages = current.messages;

    final activeExists =
        activeId != null && sessions.any((s) => s.id == activeId);
    if (!activeExists) {
      activeId = sessions.isNotEmpty ? sessions.first.id : null;
      if (activeId != null) {
        messages = (await getAiMessagesUseCase(activeId))
            .fold((_) => const <AiChatMessage>[], (list) => list);
      } else {
        messages = const <AiChatMessage>[];
      }
    }

    emit(
      current.copyWith(
        sessions: sessions,
        activeSessionId: activeId,
        clearActiveSession: activeId == null,
        messages: messages,
      ),
    );
  }

  Future<void> _onSelectSession(
    SelectAiSessionEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;
    if (current.isGenerating) {
      await _cancelActiveTurn();
    }
    final msgs = (await getAiMessagesUseCase(event.sessionId))
        .fold((_) => const <AiChatMessage>[], (v) => v);
    emit(
      current.copyWith(
        activeSessionId: event.sessionId,
        messages: msgs,
        isGenerating: false,
        streamingText: '',
        streamingThinking: '',
        clearRunningTool: true,
        streamingToolSummaries: const [],
        clearError: true,
      ),
    );
  }

  Future<void> _onCreateNewSession(
    CreateNewAiSessionEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;
    await _cancelActiveTurn(stopEngine: current.isGenerating);
    final created = await createAiSessionUseCase(
      title: 'New Chat',
      userRole: current.userRole,
      modelId: current.activeModelLabel ?? current.activeModelId,
    );
    created.fold(
      (failure) => emit(current.copyWith(errorMessage: failure.message)),
      (session) => emit(
        current.copyWith(
          activeSessionId: session.id,
          messages: const [],
          isGenerating: false,
          streamingText: '',
          streamingThinking: '',
          clearRunningTool: true,
          streamingToolSummaries: const [],
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onDeleteSession(
    DeleteAiSessionEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded) return;
    if (current.activeSessionId == event.sessionId && current.isGenerating) {
      await _cancelActiveTurn();
    }
    await deleteAiSessionUseCase(event.sessionId);
    if (current.activeSessionId == event.sessionId) {
      emit(
        current.copyWith(
          clearActiveSession: true,
          messages: const [],
          isGenerating: false,
          streamingText: '',
          streamingThinking: '',
          clearRunningTool: true,
          streamingToolSummaries: const [],
        ),
      );
    }
  }

  Future<void> _onSendPrompt(
    SendAiPromptEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded || current.isGenerating) return;
    final rawBytes = event.imageBytes;
    final hasImage = rawBytes != null && rawBytes.isNotEmpty;
    var trimmed = event.prompt.trim();
    if (trimmed.isEmpty && hasImage) {
      trimmed = 'Analyze this image and answer using relevant cafe data.';
    }
    if (trimmed.isEmpty) return;

    Uint8List? preparedImageBytes = hasImage
        ? (rawBytes is Uint8List ? rawBytes : Uint8List.fromList(rawBytes))
        : null;
    String? persistedImagePath = event.imagePath;
    if (preparedImageBytes != null &&
        persistedImagePath == null &&
        imageAttachmentHelper != null) {
      try {
        final prepared = await imageAttachmentHelper!.prepareAndPersist(
          preparedImageBytes,
        );
        preparedImageBytes = prepared.bytes;
        persistedImagePath = prepared.persistedPath;
      } catch (_) {}
    }

    int? sessionId = event.startNewSession ? null : current.activeSessionId;
    if (sessionId == null) {
      final title = trimmed.length > 48
          ? '${trimmed.substring(0, 48)}...'
          : trimmed;
      _creatingSessionInFlight = true;
      Either<dynamic, AiChatSession>? created;
      try {
        created = await createAiSessionUseCase(
          title: title,
          userRole: current.userRole,
          modelId: current.activeModelLabel ?? current.activeModelId,
        );
      } finally {
        _creatingSessionInFlight = false;
      }
      final newSession = created.fold((_) => null, (s) => s);
      if (newSession == null) {
        emit(current.copyWith(errorMessage: 'Failed to create chat session.'));
        return;
      }
      sessionId = newSession.id;
    }

    final optimisticUserMessage = AiChatMessage(
      id: -DateTime.now().millisecondsSinceEpoch,
      hashId: 'pending_${DateTime.now().microsecondsSinceEpoch}',
      sessionId: sessionId,
      role: AiMessageRole.user,
      content: trimmed,
      imagePath: persistedImagePath,
      createdAt: DateTime.now().toUtc(),
    );

    final baseMessages = event.startNewSession
        ? const <AiChatMessage>[]
        : current.messages;

    emit(
      current.copyWith(
        activeSessionId: sessionId,
        messages: [...baseMessages, optimisticUserMessage],
        isGenerating: true,
        streamingText: '',
        streamingThinking: '',
        clearRunningTool: true,
        streamingToolSummaries: const [],
        clearError: true,
      ),
    );

    await _cancelActiveTurn(stopEngine: false);
    final targetSessionId = sessionId;
    final turnToken = _activeTurnToken;
    _turnSub =
        sendAiMessageUseCase(
          sessionId: targetSessionId,
          userPrompt: trimmed,
          userRole: current.userRole,
          imageBytes: preparedImageBytes,
          imagePath: persistedImagePath,
        ).listen(
          (turnEvent) => add(
            _AiChatTurnEventReceived(targetSessionId, turnToken, turnEvent),
          ),
        );
  }

  Future<void> _onChatTurnEvent(
    _AiChatTurnEventReceived wrapper,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    if (current is! AiAssistantLoaded ||
        wrapper.sessionId != current.activeSessionId ||
        wrapper.turnToken != _activeTurnToken) {
      return;
    }

    switch (wrapper.event) {
      case AiTurnTextDelta(:final token):
        emit(
          current.copyWith(
            streamingText: '${current.streamingText}$token',
            clearRunningTool: true,
          ),
        );
      case AiTurnThinkingDelta(:final token):
        emit(
          current.copyWith(
            streamingThinking: '${current.streamingThinking}$token',
          ),
        );
      case AiTurnToolRunning(:final toolName):
        emit(current.copyWith(runningToolName: toolName));
      case AiTurnToolCompleted(:final summary):
        emit(
          current.copyWith(
            clearRunningTool: true,
            streamingToolSummaries: [
              ...current.streamingToolSummaries,
              summary,
            ],
          ),
        );
      case AiTurnCompleted(:final message):
        _turnSub = null;
        final refreshedMsgs = current.activeSessionId != null
            ? (await getAiMessagesUseCase(current.activeSessionId!))
                  .fold((_) => [...current.messages, message], (list) => list)
            : [...current.messages, message];
        emit(
          current.copyWith(
            messages: refreshedMsgs,
            isGenerating: false,
            streamingText: '',
            streamingThinking: '',
            clearRunningTool: true,
            streamingToolSummaries: const [],
          ),
        );
      case AiTurnFailed(:final message):
        _turnSub = null;
        emit(
          current.copyWith(
            isGenerating: false,
            streamingText: '',
            streamingThinking: '',
            clearRunningTool: true,
            streamingToolSummaries: const [],
            errorMessage: message,
          ),
        );
    }
  }

  Future<void> _onStopGeneration(
    StopAiGenerationEvent event,
    Emitter<AiAssistantState> emit,
  ) async {
    final current = state;
    final activeSessionId = current is AiAssistantLoaded
        ? current.activeSessionId
        : null;
    final partialText = current is AiAssistantLoaded
        ? current.streamingText
        : '';
    final partialThinking = current is AiAssistantLoaded
        ? current.streamingThinking
        : '';
    final partialSummaries = current is AiAssistantLoaded
        ? current.streamingToolSummaries
        : const <AiToolExecutionSummary>[];

    await _cancelActiveTurn(
      persistSessionId: activeSessionId,
      partialText: partialText,
      partialThinking: partialThinking,
      partialSummaries: partialSummaries,
    );
    if (current is AiAssistantLoaded && current.isGenerating) {
      final refreshedMsgs = activeSessionId != null
          ? (await getAiMessagesUseCase(activeSessionId))
                .fold((_) => current.messages, (list) => list)
          : current.messages;
      emit(
        current.copyWith(
          messages: refreshedMsgs,
          isGenerating: false,
          streamingText: '',
          streamingThinking: '',
          clearRunningTool: true,
          streamingToolSummaries: const [],
        ),
      );
    }
  }

  void _onDismissError(
    DismissAiErrorEvent event,
    Emitter<AiAssistantState> emit,
  ) {
    final current = state;
    if (current is AiAssistantLoaded) {
      emit(current.copyWith(clearError: true));
    }
  }

  Future<void> _refreshModels(
    Emitter<AiAssistantState> emit,
    AiAssistantLoaded base,
  ) async {
    final snapshot =
        (await getAiModelsUseCase.getSnapshot(
          overrideTier: base.selectedRamTier,
        )).fold(
          (_) => (
            capability: base.capability,
            presets: base.evaluatedPresets,
            installed: base.installedModels,
          ),
          (v) => v,
        );
    final presets = snapshot.presets;
    final installed = snapshot.installed;
    final activeInfo = _findActiveModel(installed);
    emit(
      base.copyWith(
        capability: snapshot.capability,
        evaluatedPresets: presets,
        installedModels: installed,
        activeModelId: activeInfo?.id,
        activePresetId: activeInfo?.presetId,
        activeModelLabel: activeInfo?.displayName,
        clearActiveModel: activeInfo == null,
      ),
    );
  }

  AiInstalledModelInfo? _findActiveModel(List<AiInstalledModelInfo> models) {
    for (final m in models) {
      if (m.isActive) return m;
    }
    return models.firstOrNull;
  }

  @override
  Future<void> close() async {
    await _sessionsSub?.cancel();
    await _downloadSub?.cancel();
    await _cancelActiveTurn(stopEngine: _turnSub != null);
    return super.close();
  }
}
