import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/menu_engineering_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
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
  late final ValueNotifier<bool> _scatterByProfitNotifier;
  late final ValueNotifier<bool> _mixByRevenueNotifier;
  late final ValueNotifier<bool> _mixAsBarNotifier;

  @override
  void initState() {
    super.initState();
    _selectedQuadrantNotifier = ValueNotifier<MenuQuadrant?>(null);
    _scatterByProfitNotifier = ValueNotifier<bool>(false);
    _mixByRevenueNotifier = ValueNotifier<bool>(false);
    _mixAsBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _selectedQuadrantNotifier.dispose();
    _scatterByProfitNotifier.dispose();
    _mixByRevenueNotifier.dispose();
    _mixAsBarNotifier.dispose();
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
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.grid_view_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyMenuEngineeringTitle,
          'No Menu Engineering Data',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyMenuEngineeringSubtitle,
          'No menu item sales match the selected date range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final starColor = ReportThemeColors.positive(context);
    final plowhorseColor = ReportThemeColors.warning(context);
    final puzzleColor = colorScheme.primary;
    final dogColor = colorScheme.error;

    final starsList = entries
        .where((e) => e.quadrant == MenuQuadrant.star)
        .toList();
    final plowhorsesList = entries
        .where((e) => e.quadrant == MenuQuadrant.plowhorse)
        .toList();
    final puzzlesList = entries
        .where((e) => e.quadrant == MenuQuadrant.puzzle)
        .toList();
    final dogsList = entries
        .where((e) => e.quadrant == MenuQuadrant.dog)
        .toList();

    final avgQty = entries.fold<int>(0, (s, e) => s + e.quantitySold) /
        entries.length;
    final avgMargin = entries.fold<double>(
          0.0,
          (s, e) => s + e.profitMarginPct,
        ) /
        entries.length;
    final avgProfit = entries.fold<double>(0.0, (s, e) => s + e.profit) /
        entries.length;

    return ValueListenableBuilder<MenuQuadrant?>(
      valueListenable: _selectedQuadrantNotifier,
      builder: (context, selectedQuadrant, _) {
        final visibleEntries = selectedQuadrant == null
            ? entries
            : entries.where((e) => e.quadrant == selectedQuadrant).toList();

        return shared.AnalyticsPageShell(
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _QuadrantChip(
                  label: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuStarsCount,
                    'Stars (${countFormat.format(starsList.length)})',
                    params: {'count': countFormat.format(starsList.length)},
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuHighPopHighMargin,
                    'Popular, high margin',
                  ),
                  color: starColor,
                  isSelected: selectedQuadrant == MenuQuadrant.star,
                  onTap: () => _toggleQuadrant(MenuQuadrant.star),
                ),
                _QuadrantChip(
                  label: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuPlowhorsesCount,
                    'Plowhorses (${countFormat.format(plowhorsesList.length)})',
                    params: {
                      'count': countFormat.format(plowhorsesList.length),
                    },
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuHighPopLowMargin,
                    'Popular, low margin',
                  ),
                  color: plowhorseColor,
                  isSelected: selectedQuadrant == MenuQuadrant.plowhorse,
                  onTap: () => _toggleQuadrant(MenuQuadrant.plowhorse),
                ),
                _QuadrantChip(
                  label: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuPuzzlesCount,
                    'Puzzles (${countFormat.format(puzzlesList.length)})',
                    params: {'count': countFormat.format(puzzlesList.length)},
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuLowPopHighMargin,
                    'Low sales, high margin',
                  ),
                  color: puzzleColor,
                  isSelected: selectedQuadrant == MenuQuadrant.puzzle,
                  onTap: () => _toggleQuadrant(MenuQuadrant.puzzle),
                ),
                _QuadrantChip(
                  label: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuDogsCount,
                    'Dogs (${countFormat.format(dogsList.length)})',
                    params: {'count': countFormat.format(dogsList.length)},
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuLowPopLowMargin,
                    'Low sales, low margin',
                  ),
                  color: dogColor,
                  isSelected: selectedQuadrant == MenuQuadrant.dog,
                  onTap: () => _toggleQuadrant(MenuQuadrant.dog),
                ),
              ],
            ),
            const SizedBox(height: 16),
            shared.ResponsiveChartGrid(
              children: [
                _buildScatterCard(
                  context,
                  starsList: starsList,
                  plowhorsesList: plowhorsesList,
                  puzzlesList: puzzlesList,
                  dogsList: dogsList,
                  avgQty: avgQty,
                  avgMargin: avgMargin,
                  avgProfit: avgProfit,
                  starColor: starColor,
                  plowhorseColor: plowhorseColor,
                  puzzleColor: puzzleColor,
                  dogColor: dogColor,
                  countFormat: countFormat,
                ),
                _buildQuadrantMixCard(
                  context,
                  starsList: starsList,
                  plowhorsesList: plowhorsesList,
                  puzzlesList: puzzlesList,
                  dogsList: dogsList,
                  starColor: starColor,
                  plowhorseColor: plowhorseColor,
                  puzzleColor: puzzleColor,
                  dogColor: dogColor,
                  countFormat: countFormat,
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (final entry in visibleEntries)
              _buildItemCard(
                context,
                entry: entry,
                starColor: starColor,
                plowhorseColor: plowhorseColor,
                countFormat: countFormat,
              ),
          ],
        );
      },
    );
  }

  Widget _buildScatterCard(
    BuildContext context, {
    required List<MenuEngineeringEntry> starsList,
    required List<MenuEngineeringEntry> plowhorsesList,
    required List<MenuEngineeringEntry> puzzlesList,
    required List<MenuEngineeringEntry> dogsList,
    required double avgQty,
    required double avgMargin,
    required double avgProfit,
    required Color starColor,
    required Color plowhorseColor,
    required Color puzzleColor,
    required Color dogColor,
    required NumberFormat countFormat,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final hasMultiple = widget.entries.length > 1;

    return ValueListenableBuilder<bool>(
      valueListenable: _scatterByProfitNotifier,
      builder: (context, byProfit, _) {
        ScatterSeries<MenuEngineeringEntry, num> makeSeries(
          String name,
          List<MenuEngineeringEntry> list,
          Color color,
        ) {
          return ScatterSeries<MenuEngineeringEntry, num>(
            name: name,
            dataSource: list,
            xValueMapper: (e, _) => e.quantitySold,
            yValueMapper: (e, _) => byProfit ? e.profit : e.profitMarginPct,
            color: color,
            markerSettings: const MarkerSettings(width: 11, height: 11),
            onPointTap: widget.onItemTap == null
                ? null
                : (d) {
                    final idx = d.pointIndex;
                    if (idx != null && idx >= 0 && idx < list.length) {
                      widget.onItemTap!(list[idx]);
                    }
                  },
            animationDuration: 0,
          );
        }

        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageBcgScatterTitle,
            'BCG Menu Engineering Matrix',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageBcgScatterSubtitle,
            'Popularity vs profit margin with average thresholds',
          ),
          icon: Icons.scatter_plot_rounded,
          accentColor: ReportThemeColors.accentPurple(context),
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: Icons.swap_horiz_rounded,
              tooltip: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageBcgSwitchMetric,
                'Switch Profit Margin % / Total Profit',
              ),
              isSelected: byProfit,
              onPressed: () => _scatterByProfitNotifier.value = !byProfit,
            ),
          ],
          child: SfCartesianChart(
            plotAreaBorderWidth: 0,
            legend: ReportChartHelpers.bottomLegend(context),
            primaryXAxis: NumericAxis(
              title: AxisTitle(
                text: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageChartQtySold,
                  'Qty Sold',
                ),
                textStyle: ReportChartHelpers.axisLabelStyle(context),
              ),
              numberFormat: countFormat,
              labelStyle: ReportChartHelpers.axisLabelStyle(context),
              majorGridLines: ReportChartHelpers.majorGridLines(context),
              plotBands: hasMultiple
                  ? <PlotBand>[
                      PlotBand(
                        start: avgQty,
                        end: avgQty,
                        borderColor: scheme.outline,
                        borderWidth: 1.2,
                        dashArray: const <double>[5, 4],
                      ),
                    ]
                  : const <PlotBand>[],
            ),
            primaryYAxis: NumericAxis(
              axisLine: const AxisLine(width: 0),
              majorTickLines: const MajorTickLines(size: 0),
              majorGridLines: ReportChartHelpers.majorGridLines(context),
              labelStyle: ReportChartHelpers.axisLabelStyle(context),
              numberFormat: byProfit
                  ? ReportChartHelpers.compactCurrencyFormat()
                  : null,
              labelFormat: byProfit ? null : '{value}%',
              plotBands: hasMultiple
                  ? <PlotBand>[
                      PlotBand(
                        start: byProfit ? avgProfit : avgMargin,
                        end: byProfit ? avgProfit : avgMargin,
                        borderColor: scheme.outline,
                        borderWidth: 1.2,
                        dashArray: const <double>[5, 4],
                      ),
                    ]
                  : const <PlotBand>[],
            ),
            tooltipBehavior: ReportChartHelpers.tooltip(),
            zoomPanBehavior: ReportChartHelpers.xZoomPan(),
            series: <CartesianSeries>[
              if (starsList.isNotEmpty)
                makeSeries(
                  ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuStarLabel,
                    'Star',
                  ),
                  starsList,
                  starColor,
                ),
              if (plowhorsesList.isNotEmpty)
                makeSeries(
                  ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuPlowhorseLabel,
                    'Plowhorse',
                  ),
                  plowhorsesList,
                  plowhorseColor,
                ),
              if (puzzlesList.isNotEmpty)
                makeSeries(
                  ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuPuzzleLabel,
                    'Puzzle',
                  ),
                  puzzlesList,
                  puzzleColor,
                ),
              if (dogsList.isNotEmpty)
                makeSeries(
                  ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageMenuDogLabel,
                    'Dog',
                  ),
                  dogsList,
                  dogColor,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuadrantMixCard(
    BuildContext context, {
    required List<MenuEngineeringEntry> starsList,
    required List<MenuEngineeringEntry> plowhorsesList,
    required List<MenuEngineeringEntry> puzzlesList,
    required List<MenuEngineeringEntry> dogsList,
    required Color starColor,
    required Color plowhorseColor,
    required Color puzzleColor,
    required Color dogColor,
    required NumberFormat countFormat,
  }) {
    final buckets = <_QuadrantBucket>[
      _QuadrantBucket(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuStarLabel,
          'Star',
        ),
        count: starsList.length,
        revenue: starsList.fold<double>(0.0, (s, e) => s + e.revenue),
        color: starColor,
      ),
      _QuadrantBucket(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuPlowhorseLabel,
          'Plowhorse',
        ),
        count: plowhorsesList.length,
        revenue: plowhorsesList.fold<double>(0.0, (s, e) => s + e.revenue),
        color: plowhorseColor,
      ),
      _QuadrantBucket(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuPuzzleLabel,
          'Puzzle',
        ),
        count: puzzlesList.length,
        revenue: puzzlesList.fold<double>(0.0, (s, e) => s + e.revenue),
        color: puzzleColor,
      ),
      _QuadrantBucket(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuDogLabel,
          'Dog',
        ),
        count: dogsList.length,
        revenue: dogsList.fold<double>(0.0, (s, e) => s + e.revenue),
        color: dogColor,
      ),
    ];

    return ValueListenableBuilder<bool>(
      valueListenable: _mixByRevenueNotifier,
      builder: (context, byRevenue, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: _mixAsBarNotifier,
          builder: (context, asBar, _) {
            final nonZero = buckets
                .where((b) => (byRevenue ? b.revenue : b.count) > 0)
                .toList();
            final total = nonZero.fold<double>(
              0.0,
              (s, b) => s + (byRevenue ? b.revenue : b.count),
            );

            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageBcgMixTitle,
                'Quadrant Mix',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageBcgMixSubtitle,
                'Distribution across Stars, Plowhorses, Puzzles & Dogs',
              ),
              icon: Icons.pie_chart_outline_rounded,
              accentColor: puzzleColor,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: Icons.swap_horiz_rounded,
                  tooltip: byRevenue
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToCount,
                          'Switch to Count',
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToRevenue,
                          'Switch to Revenue',
                        ),
                  isSelected: byRevenue,
                  onPressed: () => _mixByRevenueNotifier.value = !byRevenue,
                ),
                shared.AnalyticsChartSwitchAction(
                  icon: asBar
                      ? Icons.pie_chart_outline_rounded
                      : Icons.bar_chart_rounded,
                  tooltip: asBar
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToDoughnut,
                          'Switch to Doughnut Chart',
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToBar,
                          'Switch to Bar Chart',
                        ),
                  onPressed: () => _mixAsBarNotifier.value = !asBar,
                ),
              ],
              child: nonZero.isEmpty
                  ? const ReportEmptyView()
                  : asBar
                  ? SfCartesianChart(
                      plotAreaBorderWidth: 0,
                      primaryXAxis: CategoryAxis(
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        majorGridLines: const MajorGridLines(width: 0),
                      ),
                      primaryYAxis: NumericAxis(
                        minimum: 0,
                        axisLine: const AxisLine(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        majorGridLines: ReportChartHelpers.majorGridLines(
                          context,
                        ),
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        numberFormat: byRevenue
                            ? ReportChartHelpers.compactCurrencyFormat()
                            : countFormat,
                      ),
                      tooltipBehavior: ReportChartHelpers.tooltip(),
                      series: <CartesianSeries>[
                        BarSeries<_QuadrantBucket, String>(
                          name: byRevenue
                              ? ReportChartHelpers.tr(
                                  context,
                                  shared.LocaleKeys.reportPageChartRevenue,
                                  'Revenue',
                                )
                              : ReportChartHelpers.tr(
                                  context,
                                  shared.LocaleKeys.reportPageColumnQuantity,
                                  'Count',
                                ),
                          dataSource: nonZero.reversed.toList(),
                          xValueMapper: (b, _) => b.label,
                          yValueMapper: (b, _) =>
                              byRevenue ? b.revenue : b.count,
                          pointColorMapper: (b, _) => b.color,
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(6),
                          ),
                          animationDuration: 0,
                        ),
                      ],
                    )
                  : SfCircularChart(
                      legend: ReportChartHelpers.pieLegend(context),
                      tooltipBehavior: ReportChartHelpers.tooltip(),
                      series: <CircularSeries>[
                        DoughnutSeries<_QuadrantBucket, String>(
                          dataSource: nonZero,
                          xValueMapper: (b, _) => b.label,
                          yValueMapper: (b, _) =>
                              byRevenue ? b.revenue : b.count,
                          pointColorMapper: (b, _) => b.color,
                          dataLabelMapper: (b, _) =>
                              ReportChartHelpers.formatSharePct(
                                byRevenue ? b.revenue : b.count.toDouble(),
                                total,
                              ),
                          dataLabelSettings: DataLabelSettings(
                            isVisible: true,
                            labelPosition: ChartDataLabelPosition.outside,
                            textStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                          ),
                          innerRadius: '58%',
                          animationDuration: 0,
                        ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }

  Widget _buildItemCard(
    BuildContext context, {
    required MenuEngineeringEntry entry,
    required Color starColor,
    required Color plowhorseColor,
    required NumberFormat countFormat,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final (badgeLabel, badgeColor, tip) = switch (entry.quadrant) {
      MenuQuadrant.star => (
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuStarLabel,
          'Star',
        ),
        starColor,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuStarTip,
          'Keep quality consistent & promote prominently',
        ),
      ),
      MenuQuadrant.plowhorse => (
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuPlowhorseLabel,
          'Plowhorse',
        ),
        plowhorseColor,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuPlowhorseTip,
          'Consider slight price increase or portion optimization',
        ),
      ),
      MenuQuadrant.puzzle => (
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuPuzzleLabel,
          'Puzzle',
        ),
        colorScheme.primary,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuPuzzleTip,
          'High margin — feature in combos or staff upsells',
        ),
      ),
      MenuQuadrant.dog => (
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuDogLabel,
          'Dog',
        ),
        colorScheme.error,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuDogTip,
          'Review recipe cost or consider removing from menu',
        ),
      ),
    };

    final revFormatted = core.CurrencyFormatter.format(value: entry.revenue);
    final profitFormatted = core.CurrencyFormatter.format(value: entry.profit);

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
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageMenuSoldQty,
                      'Sold: ${countFormat.format(entry.quantitySold)}',
                      params: {'qty': countFormat.format(entry.quantitySold)},
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageRevenueValue,
                      'Revenue: $revFormatted',
                      params: {'amount': revFormatted},
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageMenuProfitMarginValue,
                      'Profit: $profitFormatted (${entry.profitMarginPct.toStringAsFixed(1)}%)',
                      params: {
                        'profit': profitFormatted,
                        'pct': entry.profitMarginPct.toStringAsFixed(1),
                      },
                    ),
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
  }
}

class _QuadrantBucket {
  const _QuadrantBucket({
    required this.label,
    required this.count,
    required this.revenue,
    required this.color,
  });

  final String label;
  final int count;
  final double revenue;
  final Color color;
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
