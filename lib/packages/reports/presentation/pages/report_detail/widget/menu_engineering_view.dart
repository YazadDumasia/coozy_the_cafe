import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/menu_engineering_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_empty_view.dart';

class MenuEngineeringView extends StatefulWidget {
  const MenuEngineeringView({super.key, required this.entries, this.onItemTap});

  final List<MenuEngineeringEntry> entries;
  final ValueChanged<MenuEngineeringEntry>? onItemTap;

  @override
  State<MenuEngineeringView> createState() => _MenuEngineeringViewState();
}

class _MenuEngineeringViewState extends State<MenuEngineeringView> {
  late final ValueNotifier<MenuQuadrant?> _selectedQuadrantNotifier;

  @override
  void initState() {
    super.initState();
    _selectedQuadrantNotifier = ValueNotifier<MenuQuadrant?>(null);
  }

  @override
  void dispose() {
    _selectedQuadrantNotifier.dispose();
    super.dispose();
  }

  void _toggleQuadrant(MenuQuadrant q) {
    _selectedQuadrantNotifier.value = _selectedQuadrantNotifier.value == q
        ? null
        : q;
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 24 ? bottomInset : 24.0;
    final scrollController = PrimaryScrollController.maybeOf(context);
    final countFormat = NumberFormat.decimalPattern();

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

    final starColor = ReportThemeColors.positive(context);
    final plowhorseColor = ReportThemeColors.warning(context);

    return ValueListenableBuilder<MenuQuadrant?>(
      valueListenable: _selectedQuadrantNotifier,
      builder: (context, selectedQuadrant, _) {
        final visibleEntries = selectedQuadrant == null
            ? entries
            : entries.where((e) => e.quadrant == selectedQuadrant).toList();

        return Scrollbar(
          controller: scrollController,
          child: ListView.builder(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: true,
            itemCount: visibleEntries.length + 1,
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
                              params: {'count': countFormat.format(stars)},
                            ) ??
                            'Stars (${countFormat.format(stars)})',
                        subtitle:
                            context.tr(
                              shared.LocaleKeys.reportPageMenuHighPopHighMargin,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'High Pop · High Margin',
                        color: starColor,
                        isSelected: selectedQuadrant == MenuQuadrant.star,
                        onTap: () => _toggleQuadrant(MenuQuadrant.star),
                      ),
                      _QuadrantChip(
                        label:
                            context.tr(
                              shared.LocaleKeys.reportPageMenuPlowhorsesCount,
                              track: shared.TrackConstants.reportPageTrack,
                              params: {'count': countFormat.format(plowhorses)},
                            ) ??
                            'Plowhorses (${countFormat.format(plowhorses)})',
                        subtitle:
                            context.tr(
                              shared.LocaleKeys.reportPageMenuHighPopLowMargin,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'High Pop · Low Margin',
                        color: plowhorseColor,
                        isSelected: selectedQuadrant == MenuQuadrant.plowhorse,
                        onTap: () => _toggleQuadrant(MenuQuadrant.plowhorse),
                      ),
                      _QuadrantChip(
                        label:
                            context.tr(
                              shared.LocaleKeys.reportPageMenuPuzzlesCount,
                              track: shared.TrackConstants.reportPageTrack,
                              params: {'count': countFormat.format(puzzles)},
                            ) ??
                            'Puzzles (${countFormat.format(puzzles)})',
                        subtitle:
                            context.tr(
                              shared.LocaleKeys.reportPageMenuLowPopHighMargin,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Low Pop · High Margin',
                        color: colorScheme.primary,
                        isSelected: selectedQuadrant == MenuQuadrant.puzzle,
                        onTap: () => _toggleQuadrant(MenuQuadrant.puzzle),
                      ),
                      _QuadrantChip(
                        label:
                            context.tr(
                              shared.LocaleKeys.reportPageMenuDogsCount,
                              track: shared.TrackConstants.reportPageTrack,
                              params: {'count': countFormat.format(dogs)},
                            ) ??
                            'Dogs (${countFormat.format(dogs)})',
                        subtitle:
                            context.tr(
                              shared.LocaleKeys.reportPageMenuLowPopLowMargin,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Low Pop · Low Margin',
                        color: colorScheme.error,
                        isSelected: selectedQuadrant == MenuQuadrant.dog,
                        onTap: () => _toggleQuadrant(MenuQuadrant.dog),
                      ),
                    ],
                  ),
                );
              }

              final entry = visibleEntries[index - 1];
              final (badgeLabel, badgeColor, tip) = switch (entry.quadrant) {
                MenuQuadrant.star => (
                  context.tr(
                        shared.LocaleKeys.reportPageMenuStarLabel,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Star',
                  starColor,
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
                  plowhorseColor,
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

              final revFormatted = core.CurrencyFormatter.format(
                value: entry.revenue,
              );
              final profitFormatted = core.CurrencyFormatter.format(
                value: entry.profit,
              );

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: widget.onItemTap != null
                      ? () => widget.onItemTap!(entry)
                      : null,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.45,
                        ),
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
                                maxLines: 2,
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
                            if (widget.onItemTap != null) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ],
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
                                    track:
                                        shared.TrackConstants.reportPageTrack,
                                    params: {
                                      'qty': countFormat.format(
                                        entry.quantitySold,
                                      ),
                                    },
                                  ) ??
                                  'Sold: ${countFormat.format(entry.quantitySold)}',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              context.tr(
                                    shared.LocaleKeys.reportPageRevenueValue,
                                    track:
                                        shared.TrackConstants.reportPageTrack,
                                    params: {'amount': revFormatted},
                                  ) ??
                                  'Revenue: $revFormatted',
                              style: theme.textTheme.bodySmall,
                            ),
                            Text(
                              context.tr(
                                    shared
                                        .LocaleKeys
                                        .reportPageMenuProfitMarginValue,
                                    track:
                                        shared.TrackConstants.reportPageTrack,
                                    params: {
                                      'profit': profitFormatted,
                                      'pct': entry.profitMarginPct
                                          .toStringAsFixed(1),
                                    },
                                  ) ??
                                  'Profit: $profitFormatted (${entry.profitMarginPct.toStringAsFixed(1)}%)',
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
                  ),
                ),
              );
            },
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
    this.isSelected = false,
    this.onTap,
  });

  final String label;
  final String subtitle;
  final Color color;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isSelected ? 0.22 : 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: color.withValues(alpha: isSelected ? 0.85 : 0.3),
            width: isSelected ? 1.5 : 1.0,
          ),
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
      ),
    );
  }
}
