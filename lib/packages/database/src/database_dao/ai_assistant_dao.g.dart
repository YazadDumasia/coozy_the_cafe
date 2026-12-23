// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ai_assistant_dao.dart';

// ignore_for_file: type=lint
mixin _$AiAssistantDaoMixin on DatabaseAccessor<CoozyDatabase> {
  $AiChatSessionsTableTable get aiChatSessionsTable =>
      attachedDatabase.aiChatSessionsTable;
  $AiChatMessagesTableTable get aiChatMessagesTable =>
      attachedDatabase.aiChatMessagesTable;
  AiAssistantDaoManager get managers => AiAssistantDaoManager(this);
}

class AiAssistantDaoManager {
  final _$AiAssistantDaoMixin _db;
  AiAssistantDaoManager(this._db);
  $$AiChatSessionsTableTableTableManager get aiChatSessionsTable =>
      $$AiChatSessionsTableTableTableManager(
        _db.attachedDatabase,
        _db.aiChatSessionsTable,
      );
  $$AiChatMessagesTableTableTableManager get aiChatMessagesTable =>
      $$AiChatMessagesTableTableTableManager(
        _db.attachedDatabase,
        _db.aiChatMessagesTable,
      );
}
