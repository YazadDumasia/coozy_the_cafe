part of 'ai_assistant_bloc.dart';

sealed class AiAssistantState extends Equatable {
  const AiAssistantState();

  @override
  List<Object?> get props => [];
}

final class AiAssistantInitial extends AiAssistantState {
  const AiAssistantInitial();
}

final class AiAssistantLoading extends AiAssistantState {
  const AiAssistantLoading();
}

final class AiAssistantUnsupported extends AiAssistantState {
  const AiAssistantUnsupported({required this.reasonKey, this.capability});

  final String reasonKey;
  final AiDeviceCapability? capability;

  @override
  List<Object?> get props => [reasonKey, capability];
}

final class AiAssistantConsentRequired extends AiAssistantState {
  const AiAssistantConsentRequired({
    required this.capability,
    required this.userRole,
    required this.consentStatus,
    this.errorMessage,
  });

  final AiDeviceCapability capability;
  final String userRole;
  final AiPolicyConsentStatus consentStatus;
  final String? errorMessage;

  @override
  List<Object?> get props => [
    capability,
    userRole,
    consentStatus,
    errorMessage,
  ];
}

final class AiAssistantLoaded extends AiAssistantState {
  const AiAssistantLoaded({
    required this.capability,
    required this.userRole,
    required this.selectedRamTier,
    required this.preferredBackend,
    required this.evaluatedPresets,
    required this.installedModels,
    this.consentStatus,
    this.activeModelId,
    this.activePresetId,
    this.activeModelLabel,
    this.sessions = const [],
    this.activeSessionId,
    this.messages = const [],
    this.isGenerating = false,
    this.streamingText = '',
    this.streamingThinking = '',
    this.runningToolName,
    this.streamingToolSummaries = const [],
    this.downloadProgress,
    this.errorMessage,
  });

  final AiDeviceCapability capability;
  final String userRole;
  final AiRamTier selectedRamTier;
  final AiInferenceBackend preferredBackend;
  final List<AiEvaluatedModelPreset> evaluatedPresets;
  final List<AiInstalledModelInfo> installedModels;
  final AiPolicyConsentStatus? consentStatus;
  final String? activeModelId;
  final String? activePresetId;
  final String? activeModelLabel;
  final List<AiChatSession> sessions;
  final int? activeSessionId;
  final List<AiChatMessage> messages;
  final bool isGenerating;
  final String streamingText;
  final String streamingThinking;
  final String? runningToolName;
  final List<AiToolExecutionSummary> streamingToolSummaries;
  final AiModelDownloadProgress? downloadProgress;
  final String? errorMessage;

  bool get hasInstalledModel => installedModels.isNotEmpty;

  AiAssistantLoaded copyWith({
    AiDeviceCapability? capability,
    String? userRole,
    AiRamTier? selectedRamTier,
    AiInferenceBackend? preferredBackend,
    List<AiEvaluatedModelPreset>? evaluatedPresets,
    List<AiInstalledModelInfo>? installedModels,
    AiPolicyConsentStatus? consentStatus,
    String? activeModelId,
    String? activePresetId,
    bool clearActiveModel = false,
    String? activeModelLabel,
    List<AiChatSession>? sessions,
    int? activeSessionId,
    bool clearActiveSession = false,
    List<AiChatMessage>? messages,
    bool? isGenerating,
    String? streamingText,
    String? streamingThinking,
    String? runningToolName,
    bool clearRunningTool = false,
    List<AiToolExecutionSummary>? streamingToolSummaries,
    AiModelDownloadProgress? downloadProgress,
    bool clearDownloadProgress = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AiAssistantLoaded(
      capability: capability ?? this.capability,
      userRole: userRole ?? this.userRole,
      selectedRamTier: selectedRamTier ?? this.selectedRamTier,
      preferredBackend: preferredBackend ?? this.preferredBackend,
      evaluatedPresets: evaluatedPresets ?? this.evaluatedPresets,
      installedModels: installedModels ?? this.installedModels,
      consentStatus: consentStatus ?? this.consentStatus,
      activeModelId: clearActiveModel
          ? null
          : (activeModelId ?? this.activeModelId),
      activePresetId: clearActiveModel
          ? null
          : (activePresetId ?? this.activePresetId),
      activeModelLabel: clearActiveModel
          ? null
          : (activeModelLabel ?? this.activeModelLabel),
      sessions: sessions ?? this.sessions,
      activeSessionId: clearActiveSession
          ? null
          : (activeSessionId ?? this.activeSessionId),
      messages: messages ?? this.messages,
      isGenerating: isGenerating ?? this.isGenerating,
      streamingText: streamingText ?? this.streamingText,
      streamingThinking: streamingThinking ?? this.streamingThinking,
      runningToolName: clearRunningTool
          ? null
          : (runningToolName ?? this.runningToolName),
      streamingToolSummaries:
          streamingToolSummaries ?? this.streamingToolSummaries,
      downloadProgress: clearDownloadProgress
          ? null
          : (downloadProgress ?? this.downloadProgress),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    capability,
    userRole,
    selectedRamTier,
    preferredBackend,
    evaluatedPresets,
    installedModels,
    consentStatus,
    activeModelId,
    activePresetId,
    activeModelLabel,
    sessions,
    activeSessionId,
    messages,
    isGenerating,
    streamingText,
    streamingThinking,
    runningToolName,
    streamingToolSummaries,
    downloadProgress,
    errorMessage,
  ];
}
