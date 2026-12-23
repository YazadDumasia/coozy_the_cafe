import 'dart:convert';

import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:dartz/dartz.dart';

import '../../domain/entities/ai_chat_models.dart';
import '../../domain/entities/ai_device_capability.dart';
import '../../domain/entities/ai_model_preset.dart';
import '../../domain/entities/ai_ram_tier.dart';
import '../../domain/repositories/ai_assistant_repository.dart';
import '../../domain/services/ai_cafe_tool_executor.dart';
import '../../domain/services/ai_ram_catalog_service.dart';
import '../datasources/ai_chat_local_datasource.dart';
import '../datasources/ai_device_capability_datasource.dart';
import '../datasources/ai_engine_datasource.dart';
import '../models/ai_model_catalog_data.dart';

class AiAssistantRepositoryImpl implements AiAssistantRepository {
  AiAssistantRepositoryImpl({
    required this.capabilityDataSource,
    required this.engineDataSource,
    required this.localDataSource,
    required this.toolExecutor,
    required this.ramCatalogService,
  });

  final AiDeviceCapabilityDataSource capabilityDataSource;
  final AiEngineDataSource engineDataSource;
  final AiChatLocalDataSource localDataSource;
  final AiCafeToolExecutor toolExecutor;
  final AiRamCatalogService ramCatalogService;

  @override
  Future<Either<Failure, AiDeviceCapability>> detectDeviceCapability() async {
    try {
      final cap = await capabilityDataSource.detectCapability();
      return Right(cap);
    } catch (e) {
      return Left(UnexpectedFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<AiEvaluatedModelPreset>>> getCatalogModels({
    AiRamTier? overrideTier,
  }) async {
    try {
      final cap = await capabilityDataSource.detectCapability();
      final targetTier = overrideTier ?? cap.detectedRamTier;
      final installed = cap.isSupportedPlatform && !cap.isWeb
          ? await engineDataSource.listInstalledModels()
          : const <AiInstalledModelInfo>[];
      final activeId = await _resolveAndReconcileActiveModelId(installed);
      final installedIds = <String>{};
      for (final m in installed) {
        installedIds.add(m.id);
        installedIds.add(m.displayName);
        if (m.presetId != null) installedIds.add(m.presetId!);
      }
      final evaluated = ramCatalogService.evaluatePresets(
        presets: AiModelCatalogData.defaultPresets,
        targetTier: targetTier,
        installedIds: installedIds,
        activeModelId: activeId,
      );
      return Right(evaluated);
    } catch (e) {
      return Left(UnexpectedFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<AiInstalledModelInfo>>>
  getInstalledModels() async {
    try {
      final models = await engineDataSource.listInstalledModels();
      await _resolveAndReconcileActiveModelId(models);
      return Right(models);
    } catch (e) {
      return Left(UnexpectedFailure(message: e.toString()));
    }
  }

  @override
  Stream<AiModelDownloadProgress> downloadPresetModel(
    AiModelPreset preset,
  ) async* {
    await for (final progress in engineDataSource.installPresetModel(preset)) {
      if (progress.isCompleted) {
        await localDataSource.saveSelectedModelId(preset.id);
      }
      yield progress;
    }
  }

  @override
  Future<Either<Failure, void>> cancelActiveDownload() async {
    try {
      await engineDataSource.cancelActiveDownload();
      return const Right(null);
    } catch (e) {
      return Left(UnexpectedFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, AiInstalledModelInfo>> importLocalModel({
    required String filePath,
    required AiModelFamily modelFamily,
  }) async {
    try {
      final installed = await engineDataSource.importLocalModel(
        filePath: filePath,
        modelFamily: modelFamily,
      );
      await localDataSource.saveSelectedModelId(installed.id);
      return Right(installed);
    } catch (e) {
      return Left(UnexpectedFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> selectActiveModel(String modelId) async {
    try {
      await engineDataSource.activateInstalledModel(modelId);
      final preset = AiModelCatalogData.findByAnyKey(modelId);
      await localDataSource.saveSelectedModelId(preset?.id ?? modelId);
      return const Right(null);
    } catch (e) {
      return Left(UnexpectedFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, AiInferenceBackend>> getPreferredBackend() async {
    try {
      return Right(localDataSource.getPreferredBackend());
    } catch (e) {
      return Left(CacheFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> setPreferredBackend(
    AiInferenceBackend backend,
  ) async {
    try {
      await localDataSource.savePreferredBackend(backend);
      await engineDataSource.disposeSession();
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, AiRamTier?>> getSelectedRamTierOverride() async {
    try {
      return Right(localDataSource.getSelectedRamTierOverride());
    } catch (e) {
      return Left(CacheFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> setSelectedRamTierOverride(
    AiRamTier? tier,
  ) async {
    try {
      await localDataSource.saveSelectedRamTierOverride(tier);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteInstalledModel(String modelId) async {
    try {
      await engineDataSource.uninstallModel(modelId);
      final saved = localDataSource.getSavedSelectedModelId();
      if (saved == modelId) {
        await localDataSource.saveSelectedModelId(null);
      }
      return const Right(null);
    } catch (e) {
      return Left(UnexpectedFailure(message: e.toString()));
    }
  }

  @override
  Stream<Either<Failure, List<AiChatSession>>> watchSessions() {
    return localDataSource.watchSessions().map(
      (rows) => Right<Failure, List<AiChatSession>>(
        rows.map(_mapSession).toList(),
      ),
    );
  }

  @override
  Future<Either<Failure, AiChatSession>> createSession({
    required String title,
    required String userRole,
    String? modelId,
  }) async {
    try {
      final resolvedModelId =
          modelId ?? localDataSource.getSavedSelectedModelId();
      final id = await localDataSource.createSession(
        title: title,
        userRole: userRole,
        modelId: resolvedModelId,
      );
      final now = DateTime.now().toUtc();
      return Right(
        AiChatSession(
          id: id,
          hashId: 'session_$id',
          title: title,
          modelId: resolvedModelId,
          userRole: userRole,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteSession(int sessionId) async {
    try {
      await localDataSource.softDeleteSession(sessionId);
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<AiChatMessage>>> getSessionMessages(
    int sessionId,
  ) async {
    try {
      final rows = await localDataSource.getSessionMessages(sessionId);
      return Right(rows.map(_mapMessage).toList());
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Stream<AiChatTurnEvent> sendMessage({
    required int sessionId,
    required String userPrompt,
    required String userRole,
  }) async* {
    final trimmedPrompt = userPrompt.trim();
    if (trimmedPrompt.isEmpty) {
      yield const AiTurnFailed('Message cannot be empty.');
      return;
    }

    try {
      final existingMessages = await localDataSource.getSessionMessages(
        sessionId,
      );
      await localDataSource.insertMessage(
        sessionId: sessionId,
        role: AiMessageRole.user.name,
        content: trimmedPrompt,
      );

      final isFirstMessage = existingMessages.isEmpty;
      final sessionTitle = isFirstMessage
          ? (trimmedPrompt.length > 48
                ? '${trimmedPrompt.substring(0, 48)}...'
                : trimmedPrompt)
          : null;

      final installed = await engineDataSource.listInstalledModels();
      final activeModelId = await _resolveAndReconcileActiveModelId(installed);
      final activePreset = activeModelId != null
          ? AiModelCatalogData.findByAnyKey(activeModelId)
          : null;

      await localDataSource.updateSessionMeta(
        sessionId: sessionId,
        title: sessionTitle,
        modelId: activePreset?.displayName ?? activeModelId,
      );

      final systemInstruction = _buildSystemInstruction(
        recentMessages: existingMessages,
      );
      final preferredBackend = localDataSource.getPreferredBackend();

      final textBuffer = StringBuffer();
      final thinkingBuffer = StringBuffer();
      final toolSummaries = <AiToolExecutionSummary>[];
      String? turnError;

      await for (final event in engineDataSource.runChatTurn(
        sessionId: sessionId,
        userPrompt: trimmedPrompt,
        userRole: userRole,
        systemInstruction: systemInstruction,
        preferredBackend: preferredBackend,
        toolExecutor: toolExecutor,
        activePreset: activePreset,
      )) {
        switch (event) {
          case AiTurnTextDelta(:final token):
            textBuffer.write(token);
            yield event;
          case AiTurnThinkingDelta(:final token):
            thinkingBuffer.write(token);
            yield event;
          case AiTurnToolRunning():
            yield event;
          case AiTurnToolCompleted(:final summary):
            toolSummaries.add(summary);
            yield event;
          case AiTurnFailed(:final message):
            turnError = message;
          case AiTurnCompleted():
            break;
        }
      }

      if (turnError != null &&
          textBuffer.isEmpty &&
          toolSummaries.isEmpty) {
        final msgId = await localDataSource.insertMessage(
          sessionId: sessionId,
          role: AiMessageRole.assistant.name,
          content: turnError,
          isError: true,
        );
        yield AiTurnCompleted(
          AiChatMessage(
            id: msgId,
            hashId: 'msg_$msgId',
            sessionId: sessionId,
            role: AiMessageRole.assistant,
            content: turnError,
            isError: true,
            createdAt: DateTime.now().toUtc(),
          ),
        );
        return;
      }

      final finalText = textBuffer.toString().trim();
      final resolvedContent = finalText.isNotEmpty
          ? finalText
          : (toolSummaries.isNotEmpty
                ? toolSummaries.map((s) => s.title).join(' • ')
                : '');
      final thinkingText = thinkingBuffer.toString().trim();
      final summariesJson = toolSummaries.isNotEmpty
          ? jsonEncode(toolSummaries.map((s) => s.toJson()).toList())
          : null;

      final assistantId = await localDataSource.insertMessage(
        sessionId: sessionId,
        role: AiMessageRole.assistant.name,
        content: resolvedContent,
        toolSummariesJson: summariesJson,
        thinkingContent: thinkingText.isEmpty ? null : thinkingText,
      );

      yield AiTurnCompleted(
        AiChatMessage(
          id: assistantId,
          hashId: 'msg_$assistantId',
          sessionId: sessionId,
          role: AiMessageRole.assistant,
          content: resolvedContent,
          toolSummaries: toolSummaries,
          thinkingContent: thinkingText.isEmpty ? null : thinkingText,
          createdAt: DateTime.now().toUtc(),
        ),
      );
    } catch (e) {
      yield AiTurnFailed(e.toString());
    }
  }

  @override
  Future<Either<Failure, void>> stopGeneration() async {
    try {
      await engineDataSource.stopGeneration();
      return const Right(null);
    } catch (e) {
      return Left(UnexpectedFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> clearAllChatHistory() async {
    try {
      await engineDataSource.disposeSession();
      await localDataSource.clearAllChatData();
      return const Right(null);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> disposeRuntime() async {
    try {
      await engineDataSource.disposeSession();
      return const Right(null);
    } catch (e) {
      return Left(UnexpectedFailure(message: e.toString()));
    }
  }

  Future<String?> _resolveAndReconcileActiveModelId(
    List<AiInstalledModelInfo> installed,
  ) async {
    final runtimeActive = await engineDataSource.getActiveModelIdentifier();
    if (runtimeActive != null && runtimeActive.isNotEmpty) {
      final preset = AiModelCatalogData.findByAnyKey(runtimeActive);
      final normalized = preset?.id ?? runtimeActive;
      if (localDataSource.getSavedSelectedModelId() != normalized) {
        await localDataSource.saveSelectedModelId(normalized);
      }
      return normalized;
    }

    final saved = localDataSource.getSavedSelectedModelId();
    if (saved != null && installed.isNotEmpty) {
      final stillExists = installed.any(
        (m) => m.id == saved || m.presetId == saved || m.displayName == saved,
      );
      if (stillExists) return saved;
    }

    // After SharedPreferences clear_data, re-activate the first installed model on disk.
    if (installed.isNotEmpty) {
      final first = installed.first;
      await engineDataSource.activateInstalledModel(first.id);
      final resolved = first.presetId ?? first.id;
      await localDataSource.saveSelectedModelId(resolved);
      return resolved;
    }
    return null;
  }

  String _buildSystemInstruction({
    required List<AiChatMessageData> recentMessages,
  }) {
    final todayStr = DateUtil.formatDateLabel(DateTime.now());
    final symbol = CurrencyFormatter.activeSymbol;
    final buf = StringBuffer()
      ..writeln(
        'You are Coozy AI, a strictly read-only operations and finance assistant for Coozy The Cafe.',
      )
      ..writeln('Today is $todayStr. Active currency symbol is $symbol.')
      ..writeln(
        'Rules: Always call the provided cafe tools for real numbers. Never invent or guess figures, and never claim to modify orders, menu items, staff, or stock.',
      );
    if (recentMessages.isNotEmpty) {
      final tail = recentMessages.length > 6
          ? recentMessages.sublist(recentMessages.length - 6)
          : recentMessages;
      buf.writeln('Recent conversation context:');
      for (final m in tail) {
        final compact = m.content.replaceAll('\n', ' ').trim();
        final snippet = compact.length > 180
            ? '${compact.substring(0, 180)}...'
            : compact;
        buf.writeln('${m.role}: $snippet');
      }
    }
    return buf.toString();
  }

  AiChatSession _mapSession(AiChatSessionData row) {
    return AiChatSession(
      id: row.id,
      hashId: row.hashId,
      title: row.title,
      modelId: row.modelId,
      userRole: row.userRole,
      createdAt: DateTime.tryParse(row.createdAt) ?? DateTime.now().toUtc(),
      updatedAt: DateTime.tryParse(row.updatedAt) ?? DateTime.now().toUtc(),
    );
  }

  AiChatMessage _mapMessage(AiChatMessageData row) {
    final parsedRole = AiMessageRole.values.firstWhere(
      (r) => r.name == row.role,
      orElse: () => AiMessageRole.assistant,
    );
    List<AiToolExecutionSummary> summaries = const [];
    final rawJson = row.toolSummariesJson;
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is List) {
          summaries = decoded
              .whereType<Map<String, dynamic>>()
              .map(AiToolExecutionSummary.fromJson)
              .toList();
        }
      } catch (_) {}
    }
    return AiChatMessage(
      id: row.id,
      hashId: row.hashId,
      sessionId: row.sessionId,
      role: parsedRole,
      content: row.content,
      toolSummaries: summaries,
      thinkingContent: row.thinkingContent,
      isError: row.isError,
      createdAt: DateTime.tryParse(row.createdAt) ?? DateTime.now().toUtc(),
    );
  }
}
