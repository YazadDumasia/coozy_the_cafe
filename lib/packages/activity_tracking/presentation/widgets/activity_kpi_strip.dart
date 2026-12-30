import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/activity_tracking_models.dart';
import 'activity_ui_helpers.dart';

class ActivityKpiStrip extends StatelessWidget {
  const ActivityKpiStrip({
    super.key,
    required this.summary,
    this.compact = false,
  });

  final ActivityKpiSummary summary;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const t = shared.TrackConstants.activityTrackingPageTrack;

    final latestLabel = summary.latestCreatedAt == null
        ? (context.tr(
                shared.LocaleKeys.activityTrackingNoEventsTime,
                track: t,
              ) ??
              'No events')
        : ActivityUiHelpers.formatTimeAmPm(summary.latestCreatedAt!);

    final items = [
      (
        label:
            context.tr(shared.LocaleKeys.activityTrackingKpiTotal, track: t) ??
            'Total Events',
        value: '${summary.totalCount}',
        icon: Icons.timeline_rounded,
        tint: colorScheme.primary,
      ),
      (
        label:
            context.tr(shared.LocaleKeys.activityTrackingKpiEdits, track: t) ??
            'Edits / Updates',
        value: '${summary.editCount}',
        icon: Icons.edit_note_rounded,
        tint: colorScheme.secondary,
      ),
      (
        label:
            context.tr(
              shared.LocaleKeys.activityTrackingKpiCritical,
              track: t,
            ) ??
            'Deletes / Voids',
        value: '${summary.criticalCount}',
        icon: Icons.warning_amber_rounded,
        tint: colorScheme.error,
      ),
      (
        label:
            context.tr(shared.LocaleKeys.activityTrackingKpiLatest, track: t) ??
            'Latest Event',
        value: latestLabel,
        icon: Icons.schedule_rounded,
        tint: colorScheme.tertiary,
      ),
    ];

    Widget buildGrid(int crossCount) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final spacing = compact ? 8.0 : 10.0;
          final tileWidth =
              (constraints.maxWidth - (spacing * (crossCount - 1))) /
              crossCount;

          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: items
                .map(
                  (item) => SizedBox(
                    width: tileWidth.clamp(120.0, constraints.maxWidth),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 10 : 12,
                        vertical: compact ? 9 : 11,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: item.tint.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(item.icon, size: 17, color: item.tint),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.value,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          );
        },
      );
    }

    return shared.ResponsiveLayout(
      mobile: buildGrid(2),
      tablet: buildGrid(compact ? 2 : 4),
      desktop: buildGrid(4),
    );
  }
}
