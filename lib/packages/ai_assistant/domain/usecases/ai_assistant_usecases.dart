import 'dart:typed_data';

import 'package:coozy_the_cafe/packages/core/error/failures.dart';
import 'package:dartz/dartz.dart';

import '../entities/ai_chat_models.dart';
import '../entities/ai_device_capability.dart';
import '../entities/ai_model_preset.dart';
import '../entities/ai_policy_consent.dart';
import '../entities/ai_ram_tier.dart';
import '../repositories/ai_assistant_repository.dart';

class ManageAiPolicyConsentUseCase {
  const ManageAiPolicyConsentUseCase(this.repository);
  final AiAssistantRepository repository;

  AiPolicyConsentStatus getStatus() => repository.getPolicyConsentStatus();

  Future<Either<Failure, AiPolicyConsentStatus>> accept() =>
      repository.acceptPolicyConsent();
}

class DetectAiDeviceCapabilityUseCase {
  const DetectAiDeviceCapabilityUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, AiDeviceCapability>> call() =>
      repository.detectDeviceCapability();
}

class GetAiModelsUseCase {
  const GetAiModelsUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, List<AiEvaluatedModelPreset>>> call({
    AiRamTier? overrideTier,
  }) => repository.getCatalogModels(overrideTier: overrideTier);

  Future<
    Either<
      Failure,
      ({
        AiDeviceCapability capability,
        List<AiEvaluatedModelPreset> presets,
        List<AiInstalledModelInfo> installed,
      })
    >
  >
  getSnapshot({AiRamTier? overrideTier}) =>
      repository.getModelsSnapshot(overrideTier: overrideTier);

  Future<Either<Failure, List<AiInstalledModelInfo>>> getInstalled() =>
      repository.getInstalledModels();
}

class DownloadAiModelUseCase {
  const DownloadAiModelUseCase(this.repository);
  final AiAssistantRepository repository;

  AiModelDownloadProgress? get currentProgress =>
      repository.activeDownloadProgress;

  Stream<AiModelDownloadProgress> get progressStream =>
      repository.downloadProgressStream;

  Stream<AiModelDownloadProgress> call(
    AiModelPreset preset, {
    AiModelDownloadNotificationLabels? notificationLabels,
  }) => repository.downloadPresetModel(
    preset,
    notificationLabels: notificationLabels,
  );

  Future<Either<Failure, void>> cancel() => repository.cancelActiveDownload();
}

class ImportLocalAiModelUseCase {
  const ImportLocalAiModelUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, AiInstalledModelInfo>> call({
    required String filePath,
    required AiModelFamily modelFamily,
  }) =>
      repository.importLocalModel(filePath: filePath, modelFamily: modelFamily);
}

class SelectAiModelUseCase {
  const SelectAiModelUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, void>> call(String modelId) =>
      repository.selectActiveModel(modelId);
}

class SetAiPreferredBackendUseCase {
  const SetAiPreferredBackendUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, AiInferenceBackend>> getBackend() =>
      repository.getPreferredBackend();

  Future<Either<Failure, void>> call(AiInferenceBackend backend) =>
      repository.setPreferredBackend(backend);

  Future<Either<Failure, AiRamTier?>> getRamOverride() =>
      repository.getSelectedRamTierOverride();

  Future<Either<Failure, void>> setRamOverride(AiRamTier? tier) =>
      repository.setSelectedRamTierOverride(tier);
}

class DeleteAiModelUseCase {
  const DeleteAiModelUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, void>> call(String modelId) =>
      repository.deleteInstalledModel(modelId);
}

class WatchAiSessionsUseCase {
  const WatchAiSessionsUseCase(this.repository);
  final AiAssistantRepository repository;

  Stream<Either<Failure, List<AiChatSession>>> call() =>
      repository.watchSessions();
}

class CreateAiSessionUseCase {
  const CreateAiSessionUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, AiChatSession>> call({
    required String title,
    required String userRole,
    String? modelId,
  }) => repository.createSession(
    title: title,
    userRole: userRole,
    modelId: modelId,
  );
}

class DeleteAiSessionUseCase {
  const DeleteAiSessionUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, void>> call(int sessionId) =>
      repository.deleteSession(sessionId);
}

class GetAiMessagesUseCase {
  const GetAiMessagesUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, List<AiChatMessage>>> call(int sessionId) =>
      repository.getSessionMessages(sessionId);
}

class SendAiMessageUseCase {
  const SendAiMessageUseCase(this.repository);
  final AiAssistantRepository repository;

  Stream<AiChatTurnEvent> call({
    required int sessionId,
    required String userPrompt,
    required String userRole,
    Uint8List? imageBytes,
    String? imagePath,
  }) => repository.sendMessage(
    sessionId: sessionId,
    userPrompt: userPrompt,
    userRole: userRole,
    imageBytes: imageBytes,
    imagePath: imagePath,
  );

  Future<Either<Failure, void>> stopGeneration({
    int? sessionId,
    String partialText = '',
    String partialThinking = '',
    List<AiToolExecutionSummary> toolSummaries = const [],
  }) => repository.stopGeneration(
    sessionId: sessionId,
    partialText: partialText,
    partialThinking: partialThinking,
    toolSummaries: toolSummaries,
  );
}

class ClearAiChatHistoryUseCase {
  const ClearAiChatHistoryUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, void>> call() => repository.clearAllChatHistory();
}

class ExtractStructuredMenuUseCase {
  const ExtractStructuredMenuUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, String>> call({
    required String systemInstruction,
    required String userPrompt,
    Uint8List? imageBytes,
    Map<String, dynamic>? jsonSchema,
    bool requireVision = false,
  }) => repository.extractStructuredMenu(
    systemInstruction: systemInstruction,
    userPrompt: userPrompt,
    imageBytes: imageBytes,
    jsonSchema: jsonSchema,
    requireVision: requireVision,
  );
}

class DisposeAiRuntimeUseCase {
  const DisposeAiRuntimeUseCase(this.repository);
  final AiAssistantRepository repository;

  Future<Either<Failure, void>> call() => repository.disposeRuntime();
}
