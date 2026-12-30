import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:flutter/foundation.dart';

import '../entities/activity_tracking_models.dart';
import '../usecases/activity_usecases.dart';

/// Safe, reusable entry point for cross-module activity instrumentation.
///
/// Redacts sensitive field values automatically and absorbs unexpected logging
/// exceptions so core POS/inventory/RBAC mutations never fail because of audit
/// persistence.
class ActivityTracker {
  const ActivityTracker({required this.recordUserActivityUseCase});

  final RecordUserActivityUseCase recordUserActivityUseCase;

  static const List<String> _sensitiveFieldKeywords = [
    'password',
    'token',
    'secret',
    'api_key',
    'apikey',
    'pin',
    'recovery_code',
    'private_key',
    'passcode',
    'hash',
  ];

  static bool isSensitiveFieldName(String field) {
    final normalized = field.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return _sensitiveFieldKeywords.any(normalized.contains);
  }

  static String? sanitizeDiffValue(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.length <= 240) return trimmed;
    return '${trimmed.substring(0, 237)}...';
  }

  static List<ActivityDiffItem> redactDiffItems(List<ActivityDiffItem> items) {
    return items
        .where((item) => item.field.trim().isNotEmpty)
        .map((item) {
          if (isSensitiveFieldName(item.field)) {
            return ActivityDiffItem(
              field: item.field.trim(),
              before: item.before == null ? null : '[REDACTED]',
              after: item.after == null ? null : '[REDACTED]',
            );
          }
          return ActivityDiffItem(
            field: item.field.trim(),
            before: sanitizeDiffValue(item.before),
            after: sanitizeDiffValue(item.after),
          );
        })
        .toList(growable: false);
  }

  /// Helper that collects only changed key/value pairs for an update diff.
  static List<ActivityDiffItem> buildChangedDiff(
    List<({String field, Object? before, Object? after})> candidates,
  ) {
    final diffs = <ActivityDiffItem>[];
    for (final c in candidates) {
      final beforeStr = c.before?.toString();
      final afterStr = c.after?.toString();
      if (beforeStr == afterStr) continue;
      diffs.add(
        ActivityDiffItem(field: c.field, before: beforeStr, after: afterStr),
      );
    }
    return redactDiffItems(diffs);
  }

  Future<void> log(RecordActivityInput input) async {
    try {
      await recordUserActivityUseCase(input);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[ActivityTracker] Failed to record activity: $error');
      }
    }
  }

  /// Convenience wrapper for data sources/repositories that do not want a hard
  /// constructor dependency on [ActivityTracker] (no-ops cleanly in unit tests
  /// where DI is not bootstrapped).
  static Future<void> recordBestEffort({
    required ActivityOperationType operationType,
    required String module,
    required String entityType,
    String? entityId,
    required String title,
    required String summary,
    int? targetUserId,
    String? targetUserHashId,
    String? targetUsername,
    int? targetTier,
    List<ActivityDiffItem> diffItems = const [],
    ActivityActorContext? actorOverride,
  }) async {
    if (!sl.isRegistered<ActivityTracker>()) return;
    try {
      await sl<ActivityTracker>().log(
        RecordActivityInput(
          operationType: operationType,
          module: module,
          entityType: entityType,
          entityId: entityId,
          title: title,
          summary: summary,
          targetUserId: targetUserId,
          targetUserHashId: targetUserHashId,
          targetUsername: targetUsername,
          targetTier: targetTier,
          diffItems: diffItems,
          actorOverride: actorOverride,
        ),
      );
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[ActivityTracker] Best-effort record error: $error');
      }
    }
  }
}
