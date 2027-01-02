import 'dart:typed_data';

import '../../domain/entities/ai_chat_models.dart';
import '../../domain/entities/ai_model_preset.dart';
import '../../domain/entities/ai_ram_tier.dart';
import '../../domain/services/ai_cafe_tool_executor.dart';

/// Platform-agnostic contract isolating `flutter_edge_ai` behind conditional imports.
abstract interface class AiEngineDataSource {
  Future<void> ensureInitialized();

  Future<List<AiInstalledModelInfo>> listInstalledModels();

  Future<String?> getActiveModelIdentifier();

  Stream<AiModelDownloadProgress> installPresetModel(AiModelPreset preset);

  Future<void> cancelActiveDownload();

  Future<AiInstalledModelInfo> importLocalModel({
    required String filePath,
    required AiModelFamily modelFamily,
  });

  Future<void> activateInstalledModel(String installationOrFileId);

  Future<void> uninstallModel(String installationOrFileId);

  Stream<AiChatTurnEvent> runChatTurn({
    required int sessionId,
    required String userPrompt,
    required String userRole,
    required String systemInstruction,
    required AiInferenceBackend preferredBackend,
    required AiCafeToolExecutor toolExecutor,
    required AiModelPreset? activePreset,
    bool supportsGpu = true,
    Uint8List? imageBytes,
  });

  Future<String> runStructuredExtraction({
    required String systemInstruction,
    required String userPrompt,
    required AiInferenceBackend preferredBackend,
    required AiModelPreset? activePreset,
    bool supportsGpu = true,
    Uint8List? imageBytes,
    Map<String, dynamic>? jsonSchema,
  });

  Future<void> stopGeneration();

  Future<void> disposeSession();
}
