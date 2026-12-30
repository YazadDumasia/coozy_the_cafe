import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/ai_model_preset.dart';
import '../../../../domain/entities/ai_ram_tier.dart';
import '../../../../domain/services/ai_ram_catalog_service.dart';
import '../../../bloc/ai_assistant_bloc.dart';
import 'model_manager_dialogs.dart';

/// Material Studio catalog card with a 4px left compatibility stripe, quiet
/// capability micro-tags, and a tabular hardware requirements footer.
class ModelManagerCatalogCard extends StatelessWidget {
  const ModelManagerCatalogCard({
    super.key,
    required this.state,
    required this.item,
    required this.isDownloading,
  });

  final AiAssistantLoaded state;
  final AiEvaluatedModelPreset item;
  final bool isDownloading;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final preset = item.preset;
    final isActive =
        item.isActive ||
        state.activeModelId == preset.id ||
        state.activePresetId == preset.id;
    final numberFormat = NumberFormat.decimalPattern();
    final peakMb = AiRamCatalogService.estimatedPeakRamMb(preset);
    final freeDiskMb = state.capability.freeDiskSpaceMb;
    final hasLowStorage =
        freeDiskMb != null &&
        freeDiskMb < (preset.sizeMb + ModelManagerDialogs.storageHeadroomMb);

    final stripeColor = _stripeColor(colorScheme, item.compatibility);
    final badgeStyle = _compatibilityStyle(
      context,
      colorScheme,
      item.compatibility,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isActive
            ? colorScheme.primaryContainer.withValues(alpha: 0.22)
            : colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive
              ? colorScheme.primary.withValues(alpha: 0.7)
              : colorScheme.outlineVariant.withValues(alpha: 0.65),
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(color: stripeColor),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          preset.displayName,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 10),
                      _CatalogActionPill(
                        isActive: isActive,
                        isInstalled: item.isInstalled,
                        isDownloading: isDownloading,
                        onActivate: () {
                          HapticFeedback.selectionClick();
                          context.read<AiAssistantBloc>().add(
                            SelectActiveModelEvent(preset.id),
                          );
                        },
                        onDownload: () =>
                            ModelManagerDialogs.downloadPresetWithChecks(
                              context,
                              state: state,
                              preset: preset,
                              compatibility: item.compatibility,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _CompatibilityBadge(
                        icon: badgeStyle.$3,
                        label: badgeStyle.$4,
                        backgroundColor: badgeStyle.$1,
                        foregroundColor: badgeStyle.$2,
                      ),
                      if (preset.licenseLabel.isUsable)
                        Text(
                          preset.licenseLabel,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                  if (preset.supportsTools ||
                      preset.supportsImage ||
                      preset.supportsThinking ||
                      preset.isSingleTurnToolModel ||
                      hasLowStorage ||
                      preset.requiresGpuArtisanBuild) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (preset.supportsTools)
                          _MicroTag(
                            icon: Icons.storage_rounded,
                            label:
                                context.tr(
                                  shared.LocaleKeys.aiAssistantBadgeTools,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'DB Tools',
                          ),
                        if (preset.supportsImage)
                          _MicroTag(
                            icon: Icons.image_search_outlined,
                            label:
                                context.tr(
                                  shared.LocaleKeys.aiAssistantBadgeVision,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Vision',
                          ),
                        if (preset.supportsThinking)
                          _MicroTag(
                            icon: Icons.psychology_alt_outlined,
                            label:
                                context.tr(
                                  shared.LocaleKeys.aiAssistantBadgeThinking,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Thinking',
                          ),
                        if (preset.isSingleTurnToolModel)
                          _MicroTag(
                            icon: Icons.bolt_rounded,
                            label:
                                context.tr(
                                  shared.LocaleKeys.aiAssistantBadgeSingleTurn,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Single-Turn Tools',
                          ),
                        if (hasLowStorage)
                          _MicroTag(
                            icon: Icons.sd_storage_outlined,
                            label:
                                context.tr(
                                  shared.LocaleKeys.aiAssistantBadgeLowStorage,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Low Storage',
                            isWarning: true,
                          ),
                        if (preset.requiresGpuArtisanBuild)
                          _MicroTag(
                            icon: Icons.memory_outlined,
                            label:
                                context.tr(
                                  shared.LocaleKeys.aiAssistantBadgeGpuArtisan,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'GPU-Artisan Build Only',
                            isWarning: true,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _FooterMetric(
                        icon: Icons.save_outlined,
                        label:
                            context.tr(
                              shared.LocaleKeys.aiAssistantSizePeakMetric,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                              params: {
                                'sizeMb': numberFormat.format(preset.sizeMb),
                                'peakMb': numberFormat.format(peakMb),
                              },
                            ) ??
                            '${numberFormat.format(preset.sizeMb)} MB · ${numberFormat.format(peakMb)} MB peak',
                      ),
                      _FooterMetric(
                        icon: Icons.memory_rounded,
                        label:
                            context.tr(
                              shared.LocaleKeys.aiAssistantMinRamShort,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                              params: {
                                'ram': preset.minRecommendedRamTier.label,
                              },
                            ) ??
                            '${preset.minRecommendedRamTier.label} min',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _stripeColor(
    ColorScheme colorScheme,
    AiModelCompatibility compatibility,
  ) {
    return switch (compatibility) {
      AiModelCompatibility.recommended => colorScheme.primary,
      AiModelCompatibility.compatible => colorScheme.outline,
      AiModelCompatibility.heavyWarning => colorScheme.error,
    };
  }

  (Color, Color, IconData, String) _compatibilityStyle(
    BuildContext context,
    ColorScheme colorScheme,
    AiModelCompatibility compatibility,
  ) {
    return switch (compatibility) {
      AiModelCompatibility.recommended => (
        colorScheme.primaryContainer,
        colorScheme.onPrimaryContainer,
        Icons.recommend_rounded,
        context.tr(
              shared.LocaleKeys.aiAssistantBadgeRecommended,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Recommended',
      ),
      AiModelCompatibility.compatible => (
        colorScheme.secondaryContainer,
        colorScheme.onSecondaryContainer,
        Icons.check_circle_outline_rounded,
        context.tr(
              shared.LocaleKeys.aiAssistantBadgeCompatible,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Compatible',
      ),
      AiModelCompatibility.heavyWarning => (
        colorScheme.errorContainer,
        colorScheme.onErrorContainer,
        Icons.warning_amber_rounded,
        context.tr(
              shared.LocaleKeys.aiAssistantBadgeHeavy,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Heavy, may exceed memory',
      ),
    };
  }
}

class _CompatibilityBadge extends StatelessWidget {
  const _CompatibilityBadge({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogActionPill extends StatelessWidget {
  const _CatalogActionPill({
    required this.isActive,
    required this.isInstalled,
    required this.isDownloading,
    required this.onActivate,
    required this.onDownload,
  });

  final bool isActive;
  final bool isInstalled;
  final bool isDownloading;
  final VoidCallback onActivate;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (isActive) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 15,
              color: colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: 5),
            Text(
              context.tr(
                    shared.LocaleKeys.aiAssistantBadgeActive,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'Active',
              style: textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ],
        ),
      );
    }

    if (isInstalled) {
      return FilledButton.tonal(
        onPressed: onActivate,
        style: FilledButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 14),
        ),
        child: Text(
          context.tr(
                shared.LocaleKeys.aiAssistantSelectModelBtn,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              'Activate',
        ),
      );
    }

    return FilledButton.icon(
      onPressed: isDownloading ? null : onDownload,
      icon: const Icon(Icons.download_rounded, size: 17),
      label: Text(
        context.tr(
              shared.LocaleKeys.aiAssistantGetModelBtn,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Get',
      ),
      style: FilledButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
    );
  }
}

class _MicroTag extends StatelessWidget {
  const _MicroTag({
    required this.icon,
    required this.label,
    this.isWarning = false,
  });

  final IconData icon;
  final String label;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isWarning
            ? colorScheme.errorContainer.withValues(alpha: 0.35)
            : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isWarning
              ? colorScheme.error.withValues(alpha: 0.45)
              : colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: isWarning ? colorScheme.error : colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: isWarning
                  ? colorScheme.onErrorContainer
                  : colorScheme.onSurfaceVariant,
              fontWeight: isWarning ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterMetric extends StatelessWidget {
  const _FooterMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 5),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
