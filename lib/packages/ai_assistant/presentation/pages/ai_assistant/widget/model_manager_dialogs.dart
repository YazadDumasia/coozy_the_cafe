import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/ai_model_preset.dart';
import '../../../../domain/entities/ai_ram_tier.dart';
import '../../../../domain/services/ai_ram_catalog_service.dart';
import '../../../bloc/ai_assistant_bloc.dart';

/// Confirmation and safety-check dialogs used by Local AI Model Manager.
abstract final class ModelManagerDialogs {
  static const int storageHeadroomMb = 150;
  static const bool _gpuArtisanEnabled = bool.fromEnvironment(
    'ENABLE_GPU_ARTISAN',
  );

  /// Verifies disk headroom, GPU-Artisan build flags, and RAM compatibility
  /// before dispatching [DownloadPresetModelEvent].
  static Future<void> downloadPresetWithChecks(
    BuildContext context, {
    required AiAssistantLoaded state,
    required AiModelPreset preset,
    required AiModelCompatibility compatibility,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final bloc = context.read<AiAssistantBloc>();
    final numberFormat = NumberFormat.decimalPattern();
    final cancelLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantCancelBtn,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Cancel';
    final continueLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantConfirmActionBtn,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Continue';

    final notificationLabels = _buildNotificationLabels(
      context,
      cancelLabel: cancelLabel,
    );

    final freeDiskMb = state.capability.freeDiskSpaceMb;
    final requiredDiskMb = preset.sizeMb + storageHeadroomMb;
    if (freeDiskMb != null && freeDiskMb < requiredDiskMb) {
      final title =
          context.tr(
            shared.LocaleKeys.aiAssistantLowStorageWarningTitle,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Low Device Storage';
      final body =
          context.tr(
            shared.LocaleKeys.aiAssistantLowStorageWarningBody,
            track: shared.TrackConstants.aiAssistantPageTrack,
            params: {
              'name': preset.displayName,
              'needMb': numberFormat.format(requiredDiskMb),
              'freeMb': numberFormat.format(freeDiskMb),
            },
          ) ??
          '${preset.displayName} needs ~${numberFormat.format(requiredDiskMb)} MB free, while only ${numberFormat.format(freeDiskMb)} MB is available. Continue anyway?';

      final confirmed = await _confirmWarningDialog(
        context,
        icon: Icons.sd_storage_outlined,
        title: title,
        body: body,
        cancelLabel: cancelLabel,
        confirmLabel: continueLabel,
      );
      if (confirmed != true || !context.mounted) return;
    }

    if (preset.requiresGpuArtisanBuild && !_gpuArtisanEnabled) {
      final title =
          context.tr(
            shared.LocaleKeys.aiAssistantGpuArtisanWarningTitle,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'GPU-Artisan Build Required';
      final body =
          context.tr(
            shared.LocaleKeys.aiAssistantGpuArtisanWarningBody,
            track: shared.TrackConstants.aiAssistantPageTrack,
            params: {
              'name': preset.displayName,
              'sizeMb': numberFormat.format(preset.sizeMb),
            },
          ) ??
          '${preset.displayName} (${numberFormat.format(preset.sizeMb)} MB) requires a custom Flutter build with gpu_artisan enabled. Download anyway?';

      final confirmed = await _confirmWarningDialog(
        context,
        icon: Icons.developer_board_outlined,
        title: title,
        body: body,
        cancelLabel: cancelLabel,
        confirmLabel: continueLabel,
      );
      if (confirmed != true || !context.mounted) return;
    }

    final peakMb = AiRamCatalogService.estimatedPeakRamMb(preset);
    final usableBudgetMb = AiRamCatalogService.safeModelBudgetMb(
      state.capability.availableRamMb,
    );
    final exceedsLiveRamBudget =
        usableBudgetMb != null &&
        (peakMb > usableBudgetMb || preset.sizeMb > usableBudgetMb);
    final isHeavyForTier =
        compatibility == AiModelCompatibility.heavyWarning ||
        state.selectedRamTier.index < preset.minRecommendedRamTier.index;

    if (isHeavyForTier || exceedsLiveRamBudget) {
      final title =
          context.tr(
            shared.LocaleKeys.aiAssistantHeavyWarningTitle,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'High Memory Warning';
      final body = exceedsLiveRamBudget
          ? (context.tr(
                  shared.LocaleKeys.aiAssistantLiveRamBudgetWarningBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                  params: {
                    'name': preset.displayName,
                    'sizeMb': numberFormat.format(preset.sizeMb),
                    'peakMb': numberFormat.format(peakMb),
                    'budgetMb': numberFormat.format(usableBudgetMb),
                  },
                ) ??
                '${preset.displayName} requires ${numberFormat.format(preset.sizeMb)} MB (~${numberFormat.format(peakMb)} MB peak), exceeding your safe RAM budget of ${numberFormat.format(usableBudgetMb)} MB. Download anyway?')
          : (context.tr(
                  shared.LocaleKeys.aiAssistantHeavyWarningBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                  params: {
                    'name': preset.displayName,
                    'minRam': preset.minRecommendedRamTier.label,
                    'targetRam': state.selectedRamTier.label,
                  },
                ) ??
                '${preset.displayName} requires at least ${preset.minRecommendedRamTier.label}, exceeding ${state.selectedRamTier.label}. Download anyway?');

      final confirmed = await _confirmWarningDialog(
        context,
        icon: Icons.warning_amber_rounded,
        title: title,
        body: body,
        cancelLabel: cancelLabel,
        confirmLabel: continueLabel,
      );
      if (confirmed != true || !context.mounted) return;
    }

    HapticFeedback.mediumImpact();
    bloc.add(
      DownloadPresetModelEvent(preset, notificationLabels: notificationLabels),
    );
  }

  /// Prompts before permanently deleting downloaded model weights from disk.
  static Future<void> confirmDeleteModel(
    BuildContext context, {
    required String modelId,
    required String modelName,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final bloc = context.read<AiAssistantBloc>();

    final title =
        context.tr(
          shared.LocaleKeys.aiAssistantDeleteModelTitle,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Remove Model';
    final body =
        context.tr(
          shared.LocaleKeys.aiAssistantDeleteModelConfirm,
          track: shared.TrackConstants.aiAssistantPageTrack,
          params: {'name': modelName},
        ) ??
        'Remove downloaded weights for $modelName from disk?';
    final cancelLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantCancelBtn,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Cancel';
    final deleteLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantDeleteBtn,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Delete';

    final confirmed = await _confirmWarningDialog(
      context,
      icon: Icons.delete_outline_rounded,
      title: title,
      body: body,
      cancelLabel: cancelLabel,
      confirmLabel: deleteLabel,
    );
    if (confirmed != true || !context.mounted) return;

    HapticFeedback.mediumImpact();
    bloc.add(DeleteInstalledModelEvent(modelId));
  }

  static Future<bool?> _confirmWarningDialog(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String body,
    required String cancelLabel,
    required String confirmLabel,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          icon: Icon(icon, color: colorScheme.error),
          title: Text(title, style: textTheme.titleMedium),
          content: Text(body, style: textTheme.bodyMedium),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(cancelLabel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
  }

  static AiModelDownloadNotificationLabels _buildNotificationLabels(
    BuildContext context, {
    required String cancelLabel,
  }) {
    return AiModelDownloadNotificationLabels(
      channelName:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadNotifChannel,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'AI Model Downloads',
      channelDescription:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadNotifChannelDesc,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Shows progress for background local AI model downloads',
      cancelLabel: cancelLabel,
      downloadingTitle:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadNotifTitle,
            track: shared.TrackConstants.aiAssistantPageTrack,
            params: {'name': '{name}'},
          ) ??
          'Downloading {name}',
      downloadingBody:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadNotifBody,
            track: shared.TrackConstants.aiAssistantPageTrack,
            params: {'pct': '{pct}'},
          ) ??
          '{pct}% complete',
      completedTitle:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadCompleteTitle,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Model Ready',
      completedBody:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadCompleteBody,
            track: shared.TrackConstants.aiAssistantPageTrack,
            params: {'name': '{name}'},
          ) ??
          '{name} finished downloading and is ready to use.',
      cancelledTitle:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadCancelledTitle,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Download Cancelled',
      cancelledBody:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadCancelledBody,
            track: shared.TrackConstants.aiAssistantPageTrack,
            params: {'name': '{name}'},
          ) ??
          'Cancelled downloading {name}.',
      failedTitle:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadFailedTitle,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Download Failed',
      failedBody:
          context.tr(
            shared.LocaleKeys.aiAssistantDownloadFailedBody,
            track: shared.TrackConstants.aiAssistantPageTrack,
            params: {'name': '{name}'},
          ) ??
          'Could not download {name}. Please try again.',
    );
  }
}
