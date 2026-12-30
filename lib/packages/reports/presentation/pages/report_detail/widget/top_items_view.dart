import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/top_item_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class TopItemsView extends StatefulWidget {
  const TopItemsView({
    super.key,
    required this.items,
    this.topByRevenue = const [],
    this.totalMenuQuantity = 0,
    this.totalMenuRevenue = 0.0,
    this.onItemTap,
  });

  final List<TopItemEntry> items;
  final List<TopItemEntry> topByRevenue;
  final int totalMenuQuantity;
  final double totalMenuRevenue;
  final ValueChanged<TopItemEntry>? onItemTap;

  @override
  State<TopItemsView> createState() => _TopItemsViewState();
}

class _TopItemsViewState extends State<TopItemsView> {
  late final ValueNotifier<bool> _pieByRevenueNotifier;
  late final ValueNotifier<bool> _pieAsSolidNotifier;
  late final ValueNotifier<bool> _barShowRevenueProfitNotifier;

  @override
  void initState() {
    super.initState();
    _pieByRevenueNotifier = ValueNotifier<bool>(false);
    _pieAsSolidNotifier = ValueNotifier<bool>(false);
    _barShowRevenueProfitNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _pieByRevenueNotifier.dispose();
    _pieAsSolidNotifier.dispose();
    _barShowRevenueProfitNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const ReportEmptyView(icon: Icons.star_rate_rounded);
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);
    final countFmt = NumberFormat.decimalPattern();

    final revSorted = widget.topByRevenue.isNotEmpty
        ? widget.topByRevenue
        : (List<TopItemEntry>.of(widget.items)
            ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue)));

    final totalQtyAll = widget.totalMenuQuantity > 0
        ? widget.totalMenuQuantity
        : widget.items.fold<int>(0, (s, e) => s + e.totalQuantity);
    final totalRevAll = widget.totalMenuRevenue > 0
        ? widget.totalMenuRevenue
        : widget.items.fold<double>(0.0, (s, e) => s + e.totalRevenue);

    final top1 = widget.items.first;
    final top5QtySum = widget.items
        .take(5)
        .fold<int>(0, (s, e) => s + e.totalQuantity);
    final top5SharePct = totalQtyAll > 0
        ? (top5QtySum / totalQtyAll * 100).toStringAsFixed(1)
        : '0.0';

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageTopItemsTotalSold,
                'Total Units Sold',
              ),
              value: countFmt.format(totalQtyAll),
              icon: Icons.shopping_bag_rounded,
              accentColor: scheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageTopItemsTotalRevenue,
                'Total Item Revenue',
              ),
              value: core.CurrencyFormatter.format(value: totalRevAll),
              icon: Icons.payments_rounded,
              accentColor: positiveColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageTopItemsTopDish,
                '#1 Top Item',
              ),
              value: top1.itemName,
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSoldQty,
                'Sold: ${countFmt.format(top1.totalQuantity)}',
                params: {'qty': countFmt.format(top1.totalQuantity)},
              ),
              icon: Icons.emoji_events_rounded,
              accentColor: warningColor,
              onTap: widget.onItemTap != null
                  ? () => widget.onItemTap!(top1)
                  : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageTopItemsTop5Share,
                'Top 5 Share',
              ),
              value: '$top5SharePct%',
              subtitle:
                  '${countFmt.format(top5QtySum)} / ${countFmt.format(totalQtyAll)}',
              icon: Icons.pie_chart_rounded,
              accentColor: ReportThemeColors.accentTeal(context),
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _pieByRevenueNotifier,
              builder: (context, byRevenue, _) {
                return ValueListenableBuilder<bool>(
                  valueListenable: _pieAsSolidNotifier,
                  builder: (context, asSolidPie, _) {
                    final sourceList = byRevenue ? revSorted : widget.items;
                    final overallTotal = byRevenue
                        ? totalRevAll
                        : totalQtyAll.toDouble();
                    final slices =
                        ReportChartHelpers.buildTopSlices<TopItemEntry>(
                          context: context,
                          items: sourceList,
                          labelOf: (e) => e.itemName,
                          valueOf: (e) => byRevenue
                              ? e.totalRevenue
                              : e.totalQuantity.toDouble(),
                          overallTotal: overallTotal,
                          topCount: 5,
                        );
                    final sliceSum = slices.fold<double>(
                      0.0,
                      (s, e) => s + e.value,
                    );
                    final metricLabel = byRevenue
                        ? ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageTopItemsMetricRevenue,
                            'Revenue',
                          )
                        : ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageTopItemsMetricQty,
                            'Quantity Sold',
                          );

                    return shared.AnalyticsChartCard(
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageTopItemsPieTitle,
                        'Top 5 Menu Items Share',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageTopItemsPieSubtitle,
                        'Top 5 items compared with remaining menu ($metricLabel)',
                        params: {'metric': metricLabel},
                      ),
                      icon: Icons.pie_chart_rounded,
                      accentColor: warningColor,
                      actions: [
                        shared.AnalyticsChartSwitchAction(
                          icon: Icons.swap_horiz_rounded,
                          tooltip: byRevenue
                              ? ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToQuantity,
                                  'Switch to Quantity',
                                )
                              : ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToRevenue,
                                  'Switch to Revenue',
                                ),
                          isSelected: byRevenue,
                          onPressed: () =>
                              _pieByRevenueNotifier.value = !byRevenue,
                        ),
                        shared.AnalyticsChartSwitchAction(
                          icon: asSolidPie
                              ? Icons.donut_large_rounded
                              : Icons.pie_chart_outline_rounded,
                          tooltip: asSolidPie
                              ? ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToDoughnut,
                                  'Switch to Doughnut Chart',
                                )
                              : ReportChartHelpers.tr(
                                  context,
                                  shared.LocaleKeys.reportPageChartSwitchToPie,
                                  'Switch to Pie Chart',
                                ),
                          onPressed: () =>
                              _pieAsSolidNotifier.value = !asSolidPie,
                        ),
                      ],
                      child: slices.isEmpty
                          ? const ReportEmptyView()
                          : SfCircularChart(
                              palette: palette,
                              legend: ReportChartHelpers.pieLegend(context),
                              tooltipBehavior: ReportChartHelpers.tooltip(),
                              series: <CircularSeries>[
                                if (asSolidPie)
                                  PieSeries<
                                    ReportChartSlice<TopItemEntry>,
                                    String
                                  >(
                                    dataSource: slices,
                                    xValueMapper: (s, _) => s.label,
                                    yValueMapper: (s, _) => s.value,
                                    onPointTap: _handleSliceTap(slices),
                                    dataLabelMapper: (s, _) =>
                                        ReportChartHelpers.formatSharePct(
                                          s.value,
                                          sliceSum,
                                        ),
                                    dataLabelSettings: DataLabelSettings(
                                      isVisible: true,
                                      labelPosition:
                                          ChartDataLabelPosition.outside,
                                      textStyle:
                                          ReportChartHelpers.axisLabelStyle(
                                            context,
                                          ),
                                    ),
                                    animationDuration: 0,
                                  )
                                else
                                  DoughnutSeries<
                                    ReportChartSlice<TopItemEntry>,
                                    String
                                  >(
                                    dataSource: slices,
                                    xValueMapper: (s, _) => s.label,
                                    yValueMapper: (s, _) => s.value,
                                    onPointTap: _handleSliceTap(slices),
                                    dataLabelMapper: (s, _) =>
                                        ReportChartHelpers.formatSharePct(
                                          s.value,
                                          sliceSum,
                                        ),
                                    dataLabelSettings: DataLabelSettings(
                                      isVisible: true,
                                      labelPosition:
                                          ChartDataLabelPosition.outside,
                                      textStyle:
                                          ReportChartHelpers.axisLabelStyle(
                                            context,
                                          ),
                                    ),
                                    innerRadius: '56%',
                                    animationDuration: 0,
                                  ),
                              ],
                            ),
                    );
                  },
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _barShowRevenueProfitNotifier,
              builder: (context, showRevProfit, _) {
                final display = (showRevProfit ? revSorted : widget.items)
                    .take(10)
                    .toList()
                    .reversed
                    .toList();
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageTopItemsBarTitle,
                    'Top Menu Items Ranking',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageTopItemsBarSubtitle,
                    'Best-selling dishes by quantity, revenue, and profit',
                  ),
                  icon: Icons.bar_chart_rounded,
                  accentColor: scheme.primary,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: Icons.swap_horiz_rounded,
                      tooltip: showRevProfit
                          ? ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToQuantity,
                              'Switch to Quantity',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToRevenue,
                              'Switch to Revenue',
                            ),
                      isSelected: showRevProfit,
                      onPressed: () =>
                          _barShowRevenueProfitNotifier.value = !showRevProfit,
                    ),
                  ],
                  child: SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    legend: showRevProfit
                        ? ReportChartHelpers.bottomLegend(context)
                        : const Legend(isVisible: false),
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      axisLine: const AxisLine(width: 0),
                      maximumLabelWidth: 140,
                      labelIntersectAction: AxisLabelIntersectAction.none,
                    ),
                    primaryYAxis: NumericAxis(
                      minimum: 0,
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      numberFormat: showRevProfit
                          ? ReportChartHelpers.compactCurrencyFormat()
                          : countFmt,
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                    ),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    zoomPanBehavior: ReportChartHelpers.yZoomPan(),
                    series: showRevProfit
                        ? <CartesianSeries>[
                            BarSeries<TopItemEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartRevenue,
                                'Revenue',
                              ),
                              dataSource: display,
                              xValueMapper: (e, _) => e.itemName,
                              yValueMapper: (e, _) => e.totalRevenue,
                              onPointTap: _handleBarTap(display),
                              color: scheme.primary,
                              animationDuration: 0,
                            ),
                            BarSeries<TopItemEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartProfit,
                                'Profit',
                              ),
                              dataSource: display,
                              xValueMapper: (e, _) => e.itemName,
                              yValueMapper: (e, _) => e.profit,
                              onPointTap: _handleBarTap(display),
                              color: positiveColor,
                              animationDuration: 0,
                            ),
                          ]
                        : <CartesianSeries>[
                            BarSeries<TopItemEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartQtySold,
                                'Qty Sold',
                              ),
                              dataSource: display,
                              xValueMapper: (e, _) => e.itemName,
                              yValueMapper: (e, _) => e.totalQuantity,
                              onPointTap: _handleBarTap(display),
                              color: scheme.primary,
                              borderRadius: const BorderRadius.horizontal(
                                right: Radius.circular(6),
                              ),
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
        for (int i = 0; i < widget.items.length; i++)
          _buildItemRankCard(
            context,
            rank: i + 1,
            item: widget.items[i],
            totalQty: totalQtyAll,
            countFmt: countFmt,
            positiveColor: positiveColor,
          ),
      ],
    );
  }

  void Function(ChartPointDetails)? _handleSliceTap(
    List<ReportChartSlice<TopItemEntry>> slices,
  ) {
    final cb = widget.onItemTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < slices.length) {
        final slice = slices[idx];
        if (!slice.isOthers && slice.source != null) {
          cb(slice.source!);
        }
      }
    };
  }

  void Function(ChartPointDetails)? _handleBarTap(List<TopItemEntry> list) {
    final cb = widget.onItemTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        cb(list[idx]);
      }
    };
  }

  Widget _buildItemRankCard(
    BuildContext context, {
    required int rank,
    required TopItemEntry item,
    required int totalQty,
    required NumberFormat countFmt,
    required Color positiveColor,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ratio = totalQty > 0
        ? (item.totalQuantity / totalQty).clamp(0.0, 1.0)
        : 0.0;
    final revFormatted = core.CurrencyFormatter.format(
      value: item.totalRevenue,
    );
    final profitFormatted = core.CurrencyFormatter.format(value: item.profit);
    final marginPct = item.totalRevenue > 0
        ? (item.profit / item.totalRevenue * 100).toStringAsFixed(1)
        : '0.0';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onItemTap != null ? () => widget.onItemTap!(item) : null,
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '#$rank',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.itemName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageMenuSoldQty,
                      'Sold: ${countFmt.format(item.totalQuantity)}',
                      params: {'qty': countFmt.format(item.totalQuantity)},
                    ),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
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
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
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
                      'Profit: $profitFormatted ($marginPct%)',
                      params: {'profit': profitFormatted, 'pct': marginPct},
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: item.profit >= 0 ? positiveColor : scheme.error,
                      fontWeight: FontWeight.w600,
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
