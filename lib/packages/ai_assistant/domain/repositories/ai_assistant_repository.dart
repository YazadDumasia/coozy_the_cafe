import 'dart:typed_data';

import 'package:coozy_the_cafe/packages/core/error/failures.dart';
import 'package:dartz/dartz.dart';

import '../entities/ai_chat_models.dart';
import '../entities/ai_device_capability.dart';
import '../entities/ai_model_preset.dart';
import '../entities/ai_policy_consent.dart';
import '../entities/ai_ram_tier.dart';

/// Contract for local `.litertlm` model management, RAM evaluation, and chat.
abstract interface class AiAssistantRepository {
  AiPolicyConsentStatus getPolicyConsentStatus();

  Future<Either<Failure, AiPolicyConsentStatus>> acceptPolicyConsent();

  Future<Either<Failure, AiDeviceCapability>> detectDeviceCapability();

  Future<Either<Failure, List<AiEvaluatedModelPreset>>> getCatalogModels({
    AiRamTier? overrideTier,
  });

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
  getModelsSnapshot({AiRamTier? overrideTier});

  Future<Either<Failure, List<AiInstalledModelInfo>>> getInstalledModels();

  AiModelDownloadProgress? get activeDownloadProgress;

  Stream<AiModelDownloadProgress> get downloadProgressStream;

  Stream<AiModelDownloadProgress> downloadPresetModel(
    AiModelPreset preset, {
    AiModelDownloadNotificationLabels? notificationLabels,
  });

  Future<Either<Failure, void>> cancelActiveDownload();

  Future<Either<Failure, AiInstalledModelInfo>> importLocalModel({
    required String filePath,
    required AiModelFamily modelFamily,
  });

  Future<Either<Failure, void>> selectActiveModel(String modelId);

  Future<Either<Failure, AiInferenceBackend>> getPreferredBackend();

  Future<Either<Failure, void>> setPreferredBackend(AiInferenceBackend backend);

  Future<Either<Failure, AiRamTier?>> getSelectedRamTierOverride();

  Future<Either<Failure, void>> setSelectedRamTierOverride(AiRamTier? tier);

  Future<Either<Failure, void>> deleteInstalledModel(String modelId);

  Stream<Either<Failure, List<AiChatSession>>> watchSessions();

  Future<Either<Failure, AiChatSession>> createSession({
    required String title,
    required String userRole,
    String? modelId,
  });

  Future<Either<Failure, void>> deleteSession(int sessionId);

  Future<Either<Failure, List<AiChatMessage>>> getSessionMessages(
    int sessionId,
  );

  Stream<AiChatTurnEvent> sendMessage({
    required int sessionId,
    required String userPrompt,
    required String userRole,
    Uint8List? imageBytes,
    String? imagePath,
  });

  Future<Either<Failure, void>> stopGeneration({
    int? sessionId,
    String partialText = '',
    String partialThinking = '',
    List<AiToolExecutionSummary> toolSummaries = const [],
  });

  Future<Either<Failure, void>> clearAllChatHistory();

  Future<Either<Failure, String>> extractStructuredMenu({
    required String systemInstruction,
    required String userPrompt,
    Uint8List? imageBytes,
    Map<String, dynamic>? jsonSchema,
    bool requireVision = false,
  });

  Future<Either<Failure, void>> disposeRuntime();
}
