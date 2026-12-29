import 'dart:convert';

import 'package:coozy_the_cafe/packages/database/coozy_database.dart';

import '../../domain/entities/ai_chat_models.dart';

/// Mappers translating Drift chat rows to and from pure domain entities.
class AiChatMappers {
  const AiChatMappers._();

  static AiChatSession sessionFromData(AiChatSessionData row) {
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

  static AiChatMessage messageFromData(AiChatMessageData row) {
    final parsedRole = AiMessageRole.values.firstWhere(
      (r) => r.name == row.role,
      orElse: () => AiMessageRole.assistant,
    );
    return AiChatMessage(
      id: row.id,
      hashId: row.hashId,
      sessionId: row.sessionId,
      role: parsedRole,
      content: row.content,
      toolSummaries: decodeToolSummaries(row.toolSummariesJson),
      thinkingContent: row.thinkingContent,
      imagePath: row.imagePath,
      isError: row.isError,
      createdAt: DateTime.tryParse(row.createdAt) ?? DateTime.now().toUtc(),
    );
  }

  static String? encodeToolSummaries(List<AiToolExecutionSummary> summaries) {
    if (summaries.isEmpty) return null;
    return jsonEncode(summaries.map((s) => s.toJson()).toList());
  }

  static List<AiToolExecutionSummary> decodeToolSummaries(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return const [];
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(AiToolExecutionSummary.fromJson)
            .toList();
      }
    } catch (_) {}
    return const [];
  }
}
