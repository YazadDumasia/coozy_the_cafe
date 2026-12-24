import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/ai_model_preset.dart';
import '../../../../domain/entities/ai_ram_tier.dart';
import '../../../../domain/services/ai_ram_catalog_service.dart';
import '../../../bloc/ai_assistant_bloc.dart';
import '../ai_assistant_actions.dart';

class AiModelManagerModal extends StatefulWidget {
  const AiModelManagerModal({super.key});

  @override
  State<AiModelManagerModal> createState() => _AiModelManagerModalState();
}

class _AiModelManagerModalState extends State<AiModelManagerModal> {
  static const bool _gpuArtisanEnabled = bool.fromEnvironment(
    'ENABLE_GPU_ARTISAN',
  );
  late final ScrollController _ramChipScrollController;
  final Map<AiRamTier, GlobalKey> _tierKeys = {
    for (final tier in AiRamTier.values) tier: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    _ramChipScrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AiAssistantBloc>().state;
      if (state is AiAssistantLoaded) {
        _ensureTierVisible(state.selectedRamTier);
      }
    });
  }

  @override
  void dispose() {
    _ramChipScrollController.dispose();
    super.dispose();
  }

  void _ensureTierVisible(AiRamTier tier) {
    final targetContext = _tierKeys[tier]?.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        alignment: 0.5,
      );
    }
  }

  static const int _storageHeadroomMb = 150;

  Future<void> _handleDownloadPreset(
    BuildContext context,
    AiAssistantLoaded state,
    AiEvaluatedModelPreset evaluated,
  ) async {
    final preset = evaluated.preset;
    final freeDiskMb = state.capability.freeDiskSpaceMb;
    final requiredDiskMb = preset.sizeMb + _storageHeadroomMb;
    if (freeDiskMb != null && freeDiskMb < requiredDiskMb) {
      FocusManager.instance.primaryFocus?.unfocus();
      final numberFormat = NumberFormat.decimalPattern();
      final confirmedStorage = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantLowStorageWarningTitle,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Low Device Storage',
          ),
          content: Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantLowStorageWarningBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                  params: {
                    'name': preset.displayName,
                    'needMb': numberFormat.format(requiredDiskMb),
                    'freeMb': numberFormat.format(freeDiskMb),
                  },
                ) ??
                '${preset.displayName} needs ~${numberFormat.format(requiredDiskMb)} MB free (including temporary space), while only ${numberFormat.format(freeDiskMb)} MB is available on this device. Free up space or continue anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantCancelBtn,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Cancel',
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantConfirmActionBtn,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Continue',
              ),
            ),
          ],
        ),
      );
      if (confirmedStorage != true || !context.mounted) return;
    }

    if (preset.requiresGpuArtisanBuild && !_gpuArtisanEnabled) {
      FocusManager.instance.primaryFocus?.unfocus();
      final sizeFormatted = NumberFormat.decimalPattern().format(preset.sizeMb);
      final confirmedArtisan = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantGpuArtisanWarningTitle,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'GPU-Artisan Build Required',
          ),
          content: Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantGpuArtisanWarningBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                  params: {'name': preset.displayName, 'sizeMb': sizeFormatted},
                ) ??
                '${preset.displayName} ($sizeFormatted MB) requires a custom Flutter build compiled with gpu_artisan enabled and a compatible GPU runtime. Download anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantCancelBtn,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Cancel',
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantConfirmActionBtn,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Continue',
              ),
            ),
          ],
        ),
      );
      if (confirmedArtisan != true || !context.mounted) return;
    }

    final usableBudgetMb = AiRamCatalogService.safeModelBudgetMb(
      state.capability.availableRamMb,
    );
    final peakRamMb = AiRamCatalogService.estimatedPeakRamMb(preset);
    final exceedsLiveRamBudget =
        usableBudgetMb != null && preset.sizeMb > usableBudgetMb;

    if (evaluated.compatibility == AiModelCompatibility.heavyWarning ||
        state.selectedRamTier.index < preset.minRecommendedRamTier.index ||
        exceedsLiveRamBudget) {
      FocusManager.instance.primaryFocus?.unfocus();
      final nf = NumberFormat.decimalPattern();
      final bodyText = exceedsLiveRamBudget
          ? (context.tr(
                  shared.LocaleKeys.aiAssistantLiveRamBudgetWarningBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                  params: {
                    'name': preset.displayName,
                    'sizeMb': nf.format(preset.sizeMb),
                    'peakMb': nf.format(peakRamMb),
                    'budgetMb': nf.format(usableBudgetMb),
                  },
                ) ??
                '${preset.displayName} requires ${nf.format(preset.sizeMb)} MB (~${nf.format(peakRamMb)} MB peak), which exceeds your current safe RAM budget of ${nf.format(usableBudgetMb)} MB (keeping a 512 MB buffer free). Loading it now may cause out-of-memory crashes. Download anyway?')
          : (context.tr(
                  shared.LocaleKeys.aiAssistantHeavyWarningBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                  params: {
                    'name': preset.displayName,
                    'minRam': preset.minRecommendedRamTier.label,
                    'targetRam': state.selectedRamTier.label,
                  },
                ) ??
                '${preset.displayName} requires at least ${preset.minRecommendedRamTier.label}, which exceeds the selected ${state.selectedRamTier.label} tier and may cause out-of-memory crashes on this device. Download anyway?');
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantHeavyWarningTitle,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'High Memory Warning',
          ),
          content: Text(bodyText),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantCancelBtn,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Cancel',
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantConfirmActionBtn,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Continue',
              ),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }

    HapticFeedback.mediumImpact();
    final labels = AiModelDownloadNotificationLabels(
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
      cancelLabel:
          context.tr(
            shared.LocaleKeys.aiAssistantCancelBtn,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Cancel',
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
    context.read<AiAssistantBloc>().add(
      DownloadPresetModelEvent(preset, notificationLabels: labels),
    );
  }

  Future<void> _confirmDeleteModel(
    BuildContext context, {
    required String modelId,
    required String displayName,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          context.tr(
                shared.LocaleKeys.aiAssistantDeleteModelTitle,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              'Remove Model',
        ),
        content: Text(
          context.tr(
                shared.LocaleKeys.aiAssistantDeleteModelConfirm,
                track: shared.TrackConstants.aiAssistantPageTrack,
                params: {'name': displayName},
              ) ??
              'Remove downloaded weights for $displayName from disk?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              context.tr(
                    shared.LocaleKeys.aiAssistantCancelBtn,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'Cancel',
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              context.tr(
                    shared.LocaleKeys.aiAssistantDeleteBtn,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'Delete',
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      HapticFeedback.mediumImpact();
      context.read<AiAssistantBloc>().add(DeleteInstalledModelEvent(modelId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final numberFormat = NumberFormat.decimalPattern();

    return BlocBuilder<AiAssistantBloc, AiAssistantState>(
      builder: (context, state) {
        if (state is! AiAssistantLoaded) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: shared.LoadingPage(isEmbedded: true),
          );
        }

        final isDownloading = state.downloadProgress != null;
        final formattedRamMb = numberFormat.format(
          state.capability.physicalRamMb,
        );
        final safeBudgetMb = AiRamCatalogService.safeModelBudgetMb(
          state.capability.availableRamMb,
        );

        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.memory_outlined,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            context.tr(
                                  shared.LocaleKeys.aiAssistantDetectedRamBadge,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                  params: {
                                    'ram':
                                        state.capability.detectedRamTier.label,
                                    'mb': formattedRamMb,
                                  },
                                ) ??
                                'Detected Device RAM: ${state.capability.detectedRamTier.label} ($formattedRamMb MB)',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ).inExpandedRow(),
                        ],
                      ),
                      if (state.capability.deviceSummary.trim().isNotEmpty &&
                          state.capability.deviceSummary != 'null') ...[
                        const SizedBox(height: 4),
                        Text(
                          state.capability.deviceSummary,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (state.capability.availableRamMb != null ||
                          state.capability.freeDiskSpaceMb != null) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (state.capability.availableRamMb != null)
                              _StatusPill(
                                label:
                                    context.tr(
                                      shared
                                          .LocaleKeys
                                          .aiAssistantAvailableRamBadge,
                                      track: shared
                                          .TrackConstants
                                          .aiAssistantPageTrack,
                                      params: {
                                        'mb': numberFormat.format(
                                          state.capability.availableRamMb!,
                                        ),
                                      },
                                    ) ??
                                    'Available RAM: ${numberFormat.format(state.capability.availableRamMb!)} MB',
                                backgroundColor: state.capability.isLowMemoryNow
                                    ? colorScheme.errorContainer
                                    : colorScheme.secondaryContainer,
                                foregroundColor: state.capability.isLowMemoryNow
                                    ? colorScheme.onErrorContainer
                                    : colorScheme.onSecondaryContainer,
                                tabularNumbers: true,
                              ),
                            if (safeBudgetMb != null)
                              _StatusPill(
                                label:
                                    context.tr(
                                      shared
                                          .LocaleKeys
                                          .aiAssistantSafeBudgetBadge,
                                      track: shared
                                          .TrackConstants
                                          .aiAssistantPageTrack,
                                      params: {
                                        'mb': numberFormat.format(safeBudgetMb),
                                      },
                                    ) ??
                                    'Safe Model Budget (0.5 GB buffer): ${numberFormat.format(safeBudgetMb)} MB',
                                backgroundColor: safeBudgetMb == 0
                                    ? colorScheme.errorContainer
                                    : colorScheme.tertiaryContainer,
                                foregroundColor: safeBudgetMb == 0
                                    ? colorScheme.onErrorContainer
                                    : colorScheme.onTertiaryContainer,
                                tabularNumbers: true,
                              ),
                            if (state.capability.freeDiskSpaceMb != null)
                              _StatusPill(
                                label: _formatStorageLabel(
                                  context,
                                  state.capability.freeDiskSpaceMb!,
                                  numberFormat,
                                ),
                                backgroundColor:
                                    colorScheme.surfaceContainerHighest,
                                foregroundColor: colorScheme.onSurfaceVariant,
                                tabularNumbers: true,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (state.capability.isLowMemoryNow) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.error.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .aiAssistantLowRamWarningBanner,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Device memory is currently low. Close other apps or pick a smaller model tier.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                            shared.LocaleKeys.aiAssistantBackendLabel,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                          ) ??
                          'Inference Backend',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<AiInferenceBackend>(
                        segments: [
                          ButtonSegment<AiInferenceBackend>(
                            value: AiInferenceBackend.auto,
                            label: Text(
                              context.tr(
                                    shared.LocaleKeys.aiAssistantBackendAuto,
                                    track: shared
                                        .TrackConstants
                                        .aiAssistantPageTrack,
                                  ) ??
                                  'Auto',
                            ),
                            icon: const Icon(Icons.auto_mode_outlined),
                          ),
                          ButtonSegment<AiInferenceBackend>(
                            value: AiInferenceBackend.gpu,
                            enabled: state.capability.supportsGpu,
                            label: Text(
                              context.tr(
                                    shared.LocaleKeys.aiAssistantBackendGpu,
                                    track: shared
                                        .TrackConstants
                                        .aiAssistantPageTrack,
                                  ) ??
                                  'GPU',
                            ),
                            icon: const Icon(Icons.bolt_outlined),
                          ),
                          ButtonSegment<AiInferenceBackend>(
                            value: AiInferenceBackend.cpu,
                            label: Text(
                              context.tr(
                                    shared.LocaleKeys.aiAssistantBackendCpu,
                                    track: shared
                                        .TrackConstants
                                        .aiAssistantPageTrack,
                                  ) ??
                                  'CPU',
                            ),
                            icon: const Icon(Icons.developer_board_outlined),
                          ),
                        ],
                        selected: {state.preferredBackend},
                        onSelectionChanged: (selection) {
                          if (selection.isEmpty) return;
                          HapticFeedback.selectionClick();
                          context.read<AiAssistantBloc>().add(
                            ChangePreferredBackendEvent(selection.first),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              if (state.downloadProgress != null) ...[
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _ActiveDownloadCard(
                    progress: state.downloadProgress!,
                    onCancel: () {
                      HapticFeedback.lightImpact();
                      context.read<AiAssistantBloc>().add(
                        const CancelModelDownloadEvent(),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(
                      context.tr(
                            shared.LocaleKeys.aiAssistantInstalledSection,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                          ) ??
                          'Installed Models',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ).inExpandedRow(),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: isDownloading
                          ? null
                          : () => AiAssistantActions.importLocalModel(context),
                      icon: const Icon(Icons.folder_open_outlined, size: 18),
                      label: Text(
                        context.tr(
                              shared.LocaleKeys.aiAssistantImportLocalBtn,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                            ) ??
                            'Import Local .litertlm',
                      ),
                    ),
                  ],
                ),
              ),
              if (state.installedModels.isNotEmpty) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: state.installedModels.map((model) {
                      final isActive =
                          model.isActive ||
                          state.activeModelId == model.id ||
                          (model.presetId != null &&
                              state.activeModelId == model.presetId);
                      final sizeMb = model.sizeBytes != null
                          ? (model.sizeBytes! / 1000000).round()
                          : null;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        elevation: 0,
                        color: isActive
                            ? colorScheme.primaryContainer.withValues(
                                alpha: 0.35,
                              )
                            : colorScheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isActive
                                ? colorScheme.primary
                                : colorScheme.outlineVariant.withValues(
                                    alpha: 0.65,
                                  ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      model.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        if (isActive)
                                          _StatusPill(
                                            label:
                                                context.tr(
                                                  shared
                                                      .LocaleKeys
                                                      .aiAssistantBadgeActive,
                                                  track: shared
                                                      .TrackConstants
                                                      .aiAssistantPageTrack,
                                                ) ??
                                                'Active',
                                            backgroundColor:
                                                colorScheme.primaryContainer,
                                            foregroundColor:
                                                colorScheme.onPrimaryContainer,
                                          ),
                                        if (sizeMb != null && sizeMb > 0)
                                          _StatusPill(
                                            label:
                                                context.tr(
                                                  shared
                                                      .LocaleKeys
                                                      .aiAssistantModelSizeMb,
                                                  track: shared
                                                      .TrackConstants
                                                      .aiAssistantPageTrack,
                                                  params: {
                                                    'mb': numberFormat.format(
                                                      sizeMb,
                                                    ),
                                                  },
                                                ) ??
                                                '${numberFormat.format(sizeMb)} MB',
                                            backgroundColor: colorScheme
                                                .surfaceContainerHighest,
                                            foregroundColor:
                                                colorScheme.onSurfaceVariant,
                                            tabularNumbers: true,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (!isActive)
                                FilledButton.tonal(
                                  onPressed: isDownloading
                                      ? null
                                      : () {
                                          HapticFeedback.selectionClick();
                                          context.read<AiAssistantBloc>().add(
                                            SelectActiveModelEvent(model.id),
                                          );
                                        },
                                  child: Text(
                                    context.tr(
                                          shared
                                              .LocaleKeys
                                              .aiAssistantSelectModelBtn,
                                          track: shared
                                              .TrackConstants
                                              .aiAssistantPageTrack,
                                        ) ??
                                        'Activate',
                                  ),
                                ),
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip:
                                    context.tr(
                                      shared
                                          .LocaleKeys
                                          .aiAssistantDeleteModelTooltip,
                                      track: shared
                                          .TrackConstants
                                          .aiAssistantPageTrack,
                                    ) ??
                                    'Delete model',
                                onPressed: isDownloading
                                    ? null
                                    : () => _confirmDeleteModel(
                                        context,
                                        modelId: model.id,
                                        displayName: model.displayName,
                                      ),
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantRamTierLabel,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                      ) ??
                      'Browse by Device RAM Tier',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 46,
                child: ShaderMask(
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Colors.transparent,
                      Colors.black,
                      Colors.black,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.03, 0.97, 1.0],
                  ).createShader(rect),
                  blendMode: BlendMode.dstIn,
                  child: ListView.separated(
                    controller: _ramChipScrollController,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: AiRamTier.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final tier = AiRamTier.values[index];
                      final isSelected = tier == state.selectedRamTier;
                      final isDetected =
                          tier == state.capability.detectedRamTier;
                      final detectedTag =
                          context.tr(
                            shared.LocaleKeys.aiAssistantDetectedBadge,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                          ) ??
                          'Detected';

                      return ChoiceChip(
                        key: _tierKeys[tier],
                        selected: isSelected,
                        label: Text(
                          isDetected
                              ? '${tier.label} ($detectedTag)'
                              : tier.label,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          _ensureTierVisible(tier);
                          context.read<AiAssistantBloc>().add(
                            SelectAiRamTierEvent(tier),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantCatalogSection,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                        params: {'ram': state.selectedRamTier.label},
                      ) ??
                      'Recommended Catalog (${state.selectedRamTier.label} Tier)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: state.evaluatedPresets.map((evaluated) {
                    final preset = evaluated.preset;
                    final freeDiskMb = state.capability.freeDiskSpaceMb;
                    final peakRamMb = AiRamCatalogService.estimatedPeakRamMb(
                      preset,
                    );
                    final isLowStorage =
                        !evaluated.isInstalled &&
                        freeDiskMb != null &&
                        freeDiskMb < (preset.sizeMb + _storageHeadroomMb);
                    final compatColors = _compatibilityColors(
                      colorScheme,
                      evaluated.compatibility,
                    );
                    final compatLabel = _compatibilityLabel(
                      context,
                      evaluated.compatibility,
                    );

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      color: evaluated.isActive
                          ? colorScheme.primaryContainer.withValues(alpha: 0.3)
                          : colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: evaluated.isActive
                              ? colorScheme.primary
                              : colorScheme.outlineVariant.withValues(
                                  alpha: 0.65,
                                ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    preset.displayName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _StatusPill(
                                  label: compatLabel,
                                  backgroundColor: compatColors.$1,
                                  foregroundColor: compatColors.$2,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _StatusPill(
                                  label:
                                      context.tr(
                                        shared
                                            .LocaleKeys
                                            .aiAssistantModelSizeMb,
                                        track: shared
                                            .TrackConstants
                                            .aiAssistantPageTrack,
                                        params: {
                                          'mb': numberFormat.format(
                                            preset.sizeMb,
                                          ),
                                        },
                                      ) ??
                                      '${numberFormat.format(preset.sizeMb)} MB',
                                  backgroundColor:
                                      colorScheme.surfaceContainerHighest,
                                  foregroundColor: colorScheme.onSurfaceVariant,
                                  tabularNumbers: true,
                                ),
                                _StatusPill(
                                  label:
                                      context.tr(
                                        shared
                                            .LocaleKeys
                                            .aiAssistantEstPeakRamLabel,
                                        track: shared
                                            .TrackConstants
                                            .aiAssistantPageTrack,
                                        params: {
                                          'mb': numberFormat.format(peakRamMb),
                                        },
                                      ) ??
                                      'Est. Peak: ${numberFormat.format(peakRamMb)} MB',
                                  backgroundColor:
                                      colorScheme.surfaceContainerHighest,
                                  foregroundColor: colorScheme.onSurfaceVariant,
                                  tabularNumbers: true,
                                ),
                                _StatusPill(
                                  label:
                                      context.tr(
                                        shared
                                            .LocaleKeys
                                            .aiAssistantMinRamLabel,
                                        track: shared
                                            .TrackConstants
                                            .aiAssistantPageTrack,
                                        params: {
                                          'ram': preset
                                              .minRecommendedRamTier
                                              .label,
                                        },
                                      ) ??
                                      'Min RAM: ${preset.minRecommendedRamTier.label}',
                                  backgroundColor:
                                      colorScheme.surfaceContainerHighest,
                                  foregroundColor: colorScheme.onSurfaceVariant,
                                  tabularNumbers: true,
                                ),
                                if (preset.supportsTools)
                                  _StatusPill(
                                    label:
                                        context.tr(
                                          shared
                                              .LocaleKeys
                                              .aiAssistantBadgeTools,
                                          track: shared
                                              .TrackConstants
                                              .aiAssistantPageTrack,
                                        ) ??
                                        'DB Tools',
                                    backgroundColor: colorScheme
                                        .secondaryContainer
                                        .withValues(alpha: 0.7),
                                    foregroundColor:
                                        colorScheme.onSecondaryContainer,
                                  ),
                                if (preset.supportsThinking)
                                  _StatusPill(
                                    label:
                                        context.tr(
                                          shared
                                              .LocaleKeys
                                              .aiAssistantBadgeThinking,
                                          track: shared
                                              .TrackConstants
                                              .aiAssistantPageTrack,
                                        ) ??
                                        'Thinking',
                                    backgroundColor: colorScheme
                                        .tertiaryContainer
                                        .withValues(alpha: 0.7),
                                    foregroundColor:
                                        colorScheme.onTertiaryContainer,
                                  ),
                                if (preset.isSingleTurnToolModel)
                                  _StatusPill(
                                    label:
                                        context.tr(
                                          shared
                                              .LocaleKeys
                                              .aiAssistantBadgeSingleTurn,
                                          track: shared
                                              .TrackConstants
                                              .aiAssistantPageTrack,
                                        ) ??
                                        'Single-Turn Tools',
                                    backgroundColor:
                                        colorScheme.surfaceContainerHighest,
                                    foregroundColor:
                                        colorScheme.onSurfaceVariant,
                                  ),
                                if (preset.licenseLabel.isNotEmpty)
                                  _StatusPill(
                                    label: preset.licenseLabel,
                                    backgroundColor:
                                        colorScheme.surfaceContainerHighest,
                                    foregroundColor:
                                        colorScheme.onSurfaceVariant,
                                  ),
                                if (isLowStorage)
                                  _StatusPill(
                                    label:
                                        context.tr(
                                          shared
                                              .LocaleKeys
                                              .aiAssistantBadgeLowStorage,
                                          track: shared
                                              .TrackConstants
                                              .aiAssistantPageTrack,
                                        ) ??
                                        'Low Storage',
                                    backgroundColor: colorScheme.errorContainer,
                                    foregroundColor:
                                        colorScheme.onErrorContainer,
                                  ),
                                if (preset.requiresGpuArtisanBuild &&
                                    !_gpuArtisanEnabled)
                                  _StatusPill(
                                    label:
                                        context.tr(
                                          shared
                                              .LocaleKeys
                                              .aiAssistantBadgeGpuArtisan,
                                          track: shared
                                              .TrackConstants
                                              .aiAssistantPageTrack,
                                        ) ??
                                        'GPU-Artisan Build Only',
                                    backgroundColor: colorScheme.errorContainer,
                                    foregroundColor:
                                        colorScheme.onErrorContainer,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (evaluated.isActive)
                                  _StatusPill(
                                    label:
                                        context.tr(
                                          shared
                                              .LocaleKeys
                                              .aiAssistantBadgeActive,
                                          track: shared
                                              .TrackConstants
                                              .aiAssistantPageTrack,
                                        ) ??
                                        'Active',
                                    backgroundColor:
                                        colorScheme.primaryContainer,
                                    foregroundColor:
                                        colorScheme.onPrimaryContainer,
                                  )
                                else if (evaluated.isInstalled)
                                  FilledButton.tonal(
                                    onPressed: isDownloading
                                        ? null
                                        : () {
                                            HapticFeedback.selectionClick();
                                            context.read<AiAssistantBloc>().add(
                                              SelectActiveModelEvent(preset.id),
                                            );
                                          },
                                    child: Text(
                                      context.tr(
                                            shared
                                                .LocaleKeys
                                                .aiAssistantSelectModelBtn,
                                            track: shared
                                                .TrackConstants
                                                .aiAssistantPageTrack,
                                          ) ??
                                          'Activate',
                                    ),
                                  )
                                else
                                  FilledButton.icon(
                                    onPressed: isDownloading
                                        ? null
                                        : () => _handleDownloadPreset(
                                            context,
                                            state,
                                            evaluated,
                                          ),
                                    icon: const Icon(
                                      Icons.download_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      context.tr(
                                            shared
                                                .LocaleKeys
                                                .aiAssistantDownloadBtn,
                                            track: shared
                                                .TrackConstants
                                                .aiAssistantPageTrack,
                                          ) ??
                                          'Download',
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatStorageLabel(
    BuildContext context,
    int freeMb,
    NumberFormat numberFormat,
  ) {
    if (freeMb >= 1024) {
      final gbStr = (freeMb / 1024).toStringAsFixed(1);
      return context.tr(
            shared.LocaleKeys.aiAssistantFreeStorageGb,
            track: shared.TrackConstants.aiAssistantPageTrack,
            params: {'gb': gbStr},
          ) ??
          'Free Storage: $gbStr GB';
    }
    final mbStr = numberFormat.format(freeMb);
    return context.tr(
          shared.LocaleKeys.aiAssistantFreeStorageMb,
          track: shared.TrackConstants.aiAssistantPageTrack,
          params: {'mb': mbStr},
        ) ??
        'Free Storage: $mbStr MB';
  }

  (Color, Color) _compatibilityColors(
    ColorScheme colorScheme,
    AiModelCompatibility compatibility,
  ) {
    switch (compatibility) {
      case AiModelCompatibility.recommended:
        return (colorScheme.primaryContainer, colorScheme.onPrimaryContainer);
      case AiModelCompatibility.compatible:
        return (
          colorScheme.secondaryContainer,
          colorScheme.onSecondaryContainer,
        );
      case AiModelCompatibility.heavyWarning:
        return (colorScheme.errorContainer, colorScheme.onErrorContainer);
    }
  }

  String _compatibilityLabel(
    BuildContext context,
    AiModelCompatibility compatibility,
  ) {
    switch (compatibility) {
      case AiModelCompatibility.recommended:
        return context.tr(
              shared.LocaleKeys.aiAssistantBadgeRecommended,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Recommended';
      case AiModelCompatibility.compatible:
        return context.tr(
              shared.LocaleKeys.aiAssistantBadgeCompatible,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Compatible';
      case AiModelCompatibility.heavyWarning:
        return context.tr(
              shared.LocaleKeys.aiAssistantBadgeHeavy,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Heavy — May OOM';
    }
  }
}

class _ActiveDownloadCard extends StatelessWidget {
  const _ActiveDownloadCard({required this.progress, required this.onCancel});

  final AiModelDownloadProgress progress;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final clampedPct = progress.percent.clamp(0, 100);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.secondary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantDownloadingPct,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                        params: {'pct': '$clampedPct'},
                      ) ??
                      'Downloading: $clampedPct%',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSecondaryContainer,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              TextButton(
                onPressed: onCancel,
                child: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantCancelDownloadBtn,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                      ) ??
                      'Cancel Download',
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: clampedPct / 100.0,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantDownloadBackgroundHint,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Continues in the background if you close this window.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSecondaryContainer.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.tabularNumbers = false,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool tabularNumbers;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w600,
          fontFeatures: tabularNumbers
              ? const [FontFeature.tabularFigures()]
              : null,
        ),
      ),
    );
  }
}
