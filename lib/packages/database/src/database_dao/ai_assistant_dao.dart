import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'ai_assistant_dao.g.dart';

/// Data access object for persisted local AI chat sessions and messages.
@DriftAccessor(tables: [AiChatSessionsTable, AiChatMessagesTable])
class AiAssistantDao extends DatabaseAccessor<CoozyDatabase>
    with _$AiAssistantDaoMixin {
  AiAssistantDao(super.db);

  Stream<List<AiChatSessionData>> watchSessions({
    int limit = 50,
    int offset = 0,
  }) {
    final query = select(aiChatSessionsTable)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ])
      ..limit(limit, offset: offset);
    return query.watch();
  }

  Future<List<AiChatSessionData>> getSessions({
    int limit = 50,
    int offset = 0,
  }) {
    final query = select(aiChatSessionsTable)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ])
      ..limit(limit, offset: offset);
    return query.get();
  }

  Future<int> createSession(AiChatSessionsTableCompanion companion) {
    return into(aiChatSessionsTable).insert(companion);
  }

  Future<AiChatSessionData?> getSessionById(int id) {
    return (select(
      aiChatSessionsTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> updateSessionMeta({
    required int sessionId,
    String? title,
    String? modelId,
    required String updatedAt,
  }) async {
    await (update(
      aiChatSessionsTable,
    )..where((t) => t.id.equals(sessionId))).write(
      AiChatSessionsTableCompanion(
        title: title != null ? Value(title) : const Value.absent(),
        modelId: modelId != null ? Value(modelId) : const Value.absent(),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<List<AiChatMessageData>> getMessagesForSession(
    int sessionId, {
    int limit = 200,
    int offset = 0,
  }) async {
    final query = select(aiChatMessagesTable)
      ..where((t) => t.sessionId.equals(sessionId))
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ])
      ..limit(limit, offset: offset);
    final newestFirst = await query.get();
    return newestFirst.reversed.toList();
  }

  Stream<List<AiChatMessageData>> watchMessagesForSession(int sessionId) {
    final query = select(aiChatMessagesTable)
      ..where((t) => t.sessionId.equals(sessionId))
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.asc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
      ]);
    return query.watch();
  }

  Future<int> insertMessage(AiChatMessagesTableCompanion companion) {
    return into(aiChatMessagesTable).insert(companion);
  }

  Future<AiChatMessageData?> getMessageById(int id) {
    return (select(
      aiChatMessagesTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<int> softDeleteSession(int sessionId) {
    return (update(
      aiChatSessionsTable,
    )..where((t) => t.id.equals(sessionId))).write(
      AiChatSessionsTableCompanion(
        isDeleted: const Value(true),
        updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );
  }

  Future<void> clearAllChatData() async {
    await transaction(() async {
      await delete(aiChatMessagesTable).go();
      await delete(aiChatSessionsTable).go();
    });
  }
}
