import 'dart:typed_data';

import '../../domain/entities/ai_chat_models.dart';
import '../../domain/entities/ai_model_preset.dart';
import '../../domain/entities/ai_ram_tier.dart';
import '../../domain/services/ai_cafe_tool_executor.dart';
import 'ai_engine_datasource.dart';

class _WebStubAiEngineDataSource implements AiEngineDataSource {
  @override
  Future<void> activateInstalledModel(String installationOrFileId) async {
    throw UnsupportedError('Local AI is not supported on Web.');
  }

  @override
  Future<void> cancelActiveDownload() async {}

  @override
  Future<void> disposeSession() async {}

  @override
  Future<void> ensureInitialized() async {
    throw UnsupportedError('Local AI is not supported on Web.');
  }

  @override
  Future<String?> getActiveModelIdentifier() async => null;

  @override
  Future<AiInstalledModelInfo> importLocalModel({
    required String filePath,
    required AiModelFamily modelFamily,
  }) async {
    throw UnsupportedError('Local AI is not supported on Web.');
  }

  @override
  Stream<AiModelDownloadProgress> installPresetModel(
    AiModelPreset preset,
  ) async* {
    yield AiModelDownloadProgress(
      modelId: preset.id,
      percent: 0,
      errorMessage: 'Local AI is not supported on Web.',
    );
  }

  @override
  Future<List<AiInstalledModelInfo>> listInstalledModels() async => const [];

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
    Uint8List? imageBytes,
  }) async* {
    yield const AiTurnFailed('Local AI is not supported on Web.');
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
  }) {
    throw UnsupportedError('Local AI is not supported on this platform.');
  }

  @override
  Future<void> stopGeneration() async {}

  @override
  Future<void> uninstallModel(String installationOrFileId) async {}
}

AiEngineDataSource createPlatformAiEngineDataSource() =>
    _WebStubAiEngineDataSource();
