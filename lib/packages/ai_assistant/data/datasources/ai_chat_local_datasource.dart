import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:drift/drift.dart';

import '../../domain/entities/ai_ram_tier.dart';

/// Local persistence data source wrapping [AiAssistantDao] and [shared.LocalManager].
class AiChatLocalDataSource {
  AiChatLocalDataSource({required this.dao, required this.localManager});

  final AiAssistantDao dao;
  final shared.LocalManager localManager;

  Stream<List<AiChatSessionData>> watchSessions() => dao.watchSessions();

  Future<int> createSession({
    required String title,
    required String userRole,
    String? modelId,
  }) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return dao.createSession(
      AiChatSessionsTableCompanion.insert(
        title: title,
        modelId: Value(modelId),
        userRole: userRole,
        createdAt: Value(nowIso),
        updatedAt: Value(nowIso),
      ),
    );
  }

  Future<void> updateSessionMeta({
    required int sessionId,
    String? title,
    String? modelId,
  }) {
    return dao.updateSessionMeta(
      sessionId: sessionId,
      title: title,
      modelId: modelId,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  Future<List<AiChatMessageData>> getSessionMessages(int sessionId) =>
      dao.getMessagesForSession(sessionId);

  Future<AiChatSessionData?> getSessionById(int id) => dao.getSessionById(id);

  Future<AiChatMessageData?> getMessageById(int id) => dao.getMessageById(id);

  Future<int> insertMessage({
    required int sessionId,
    required String role,
    required String content,
    String? toolSummariesJson,
    String? thinkingContent,
    String? imagePath,
    bool isError = false,
  }) {
    return dao.insertMessage(
      AiChatMessagesTableCompanion.insert(
        sessionId: sessionId,
        role: role,
        content: content,
        toolSummariesJson: Value(toolSummariesJson),
        thinkingContent: Value(thinkingContent),
        imagePath: Value(imagePath),
        isError: Value(isError),
        createdAt: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );
  }

  Future<int> softDeleteSession(int sessionId) =>
      dao.softDeleteSession(sessionId);

  Future<void> clearAllChatData() => dao.clearAllChatData();

  String? getSavedSelectedModelId() {
    final raw = localManager.getLocaleKeys(
      key: shared.PreferencesKeys.aiSelectedModelId,
    );
    return (raw != null && raw.trim().isNotEmpty) ? raw.trim() : null;
  }

  Future<void> saveSelectedModelId(String? modelId) {
    return localManager.setLocaleKeys(
      key: shared.PreferencesKeys.aiSelectedModelId,
      value: modelId ?? '',
    );
  }

  AiInferenceBackend getPreferredBackend() {
    final raw = localManager.getLocaleKeys(
      key: shared.PreferencesKeys.aiPreferredBackend,
    );
    return AiInferenceBackend.values.firstWhere(
      (b) => b.name == raw,
      orElse: () => AiInferenceBackend.auto,
    );
  }

  Future<void> savePreferredBackend(AiInferenceBackend backend) {
    return localManager.setLocaleKeys(
      key: shared.PreferencesKeys.aiPreferredBackend,
      value: backend.name,
    );
  }

  AiRamTier? getSelectedRamTierOverride() {
    final raw = localManager.getLocaleKeys(
      key: shared.PreferencesKeys.aiSelectedRamTierOverride,
    );
    if (raw == null || raw.isEmpty) return null;
    for (final tier in AiRamTier.values) {
      if (tier.name == raw) return tier;
    }
    return null;
  }

  Future<void> saveSelectedRamTierOverride(AiRamTier? tier) {
    return localManager.setLocaleKeys(
      key: shared.PreferencesKeys.aiSelectedRamTierOverride,
      value: tier?.name ?? '',
    );
  }

  String? getAcceptedPolicyVersion() {
    final raw = localManager.getLocaleKeys(
      key: shared.PreferencesKeys.aiPolicyConsentVersion,
    );
    return (raw != null && raw.trim().isNotEmpty) ? raw.trim() : null;
  }

  DateTime? getAcceptedPolicyTimestamp() {
    final raw = localManager.getLocaleKeys(
      key: shared.PreferencesKeys.aiPolicyConsentedAt,
    );
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim());
  }

  Future<void> savePolicyConsent({
    required String version,
    required DateTime acceptedAt,
  }) async {
    await localManager.setLocaleKeys(
      key: shared.PreferencesKeys.aiPolicyConsentVersion,
      value: version,
    );
    await localManager.setLocaleKeys(
      key: shared.PreferencesKeys.aiPolicyConsentedAt,
      value: acceptedAt.toUtc().toIso8601String(),
    );
  }
}
