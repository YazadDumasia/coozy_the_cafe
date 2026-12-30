import 'dart:ui' show PathMetric;

import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/ai_model_preset.dart';
import '../../../../domain/entities/ai_ram_tier.dart';
import '../../../bloc/ai_assistant_bloc.dart';
import '../ai_assistant_actions.dart';
import 'model_manager_dialogs.dart';
import 'model_manager_installed_empty_view.dart';

/// Content shown under the My Models tab: Inference Backend selector, installed
/// weights list (or calm empty state), and the dashed local `.litertlm` dropzone.
class ModelManagerInstalledSection extends StatelessWidget {
  const ModelManagerInstalledSection({
    super.key,
    required this.state,
    required this.isDownloading,
    required this.onBrowseCatalog,
  });

  final AiAssistantLoaded state;
  final bool isDownloading;
  final VoidCallback onBrowseCatalog;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BackendSelectorCard(state: state),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantInstalledSection,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Installed Models',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            if (state.installedModels.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${state.installedModels.length}',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (state.installedModels.isEmpty)
          ModelManagerInstalledEmptyView(onBrowseCatalog: onBrowseCatalog)
        else
          for (final model in state.installedModels)
            _InstalledModelCard(state: state, model: model),
        const SizedBox(height: 12),
        _LocalImportDropzoneCard(
          isEnabled: !isDownloading,
          onTap: () {
            HapticFeedback.selectionClick();
            AiAssistantActions.importLocalModel(context);
          },
        ),
      ],
    );
  }
}

class _BackendSelectorCard extends StatelessWidget {
  const _BackendSelectorCard({required this.state});

  final AiAssistantLoaded state;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantBackendLabel,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Inference Backend',
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<AiInferenceBackend>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment<AiInferenceBackend>(
                value: AiInferenceBackend.auto,
                icon: const Icon(Icons.auto_awesome_outlined, size: 16),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantBackendAuto,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                      ) ??
                      'Auto',
                ),
              ),
              ButtonSegment<AiInferenceBackend>(
                value: AiInferenceBackend.gpu,
                enabled: state.capability.supportsGpu,
                icon: const Icon(Icons.bolt_rounded, size: 16),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantBackendGpu,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                      ) ??
                      'GPU',
                ),
              ),
              ButtonSegment<AiInferenceBackend>(
                value: AiInferenceBackend.cpu,
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantBackendCpu,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                      ) ??
                      'CPU',
                ),
              ),
            ],
            selected: {state.preferredBackend},
            onSelectionChanged: (selection) {
              HapticFeedback.selectionClick();
              context.read<AiAssistantBloc>().add(
                ChangePreferredBackendEvent(selection.first),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _InstalledModelCard extends StatelessWidget {
  const _InstalledModelCard({required this.state, required this.model});

  final AiAssistantLoaded state;
  final AiInstalledModelInfo model;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final numberFormat = NumberFormat.decimalPattern();

    final isActive =
        model.isActive ||
        state.activeModelId == model.id ||
        (model.presetId != null && state.activeModelId == model.presetId);
    final sizeMb = model.sizeBytes != null
        ? (model.sizeBytes! / 1000000).round()
        : null;
    final familyLabel = AiAssistantActions.familyDisplayName(model.modelFamily);

    final metaParts = <String>[familyLabel];
    if (sizeMb != null) {
      final mbText = numberFormat.format(sizeMb);
      metaParts.add(
        context.tr(
              shared.LocaleKeys.aiAssistantModelSizeMb,
              track: shared.TrackConstants.aiAssistantPageTrack,
              params: {'mb': mbText},
            ) ??
            '$mbText MB',
      );
    }
    if (model.presetId == null) {
      metaParts.add(
        context.tr(
              shared.LocaleKeys.aiAssistantLocalImportLabel,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Local .litertlm import',
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: isActive
            ? colorScheme.primaryContainer.withValues(alpha: 0.25)
            : colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive
              ? colorScheme.primary.withValues(alpha: 0.7)
              : colorScheme.outlineVariant.withValues(alpha: 0.65),
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isActive
                  ? colorScheme.primaryContainer
                  : colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isActive ? Icons.smart_toy_rounded : Icons.inventory_2_outlined,
              size: 18,
              color: isActive
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  model.displayName.orPlaceholder(),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  metaParts.join(' · '),
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isActive)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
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
            )
          else
            FilledButton.tonal(
              onPressed: () {
                HapticFeedback.selectionClick();
                context.read<AiAssistantBloc>().add(
                  SelectActiveModelEvent(model.id),
                );
              },
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantSelectModelBtn,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Activate',
              ),
            ),
          const SizedBox(width: 4),
          IconButton(
            tooltip:
                context.tr(
                  shared.LocaleKeys.aiAssistantDeleteModelTooltip,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Delete model',
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: colorScheme.error,
            ),
            onPressed: () => ModelManagerDialogs.confirmDeleteModel(
              context,
              modelId: model.id,
              modelName: model.displayName.orPlaceholder(),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocalImportDropzoneCard extends StatelessWidget {
  const _LocalImportDropzoneCard({
    required this.isEnabled,
    required this.onTap,
  });

  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return CustomPaint(
      painter: _DashedRoundedBorderPainter(
        color: isEnabled
            ? colorScheme.primary.withValues(alpha: 0.45)
            : colorScheme.outlineVariant.withValues(alpha: 0.4),
        radius: 14,
      ),
      child: Material(
        color: colorScheme.surfaceContainerLow.withValues(
          alpha: isEnabled ? 0.65 : 0.35,
        ),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: isEnabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(
                      alpha: isEnabled ? 0.12 : 0.06,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.folder_open_rounded,
                    size: 20,
                    color: isEnabled
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.aiAssistantImportLocalBtn,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                            ) ??
                            'Import Local .litertlm',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isEnabled
                              ? colorScheme.onSurface
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(
                              shared
                                  .LocaleKeys
                                  .aiAssistantImportDropzoneSubtitle,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                            ) ??
                            'Load custom weights stored on this device. Third-party .litertlm files run locally at your discretion.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.upload_file_outlined,
                  size: 18,
                  color: isEnabled
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashLength = 6.0;
    const gapLength = 4.0;

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = distance + dashLength;
        canvas.drawPath(
          metric.extractPath(
            distance,
            next > metric.length ? metric.length : next,
          ),
          paint,
        );
        distance = next + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
