import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/menu_engineering_entry.dart';
import 'report_empty_view.dart';

class MenuEngineeringView extends StatelessWidget {
  const MenuEngineeringView({super.key, required this.entries});

  final List<MenuEngineeringEntry> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.grid_view_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyMenuEngineeringTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Menu Engineering Data',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyMenuEngineeringSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No menu item sales match the selected date range.',
      );
    }

    final stars = entries.where((e) => e.quadrant == MenuQuadrant.star).length;
    final plowhorses = entries
        .where((e) => e.quadrant == MenuQuadrant.plowhorse)
        .length;
    final puzzles = entries
        .where((e) => e.quadrant == MenuQuadrant.puzzle)
        .length;
    final dogs = entries.where((e) => e.quadrant == MenuQuadrant.dog).length;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _QuadrantChip(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPageMenuStarsCount,
                        track: shared.TrackConstants.reportPageTrack,
                        params: {'count': '$stars'},
                      ) ??
                      'Stars ($stars)',
                  subtitle:
                      context.tr(
                        shared.LocaleKeys.reportPageMenuHighPopHighMargin,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'High Pop · High Margin',
                  color: Colors.green,
                ),
                _QuadrantChip(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPageMenuPlowhorsesCount,
                        track: shared.TrackConstants.reportPageTrack,
                        params: {'count': '$plowhorses'},
                      ) ??
                      'Plowhorses ($plowhorses)',
                  subtitle:
                      context.tr(
                        shared.LocaleKeys.reportPageMenuHighPopLowMargin,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'High Pop · Low Margin',
                  color: Colors.amber.shade700,
                ),
                _QuadrantChip(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPageMenuPuzzlesCount,
                        track: shared.TrackConstants.reportPageTrack,
                        params: {'count': '$puzzles'},
                      ) ??
                      'Puzzles ($puzzles)',
                  subtitle:
                      context.tr(
                        shared.LocaleKeys.reportPageMenuLowPopHighMargin,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Low Pop · High Margin',
                  color: colorScheme.primary,
                ),
                _QuadrantChip(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPageMenuDogsCount,
                        track: shared.TrackConstants.reportPageTrack,
                        params: {'count': '$dogs'},
                      ) ??
                      'Dogs ($dogs)',
                  subtitle:
                      context.tr(
                        shared.LocaleKeys.reportPageMenuLowPopLowMargin,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Low Pop · Low Margin',
                  color: colorScheme.error,
                ),
              ],
            ),
          );
        }

        final entry = entries[index - 1];
        final (badgeLabel, badgeColor, tip) = switch (entry.quadrant) {
          MenuQuadrant.star => (
            context.tr(
                  shared.LocaleKeys.reportPageMenuStarLabel,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Star',
            Colors.green,
            context.tr(
                  shared.LocaleKeys.reportPageMenuStarTip,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Keep quality consistent & promote prominently',
          ),
          MenuQuadrant.plowhorse => (
            context.tr(
                  shared.LocaleKeys.reportPageMenuPlowhorseLabel,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Plowhorse',
            Colors.amber.shade700,
            context.tr(
                  shared.LocaleKeys.reportPageMenuPlowhorseTip,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Consider slight price increase or portion optimization',
          ),
          MenuQuadrant.puzzle => (
            context.tr(
                  shared.LocaleKeys.reportPageMenuPuzzleLabel,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Puzzle',
            colorScheme.primary,
            context.tr(
                  shared.LocaleKeys.reportPageMenuPuzzleTip,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'High margin — feature in combos or staff upsells',
          ),
          MenuQuadrant.dog => (
            context.tr(
                  shared.LocaleKeys.reportPageMenuDogLabel,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Dog',
            colorScheme.error,
            context.tr(
                  shared.LocaleKeys.reportPageMenuDogTip,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Review recipe cost or consider removing from menu',
          ),
        };

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.itemName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badgeLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageMenuSoldQty,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {'qty': '${entry.quantitySold}'},
                        ) ??
                        'Sold: ${entry.quantitySold}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageRevenueValue,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {'amount': entry.revenue.toStringAsFixed(2)},
                        ) ??
                        'Revenue: ₹${entry.revenue.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageMenuProfitMarginValue,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {
                            'profit': entry.profit.toStringAsFixed(2),
                            'pct': entry.profitMarginPct.toStringAsFixed(1),
                          },
                        ) ??
                        'Profit: ₹${entry.profit.toStringAsFixed(2)} (${entry.profitMarginPct.toStringAsFixed(1)}%)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                tip,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuadrantChip extends StatelessWidget {
  const _QuadrantChip({
    required this.label,
    required this.subtitle,
    required this.color,
  });

  final String label;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            subtitle,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
