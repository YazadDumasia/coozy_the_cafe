import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/table_performance_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class TablePerformanceView extends StatefulWidget {
  const TablePerformanceView({
    super.key,
    required this.entries,
    this.onTableTap,
  });

  final List<TablePerformanceEntry> entries;
  final ValueChanged<TablePerformanceEntry>? onTableTap;

  @override
  State<TablePerformanceView> createState() => _TablePerformanceViewState();
}

class _TablePerformanceViewState extends State<TablePerformanceView> {
  late final ValueNotifier<bool> _barMetricAsOrdersNotifier;
  late final ValueNotifier<bool> _shareAsAvgCheckBarNotifier;

  @override
  void initState() {
    super.initState();
    _barMetricAsOrdersNotifier = ValueNotifier<bool>(false);
    _shareAsAvgCheckBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _barMetricAsOrdersNotifier.dispose();
    _shareAsAvgCheckBarNotifier.dispose();
    super.dispose();
  }

  String _formatTableName(
    BuildContext context,
    TablePerformanceEntry entry,
    NumberFormat countFormat,
  ) {
    if (entry.seatCount > 0) {
      return context.tr(
            shared.LocaleKeys.reportPageTableNameSeats,
            track: shared.TrackConstants.reportPageTrack,
            params: {
              'name': entry.tableName,
              'seats': countFormat.format(entry.seatCount),
            },
          ) ??
          '${entry.tableName} (${countFormat.format(entry.seatCount)} seats)';
    }
    return entry.tableName;
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.table_restaurant_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyTablePerfTitle,
          'No Table Data',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyTablePerfSubtitle,
          'No table orders match the selected date range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final palette = shared.AnalyticsChartPalette.colors(context);
    final positiveColor = ReportThemeColors.positive(context);
    final infoColor = ReportThemeColors.info(context);

    final sortedByRevenue = List<TablePerformanceEntry>.from(entries)
      ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));
    final topTable = sortedByRevenue.first;
    final maxRevenue = math.max(1.0, topTable.totalRevenue);
    final totalRevenue = entries.fold<double>(
      0.0,
      (s, e) => s + e.totalRevenue,
    );
    final totalOrders = entries.fold<int>(0, (s, e) => s + e.orderCount);
    final overallAvgCheck = totalOrders > 0 ? totalRevenue / totalOrders : 0.0;

    final topForBar = sortedByRevenue.take(10).toList().reversed.toList();
    final shareSlices =
        ReportChartHelpers.buildTopSlices<TablePerformanceEntry>(
          context: context,
          items: sortedByRevenue,
          labelOf: (e) => e.tableName,
          valueOf: (e) => e.totalRevenue,
          overallTotal: totalRevenue,
          topCount: 5,
        );

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageTableTopTable,
                'Top Table: ${topTable.tableName}',
                params: {'name': topTable.tableName},
              ),
              value: core.CurrencyFormatter.format(
                value: topTable.totalRevenue,
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageOrdersRevenuePair,
                '${countFormat.format(topTable.orderCount)} orders · ${core.CurrencyFormatter.format(value: topTable.totalRevenue)} revenue',
                params: {
                  'count': countFormat.format(topTable.orderCount),
                  'amount': core.CurrencyFormatter.format(
                    value: topTable.totalRevenue,
                  ),
                },
              ),
              icon: Icons.table_restaurant_rounded,
              accentColor: colorScheme.primary,
              onTap: widget.onTableTap != null
                  ? () => widget.onTableTap!(topTable)
                  : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageTableTotalRevenue,
                'Total Table Revenue',
              ),
              value: core.CurrencyFormatter.format(value: totalRevenue),
              icon: Icons.payments_rounded,
              accentColor: positiveColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageColumnOrders,
                'Orders',
              ),
              value: countFormat.format(totalOrders),
              icon: Icons.receipt_long_rounded,
              accentColor: infoColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageColumnAvgCheck,
                'Avg Check',
              ),
              value: core.CurrencyFormatter.format(value: overallAvgCheck),
              icon: Icons.analytics_rounded,
              accentColor: ReportThemeColors.accentTeal(context),
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _barMetricAsOrdersNotifier,
              builder: (context, byOrders, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageTablePerfBarTitle,
                    'Revenue by Table',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageTablePerfBarSubtitle,
                    'Top performing dining tables in period',
                  ),
                  icon: Icons.bar_chart_rounded,
                  accentColor: colorScheme.primary,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: byOrders
                          ? Icons.payments_rounded
                          : Icons.receipt_long_rounded,
                      tooltip: byOrders
                          ? ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToRevenue,
                              'Switch to Revenue',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToCount,
                              'Switch to Order Count',
                            ),
                      onPressed: () =>
                          _barMetricAsOrdersNotifier.value = !byOrders,
                    ),
                  ],
                  child: SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      maximumLabelWidth: 110,
                    ),
                    primaryYAxis: NumericAxis(
                      minimum: 0,
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      numberFormat: byOrders
                          ? NumberFormat.compact()
                          : ReportChartHelpers.compactCurrencyFormat(),
                    ),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    series: <CartesianSeries<TablePerformanceEntry, String>>[
                      BarSeries<TablePerformanceEntry, String>(
                        name: byOrders
                            ? ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnOrders,
                                'Orders',
                              )
                            : ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartRevenue,
                                'Revenue',
                              ),
                        dataSource: topForBar,
                        xValueMapper: (e, _) => e.tableName,
                        yValueMapper: (e, _) =>
                            byOrders ? e.orderCount : e.totalRevenue,
                        pointColorMapper: (_, i) => palette[i % palette.length],
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(6),
                        ),
                        onPointTap: widget.onTableTap == null
                            ? null
                            : (details) {
                                final idx = details.pointIndex;
                                if (idx != null &&
                                    idx >= 0 &&
                                    idx < topForBar.length) {
                                  widget.onTableTap!(topForBar[idx]);
                                }
                              },
                        animationDuration: 0,
                      ),
                    ],
                  ),
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _shareAsAvgCheckBarNotifier,
              builder: (context, asAvgBar, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageTablePerfShareTitle,
                    'Table Revenue Share',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageTablePerfShareSubtitle,
                    'Top 5 tables vs combined share of others',
                  ),
                  icon: asAvgBar
                      ? Icons.bar_chart_rounded
                      : Icons.donut_large_rounded,
                  accentColor: infoColor,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: asAvgBar
                          ? Icons.donut_large_rounded
                          : Icons.analytics_rounded,
                      tooltip: asAvgBar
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
                      onPressed: () =>
                          _shareAsAvgCheckBarNotifier.value = !asAvgBar,
                    ),
                  ],
                  child: asAvgBar
                      ? SfCartesianChart(
                          plotAreaBorderWidth: 0,
                          primaryXAxis: CategoryAxis(
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            majorGridLines: const MajorGridLines(width: 0),
                            labelRotation: -30,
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
                            numberFormat:
                                ReportChartHelpers.compactCurrencyFormat(),
                          ),
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          series:
                              <CartesianSeries<TablePerformanceEntry, String>>[
                                ColumnSeries<TablePerformanceEntry, String>(
                                  name: ReportChartHelpers.tr(
                                    context,
                                    shared.LocaleKeys.reportPageColumnAvgCheck,
                                    'Avg Check',
                                  ),
                                  dataSource: sortedByRevenue.take(8).toList(),
                                  xValueMapper: (e, _) => e.tableName,
                                  yValueMapper: (e, _) => e.avgOrderValue,
                                  pointColorMapper: (_, i) =>
                                      palette[i % palette.length],
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                  onPointTap: widget.onTableTap == null
                                      ? null
                                      : (details) {
                                          final list = sortedByRevenue
                                              .take(8)
                                              .toList();
                                          final idx = details.pointIndex;
                                          if (idx != null &&
                                              idx >= 0 &&
                                              idx < list.length) {
                                            widget.onTableTap!(list[idx]);
                                          }
                                        },
                                  animationDuration: 0,
                                ),
                              ],
                        )
                      : SfCircularChart(
                          legend: ReportChartHelpers.pieLegend(context),
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          series:
                              <
                                CircularSeries<
                                  ReportChartSlice<TablePerformanceEntry>,
                                  String
                                >
                              >[
                                DoughnutSeries<
                                  ReportChartSlice<TablePerformanceEntry>,
                                  String
                                >(
                                  dataSource: shareSlices,
                                  xValueMapper: (s, _) => s.label,
                                  yValueMapper: (s, _) => s.value,
                                  pointColorMapper: (_, i) =>
                                      palette[i % palette.length],
                                  innerRadius: '55%',
                                  dataLabelMapper: (s, _) =>
                                      ReportChartHelpers.formatSharePct(
                                        s.value,
                                        totalRevenue,
                                      ),
                                  dataLabelSettings: DataLabelSettings(
                                    isVisible: true,
                                    labelPosition:
                                        ChartDataLabelPosition.outside,
                                    textStyle: theme.textTheme.labelSmall,
                                  ),
                                  onPointTap: widget.onTableTap == null
                                      ? null
                                      : (details) {
                                          final idx = details.pointIndex;
                                          if (idx != null &&
                                              idx >= 0 &&
                                              idx < shareSlices.length) {
                                            final src = shareSlices[idx].source;
                                            if (src != null) {
                                              widget.onTableTap!(src);
                                            }
                                          }
                                        },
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
        ...sortedByRevenue.map((entry) {
          final ratio = (entry.totalRevenue / maxRevenue).clamp(0.0, 1.0);
          final displayName = _formatTableName(context, entry, countFormat);
          final avgCheckFormatted = core.CurrencyFormatter.format(
            value: entry.avgOrderValue,
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: widget.onTableTap != null
                  ? () => widget.onTableTap!(entry)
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
                            displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          core.CurrencyFormatter.format(
                            value: entry.totalRevenue,
                          ),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (widget.onTableTap != null) ...[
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
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageCustomerOrdersCount,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {
                                  'count': countFormat.format(entry.orderCount),
                                },
                              ) ??
                              'Orders: ${countFormat.format(entry.orderCount)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageTableAvgCheck,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'amount': avgCheckFormatted},
                              ) ??
                              'Avg Check: $avgCheckFormatted',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
