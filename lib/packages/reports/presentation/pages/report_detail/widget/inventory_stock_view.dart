import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/inventory_stock_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class InventoryStockView extends StatefulWidget {
  const InventoryStockView({
    super.key,
    required this.entries,
    this.onEntryTap,
  });

  final List<InventoryStockEntry> entries;
  final ValueChanged<InventoryStockEntry>? onEntryTap;

  @override
  State<InventoryStockView> createState() => _InventoryStockViewState();
}

class _InventoryStockViewState extends State<InventoryStockView> {
  late final ValueNotifier<bool> _healthAsBarNotifier;
  late final ValueNotifier<bool> _showDeficitNotifier;

  @override
  void initState() {
    super.initState();
    _healthAsBarNotifier = ValueNotifier<bool>(false);
    _showDeficitNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _healthAsBarNotifier.dispose();
    _showDeficitNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.inventory_2_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyInventoryTitle,
          'No Inventory Items Found',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyInventorySubtitle,
          'No inventory items are currently tracked in the database.',
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);
    final countFmt = NumberFormat.decimalPattern();
    final stockFmt = NumberFormat('#,##0.##');

    final outCount = entries.where((e) => e.isOutOfStock).length;
    final lowCount = entries.where((e) => e.isLowStock).length;
    final healthyCount = entries.length - outCount - lowCount;

    final healthBuckets = <_HealthBucket>[
      if (outCount > 0)
        _HealthBucket(
          label: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageInvOutCount,
            'Out of Stock',
          ),
          count: outCount,
          color: scheme.error,
        ),
      if (lowCount > 0)
        _HealthBucket(
          label: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageInvLowCount,
            'Low Stock',
          ),
          count: lowCount,
          color: warningColor,
        ),
      if (healthyCount > 0)
        _HealthBucket(
          label: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageInvHealthyCount,
            'Healthy Stock',
          ),
          count: healthyCount,
          color: positiveColor,
        ),
    ];

    final lowestStock = List<InventoryStockEntry>.of(entries)
      ..sort((a, b) => a.currentStock.compareTo(b.currentStock));
    final criticalDisplay = lowestStock.take(15).toList();

    final deficitSorted =
        entries
            .where((e) => e.minThreshold > e.currentStock)
            .toList()
          ..sort(
            (a, b) => (b.minThreshold - b.currentStock).compareTo(
              a.minThreshold - a.currentStock,
            ),
          );
    final deficitDisplay =
        (deficitSorted.isNotEmpty ? deficitSorted : criticalDisplay)
            .take(15)
            .toList()
            .reversed
            .toList();

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageInvTotalTracked,
                'Tracked Items',
              ),
              value: countFmt.format(entries.length),
              icon: Icons.inventory_2_rounded,
              accentColor: scheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageInvHealthyCount,
                'Healthy Stock',
              ),
              value: countFmt.format(healthyCount),
              icon: Icons.check_circle_outline_rounded,
              accentColor: positiveColor,
              valueColor: positiveColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageInvLowCount,
                'Low Stock',
              ),
              value: countFmt.format(lowCount),
              icon: Icons.warning_amber_rounded,
              accentColor: warningColor,
              valueColor: lowCount > 0 ? warningColor : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageInvOutCount,
                'Out of Stock',
              ),
              value: countFmt.format(outCount),
              icon: Icons.error_outline_rounded,
              accentColor: scheme.error,
              valueColor: outCount > 0 ? scheme.error : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _healthAsBarNotifier,
              builder: (context, asBar, _) {
                final total = entries.length.toDouble();
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageInvHealthTitle,
                    'Inventory Health Status',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageInvHealthSubtitle,
                    'Breakdown of out-of-stock, low-stock, and healthy items',
                  ),
                  icon: Icons.pie_chart_outline_rounded,
                  accentColor: scheme.primary,
                  actions: [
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
                      onPressed: () => _healthAsBarNotifier.value = !asBar,
                    ),
                  ],
                  child: asBar
                      ? SfCartesianChart(
                          plotAreaBorderWidth: 0,
                          primaryXAxis: CategoryAxis(
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            majorGridLines: const MajorGridLines(width: 0),
                          ),
                          primaryYAxis: NumericAxis(
                            minimum: 0,
                            axisLine: const AxisLine(width: 0),
                            majorTickLines: const MajorTickLines(size: 0),
                            majorGridLines: ReportChartHelpers.majorGridLines(
                              context,
                            ),
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            numberFormat: countFmt,
                          ),
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          series: <CartesianSeries>[
                            BarSeries<_HealthBucket, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageInvTotalTracked,
                                'Tracked Items',
                              ),
                              dataSource: healthBuckets.reversed.toList(),
                              xValueMapper: (b, _) => b.label,
                              yValueMapper: (b, _) => b.count,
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
                            DoughnutSeries<_HealthBucket, String>(
                              dataSource: healthBuckets,
                              xValueMapper: (b, _) => b.label,
                              yValueMapper: (b, _) => b.count,
                              pointColorMapper: (b, _) => b.color,
                              dataLabelMapper: (b, _) =>
                                  ReportChartHelpers.formatSharePct(
                                    b.count.toDouble(),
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
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _showDeficitNotifier,
              builder: (context, showDeficit, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageInvThresholdTitle,
                    'Critical Stock vs Min Threshold',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageInvThresholdSubtitle,
                    'Lowest-stock items compared with reorder levels',
                  ),
                  icon: Icons.bar_chart_rounded,
                  accentColor: warningColor,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: Icons.swap_horiz_rounded,
                      tooltip: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageChartSwitchToBreakdown,
                        'Switch to Status Breakdown',
                      ),
                      isSelected: showDeficit,
                      onPressed: () =>
                          _showDeficitNotifier.value = !showDeficit,
                    ),
                  ],
                  child: showDeficit
                      ? SfCartesianChart(
                          plotAreaBorderWidth: 0,
                          primaryXAxis: CategoryAxis(
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            majorGridLines: const MajorGridLines(width: 0),
                            maximumLabelWidth: 130,
                          ),
                          primaryYAxis: NumericAxis(
                            minimum: 0,
                            axisLine: const AxisLine(width: 0),
                            majorTickLines: const MajorTickLines(size: 0),
                            majorGridLines: ReportChartHelpers.majorGridLines(
                              context,
                            ),
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            numberFormat: stockFmt,
                          ),
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          zoomPanBehavior: ReportChartHelpers.yZoomPan(),
                          series: <CartesianSeries>[
                            BarSeries<InventoryStockEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageInvReorderDeficit,
                                'Reorder Deficit',
                              ),
                              dataSource: deficitDisplay,
                              xValueMapper: (e, _) => e.name,
                              yValueMapper: (e, _) =>
                                  math.max(0.0, e.minThreshold - e.currentStock),
                              pointColorMapper: (e, _) => e.isOutOfStock
                                  ? scheme.error
                                  : warningColor,
                              onPointTap: _handleTap(deficitDisplay),
                              borderRadius: const BorderRadius.horizontal(
                                right: Radius.circular(6),
                              ),
                              animationDuration: 0,
                            ),
                          ],
                        )
                      : SfCartesianChart(
                          plotAreaBorderWidth: 0,
                          legend: ReportChartHelpers.bottomLegend(context),
                          primaryXAxis: CategoryAxis(
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            majorGridLines: const MajorGridLines(width: 0),
                            labelRotation: -30,
                            maximumLabelWidth: 120,
                            labelIntersectAction: AxisLabelIntersectAction.none,
                          ),
                          primaryYAxis: NumericAxis(
                            minimum: 0,
                            axisLine: const AxisLine(width: 0),
                            majorTickLines: const MajorTickLines(size: 0),
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            numberFormat: stockFmt,
                            majorGridLines: ReportChartHelpers.majorGridLines(
                              context,
                            ),
                          ),
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                          series: <CartesianSeries>[
                            ColumnSeries<InventoryStockEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartCurrentStock,
                                'Current Stock',
                              ),
                              dataSource: criticalDisplay,
                              xValueMapper: (e, _) => e.name,
                              yValueMapper: (e, _) => e.currentStock,
                              onPointTap: _handleTap(criticalDisplay),
                              pointColorMapper: (e, _) => e.isOutOfStock
                                  ? scheme.error
                                  : (e.isLowStock
                                        ? warningColor
                                        : scheme.primary),
                              animationDuration: 0,
                            ),
                            ColumnSeries<InventoryStockEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageInvMinThreshold,
                                'Min Threshold',
                              ),
                              dataSource: criticalDisplay,
                              xValueMapper: (e, _) => e.name,
                              yValueMapper: (e, _) => e.minThreshold,
                              onPointTap: _handleTap(criticalDisplay),
                              color: scheme.outline.withValues(alpha: 0.45),
                              animationDuration: 0,
                            ),
                          ],
                        ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final entry in lowestStock)
          _buildStockCard(
            context,
            entry: entry,
            stockFmt: stockFmt,
            positiveColor: positiveColor,
            warningColor: warningColor,
          ),
      ],
    );
  }

  void Function(ChartPointDetails)? _handleTap(
    List<InventoryStockEntry> list,
  ) {
    final cb = widget.onEntryTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        cb(list[idx]);
      }
    };
  }

  Widget _buildStockCard(
    BuildContext context, {
    required InventoryStockEntry entry,
    required NumberFormat stockFmt,
    required Color positiveColor,
    required Color warningColor,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (statusText, statusColor) = entry.isOutOfStock
        ? (
            ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageInvOutCount,
              'Out of Stock',
            ),
            scheme.error,
          )
        : (entry.isLowStock
              ? (
                  ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageInvLowCount,
                    'Low Stock',
                  ),
                  warningColor,
                )
              : (
                  ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageInvHealthyCount,
                    'Healthy Stock',
                  ),
                  positiveColor,
                ));

    final maxScale = math.max(entry.minThreshold * 2, entry.currentStock);
    final ratio = maxScale > 0
        ? (entry.currentStock / maxScale).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onEntryTap != null
            ? () => widget.onEntryTap!(entry)
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.name,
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
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusText,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (widget.onEntryTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  color: statusColor,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(
                    '${ReportChartHelpers.tr(context, shared.LocaleKeys.reportPageChartCurrentStock, 'Current Stock')}: ${stockFmt.format(entry.currentStock)} ${entry.purchaseUnit}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${ReportChartHelpers.tr(context, shared.LocaleKeys.reportPageInvMinThreshold, 'Min Threshold')}: ${stockFmt.format(entry.minThreshold)} ${entry.purchaseUnit}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HealthBucket {
  const _HealthBucket({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;
}
