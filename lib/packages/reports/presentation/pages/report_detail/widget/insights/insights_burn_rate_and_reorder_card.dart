import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/demand_insights.dart';
import '../../../../utils/report_theme_colors.dart';
import '../report_chart_helpers.dart';
import '../report_empty_view.dart';
import 'insights_what_if_models.dart';

class InsightsBurnRateChartCard extends StatefulWidget {
  const InsightsBurnRateChartCard({
    super.key,
    required this.insights,
    required this.params,
    required this.snapshot,
    this.onTapInventoryItem,
  });

  final DemandInsights insights;
  final InsightsSimulationParams params;
  final InsightsSimulationSnapshot snapshot;
  final ValueChanged<String>? onTapInventoryItem;

  @override
  State<InsightsBurnRateChartCard> createState() =>
      _InsightsBurnRateChartCardState();
}

class _InsightsBurnRateChartCardState extends State<InsightsBurnRateChartCard> {
  late final ValueNotifier<bool> _showDailyUsageNotifier;

  @override
  void initState() {
    super.initState();
    _showDailyUsageNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _showDailyUsageNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tealColor = ReportThemeColors.accentTeal(context);
    final warningColor = ReportThemeColors.warning(context);
    final qtyFmt = NumberFormat('#,##0.##');

    final allItems = widget.snapshot.depletionForecasts;
    final activeOrLow = allItems
        .where((d) => d.hasConsumption || d.currentStock <= d.minThreshold)
        .toList();
    final hasActiveBurn = activeOrLow.isNotEmpty;
    final chartCandidates = hasActiveBurn ? activeOrLow : allItems;
    final topBurnChart = chartCandidates.take(10).toList().reversed.toList();
    final totalWasteItems = allItems
        .where((d) => d.wasteConsumedQty > 0)
        .length;

    return ValueListenableBuilder<bool>(
      valueListenable: _showDailyUsageNotifier,
      builder: (context, showDailyUsage, _) {
        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiBurnRateChartTitle,
            'Days Until Stockout Forecast',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiBurnRateChartSubtitle,
            'Urgent items sorted by fewest days remaining',
          ),
          icon: Icons.inventory_2_rounded,
          accentColor: tealColor,
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: showDailyUsage ? Icons.timer_rounded : Icons.speed_rounded,
              tooltip: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiSwitchBurnMetric,
                'Switch Days Left / Daily Usage',
              ),
              isSelected: showDailyUsage,
              onPressed: () => _showDailyUsageNotifier.value = !showDailyUsage,
            ),
          ],
          footer: topBurnChart.isEmpty
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        _LegendDot(
                          color: scheme.error,
                          label: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageAiBurnActiveLegend,
                            'Urgent (<= ${widget.params.bufferDays}d)',
                            params: {'days': '${widget.params.bufferDays}'},
                          ),
                        ),
                        _LegendDot(
                          color: warningColor,
                          label: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageAiBurnWatchLegend,
                            'Watch (<= 7d)',
                          ),
                        ),
                        _LegendDot(
                          color: tealColor,
                          label: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageAiBurnHealthyLegend,
                            'Healthy (> 7d)',
                          ),
                        ),
                        if (totalWasteItems > 0)
                          _LegendDot(
                            color: scheme.tertiary,
                            label: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiBurnWasteTag,
                              'Waste logged (${qtyFmt.format(totalWasteItems)})',
                              params: {'count': qtyFmt.format(totalWasteItems)},
                            ),
                          ),
                      ],
                    ),
                    if (!hasActiveBurn) ...[
                      const SizedBox(height: 6),
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiBurnNoConsumptionNote,
                          'No stock removal logs in this range — showing lowest stock items.',
                        ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
          child: topBurnChart.isEmpty
              ? ReportEmptyView(
                  icon: Icons.inventory_2_rounded,
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiInventoryEmptyTitle,
                    'No Inventory Stock Logged',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiInventoryEmptySubtitle,
                    'Add inventory items to view burn-rate runout charts.',
                  ),
                )
              : SfCartesianChart(
                  plotAreaBorderWidth: 0,
                  primaryXAxis: CategoryAxis(
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    majorGridLines: const MajorGridLines(width: 0),
                    maximumLabelWidth: 110,
                  ),
                  primaryYAxis: NumericAxis(
                    minimum: 0,
                    title: AxisTitle(
                      text: showDailyUsage
                          ? ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiDailyUsageSeries,
                              'Daily Usage',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiBurnRateSeries,
                              'Days Left',
                            ),
                      textStyle: ReportChartHelpers.axisLabelStyle(context),
                    ),
                    axisLine: const AxisLine(width: 0),
                    majorTickLines: const MajorTickLines(size: 0),
                    majorGridLines: ReportChartHelpers.majorGridLines(context),
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  ),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  series: <CartesianSeries<StockDepletionForecast, String>>[
                    BarSeries<StockDepletionForecast, String>(
                      name: showDailyUsage
                          ? ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiDailyUsageSeries,
                              'Daily Usage',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiBurnRateSeries,
                              'Days Remaining',
                            ),
                      dataSource: topBurnChart,
                      xValueMapper: (d, _) => d.inventoryName,
                      yValueMapper: (d, _) => showDailyUsage
                          ? d.dailyConsumptionRate
                          : math.min(d.estimatedDaysRemaining, 90),
                      pointColorMapper: (d, _) => d.isUrgentReorder
                          ? scheme.error
                          : (d.estimatedDaysRemaining <= 7 ||
                                    d.currentStock <= d.minThreshold
                                ? warningColor
                                : tealColor),
                      dataLabelSettings: DataLabelSettings(
                        isVisible: true,
                        textStyle: ReportChartHelpers.axisLabelStyle(context),
                      ),
                      dataLabelMapper: (d, _) {
                        if (showDailyUsage) {
                          return qtyFmt.format(d.dailyConsumptionRate);
                        }
                        if (d.estimatedDaysRemaining > 90) return '90+d';
                        return '${d.estimatedDaysRemaining.toStringAsFixed(1)}d';
                      },
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(6),
                      ),
                      onPointTap: widget.onTapInventoryItem == null
                          ? null
                          : (details) {
                              final idx = details.pointIndex;
                              if (idx != null &&
                                  idx >= 0 &&
                                  idx < topBurnChart.length) {
                                widget.onTapInventoryItem!(
                                  topBurnChart[idx].inventoryName,
                                );
                              }
                            },
                      animationDuration: 0,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class InsightsReorderPlanCard extends StatefulWidget {
  const InsightsReorderPlanCard({
    super.key,
    required this.params,
    required this.snapshot,
    this.onTapInventoryItem,
    this.onOpenStockAlerts,
    this.onOpenPurchases,
  });

  final InsightsSimulationParams params;
  final InsightsSimulationSnapshot snapshot;
  final ValueChanged<String>? onTapInventoryItem;
  final VoidCallback? onOpenStockAlerts;
  final VoidCallback? onOpenPurchases;

  @override
  State<InsightsReorderPlanCard> createState() =>
      _InsightsReorderPlanCardState();
}

class _InsightsReorderPlanCardState extends State<InsightsReorderPlanCard> {
  late final ValueNotifier<ReorderUrgency?> _urgencyFilterNotifier;
  late final ValueNotifier<bool> _showAllNotifier;

  @override
  void initState() {
    super.initState();
    _urgencyFilterNotifier = ValueNotifier<ReorderUrgency?>(null);
    _showAllNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _urgencyFilterNotifier.dispose();
    _showAllNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final warningColor = ReportThemeColors.warning(context);
    final tealColor = ReportThemeColors.accentTeal(context);
    final infoColor = ReportThemeColors.info(context);
    final qtyFmt = NumberFormat('#,##0.##');
    final countFmt = NumberFormat.decimalPattern();

    final allRecs = widget.snapshot.reorderRecommendations;
    final criticalCount = allRecs
        .where((r) => r.urgency == ReorderUrgency.critical)
        .length;
    final soonCount = allRecs
        .where((r) => r.urgency == ReorderUrgency.soon)
        .length;
    final watchCount = allRecs
        .where((r) => r.urgency == ReorderUrgency.watch)
        .length;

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
        child: ValueListenableBuilder<ReorderUrgency?>(
          valueListenable: _urgencyFilterNotifier,
          builder: (context, selectedUrgency, _) {
            final filtered = selectedUrgency == null
                ? allRecs
                : allRecs.where((r) => r.urgency == selectedUrgency).toList();
            final filteredPoTotal = filtered.fold<double>(
              0.0,
              (s, r) => s + r.estimatedTotalCost,
            );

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
                            color: scheme.error.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.shopping_cart_checkout_rounded,
                            size: 18,
                            color: scheme.error,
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
                                  shared.LocaleKeys.reportPageAiReorderTitle,
                                  'Smart Reorder Plan',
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
                                  shared.LocaleKeys.reportPageAiReorderSubtitle,
                                  'Supplier-aware reorder quantities & estimated PO cost for ${widget.params.targetCoverageDays}-day cover',
                                  params: {
                                    'cover':
                                        '${widget.params.targetCoverageDays}',
                                  },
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
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: warningColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiReorderTotalBadge,
                              'Est. PO Total: ${core.CurrencyFormatter.format(value: filteredPoTotal, decimalDigits: 0)}',
                              params: {
                                'amount': core.CurrencyFormatter.format(
                                  value: filteredPoTotal,
                                  decimalDigits: 0,
                                ),
                              },
                            ),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: warningColor,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (allRecs.isNotEmpty) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _FilterPill(
                            label:
                                '${ReportChartHelpers.tr(context, shared.LocaleKeys.reportPageAiFilterAll, 'All')} (${countFmt.format(allRecs.length)})',
                            selected: selectedUrgency == null,
                            color: scheme.primary,
                            onTap: () => _urgencyFilterNotifier.value = null,
                          ),
                          _FilterPill(
                            label:
                                '${ReportChartHelpers.tr(context, shared.LocaleKeys.reportPageAiFilterUrgent, 'Urgent')} (${countFmt.format(criticalCount)})',
                            selected:
                                selectedUrgency == ReorderUrgency.critical,
                            color: scheme.error,
                            onTap: () => _urgencyFilterNotifier.value =
                                selectedUrgency == ReorderUrgency.critical
                                ? null
                                : ReorderUrgency.critical,
                          ),
                          _FilterPill(
                            label:
                                '${ReportChartHelpers.tr(context, shared.LocaleKeys.reportPageAiFilterReorderNeeded, 'Soon')} (${countFmt.format(soonCount)})',
                            selected: selectedUrgency == ReorderUrgency.soon,
                            color: warningColor,
                            onTap: () => _urgencyFilterNotifier.value =
                                selectedUrgency == ReorderUrgency.soon
                                ? null
                                : ReorderUrgency.soon,
                          ),
                          _FilterPill(
                            label:
                                '${ReportChartHelpers.tr(context, shared.LocaleKeys.reportPageAiFilterWatch, 'Watch')} (${countFmt.format(watchCount)})',
                            selected: selectedUrgency == ReorderUrgency.watch,
                            color: infoColor,
                            onTap: () => _urgencyFilterNotifier.value =
                                selectedUrgency == ReorderUrgency.watch
                                ? null
                                : ReorderUrgency.watch,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (filtered.isEmpty)
                      ReportEmptyView(
                        icon: Icons.verified_outlined,
                        title: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiReorderEmptyTitle,
                          'No Reorders Needed',
                        ),
                        subtitle: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiReorderEmptySubtitle,
                          'All tracked ingredients sit comfortably above your ${widget.params.bufferDays}-day buffer and minimum thresholds.',
                          params: {'days': '${widget.params.bufferDays}'},
                        ),
                      )
                    else ...[
                      for (int i = 0; i < visibleCount; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        _ReorderTile(
                          item: filtered[i],
                          qtyFmt: qtyFmt,
                          errorColor: scheme.error,
                          warningColor: warningColor,
                          infoColor: infoColor,
                          tealColor: tealColor,
                          onTap: widget.onTapInventoryItem != null
                              ? () => widget.onTapInventoryItem!(
                                  filtered[i].inventoryName,
                                )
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
                    if (widget.onOpenStockAlerts != null ||
                        widget.onOpenPurchases != null) ...[
                      const Divider(height: 20),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (widget.onOpenStockAlerts != null)
                            OutlinedButton.icon(
                              onPressed: widget.onOpenStockAlerts,
                              icon: const Icon(
                                Icons.notifications_active_outlined,
                                size: 16,
                              ),
                              label: Text(
                                ReportChartHelpers.tr(
                                  context,
                                  shared.LocaleKeys.reportPageAiOpenStockAlerts,
                                  'Stock Alerts',
                                ),
                              ),
                            ),
                          if (widget.onOpenPurchases != null)
                            OutlinedButton.icon(
                              onPressed: widget.onOpenPurchases,
                              icon: const Icon(
                                Icons.receipt_long_outlined,
                                size: 16,
                              ),
                              label: Text(
                                ReportChartHelpers.tr(
                                  context,
                                  shared.LocaleKeys.reportPageAiOpenPurchases,
                                  'Purchases',
                                ),
                              ),
                            ),
                        ],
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

class _ReorderTile extends StatelessWidget {
  const _ReorderTile({
    required this.item,
    required this.qtyFmt,
    required this.errorColor,
    required this.warningColor,
    required this.infoColor,
    required this.tealColor,
    this.onTap,
  });

  final ReorderRecommendation item;
  final NumberFormat qtyFmt;
  final Color errorColor;
  final Color warningColor;
  final Color infoColor;
  final Color tealColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (badgeColor, badgeText) = switch (item.urgency) {
      ReorderUrgency.critical => (
        errorColor,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiReorderUrgencyCritical,
          'Critical',
        ),
      ),
      ReorderUrgency.soon => (
        warningColor,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiReorderUrgencySoon,
          'Soon',
        ),
      ),
      ReorderUrgency.watch => (
        infoColor,
        ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiReorderUrgencyWatch,
          'Watch',
        ),
      ),
    };

    final daysStr = item.estimatedDaysRemaining > 90
        ? ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiAmpleStock,
            'Ample Stock',
          )
        : ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiDaysLeft,
            '${item.estimatedDaysRemaining} Days left',
            params: {'days': '${item.estimatedDaysRemaining}'},
          );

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
                Expanded(
                  child: Text(
                    item.inventoryName,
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
                    '$badgeText · $daysStr',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeColor,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiReorderItemLine,
                'Order ${qtyFmt.format(item.suggestedReorderQty)} ${item.unit} · Stock ${qtyFmt.format(item.currentStock)} ${item.unit} · Est. ${core.CurrencyFormatter.format(value: item.estimatedTotalCost)}',
                params: {
                  'qty': qtyFmt.format(item.suggestedReorderQty),
                  'unit': item.unit,
                  'stock': qtyFmt.format(item.currentStock),
                  'cost': core.CurrencyFormatter.format(
                    value: item.estimatedTotalCost,
                  ),
                },
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (item.preferredSupplier.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiReorderSupplier,
                  'Supplier: ${item.preferredSupplier}',
                  params: {'name': item.preferredSupplier},
                ),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: tealColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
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
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      side: BorderSide(
        color: selected ? color : scheme.outlineVariant.withValues(alpha: 0.6),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
