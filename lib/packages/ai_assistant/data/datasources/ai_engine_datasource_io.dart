import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:memory_info/memory_info.dart';
import 'package:path/path.dart' as p;

import '../../domain/entities/ai_chat_models.dart';
import '../../domain/entities/ai_model_preset.dart';
import '../../domain/entities/ai_ram_tier.dart';
import '../../domain/services/ai_cafe_tool_executor.dart';
import '../models/ai_model_catalog_data.dart';
import 'ai_engine_datasource.dart';

/// Native implementation wrapping `flutter_edge_ai` + `flutter_edge_ai_litertlm`.
class _IoAiEngineDataSource implements AiEngineDataSource {
  Completer<void>? _initCompleter;
  CancelToken? _activeCancelToken;
  StreamSubscription<MemoryPressureEvent>? _pressureSub;

  InferenceModel? _activeModel;
  InferenceChat? _activeChat;
  InferenceModelSession? _activeExtractionSession;
  int? _activeChatSessionId;
  String? _activeLoadedModelName;
  AiInferenceBackend? _activeLoadedBackend;
  bool? _activeLoadedSupportImage;
  int _activeLoadedToolCount = -1;
  bool _stopRequested = false;
  bool _isGenerating = false;

  @override
  Future<void> ensureInitialized() async {
    if (_initCompleter != null) {
      return _initCompleter!.future;
    }
    final completer = Completer<void>();
    _initCompleter = completer;
    try {
      await FlutterEdgeAi.initialize(
        inferenceEngines: const [LiteRtLmEngine(backendFallback: true)],
      );
      _attachMobileMemoryPressureListener();
      completer.complete();
    } catch (e, st) {
      _initCompleter = null;
      completer.completeError(e, st);
      rethrow;
    }
  }

  void _attachMobileMemoryPressureListener() {
    if (!(Platform.isAndroid || Platform.isIOS) || _pressureSub != null) {
      return;
    }
    try {
      _pressureSub = MemoryInfoPlugin().onMemoryPressure.listen((event) {
        unawaited(_handleMemoryPressure(event.level));
      });
    } catch (_) {}
  }

  Future<void> _handleMemoryPressure(MemoryPressureLevel level) async {
    switch (level) {
      case MemoryPressureLevel.critical:
        await disposeSession();
      case MemoryPressureLevel.warning:
      case MemoryPressureLevel.background:
        if (!_isGenerating &&
            _activeCancelToken == null &&
            _activeModel != null) {
          await _disposeModelAndChat();
        }
    }
  }

  @override
  Future<List<AiInstalledModelInfo>> listInstalledModels() async {
    await ensureInitialized();
    final installations = await FlutterEdgeAi.listInstallations(
      type: ModelManagementType.inference,
    );
    return installations.map((info) {
      final matchedPreset =
          (info.catalogVariant != null
              ? AiModelCatalogData.findByAnyKey(info.catalogVariant!)
              : null) ??
          (info.files.isNotEmpty
              ? AiModelCatalogData.findByAnyKey(info.files.first)
              : null) ??
          AiModelCatalogData.findByAnyKey(info.displayName);

      return AiInstalledModelInfo(
        id: info.installationId,
        displayName: matchedPreset?.displayName ?? info.displayName,
        isActive: info.isActive,
        sizeBytes: info.sizeBytes,
        presetId: matchedPreset?.id,
        catalogVariant: info.catalogVariant,
        files: info.files,
        modelFamily: matchedPreset?.modelFamily ?? AiModelFamily.general,
      );
    }).toList();
  }

  @override
  Future<String?> getActiveModelIdentifier() async {
    await ensureInitialized();
    final installations = await FlutterEdgeAi.listInstallations(
      type: ModelManagementType.inference,
    );
    for (final info in installations) {
      if (info.isActive) {
        return info.catalogVariant ??
            (info.files.isNotEmpty ? info.files.first : info.installationId);
      }
    }
    return FlutterEdgeAi.activeModelSpec?.name;
  }

  @override
  Stream<AiModelDownloadProgress> installPresetModel(
    AiModelPreset preset,
  ) async* {
    await ensureInitialized();
    await disposeSession();
    _activeCancelToken?.cancel('Replaced by new model download');

    final controller = StreamController<AiModelDownloadProgress>();
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;
    controller.onCancel = () {
      if (!cancelToken.isCancelled) {
        cancelToken.cancel('Subscription cancelled');
      }
    };

    Future<void>(() async {
      try {
        void onProgress(int percent) {
          if (!controller.isClosed) {
            controller.add(
              AiModelDownloadProgress(
                modelId: preset.id,
                percent: percent.clamp(0, 99),
              ),
            );
          }
        }

        final variant = _resolveCatalogVariant(preset.catalogKey);
        if (variant != null) {
          await FlutterEdgeAi.installModelFromCatalog(variant)
              .withProgress(onProgress)
              .withCancelToken(cancelToken)
              .install();
        } else if (preset.hfRepoForResolution != null) {
          await FlutterEdgeAi.installModel(
                modelType: _toSdkModelType(preset.modelFamily),
                fileType: ModelFileType.litertlm,
              )
              .fromHuggingFace(preset.hfRepoForResolution!)
              .withProgress(onProgress)
              .withCancelToken(cancelToken)
              .install();
        } else {
          await FlutterEdgeAi.installModel(
                modelType: _toSdkModelType(preset.modelFamily),
                fileType: ModelFileType.litertlm,
              )
              .fromNetwork(preset.downloadUrl, filename: preset.fileName)
              .withProgress(onProgress)
              .withCancelToken(cancelToken)
              .install();
        }

        if (!controller.isClosed) {
          controller.add(
            AiModelDownloadProgress(
              modelId: preset.id,
              percent: 100,
              isCompleted: true,
            ),
          );
        }
      } catch (e) {
        if (!controller.isClosed) {
          final cancelled = CancelToken.isCancel(e);
          controller.add(
            AiModelDownloadProgress(
              modelId: preset.id,
              percent: 0,
              isCancelled: cancelled,
              errorMessage: cancelled ? null : e.toString(),
            ),
          );
        }
      } finally {
        if (identical(_activeCancelToken, cancelToken)) {
          _activeCancelToken = null;
        }
        await controller.close();
      }
    });

    yield* controller.stream;
  }

  @override
  Future<void> cancelActiveDownload() async {
    _activeCancelToken?.cancel('Cancelled by user');
  }

  @override
  Future<AiInstalledModelInfo> importLocalModel({
    required String filePath,
    required AiModelFamily modelFamily,
  }) async {
    final trimmedPath = filePath.trim();
    if (!trimmedPath.toLowerCase().endsWith('.litertlm')) {
      throw const FormatException(
        'Selected file must have a .litertlm extension.',
      );
    }
    final file = File(trimmedPath);
    if (!await file.exists()) {
      throw FileSystemException(
        'Selected model file does not exist',
        trimmedPath,
      );
    }
    final sizeBytes = await file.length();
    if (sizeBytes <= 0) {
      throw FileSystemException('Selected model file is empty', trimmedPath);
    }
    await ensureInitialized();
    await disposeSession();
    final installation = await FlutterEdgeAi.installModel(
      modelType: _toSdkModelType(modelFamily),
      fileType: ModelFileType.litertlm,
    ).fromFile(trimmedPath).install();

    return AiInstalledModelInfo(
      id: installation.installationId,
      displayName: p.basename(trimmedPath),
      isActive: true,
      sizeBytes: sizeBytes,
      files: [p.basename(trimmedPath)],
      modelFamily: modelFamily,
    );
  }

  @override
  Future<void> activateInstalledModel(String installationOrFileId) async {
    await ensureInitialized();
    await disposeSession();
    final installations = await FlutterEdgeAi.listInstallations(
      type: ModelManagementType.inference,
    );
    final match = _findInstallation(installations, installationOrFileId);
    if (match == null) {
      throw StateError('Model "$installationOrFileId" is not installed.');
    }
    if (match.state == InstallationState.installed) {
      await FlutterEdgeAi.activateModel(match.installationId);
      return;
    }
    final targetFile = match.files.firstOrNull;
    if (targetFile == null) {
      throw StateError('Installed model entry has no model file.');
    }
    final resolvedPath = await FlutterEdgeAi.getModelPath(targetFile);
    final matchedPreset =
        AiModelCatalogData.findByAnyKey(targetFile) ??
        AiModelCatalogData.findByAnyKey(match.displayName);
    await FlutterEdgeAi.installModel(
      modelType: _toSdkModelType(
        matchedPreset?.modelFamily ?? AiModelFamily.general,
      ),
      fileType: ModelFileType.litertlm,
    ).fromFile(resolvedPath).install();
  }

  @override
  Future<void> uninstallModel(String installationOrFileId) async {
    await ensureInitialized();
    await disposeSession();
    final installations = await FlutterEdgeAi.listInstallations(
      type: ModelManagementType.inference,
    );
    final match = _findInstallation(installations, installationOrFileId);
    final targetId = match?.installationId ?? installationOrFileId;
    await FlutterEdgeAi.uninstallModel(targetId);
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
    Uint8List? imageBytes,
  }) async* {
    _stopRequested = false;
    _isGenerating = true;
    try {
      await ensureInitialized();
      if (!FlutterEdgeAi.hasActiveModel()) {
        yield const AiTurnFailed(
          'No active AI model is selected. Please install or select a model.',
        );
        return;
      }

      final spec = FlutterEdgeAi.activeModelSpec;
      final modelName = spec?.name ?? '';
      final resolvedPreset =
          activePreset ?? AiModelCatalogData.findByAnyKey(modelName);
      final hasImage = imageBytes != null && imageBytes.isNotEmpty;
      if (hasImage && resolvedPreset != null && !resolvedPreset.supportsImage) {
        yield AiTurnFailed(
          '${resolvedPreset.displayName} is text-only and does not support image input. Switch to a vision-capable model (such as Gemma 4 E2B or E4B) in Models & RAM.',
        );
        return;
      }

      final wantImage = (resolvedPreset?.supportsImage ?? false) || hasImage;
      final maxTokens = (resolvedPreset?.recommendedMaxTokens ?? 4096).clamp(
        1024,
        8192,
      );
      final maxOutputTokens =
          (resolvedPreset?.recommendedMaxOutputTokens ?? 768).clamp(
            128,
            maxTokens - 256,
          );
      final sdkBackend = switch (preferredBackend) {
        AiInferenceBackend.gpu => PreferredBackend.gpu,
        AiInferenceBackend.cpu => PreferredBackend.cpu,
        AiInferenceBackend.auto =>
          supportsGpu ? PreferredBackend.gpu : PreferredBackend.cpu,
      };

      final needsModelReload =
          _activeModel == null ||
          _activeModel!.isClosed ||
          _activeLoadedModelName != modelName ||
          _activeLoadedBackend != preferredBackend ||
          _activeLoadedSupportImage != wantImage;

      if (needsModelReload) {
        await _disposeModelAndChat();
        if (_stopRequested) return;
        _activeModel = await FlutterEdgeAi.getActiveModel(
          maxTokens: maxTokens,
          preferredBackend: sdkBackend,
          supportImage: wantImage,
          maxNumImages: wantImage ? 1 : null,
          supportAudio: false,
        );
        _activeLoadedModelName = modelName;
        _activeLoadedBackend = preferredBackend;
        _activeLoadedSupportImage = wantImage;
      }

      if (_stopRequested) return;
      final currentSchemas = toolExecutor.toolSchemas;
      final isSingleTurn = resolvedPreset?.isSingleTurnToolModel ?? false;
      if (isSingleTurn ||
          _activeChat == null ||
          _activeChatSessionId != sessionId ||
          _activeLoadedToolCount != currentSchemas.length) {
        await _closeActiveChat();
        if (_stopRequested) return;
        final sdkTools = currentSchemas
            .map(
              (s) => Tool(
                name: s.name,
                description: s.description,
                parameters: s.parameters,
              ),
            )
            .toList();
        final modelType =
            spec?.modelType ??
            _toSdkModelType(
              resolvedPreset?.modelFamily ?? AiModelFamily.general,
            );
        _activeChat = await _activeModel!.openChat(
          tools: sdkTools,
          supportsFunctionCalls: resolvedPreset?.supportsTools ?? true,
          enableThinking: resolvedPreset?.supportsThinking ?? false,
          modelType: modelType,
          systemInstruction: systemInstruction,
          maxOutputTokens: maxOutputTokens,
        );
        _activeChatSessionId = sessionId;
        _activeLoadedToolCount = currentSchemas.length;
      }

      if (_stopRequested) return;
      final chat = _activeChat!;
      await chat.addQueryChunk(
        hasImage
            ? Message.withImage(
                text: userPrompt,
                imageBytes: imageBytes,
                isUser: true,
              )
            : Message.text(text: userPrompt, isUser: true),
      );

      var endedWithPendingToolCalls = false;
      const maxToolHops = 5;
      for (var hop = 0; hop < maxToolHops; hop++) {
        if (_stopRequested) break;
        final pendingCalls = <FunctionCallResponse>[];

        await for (final response in chat.generateChatResponseAsync()) {
          if (_stopRequested) break;
          switch (response) {
            case TextResponse(:final token):
              yield AiTurnTextDelta(token);
            case ThinkingResponse(:final content):
              yield AiTurnThinkingDelta(content);
            case FunctionCallResponse():
              pendingCalls.add(response);
            case ParallelFunctionCallResponse(:final calls):
              pendingCalls.addAll(calls);
          }
        }

        if (_stopRequested || pendingCalls.isEmpty) {
          endedWithPendingToolCalls = false;
          break;
        }

        for (final call in pendingCalls) {
          if (_stopRequested) break;
          yield AiTurnToolRunning(call.name);
          late final AiToolExecutionResult result;
          try {
            result = await toolExecutor.execute(call.name, call.args);
          } catch (e) {
            result = AiToolExecutionResult(
              modelPayload: {'error': 'Tool ${call.name} failed: $e'},
              uiSummary: AiToolExecutionSummary(
                toolName: call.name,
                title: call.name,
                highlights: ['Tool execution failed: $e'],
              ),
            );
          }
          yield AiTurnToolCompleted(result.uiSummary);
          await chat.addQueryChunk(
            Message.toolResponse(
              toolName: call.name,
              response: result.modelPayload,
              toolCallId: call.id,
            ),
          );
        }
        endedWithPendingToolCalls = hop == maxToolHops - 1;
      }

      if (endedWithPendingToolCalls && !_stopRequested && !isSingleTurn) {
        var emittedFinalProse = false;
        var sawIgnoredToolCall = false;
        await for (final response in chat.generateChatResponseAsync()) {
          if (_stopRequested) break;
          switch (response) {
            case TextResponse(:final token):
              emittedFinalProse = true;
              yield AiTurnTextDelta(token);
            case ThinkingResponse(:final content):
              yield AiTurnThinkingDelta(content);
            case FunctionCallResponse():
            case ParallelFunctionCallResponse():
              sawIgnoredToolCall = true;
          }
        }
        if (sawIgnoredToolCall || !emittedFinalProse) {
          await _closeActiveChat();
        }
      } else if (endedWithPendingToolCalls && !isSingleTurn) {
        await _closeActiveChat();
      }

      if (isSingleTurn) {
        await _closeActiveChat();
      }
    } catch (e) {
      final errorText = e.toString();
      if (e is TimeoutException ||
          errorText.contains('did not end a cancelled generation') ||
          errorText.contains('remains locked') ||
          errorText.contains('visionBackend') ||
          errorText.contains('supportImage')) {
        // Drop cached chat/model handles so the next turn or new chat opens a
        // fresh session instead of reusing a poisoned handle.
        _activeChat = null;
        _activeChatSessionId = null;
        _activeModel = null;
        _activeLoadedModelName = null;
        _activeLoadedBackend = null;
        _activeLoadedSupportImage = null;
        _activeLoadedToolCount = -1;
      }
      if (errorText.contains('visionBackend') ||
          errorText.contains('supportImage')) {
        yield const AiTurnFailed(
          'This model cannot process images. Select a vision-capable model (such as Gemma 4 E2B or E4B) in Models & RAM.',
        );
      } else {
        yield AiTurnFailed(errorText);
      }
    } finally {
      _isGenerating = false;
    }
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
    _stopRequested = false;
    _isGenerating = true;
    InferenceModelSession? session;
    try {
      await ensureInitialized();
      if (!FlutterEdgeAi.hasActiveModel()) {
        throw StateError(
          'No active AI model is selected. Please install or select a model.',
        );
      }

      final spec = FlutterEdgeAi.activeModelSpec;
      final modelName = spec?.name ?? '';
      final resolvedPreset =
          activePreset ?? AiModelCatalogData.findByAnyKey(modelName);
      final hasImage = imageBytes != null && imageBytes.isNotEmpty;
      if (hasImage && resolvedPreset != null && !resolvedPreset.supportsImage) {
        throw StateError(
          '${resolvedPreset.displayName} is text-only and does not support image input.',
        );
      }

      final wantImage = (resolvedPreset?.supportsImage ?? false) || hasImage;
      final maxTokens = (resolvedPreset?.recommendedMaxTokens ?? 4096).clamp(
        1024,
        8192,
      );
      final maxOutputTokens =
          (resolvedPreset?.recommendedMaxOutputTokens ?? 1024).clamp(
            256,
            maxTokens - 256,
          );
      final sdkBackend = switch (preferredBackend) {
        AiInferenceBackend.gpu => PreferredBackend.gpu,
        AiInferenceBackend.cpu => PreferredBackend.cpu,
        AiInferenceBackend.auto =>
          supportsGpu ? PreferredBackend.gpu : PreferredBackend.cpu,
      };

      final needsModelReload =
          _activeModel == null ||
          _activeModel!.isClosed ||
          _activeLoadedModelName != modelName ||
          _activeLoadedBackend != preferredBackend ||
          _activeLoadedSupportImage != wantImage;

      if (needsModelReload) {
        await _disposeModelAndChat();
        if (_stopRequested) {
          throw StateError('Extraction cancelled.');
        }
        _activeModel = await FlutterEdgeAi.getActiveModel(
          maxTokens: maxTokens,
          preferredBackend: sdkBackend,
          supportImage: wantImage,
          maxNumImages: wantImage ? 1 : null,
          supportAudio: false,
        );
        _activeLoadedModelName = modelName;
        _activeLoadedBackend = preferredBackend;
        _activeLoadedSupportImage = wantImage;
      }

      if (_stopRequested) {
        throw StateError('Extraction cancelled.');
      }

      ResponseFormat? format;
      if (jsonSchema != null) {
        final candidate = ResponseFormat.jsonSchema(jsonSchema);
        if (_activeModel!.refusalFor(candidate) == null) {
          format = candidate;
        }
      }

      try {
        session = await _activeModel!.openSession(
          systemInstruction: systemInstruction,
          enableThinking: false,
          maxOutputTokens: maxOutputTokens,
          responseFormat: format,
        );
      } on ResponseFormatUnsupportedException {
        session = await _activeModel!.openSession(
          systemInstruction: systemInstruction,
          enableThinking: false,
          maxOutputTokens: maxOutputTokens,
        );
      }
      _activeExtractionSession = session;

      if (_stopRequested) {
        throw StateError('Extraction cancelled.');
      }

      await session.addQueryChunk(
        hasImage
            ? Message.withImage(
                text: userPrompt,
                imageBytes: imageBytes,
                isUser: true,
              )
            : Message.text(text: userPrompt, isUser: true),
      );
      return await session.getResponse();
    } catch (e) {
      final errorText = e.toString();
      if (e is TimeoutException ||
          errorText.contains('did not end a cancelled generation') ||
          errorText.contains('remains locked') ||
          errorText.contains('visionBackend') ||
          errorText.contains('supportImage')) {
        _activeChat = null;
        _activeChatSessionId = null;
        _activeModel = null;
        _activeLoadedModelName = null;
        _activeLoadedBackend = null;
        _activeLoadedSupportImage = null;
        _activeLoadedToolCount = -1;
      }
      rethrow;
    } finally {
      if (identical(_activeExtractionSession, session)) {
        _activeExtractionSession = null;
      }
      if (session != null) {
        try {
          await session.close();
        } catch (_) {}
      }
      _isGenerating = false;
    }
  }

  @override
  Future<void> stopGeneration() async {
    _stopRequested = true;
    try {
      await _activeChat?.stopGeneration();
    } catch (_) {}
    try {
      await _activeExtractionSession?.stopGeneration();
    } catch (_) {}
  }

  @override
  Future<void> disposeSession() async {
    _stopRequested = true;
    await _disposeModelAndChat();
  }

  Future<void> _disposeModelAndChat() async {
    await _closeActiveChat();
    final model = _activeModel;
    _activeModel = null;
    _activeLoadedModelName = null;
    _activeLoadedBackend = null;
    _activeLoadedSupportImage = null;
    if (model != null && !model.isClosed) {
      try {
        await model.close();
      } catch (_) {}
    }
  }

  Future<void> _closeActiveChat() async {
    final chat = _activeChat;
    _activeChat = null;
    _activeChatSessionId = null;
    _activeLoadedToolCount = -1;
    if (chat != null) {
      try {
        await chat.close();
      } catch (_) {}
    }
  }

  InstallationInfo? _findInstallation(
    List<InstallationInfo> installations,
    String key,
  ) {
    for (final info in installations) {
      if (info.installationId == key ||
          info.catalogVariant == key ||
          info.displayName == key ||
          info.files.contains(key)) {
        return info;
      }
    }
    return null;
  }

  LiteRtLmVariant? _resolveCatalogVariant(String catalogKey) {
    switch (catalogKey) {
      case 'functiongemma-270m-it/generic':
        return LiteRtLmModels.functiongemma270mIt.generic;
      case 'qwen3-0.6b/dynamic-int4':
        return LiteRtLmModels.qwen3_0_6b.dynamicInt4;
      case 'qwen3.5-0.8b/dynamic-wi8':
        return LiteRtLmModels.qwen3_5_0_8b.dynamicWi8;
      case 'qwen3.5-0.8b/vl-int8':
        return LiteRtLmModels.qwen3_5_0_8b.vlInt8;
      case 'qwen2-vl-2b/generic':
        return LiteRtLmModels.qwen2Vl2b.generic;
      case 'qwen2.5-1.5b-instruct/q8-ekv4096':
        return LiteRtLmModels.qwen2_5_1_5bInstruct.q8Ekv4096;
      case 'deepseek-r1-distill-qwen-1.5b/q8-ekv4096':
        return LiteRtLmModels.deepseekR1DistillQwen1_5b.q8Ekv4096;
      case 'gemma-4-e2b-it/generic':
        return LiteRtLmModels.gemma4E2bIt.generic;
      case 'gemma-4-e4b-it/generic':
        return LiteRtLmModels.gemma4E4bIt.generic;
      case 'phi-4-mini-instruct/q8-ekv4096':
        return LiteRtLmModels.phi4MiniInstruct.q8Ekv4096;
      case 'qwen2.5-1.5b-instruct/f32-ekv4096':
        return LiteRtLmModels.qwen2_5_1_5bInstruct.f32Ekv4096;
      case 'gemma-4-26b-a4b-it/gpu':
        return LiteRtLmModels.gemma4_26bA4bIt.gpu;
      default:
        return null;
    }
  }

  ModelType _toSdkModelType(AiModelFamily family) {
    switch (family) {
      case AiModelFamily.functionGemma:
        return ModelType.functionGemma;
      case AiModelFamily.qwen3:
        return ModelType.qwen3;
      case AiModelFamily.qwen35:
        return ModelType.qwen35;
      case AiModelFamily.qwen:
        return ModelType.qwen;
      case AiModelFamily.deepSeek:
        return ModelType.deepSeek;
      case AiModelFamily.gemma4:
        return ModelType.gemma4;
      case AiModelFamily.phi:
        return ModelType.phi;
      case AiModelFamily.gemmaIt:
        return ModelType.gemmaIt;
      case AiModelFamily.general:
        return ModelType.general;
    }
  }
}

AiEngineDataSource createPlatformAiEngineDataSource() =>
    _IoAiEngineDataSource();
