import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/purchase_summary_entry.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class PurchaseSummaryView extends StatefulWidget {
  const PurchaseSummaryView({
    super.key,
    required this.entries,
    this.format = SalesPeriodFormat.daily,
    this.onEntryTap,
  });

  final List<PurchaseSummaryEntry> entries;
  final SalesPeriodFormat format;
  final ValueChanged<PurchaseSummaryEntry>? onEntryTap;

  @override
  State<PurchaseSummaryView> createState() => _PurchaseSummaryViewState();
}

class _PurchaseSummaryViewState extends State<PurchaseSummaryView> {
  late final ValueNotifier<bool> _itemsAsHorizontalCostNotifier;
  late final ValueNotifier<bool> _trendAsColumnNotifier;
  late List<PurchaseSummaryEntry> _aggregated;
  late List<_PeriodSpend> _periodTrend;

  @override
  void initState() {
    super.initState();
    _itemsAsHorizontalCostNotifier = ValueNotifier<bool>(false);
    _trendAsColumnNotifier = ValueNotifier<bool>(false);
    _rebuildData();
  }

  @override
  void didUpdateWidget(covariant PurchaseSummaryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.entries, widget.entries) ||
        oldWidget.format != widget.format) {
      _rebuildData();
    }
  }

  @override
  void dispose() {
    _itemsAsHorizontalCostNotifier.dispose();
    _trendAsColumnNotifier.dispose();
    super.dispose();
  }

  void _rebuildData() {
    if (widget.entries.isEmpty) {
      _aggregated = const [];
      _periodTrend = const [];
      return;
    }

    final Map<String, PurchaseSummaryEntry> byItem = {};
    final Map<String, ({double cost, String? s, String? e})> byPeriod = {};

    for (final e in widget.entries) {
      final existing = byItem[e.itemName];
      if (existing != null) {
        byItem[e.itemName] = PurchaseSummaryEntry(
          itemName: e.itemName,
          purchaseUnit: e.purchaseUnit,
          totalQty: existing.totalQty + e.totalQty,
          totalCost: existing.totalCost + e.totalCost,
          period: e.period,
          startDate: e.startDate,
          endDate: e.endDate,
        );
      } else {
        byItem[e.itemName] = e;
      }

      if (e.period.isNotEmpty) {
        final prevP = byPeriod[e.period];
        byPeriod[e.period] = (
          cost: (prevP?.cost ?? 0.0) + e.totalCost,
          s: prevP?.s ?? e.startDate,
          e: prevP?.e ?? e.endDate,
        );
      }
    }

    _aggregated = byItem.values.toList()
      ..sort((a, b) => b.totalCost.compareTo(a.totalCost));

    final pKeys = byPeriod.keys.toList()..sort();
    _periodTrend = pKeys.map((k) {
      final row = byPeriod[k]!;
      return _PeriodSpend(
        label: ReportDateUtils.formatChartLabel(
          period: k,
          format: widget.format,
          startDate: row.s,
          endDate: row.e,
        ),
        cost: row.cost,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_aggregated.isEmpty) {
      return ReportEmptyView(
        icon: Icons.shopping_bag_outlined,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyPurchasesTitle,
          'No Purchases Recorded',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyPurchasesSubtitle,
          'No purchase or procurement entries found for the selected date range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final qtyFormat = NumberFormat('#,##0.##');
    final countFormat = NumberFormat.decimalPattern();

    final totalSpend = _aggregated.fold<double>(0.0, (s, e) => s + e.totalCost);
    final totalQty = _aggregated.fold<double>(0.0, (s, e) => s + e.totalQty);
    final topItem = _aggregated.first;
    final top12 = _aggregated.take(12).toList();
    final top5Slices = ReportChartHelpers.buildTopSlices<PurchaseSummaryEntry>(
      context: context,
      items: _aggregated,
      labelOf: (e) => e.itemName,
      valueOf: (e) => e.totalCost,
      topCount: 5,
    );
    final sliceTotal = top5Slices.fold<double>(0.0, (s, e) => s + e.value);

    final charts = <Widget>[
      ValueListenableBuilder<bool>(
        valueListenable: _itemsAsHorizontalCostNotifier,
        builder: (context, asHorizontal, _) {
          final reversedTop = top12.reversed.toList();
          return shared.AnalyticsChartCard(
            title: ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPagePurchItemsTitle,
              'Top Purchased Items Spend & Qty',
            ),
            subtitle: ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPagePurchItemsSubtitle,
              'Top 12 procured items by total spend',
            ),
            icon: Icons.bar_chart_rounded,
            accentColor: scheme.tertiary,
            actions: [
              shared.AnalyticsChartSwitchAction(
                icon: Icons.swap_horiz_rounded,
                tooltip: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageChartSwitchToAmount,
                  'Switch to Revenue Amount',
                ),
                isSelected: asHorizontal,
                onPressed: () =>
                    _itemsAsHorizontalCostNotifier.value = !asHorizontal,
              ),
            ],
            child: asHorizontal
                ? SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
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
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                    ),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    zoomPanBehavior: ReportChartHelpers.yZoomPan(),
                    series: <CartesianSeries>[
                      BarSeries<PurchaseSummaryEntry, String>(
                        name: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartTotalSpent,
                          'Total Spent',
                        ),
                        dataSource: reversedTop,
                        xValueMapper: (e, _) => e.itemName,
                        yValueMapper: (e, _) => e.totalCost,
                        onPointTap: _handleTap(reversedTop),
                        color: scheme.tertiary,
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
                      numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                    ),
                    axes: <ChartAxis>[
                      NumericAxis(
                        name: 'qtyAxis',
                        opposedPosition: true,
                        minimum: 0,
                        axisLine: const AxisLine(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        numberFormat: qtyFormat,
                        majorGridLines: const MajorGridLines(width: 0),
                      ),
                    ],
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                    series: <CartesianSeries>[
                      ColumnSeries<PurchaseSummaryEntry, String>(
                        name: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartTotalSpent,
                          'Total Spent',
                        ),
                        dataSource: top12,
                        xValueMapper: (e, _) => e.itemName,
                        yValueMapper: (e, _) => e.totalCost,
                        onPointTap: _handleTap(top12),
                        color: scheme.tertiary,
                        animationDuration: 0,
                      ),
                      ColumnSeries<PurchaseSummaryEntry, String>(
                        name: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartQtyBought,
                          'Qty Bought',
                        ),
                        yAxisName: 'qtyAxis',
                        dataSource: top12,
                        xValueMapper: (e, _) => e.itemName,
                        yValueMapper: (e, _) => e.totalQty,
                        onPointTap: _handleTap(top12),
                        color: scheme.primary.withValues(alpha: 0.7),
                        animationDuration: 0,
                      ),
                    ],
                  ),
          );
        },
      ),
      if (_periodTrend.isNotEmpty)
        ValueListenableBuilder<bool>(
          valueListenable: _trendAsColumnNotifier,
          builder: (context, asCol, _) {
            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePurchTrendTitle,
                'Procurement Spend Over Time',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePurchTrendSubtitle,
                'Total purchase cost per period',
              ),
              icon: Icons.show_chart_rounded,
              accentColor: scheme.primary,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: asCol
                      ? Icons.show_chart_rounded
                      : Icons.bar_chart_rounded,
                  tooltip: asCol
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToLine,
                          'Switch to Line Chart',
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToBar,
                          'Switch to Bar Chart',
                        ),
                  onPressed: () => _trendAsColumnNotifier.value = !asCol,
                ),
              ],
              child: SfCartesianChart(
                plotAreaBorderWidth: 0,
                primaryXAxis: CategoryAxis(
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  majorGridLines: const MajorGridLines(width: 0),
                  labelRotation: _periodTrend.length > 8 ? -40 : 0,
                ),
                primaryYAxis: NumericAxis(
                  minimum: 0,
                  axisLine: const AxisLine(width: 0),
                  majorTickLines: const MajorTickLines(size: 0),
                  majorGridLines: ReportChartHelpers.majorGridLines(context),
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                ),
                tooltipBehavior: ReportChartHelpers.tooltip(),
                zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                series: asCol
                    ? <CartesianSeries>[
                        ColumnSeries<_PeriodSpend, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartTotalSpent,
                            'Total Spent',
                          ),
                          dataSource: _periodTrend,
                          xValueMapper: (p, _) => p.label,
                          yValueMapper: (p, _) => p.cost,
                          color: scheme.primary,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                          animationDuration: 0,
                        ),
                      ]
                    : <CartesianSeries>[
                        AreaSeries<_PeriodSpend, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartTotalSpent,
                            'Total Spent',
                          ),
                          dataSource: _periodTrend,
                          xValueMapper: (p, _) => p.label,
                          yValueMapper: (p, _) => p.cost,
                          color: scheme.primary.withValues(alpha: 0.16),
                          borderColor: scheme.primary,
                          borderWidth: 2,
                          animationDuration: 0,
                        ),
                      ],
              ),
            );
          },
        ),
      if (top5Slices.isNotEmpty)
        shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePurchShareTitle,
            'Top 5 Purchased Items Share',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePurchShareSubtitle,
            'Share of total procurement spend',
          ),
          icon: Icons.pie_chart_outline_rounded,
          accentColor: ReportThemeColors.warning(context),
          child: SfCircularChart(
            palette: palette,
            legend: ReportChartHelpers.pieLegend(context),
            tooltipBehavior: ReportChartHelpers.tooltip(),
            series: <CircularSeries>[
              DoughnutSeries<ReportChartSlice<PurchaseSummaryEntry>, String>(
                dataSource: top5Slices,
                xValueMapper: (s, _) => s.label,
                yValueMapper: (s, _) => s.value,
                onPointTap: (d) {
                  final idx = d.pointIndex;
                  if (idx != null && idx >= 0 && idx < top5Slices.length) {
                    final s = top5Slices[idx];
                    if (!s.isOthers &&
                        s.source != null &&
                        widget.onEntryTap != null) {
                      widget.onEntryTap!(s.source!);
                    }
                  }
                },
                dataLabelMapper: (s, _) =>
                    ReportChartHelpers.formatSharePct(s.value, sliceTotal),
                dataLabelSettings: DataLabelSettings(
                  isVisible: true,
                  labelPosition: ChartDataLabelPosition.outside,
                  textStyle: ReportChartHelpers.axisLabelStyle(context),
                ),
                innerRadius: '56%',
                animationDuration: 0,
              ),
            ],
          ),
        ),
    ];

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePurchTotalSpend,
                'Total Spend',
              ),
              value: core.CurrencyFormatter.format(value: totalSpend),
              icon: Icons.shopping_cart_checkout_rounded,
              accentColor: scheme.tertiary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePurchDistinctItems,
                'Distinct Items',
              ),
              value: countFormat.format(_aggregated.length),
              icon: Icons.inventory_2_rounded,
              accentColor: scheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageChartQtyBought,
                'Qty Bought',
              ),
              value: qtyFormat.format(totalQty),
              icon: Icons.scale_rounded,
              accentColor: ReportThemeColors.accentTeal(context),
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePurchTopItem,
                'Top Spend Item',
              ),
              value: topItem.itemName,
              subtitle: core.CurrencyFormatter.format(value: topItem.totalCost),
              icon: Icons.star_rounded,
              accentColor: ReportThemeColors.warning(context),
              onTap: widget.onEntryTap != null
                  ? () => widget.onEntryTap!(topItem)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          leadFullWidthFirst: charts.length >= 3,
          children: charts,
        ),
        const SizedBox(height: 16),
        for (final entry in _aggregated)
          _buildPurchaseCard(context, entry, totalSpend, qtyFormat),
      ],
    );
  }

  void Function(ChartPointDetails)? _handleTap(
    List<PurchaseSummaryEntry> list,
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

  Widget _buildPurchaseCard(
    BuildContext context,
    PurchaseSummaryEntry entry,
    double totalSpend,
    NumberFormat qtyFormat,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ratio = totalSpend > 0
        ? (entry.totalCost / totalSpend).clamp(0.0, 1.0)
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
                      entry.itemName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    core.CurrencyFormatter.format(value: entry.totalCost),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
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
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${ReportChartHelpers.tr(context, shared.LocaleKeys.reportPageChartQtyBought, 'Qty Bought')}: ${qtyFormat.format(entry.totalQty)} ${entry.purchaseUnit} · ${ReportChartHelpers.formatSharePct(entry.totalCost, totalSpend)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeriodSpend {
  const _PeriodSpend({required this.label, required this.cost});

  final String label;
  final double cost;
}
