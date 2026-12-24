import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;

import '../../domain/entities/ai_model_preset.dart';

/// Abstraction for showing background model download progress notifications.
abstract interface class AiModelDownloadNotifier {
  Stream<String?> get onCancelRequested;

  Future<void> ensureReady();

  Future<void> showProgress({
    required String modelName,
    required int percent,
    required bool startForeground,
    AiModelDownloadNotificationLabels labels =
        const AiModelDownloadNotificationLabels(),
  });

  Future<void> showCompleted({
    required String modelName,
    AiModelDownloadNotificationLabels labels =
        const AiModelDownloadNotificationLabels(),
  });

  Future<void> showCancelled({
    required String modelName,
    AiModelDownloadNotificationLabels labels =
        const AiModelDownloadNotificationLabels(),
  });

  Future<void> showFailed({
    required String modelName,
    AiModelDownloadNotificationLabels labels =
        const AiModelDownloadNotificationLabels(),
  });

  Future<void> stopForeground();
}

/// Default implementation backed by `core.NotificationApi`.
class LocalAiModelDownloadNotifier implements AiModelDownloadNotifier {
  const LocalAiModelDownloadNotifier();

  @override
  Stream<String?> get onCancelRequested =>
      core.NotificationApi.onNotificationAction.stream.where(
        (actionId) =>
            actionId == core.NotificationApi.aiModelDownloadCancelActionId,
      );

  @override
  Future<void> ensureReady() async {
    await core.NotificationApi.init();
    final granted = await core.NotificationApi.checkNotificationPermission();
    if (!granted) {
      await core.NotificationApi.requestNotificationPermission();
    }
  }

  @override
  Future<void> showProgress({
    required String modelName,
    required int percent,
    required bool startForeground,
    AiModelDownloadNotificationLabels labels =
        const AiModelDownloadNotificationLabels(),
  }) {
    final clamped = percent.clamp(0, 100);
    return core.NotificationApi.showModelDownloadProgressNotification(
      title: labels.formatTitle(modelName),
      body: labels.formatProgressBody(clamped),
      progress: clamped,
      startForeground: startForeground,
      channelName: labels.channelName,
      channelDescription: labels.channelDescription,
      cancelLabel: labels.cancelLabel,
    );
  }

  @override
  Future<void> showCompleted({
    required String modelName,
    AiModelDownloadNotificationLabels labels =
        const AiModelDownloadNotificationLabels(),
  }) {
    return core.NotificationApi.finishModelDownloadNotification(
      title: labels.completedTitle,
      body: labels.formatCompletedBody(modelName),
      channelName: labels.channelName,
      channelDescription: labels.channelDescription,
    );
  }

  @override
  Future<void> showCancelled({
    required String modelName,
    AiModelDownloadNotificationLabels labels =
        const AiModelDownloadNotificationLabels(),
  }) {
    return core.NotificationApi.finishModelDownloadNotification(
      title: labels.cancelledTitle,
      body: labels.formatCancelledBody(modelName),
      isCancelled: true,
      channelName: labels.channelName,
      channelDescription: labels.channelDescription,
    );
  }

  @override
  Future<void> showFailed({
    required String modelName,
    AiModelDownloadNotificationLabels labels =
        const AiModelDownloadNotificationLabels(),
  }) {
    return core.NotificationApi.finishModelDownloadNotification(
      title: labels.failedTitle,
      body: labels.formatFailedBody(modelName),
      channelName: labels.channelName,
      channelDescription: labels.channelDescription,
    );
  }

  @override
  Future<void> stopForeground() {
    return core.NotificationApi.stopModelDownloadForegroundService();
  }
}
