import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/demand_insights.dart';
import '../../../../../domain/entities/report_category.dart';
import '../../../../utils/report_theme_colors.dart';
import '../report_chart_helpers.dart';
import '../report_empty_view.dart';

class InsightsBcgMatrixCard extends StatefulWidget {
  const InsightsBcgMatrixCard({
    super.key,
    required this.matrixItems,
    this.onTapMenuItem,
  });

  final List<MenuEngineeringItem> matrixItems;
  final ValueChanged<String>? onTapMenuItem;

  @override
  State<InsightsBcgMatrixCard> createState() => _InsightsBcgMatrixCardState();
}

class _InsightsBcgMatrixCardState extends State<InsightsBcgMatrixCard> {
  late final ValueNotifier<bool> _asDonutNotifier;
  late final ValueNotifier<bool> _yAxisAsPercentNotifier;

  @override
  void initState() {
    super.initState();
    _asDonutNotifier = ValueNotifier<bool>(false);
    _yAxisAsPercentNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _asDonutNotifier.dispose();
    _yAxisAsPercentNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final warningColor = ReportThemeColors.warning(context);
    final infoColor = ReportThemeColors.info(context);
    final purpleColor = ReportThemeColors.accentPurple(context);
    final countFmt = NumberFormat.decimalPattern();

    final items = widget.matrixItems;
    final stars = items
        .where((m) => m.category == MenuEngineeringCategory.star)
        .toList();
    final workhorses = items
        .where((m) => m.category == MenuEngineeringCategory.plowhorse)
        .toList();
    final gems = items
        .where((m) => m.category == MenuEngineeringCategory.puzzle)
        .toList();
    final dogs = items
        .where((m) => m.category == MenuEngineeringCategory.dog)
        .toList();

    final avgQty = items.isEmpty
        ? 0.0
        : items.fold<int>(0, (s, e) => s + e.totalQuantitySold) / items.length;
    final avgUnitMargin = items.isEmpty
        ? 0.0
        : items.fold<double>(0.0, (s, e) => s + e.unitMargin) / items.length;
    final avgMarginPct = items.isEmpty
        ? 0.0
        : items.fold<double>(0.0, (s, e) => s + e.marginPercentage) /
              items.length;

    final quadrantSlices = [
      ReportChartSlice<MenuEngineeringCategory>(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuStarLabel,
          'Star',
        ),
        value: stars.length.toDouble(),
        source: MenuEngineeringCategory.star,
      ),
      ReportChartSlice<MenuEngineeringCategory>(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiWorkhorseLabel,
          'Workhorse',
        ),
        value: workhorses.length.toDouble(),
        source: MenuEngineeringCategory.plowhorse,
      ),
      ReportChartSlice<MenuEngineeringCategory>(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiHiddenGemLabel,
          'Hidden Gem',
        ),
        value: gems.length.toDouble(),
        source: MenuEngineeringCategory.puzzle,
      ),
      ReportChartSlice<MenuEngineeringCategory>(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiUnderperformerLabel,
          'Underperformer',
        ),
        value: dogs.length.toDouble(),
        source: MenuEngineeringCategory.dog,
      ),
    ].where((s) => s.value > 0).toList();

    final totalCount = quadrantSlices.fold<double>(0.0, (s, e) => s + e.value);

    return ValueListenableBuilder<bool>(
      valueListenable: _asDonutNotifier,
      builder: (context, asDonut, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: _yAxisAsPercentNotifier,
          builder: (context, asPercent, _) {
            ScatterSeries<MenuEngineeringItem, num> makeSeries(
              String label,
              List<MenuEngineeringItem> source,
              Color color,
            ) {
              return ScatterSeries<MenuEngineeringItem, num>(
                name: label,
                dataSource: source,
                xValueMapper: (m, _) => m.totalQuantitySold,
                yValueMapper: (m, _) =>
                    asPercent ? m.marginPercentage : m.unitMargin,
                color: color,
                markerSettings: const MarkerSettings(height: 11, width: 11),
                onPointTap: widget.onTapMenuItem == null
                    ? null
                    : (details) {
                        final idx = details.pointIndex;
                        if (idx != null && idx >= 0 && idx < source.length) {
                          widget.onTapMenuItem!(source[idx].name);
                        }
                      },
                animationDuration: 0,
              );
            }

            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageBcgScatterTitle,
                'Popularity vs. Profit Margin Matrix',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageBcgScatterSubtitle,
                'Stars (top-right), Workhorses, Gems & Underperformers',
              ),
              icon: asDonut
                  ? Icons.donut_large_rounded
                  : Icons.scatter_plot_rounded,
              accentColor: purpleColor,
              actions: [
                if (!asDonut)
                  shared.AnalyticsChartSwitchAction(
                    icon: Icons.swap_horiz_rounded,
                    tooltip: ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageAiMatrixSwitchAxis,
                      'Switch Unit Margin / Margin %',
                    ),
                    isSelected: asPercent,
                    onPressed: () => _yAxisAsPercentNotifier.value = !asPercent,
                  ),
                shared.AnalyticsChartSwitchAction(
                  icon: asDonut
                      ? Icons.scatter_plot_rounded
                      : Icons.donut_large_rounded,
                  tooltip: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiSwitchBcgView,
                    'Switch Matrix / Breakdown',
                  ),
                  isSelected: asDonut,
                  onPressed: () => _asDonutNotifier.value = !asDonut,
                ),
              ],
              child: items.isEmpty
                  ? ReportEmptyView(
                      icon: Icons.grid_view_rounded,
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiMatrixEmptyTitle,
                        'No Menu Sales Recorded',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiMatrixEmptySubtitle,
                        'Complete sales orders to classify dishes into the BCG matrix.',
                      ),
                    )
                  : asDonut
                  ? SfCircularChart(
                      legend: ReportChartHelpers.pieLegend(context),
                      tooltipBehavior: ReportChartHelpers.tooltip(),
                      series:
                          <
                            CircularSeries<
                              ReportChartSlice<MenuEngineeringCategory>,
                              String
                            >
                          >[
                            DoughnutSeries<
                              ReportChartSlice<MenuEngineeringCategory>,
                              String
                            >(
                              dataSource: quadrantSlices,
                              xValueMapper: (s, _) => s.label,
                              yValueMapper: (s, _) => s.value,
                              pointColorMapper: (s, _) => switch (s.source) {
                                MenuEngineeringCategory.star => warningColor,
                                MenuEngineeringCategory.plowhorse => infoColor,
                                MenuEngineeringCategory.puzzle => purpleColor,
                                MenuEngineeringCategory.dog ||
                                null => scheme.onSurfaceVariant,
                              },
                              dataLabelMapper: (s, _) =>
                                  ReportChartHelpers.formatSharePct(
                                    s.value,
                                    totalCount,
                                  ),
                              innerRadius: '55%',
                              dataLabelSettings: DataLabelSettings(
                                isVisible: true,
                                labelPosition: ChartDataLabelPosition.outside,
                                textStyle: ReportChartHelpers.axisLabelStyle(
                                  context,
                                ),
                              ),
                              animationDuration: 0,
                            ),
                          ],
                    )
                  : SfCartesianChart(
                      plotAreaBorderWidth: 0,
                      legend: ReportChartHelpers.bottomLegend(context),
                      primaryXAxis: NumericAxis(
                        minimum: 0,
                        numberFormat: countFmt,
                        title: AxisTitle(
                          text: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartQtySold,
                            'Qty Sold',
                          ),
                          textStyle: ReportChartHelpers.axisLabelStyle(context),
                        ),
                        majorGridLines: ReportChartHelpers.majorGridLines(
                          context,
                        ),
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        plotBands: items.length > 1
                            ? <PlotBand>[
                                PlotBand(
                                  start: avgQty,
                                  end: avgQty,
                                  borderColor: scheme.outline.withValues(
                                    alpha: 0.7,
                                  ),
                                  borderWidth: 1.2,
                                  dashArray: const <double>[4, 4],
                                ),
                              ]
                            : const <PlotBand>[],
                      ),
                      primaryYAxis: NumericAxis(
                        title: AxisTitle(
                          text: asPercent
                              ? ReportChartHelpers.tr(
                                  context,
                                  shared.LocaleKeys.reportPageColumnMargin,
                                  'Margin %',
                                )
                              : ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageAiMatrixUnitMarginAxis,
                                  'Unit Margin',
                                ),
                          textStyle: ReportChartHelpers.axisLabelStyle(context),
                        ),
                        axisLine: const AxisLine(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        majorGridLines: ReportChartHelpers.majorGridLines(
                          context,
                        ),
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        numberFormat: asPercent
                            ? null
                            : ReportChartHelpers.compactCurrencyFormat(),
                        labelFormat: asPercent ? '{value}%' : null,
                        plotBands: items.length > 1
                            ? <PlotBand>[
                                PlotBand(
                                  start: asPercent
                                      ? avgMarginPct
                                      : avgUnitMargin,
                                  end: asPercent ? avgMarginPct : avgUnitMargin,
                                  borderColor: scheme.outline.withValues(
                                    alpha: 0.7,
                                  ),
                                  borderWidth: 1.2,
                                  dashArray: const <double>[4, 4],
                                ),
                              ]
                            : const <PlotBand>[],
                      ),
                      tooltipBehavior: ReportChartHelpers.tooltip(),
                      zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                      series: <CartesianSeries<MenuEngineeringItem, num>>[
                        if (stars.isNotEmpty)
                          makeSeries(
                            ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageMenuStarLabel,
                              'Star',
                            ),
                            stars,
                            warningColor,
                          ),
                        if (workhorses.isNotEmpty)
                          makeSeries(
                            ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiWorkhorseLabel,
                              'Workhorse',
                            ),
                            workhorses,
                            infoColor,
                          ),
                        if (gems.isNotEmpty)
                          makeSeries(
                            ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiHiddenGemLabel,
                              'Hidden Gem',
                            ),
                            gems,
                            purpleColor,
                          ),
                        if (dogs.isNotEmpty)
                          makeSeries(
                            ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiUnderperformerLabel,
                              'Underperformer',
                            ),
                            dogs,
                            scheme.onSurfaceVariant,
                          ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}

class InsightsMenuActionsCard extends StatefulWidget {
  const InsightsMenuActionsCard({
    super.key,
    required this.matrixItems,
    this.onTapMenuItem,
    this.onNavigateReport,
  });

  final List<MenuEngineeringItem> matrixItems;
  final ValueChanged<String>? onTapMenuItem;
  final ValueChanged<ReportType>? onNavigateReport;

  @override
  State<InsightsMenuActionsCard> createState() =>
      _InsightsMenuActionsCardState();
}

class _InsightsMenuActionsCardState extends State<InsightsMenuActionsCard> {
  late final ValueNotifier<MenuEngineeringCategory?> _filterNotifier;
  late final ValueNotifier<bool> _showAllNotifier;

  @override
  void initState() {
    super.initState();
    _filterNotifier = ValueNotifier<MenuEngineeringCategory?>(null);
    _showAllNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _filterNotifier.dispose();
    _showAllNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final warningColor = ReportThemeColors.warning(context);
    final infoColor = ReportThemeColors.info(context);
    final purpleColor = ReportThemeColors.accentPurple(context);
    final countFmt = NumberFormat.decimalPattern();

    final items = widget.matrixItems;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ValueListenableBuilder<MenuEngineeringCategory?>(
          valueListenable: _filterNotifier,
          builder: (context, selectedCategory, _) {
            final filtered = selectedCategory == null
                ? items
                : items.where((m) => m.category == selectedCategory).toList();

            return ValueListenableBuilder<bool>(
              valueListenable: _showAllNotifier,
              builder: (context, showAll, _) {
                final visibleCount = showAll
                    ? filtered.length
                    : math.min(filtered.length, 6);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: purpleColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.grid_view_rounded,
                            size: 18,
                            color: purpleColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ReportChartHelpers.tr(
                                  context,
                                  shared.LocaleKeys.reportPageAiMatrixTitle,
                                  'Smart Menu Engineering (BCG Matrix)',
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ReportChartHelpers.tr(
                                  context,
                                  shared.LocaleKeys.reportPageAiMatrixSubtitle,
                                  'Classifies dishes by Sales Volume vs Profit Margin to optimize pricing & menu placement',
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (items.isNotEmpty) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _BcgFilterChip(
                            label: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiFilterAll,
                              'All',
                            ),
                            selected: selectedCategory == null,
                            color: scheme.primary,
                            onTap: () => _filterNotifier.value = null,
                          ),
                          _BcgFilterChip(
                            label: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageMenuStarLabel,
                              'Star',
                            ),
                            selected:
                                selectedCategory ==
                                MenuEngineeringCategory.star,
                            color: warningColor,
                            onTap: () => _filterNotifier.value =
                                selectedCategory == MenuEngineeringCategory.star
                                ? null
                                : MenuEngineeringCategory.star,
                          ),
                          _BcgFilterChip(
                            label: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiWorkhorseLabel,
                              'Workhorse',
                            ),
                            selected:
                                selectedCategory ==
                                MenuEngineeringCategory.plowhorse,
                            color: infoColor,
                            onTap: () => _filterNotifier.value =
                                selectedCategory ==
                                    MenuEngineeringCategory.plowhorse
                                ? null
                                : MenuEngineeringCategory.plowhorse,
                          ),
                          _BcgFilterChip(
                            label: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiHiddenGemLabel,
                              'Hidden Gem',
                            ),
                            selected:
                                selectedCategory ==
                                MenuEngineeringCategory.puzzle,
                            color: purpleColor,
                            onTap: () => _filterNotifier.value =
                                selectedCategory ==
                                    MenuEngineeringCategory.puzzle
                                ? null
                                : MenuEngineeringCategory.puzzle,
                          ),
                          _BcgFilterChip(
                            label: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiUnderperformerLabel,
                              'Underperformer',
                            ),
                            selected:
                                selectedCategory == MenuEngineeringCategory.dog,
                            color: scheme.onSurfaceVariant,
                            onTap: () => _filterNotifier.value =
                                selectedCategory == MenuEngineeringCategory.dog
                                ? null
                                : MenuEngineeringCategory.dog,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (filtered.isEmpty)
                      ReportEmptyView(
                        icon: Icons.grid_view_rounded,
                        title: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiMatrixEmptyTitle,
                          'No Menu Sales Recorded',
                        ),
                        subtitle: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiMatrixEmptySubtitle,
                          'Complete sales orders to classify dishes into the BCG matrix.',
                        ),
                      )
                    else ...[
                      for (int i = 0; i < visibleCount; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        _MenuMatrixActionTile(
                          item: filtered[i],
                          countFmt: countFmt,
                          warningColor: warningColor,
                          infoColor: infoColor,
                          purpleColor: purpleColor,
                          onTap: widget.onTapMenuItem != null
                              ? () => widget.onTapMenuItem!(filtered[i].name)
                              : null,
                        ),
                      ],
                      if (filtered.length > 6) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _showAllNotifier.value = !showAll;
                            },
                            child: Text(
                              showAll
                                  ? ReportChartHelpers.tr(
                                      context,
                                      shared.LocaleKeys.reportPageAiShowLess,
                                      'Show Top 6',
                                    )
                                  : ReportChartHelpers.tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .reportPageAiShowAllCount,
                                      'Show All (${countFmt.format(filtered.length)})',
                                      params: {
                                        'count': countFmt.format(
                                          filtered.length,
                                        ),
                                      },
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ],
                    if (widget.onNavigateReport != null) ...[
                      const Divider(height: 20),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: () => widget.onNavigateReport!(
                            ReportType.menuEngineering,
                          ),
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: Text(
                            ReportChartHelpers.tr(
                              context,
                              shared
                                  .LocaleKeys
                                  .reportPageCategoryMenuEngineeringTitle,
                              'Menu Engineering',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class InsightsComboOpportunitiesCard extends StatelessWidget {
  const InsightsComboOpportunitiesCard({
    super.key,
    required this.combos,
    this.onTapMenuItem,
    this.onOpenCombos,
  });

  final List<ComboOpportunity> combos;
  final ValueChanged<String>? onTapMenuItem;
  final VoidCallback? onOpenCombos;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final tealColor = ReportThemeColors.accentTeal(context);
    final countFmt = NumberFormat.decimalPattern();

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: positiveColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.layers_rounded,
                    size: 18,
                    color: positiveColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiComboTitle,
                          'Combo Opportunities (Bought Together)',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiComboSubtitle,
                          'Frequently co-ordered dishes ready for bundling or upsell',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (combos.isEmpty)
              ReportEmptyView(
                icon: Icons.layers_rounded,
                title: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiComboEmptyTitle,
                  'No Frequent Pairings Yet',
                ),
                subtitle: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiComboEmptySubtitle,
                  'Multi-item orders in the selected range will surface frequently paired dishes here.',
                ),
              )
            else
              for (int i = 0; i < math.min(combos.length, 8); i++) ...[
                if (i > 0) const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    final pair = combos[i];
                    final statusColor = pair.alreadyInCombo
                        ? tealColor
                        : positiveColor;
                    final statusText = pair.alreadyInCombo
                        ? ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageAiComboActiveBadge,
                            'Active Combo',
                          )
                        : ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageAiComboIdeaBadge,
                            'Combo Idea',
                          );
                    final priceFmt = core.CurrencyFormatter.format(
                      value: pair.combinedUnitPrice,
                    );

                    return InkWell(
                      onTap: onTapMenuItem != null
                          ? () => onTapMenuItem!(pair.itemAName)
                          : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${pair.itemAName} + ${pair.itemBName}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    statusText,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: statusColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageAiComboLine,
                                'Ordered together ${countFmt.format(pair.coOrderCount)}x (${pair.supportPct.toStringAsFixed(0)}% affinity) · Combined $priceFmt',
                                params: {
                                  'count': countFmt.format(pair.coOrderCount),
                                  'pct': pair.supportPct.toStringAsFixed(0),
                                  'price': priceFmt,
                                },
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            if (onOpenCombos != null) ...[
              const Divider(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: onOpenCombos,
                  icon: const Icon(Icons.layers_outlined, size: 16),
                  label: Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageAiComboOpenBtn,
                      'Manage Combos',
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MenuMatrixActionTile extends StatelessWidget {
  const _MenuMatrixActionTile({
    required this.item,
    required this.countFmt,
    required this.warningColor,
    required this.infoColor,
    required this.purpleColor,
    this.onTap,
  });

  final MenuEngineeringItem item;
  final NumberFormat countFmt;
  final Color warningColor;
  final Color infoColor;
  final Color purpleColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (badgeColor, label, icon, tip) = switch (item.category) {
      MenuEngineeringCategory.star => (
        warningColor,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuStarLabel,
          'Star',
        ),
        Icons.star_rounded,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuStarTip,
          'Keep quality consistent & promote prominently',
        ),
      ),
      MenuEngineeringCategory.plowhorse => (
        infoColor,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiWorkhorseLabel,
          'Workhorse',
        ),
        Icons.flash_on_rounded,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuPlowhorseTip,
          'Consider slight price increase or portion optimization',
        ),
      ),
      MenuEngineeringCategory.puzzle => (
        purpleColor,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiHiddenGemLabel,
          'Hidden Gem',
        ),
        Icons.lightbulb_rounded,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuPuzzleTip,
          'High margin — feature in combos or staff upsells',
        ),
      ),
      MenuEngineeringCategory.dog => (
        scheme.onSurfaceVariant,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiUnderperformerLabel,
          'Underperformer',
        ),
        Icons.low_priority_rounded,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuDogTip,
          'Review recipe cost or consider removing from menu',
        ),
      ),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: badgeColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiMatrixItemSummary,
                '$label · ${countFmt.format(item.totalQuantitySold)} sold · ${item.marginPercentage.toStringAsFixed(1)}% margin',
                params: {
                  'label': label,
                  'sold': countFmt.format(item.totalQuantitySold),
                  'margin': item.marginPercentage.toStringAsFixed(1),
                },
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: badgeColor,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 3),
            Text(
              tip,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BcgFilterChip extends StatelessWidget {
  const _BcgFilterChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        onTap();
      },
      selectedColor: color.withValues(alpha: 0.18),
      checkmarkColor: color,
      labelStyle: theme.textTheme.labelSmall?.copyWith(
        color: selected ? color : scheme.onSurface,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
      side: BorderSide(
        color: selected ? color : scheme.outlineVariant.withValues(alpha: 0.6),
      ),
    );
  }
}
