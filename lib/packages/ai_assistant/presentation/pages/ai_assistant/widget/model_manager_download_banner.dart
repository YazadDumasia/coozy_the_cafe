import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/ai_model_preset.dart';
import '../../../../domain/services/ai_ram_catalog_service.dart';
import '../../../bloc/ai_assistant_bloc.dart';

/// Active background download progress card displaying full model details,
/// high-contrast progress track, estimated transferred/remaining MB, and a
/// full-width or aligned cancellation control across both tabs.
class ModelManagerDownloadBanner extends StatelessWidget {
  const ModelManagerDownloadBanner({
    super.key,
    required this.progress,
    required this.evaluatedPresets,
  });

  final AiModelDownloadProgress progress;
  final List<AiEvaluatedModelPreset> evaluatedPresets;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);
    final numberFormat = NumberFormat.decimalPattern();

    final pct = progress.percent.clamp(0, 100);
    final preset = _resolvePreset();
    final modelName = (preset?.displayName ?? progress.modelId).orPlaceholder();

    final totalMb = preset?.sizeMb;
    final doneMb = totalMb != null ? ((totalMb * pct) / 100).round() : null;
    final remainingMb = totalMb != null && doneMb != null
        ? (totalMb - doneMb).clamp(0, totalMb)
        : null;
    final peakMb = preset != null
        ? AiRamCatalogService.estimatedPeakRamMb(preset)
        : null;

    final eyebrow =
        context.tr(
          shared.LocaleKeys.aiAssistantDownloadingEyebrow,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Downloading Weights';

    final cancelButton = OutlinedButton.icon(
      onPressed: () {
        HapticFeedback.lightImpact();
        context.read<AiAssistantBloc>().add(const CancelModelDownloadEvent());
      },
      icon: const Icon(Icons.close_rounded, size: 17),
      label: Text(
        context.tr(
              shared.LocaleKeys.aiAssistantCancelDownloadBtn,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Cancel Download',
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: isMobile ? const Size(double.infinity, 42) : null,
        foregroundColor: colorScheme.error,
        side: BorderSide(color: colorScheme.error.withValues(alpha: 0.5)),
      ),
    );

    final backgroundHintRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            Icons.notifications_active_outlined,
            size: 15,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantDownloadBackgroundHint,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Continues in the background if you close this window.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.55),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.downloading_rounded,
                  size: 22,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow.toUpperCase(),
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      modelName,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$pct%',
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onPrimaryContainer,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          if (preset != null && totalMb != null && doneMb != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
              child: Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _SpecItem(
                    icon: Icons.save_outlined,
                    label:
                        context.tr(
                          shared.LocaleKeys.aiAssistantDownloadMbProgress,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                          params: {
                            'doneMb': numberFormat.format(doneMb),
                            'totalMb': numberFormat.format(totalMb),
                          },
                        ) ??
                        '~${numberFormat.format(doneMb)} / ${numberFormat.format(totalMb)} MB',
                    tabular: true,
                  ),
                  if (peakMb != null)
                    _SpecItem(
                      icon: Icons.speed_rounded,
                      label:
                          context.tr(
                            shared.LocaleKeys.aiAssistantEstPeakRamLabel,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                            params: {'mb': numberFormat.format(peakMb)},
                          ) ??
                          'Est. Peak: ${numberFormat.format(peakMb)} MB',
                      tabular: true,
                    ),
                  _SpecItem(
                    icon: Icons.memory_rounded,
                    label:
                        context.tr(
                          shared.LocaleKeys.aiAssistantMinRamLabel,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                          params: {'ram': preset.minRecommendedRamTier.label},
                        ) ??
                        'Min RAM: ${preset.minRecommendedRamTier.label}',
                    tabular: true,
                  ),
                  if (preset.licenseLabel.isUsable)
                    _SpecItem(
                      icon: Icons.verified_user_outlined,
                      label: preset.licenseLabel,
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: colorScheme.outline.withValues(alpha: 0.35),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pct / 100.0,
                minHeight: 10,
                color: colorScheme.primary,
                backgroundColor: colorScheme.outlineVariant.withValues(
                  alpha: 0.85,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantDownloadNotifBody,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                        params: {'pct': '$pct'},
                      ) ??
                      '$pct% complete',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (remainingMb != null) ...[
                const SizedBox(width: 8),
                Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantRemainingMbLabel,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                        params: {'mb': numberFormat.format(remainingMb)},
                      ) ??
                      '~${numberFormat.format(remainingMb)} MB remaining',
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            thickness: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 10),
          if (isMobile) ...[
            backgroundHintRow,
            const SizedBox(height: 10),
            cancelButton,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: backgroundHintRow),
                const SizedBox(width: 12),
                cancelButton,
              ],
            ),
        ],
      ),
    );
  }

  AiModelPreset? _resolvePreset() {
    for (final item in evaluatedPresets) {
      if (item.preset.id == progress.modelId ||
          item.preset.fileName == progress.modelId) {
        return item.preset;
      }
    }
    return null;
  }
}

class _SpecItem extends StatelessWidget {
  const _SpecItem({
    required this.icon,
    required this.label,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
              fontFeatures: tabular
                  ? const [FontFeature.tabularFigures()]
                  : null,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
