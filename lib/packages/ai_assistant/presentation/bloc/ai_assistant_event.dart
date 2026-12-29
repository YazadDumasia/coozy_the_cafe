part of 'ai_assistant_bloc.dart';

sealed class AiAssistantEvent extends Equatable {
  const AiAssistantEvent();

  @override
  List<Object?> get props => [];
}

final class InitializeAiAssistantEvent extends AiAssistantEvent {
  const InitializeAiAssistantEvent();
}

final class AcceptAiPolicyConsentEvent extends AiAssistantEvent {
  const AcceptAiPolicyConsentEvent();
}

final class RefreshAiDeviceMetricsEvent extends AiAssistantEvent {
  const RefreshAiDeviceMetricsEvent();
}

final class SelectAiRamTierEvent extends AiAssistantEvent {
  const SelectAiRamTierEvent(this.tier);
  final AiRamTier tier;

  @override
  List<Object?> get props => [tier];
}

final class DownloadPresetModelEvent extends AiAssistantEvent {
  const DownloadPresetModelEvent(this.preset, {this.notificationLabels});
  final AiModelPreset preset;
  final AiModelDownloadNotificationLabels? notificationLabels;

  @override
  List<Object?> get props => [preset, notificationLabels];
}

final class CancelModelDownloadEvent extends AiAssistantEvent {
  const CancelModelDownloadEvent();
}

final class ImportLocalModelEvent extends AiAssistantEvent {
  const ImportLocalModelEvent({
    required this.filePath,
    required this.modelFamily,
  });

  final String filePath;
  final AiModelFamily modelFamily;

  @override
  List<Object?> get props => [filePath, modelFamily];
}

final class SelectActiveModelEvent extends AiAssistantEvent {
  const SelectActiveModelEvent(this.modelId);
  final String modelId;

  @override
  List<Object?> get props => [modelId];
}

final class ChangePreferredBackendEvent extends AiAssistantEvent {
  const ChangePreferredBackendEvent(this.backend);
  final AiInferenceBackend backend;

  @override
  List<Object?> get props => [backend];
}

final class DeleteInstalledModelEvent extends AiAssistantEvent {
  const DeleteInstalledModelEvent(this.modelId);
  final String modelId;

  @override
  List<Object?> get props => [modelId];
}

final class SelectAiSessionEvent extends AiAssistantEvent {
  const SelectAiSessionEvent(this.sessionId);
  final int sessionId;

  @override
  List<Object?> get props => [sessionId];
}

final class CreateNewAiSessionEvent extends AiAssistantEvent {
  const CreateNewAiSessionEvent();
}

final class DeleteAiSessionEvent extends AiAssistantEvent {
  const DeleteAiSessionEvent(this.sessionId);
  final int sessionId;

  @override
  List<Object?> get props => [sessionId];
}

final class SendAiPromptEvent extends AiAssistantEvent {
  const SendAiPromptEvent(
    this.prompt, {
    this.startNewSession = false,
    this.imageBytes,
    this.imagePath,
  });

  final String prompt;
  final bool startNewSession;
  final List<int>? imageBytes;
  final String? imagePath;

  @override
  List<Object?> get props => [prompt, startNewSession, imageBytes, imagePath];
}

final class StopAiGenerationEvent extends AiAssistantEvent {
  const StopAiGenerationEvent();
}

final class DismissAiErrorEvent extends AiAssistantEvent {
  const DismissAiErrorEvent();
}

final class _AiSessionsUpdatedEvent extends AiAssistantEvent {
  const _AiSessionsUpdatedEvent(this.sessions);
  final List<AiChatSession> sessions;

  @override
  List<Object?> get props => [sessions];
}

final class _AiDownloadProgressUpdatedEvent extends AiAssistantEvent {
  const _AiDownloadProgressUpdatedEvent(this.progress);
  final AiModelDownloadProgress progress;

  @override
  List<Object?> get props => [progress];
}

final class _AiChatTurnEventReceived extends AiAssistantEvent {
  const _AiChatTurnEventReceived(this.sessionId, this.turnToken, this.event);
  final int sessionId;
  final int turnToken;
  final AiChatTurnEvent event;

  @override
  List<Object?> get props => [sessionId, turnToken, event];
}
