import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/entities/stock_adjustment_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class StockAdjustmentsView extends StatefulWidget {
  const StockAdjustmentsView({
    super.key,
    required this.entries,
    this.format = SalesPeriodFormat.daily,
    this.onItemTap,
  });

  final List<StockAdjustmentEntry> entries;
  final SalesPeriodFormat format;
  final void Function(int? inventoryId, String itemName)? onItemTap;

  @override
  State<StockAdjustmentsView> createState() => _StockAdjustmentsViewState();
}

class _StockAdjustmentsViewState extends State<StockAdjustmentsView> {
  late final ValueNotifier<bool> _itemsAsNetDeltaNotifier;
  late final ValueNotifier<bool> _splitByReasonNotifier;
  late final ValueNotifier<bool> _trendAsLineNotifier;

  @override
  void initState() {
    super.initState();
    _itemsAsNetDeltaNotifier = ValueNotifier<bool>(false);
    _splitByReasonNotifier = ValueNotifier<bool>(false);
    _trendAsLineNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _itemsAsNetDeltaNotifier.dispose();
    _splitByReasonNotifier.dispose();
    _trendAsLineNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.tune_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyStockAdjustmentsTitle,
          'No Adjustments Recorded',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyStockAdjustmentsSubtitle,
          'No manual inventory adjustments were logged for this range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);
    final qtyFmt = NumberFormat('#,##0.##');
    final countFmt = NumberFormat.decimalPattern();

    final Map<String, _AggregatedAdjustment> itemMap = {};
    final Map<String, double> reasonTotals = {};
    final Map<String, ({double added, double removed, String? s, String? e})>
    periodMap = {};

    double totalAdded = 0.0;
    double totalRemoved = 0.0;

    for (final e in entries) {
      final name = e.inventoryName.isNotEmpty
          ? e.inventoryName
          : ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageChartItemFallback,
              'Item #${e.inventoryId ?? e.id}',
              params: {'id': '${e.inventoryId ?? e.id}'},
            );
      final current = itemMap.putIfAbsent(
        name,
        () => _AggregatedAdjustment(name: name, inventoryId: e.inventoryId),
      );
      if (e.isAddition) {
        current.addedQty += e.adjustedQty;
        totalAdded += e.adjustedQty;
      } else {
        current.removedQty += e.adjustedQty;
        totalRemoved += e.adjustedQty;
      }

      final reasonKey = e.reason.trim().isNotEmpty
          ? e.reason.trim()
          : ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageAdjUnspecifiedReason,
              'Unspecified',
            );
      reasonTotals[reasonKey] =
          (reasonTotals[reasonKey] ?? 0.0) + e.adjustedQty;

      final periodKey = e.period.isNotEmpty ? e.period : e.createdDate;
      if (periodKey.isNotEmpty) {
        final prev = periodMap[periodKey];
        periodMap[periodKey] = (
          added: (prev?.added ?? 0.0) + (e.isAddition ? e.adjustedQty : 0.0),
          removed:
              (prev?.removed ?? 0.0) + (e.isAddition ? 0.0 : e.adjustedQty),
          s: prev?.s ?? e.startDate,
          e: prev?.e ?? e.endDate,
        );
      }
    }

    final sortedItems = itemMap.values.toList()
      ..sort(
        (a, b) =>
            (b.addedQty + b.removedQty).compareTo(a.addedQty + a.removedQty),
      );
    final top15 = sortedItems.take(15).toList();
    final netDelta = totalAdded - totalRemoved;

    final reasonList =
        reasonTotals.entries
            .map((e) => _ReasonBucket(reason: e.key, qty: e.value))
            .toList()
          ..sort((a, b) => b.qty.compareTo(a.qty));
    final reasonSlices = ReportChartHelpers.buildTopSlices<_ReasonBucket>(
      context: context,
      items: reasonList,
      labelOf: (r) => r.reason,
      valueOf: (r) => r.qty,
      topCount: 5,
    );

    final periodKeys = periodMap.keys.toList()..sort();
    final periodSeries = periodKeys.map((k) {
      final row = periodMap[k]!;
      return _PeriodAdjustment(
        label: ReportDateUtils.formatChartLabel(
          period: k,
          format: widget.format,
          startDate: row.s,
          endDate: row.e,
        ),
        added: row.added,
        removed: row.removed,
      );
    }).toList();

    final charts = <Widget>[
      ValueListenableBuilder<bool>(
        valueListenable: _itemsAsNetDeltaNotifier,
        builder: (context, netMode, _) {
          final reversed = top15.reversed.toList();
          return shared.AnalyticsChartCard(
            title: ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageAdjItemsTitle,
              'Adjustments by Inventory Item',
            ),
            subtitle: ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageAdjItemsSubtitle,
              'Added vs removed stock across top 15 adjusted items',
            ),
            icon: Icons.bar_chart_rounded,
            accentColor: scheme.primary,
            actions: [
              shared.AnalyticsChartSwitchAction(
                icon: Icons.swap_horiz_rounded,
                tooltip: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageChartSwitchToBreakdown,
                  'Switch to Status Breakdown',
                ),
                isSelected: netMode,
                onPressed: () => _itemsAsNetDeltaNotifier.value = !netMode,
              ),
            ],
            child: netMode
                ? SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      maximumLabelWidth: 130,
                    ),
                    primaryYAxis: NumericAxis(
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      numberFormat: qtyFmt,
                    ),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    zoomPanBehavior: ReportChartHelpers.yZoomPan(),
                    series: <CartesianSeries>[
                      BarSeries<_AggregatedAdjustment, String>(
                        name: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAdjNetDelta,
                          'Net Change',
                        ),
                        dataSource: reversed,
                        xValueMapper: (a, _) => a.name,
                        yValueMapper: (a, _) => a.addedQty - a.removedQty,
                        pointColorMapper: (a, _) =>
                            (a.addedQty - a.removedQty) >= 0
                            ? positiveColor
                            : warningColor,
                        onPointTap: _handleItemTap(reversed),
                        animationDuration: 0,
                      ),
                    ],
                  )
                : SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    legend: ReportChartHelpers.bottomLegend(context),
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      labelRotation: -30,
                      maximumLabelWidth: 120,
                      labelIntersectAction: AxisLabelIntersectAction.none,
                    ),
                    primaryYAxis: NumericAxis(
                      minimum: 0,
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      numberFormat: qtyFmt,
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                    ),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                    series: <CartesianSeries>[
                      ColumnSeries<_AggregatedAdjustment, String>(
                        name: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartAddedStock,
                          'Added Stock',
                        ),
                        dataSource: top15,
                        xValueMapper: (a, _) => a.name,
                        yValueMapper: (a, _) => a.addedQty,
                        onPointTap: _handleItemTap(top15),
                        color: positiveColor,
                        animationDuration: 0,
                      ),
                      ColumnSeries<_AggregatedAdjustment, String>(
                        name: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartRemovedWasteStock,
                          'Removed / Waste Stock',
                        ),
                        dataSource: top15,
                        xValueMapper: (a, _) => a.name,
                        yValueMapper: (a, _) => a.removedQty,
                        onPointTap: _handleItemTap(top15),
                        color: warningColor,
                        animationDuration: 0,
                      ),
                    ],
                  ),
          );
        },
      ),
      ValueListenableBuilder<bool>(
        valueListenable: _splitByReasonNotifier,
        builder: (context, byReason, _) {
          final ratioData = <_SplitPoint>[
            if (totalAdded > 0)
              _SplitPoint(
                label: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageChartAddedStock,
                  'Added Stock',
                ),
                value: totalAdded,
                color: positiveColor,
              ),
            if (totalRemoved > 0)
              _SplitPoint(
                label: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageChartRemovedWasteStock,
                  'Removed / Waste Stock',
                ),
                value: totalRemoved,
                color: warningColor,
              ),
          ];
          final activeList = byReason
              ? reasonSlices
                    .asMap()
                    .entries
                    .map(
                      (e) => _SplitPoint(
                        label: e.value.label,
                        value: e.value.value,
                        color: palette[e.key % palette.length],
                      ),
                    )
                    .toList()
              : ratioData;
          final totalSplit = activeList.fold<double>(
            0.0,
            (s, e) => s + e.value,
          );

          return shared.AnalyticsChartCard(
            title: ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageAdjSplitTitle,
              'Adjustment Split & Reasons',
            ),
            subtitle: ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageAdjSplitSubtitle,
              'Added vs removed volume or top adjustment reasons',
            ),
            icon: Icons.pie_chart_outline_rounded,
            accentColor: warningColor,
            actions: [
              shared.AnalyticsChartSwitchAction(
                icon: Icons.swap_horiz_rounded,
                tooltip: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAdjSwitchReasons,
                  'Switch Added/Removed & Reasons',
                ),
                isSelected: byReason,
                onPressed: () => _splitByReasonNotifier.value = !byReason,
              ),
            ],
            child: activeList.isEmpty
                ? const ReportEmptyView()
                : SfCircularChart(
                    legend: ReportChartHelpers.pieLegend(context),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    series: <CircularSeries>[
                      DoughnutSeries<_SplitPoint, String>(
                        dataSource: activeList,
                        xValueMapper: (p, _) => p.label,
                        yValueMapper: (p, _) => p.value,
                        pointColorMapper: (p, _) => p.color,
                        dataLabelMapper: (p, _) =>
                            ReportChartHelpers.formatSharePct(
                              p.value,
                              totalSplit,
                            ),
                        dataLabelSettings: DataLabelSettings(
                          isVisible: true,
                          labelPosition: ChartDataLabelPosition.outside,
                          textStyle: ReportChartHelpers.axisLabelStyle(context),
                        ),
                        innerRadius: '58%',
                        animationDuration: 0,
                      ),
                    ],
                  ),
          );
        },
      ),
      if (periodSeries.isNotEmpty)
        ValueListenableBuilder<bool>(
          valueListenable: _trendAsLineNotifier,
          builder: (context, asLine, _) {
            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAdjTrendTitle,
                'Stock Adjustments Over Time',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAdjTrendSubtitle,
                'Added and removed stock per period',
              ),
              icon: Icons.timeline_rounded,
              accentColor: positiveColor,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: asLine
                      ? Icons.bar_chart_rounded
                      : Icons.show_chart_rounded,
                  tooltip: asLine
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToBar,
                          'Switch to Bar Chart',
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToLine,
                          'Switch to Line Chart',
                        ),
                  onPressed: () => _trendAsLineNotifier.value = !asLine,
                ),
              ],
              child: SfCartesianChart(
                plotAreaBorderWidth: 0,
                legend: ReportChartHelpers.bottomLegend(context),
                primaryXAxis: CategoryAxis(
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  majorGridLines: const MajorGridLines(width: 0),
                  labelRotation: periodSeries.length > 8 ? -40 : 0,
                ),
                primaryYAxis: NumericAxis(
                  minimum: 0,
                  axisLine: const AxisLine(width: 0),
                  majorTickLines: const MajorTickLines(size: 0),
                  majorGridLines: ReportChartHelpers.majorGridLines(context),
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  numberFormat: qtyFmt,
                ),
                tooltipBehavior: ReportChartHelpers.tooltip(),
                zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                series: asLine
                    ? <CartesianSeries>[
                        LineSeries<_PeriodAdjustment, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartAddedStock,
                            'Added Stock',
                          ),
                          dataSource: periodSeries,
                          xValueMapper: (p, _) => p.label,
                          yValueMapper: (p, _) => p.added,
                          color: positiveColor,
                          width: 2,
                          animationDuration: 0,
                        ),
                        LineSeries<_PeriodAdjustment, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartRemovedWasteStock,
                            'Removed / Waste Stock',
                          ),
                          dataSource: periodSeries,
                          xValueMapper: (p, _) => p.label,
                          yValueMapper: (p, _) => p.removed,
                          color: warningColor,
                          width: 2,
                          animationDuration: 0,
                        ),
                      ]
                    : <CartesianSeries>[
                        ColumnSeries<_PeriodAdjustment, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartAddedStock,
                            'Added Stock',
                          ),
                          dataSource: periodSeries,
                          xValueMapper: (p, _) => p.label,
                          yValueMapper: (p, _) => p.added,
                          color: positiveColor,
                          animationDuration: 0,
                        ),
                        ColumnSeries<_PeriodAdjustment, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartRemovedWasteStock,
                            'Removed / Waste Stock',
                          ),
                          dataSource: periodSeries,
                          xValueMapper: (p, _) => p.label,
                          yValueMapper: (p, _) => p.removed,
                          color: warningColor,
                          animationDuration: 0,
                        ),
                      ],
              ),
            );
          },
        ),
    ];

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageChartAddedStock,
                'Added Stock',
              ),
              value: '+${qtyFmt.format(totalAdded)}',
              icon: Icons.add_circle_outline_rounded,
              accentColor: positiveColor,
              valueColor: positiveColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageChartRemovedWasteStock,
                'Removed / Waste Stock',
              ),
              value: '-${qtyFmt.format(totalRemoved)}',
              icon: Icons.remove_circle_outline_rounded,
              accentColor: warningColor,
              valueColor: totalRemoved > 0 ? warningColor : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAdjNetDelta,
                'Net Change',
              ),
              value: '${netDelta >= 0 ? '+' : ''}${qtyFmt.format(netDelta)}',
              icon: Icons.tune_rounded,
              accentColor: netDelta >= 0 ? positiveColor : scheme.error,
              valueColor: netDelta >= 0 ? positiveColor : scheme.error,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAdjEventsCount,
                'Adjustment Logs',
              ),
              value: countFmt.format(entries.length),
              icon: Icons.history_rounded,
              accentColor: scheme.primary,
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          leadFullWidthFirst: charts.length >= 3,
          children: charts,
        ),
        const SizedBox(height: 16),
        for (final item in sortedItems)
          _buildItemCard(context, item, qtyFmt, positiveColor, warningColor),
      ],
    );
  }

  void Function(ChartPointDetails)? _handleItemTap(
    List<_AggregatedAdjustment> list,
  ) {
    final cb = widget.onItemTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        final item = list[idx];
        cb(item.inventoryId, item.name);
      }
    };
  }

  Widget _buildItemCard(
    BuildContext context,
    _AggregatedAdjustment item,
    NumberFormat qtyFmt,
    Color positiveColor,
    Color warningColor,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final net = item.addedQty - item.removedQty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onItemTap != null
            ? () => widget.onItemTap!(item.inventoryId, item.name)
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
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Text(
                          '+${qtyFmt.format(item.addedQty)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: positiveColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '-${qtyFmt.format(item.removedQty)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: warningColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${net >= 0 ? '+' : ''}${qtyFmt.format(net)}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: net >= 0 ? positiveColor : scheme.error,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (widget.onItemTap != null) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AggregatedAdjustment {
  _AggregatedAdjustment({required this.name, this.inventoryId});

  final String name;
  final int? inventoryId;
  double addedQty = 0.0;
  double removedQty = 0.0;
}

class _ReasonBucket {
  const _ReasonBucket({required this.reason, required this.qty});

  final String reason;
  final double qty;
}

class _SplitPoint {
  const _SplitPoint({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

class _PeriodAdjustment {
  const _PeriodAdjustment({
    required this.label,
    required this.added,
    required this.removed,
  });

  final String label;
  final double added;
  final double removed;
}
