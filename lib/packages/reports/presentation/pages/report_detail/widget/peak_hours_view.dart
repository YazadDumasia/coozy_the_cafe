import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/peak_hour_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class PeakHoursView extends StatefulWidget {
  const PeakHoursView({super.key, required this.entries, this.onHourTap});

  final List<PeakHourEntry> entries;
  final ValueChanged<PeakHourEntry>? onHourTap;

  @override
  State<PeakHoursView> createState() => _PeakHoursViewState();
}

class _PeakHoursViewState extends State<PeakHoursView> {
  late final ValueNotifier<bool> _comboAsAreaNotifier;
  late final ValueNotifier<bool> _aovAsBarNotifier;

  @override
  void initState() {
    super.initState();
    _comboAsAreaNotifier = ValueNotifier<bool>(false);
    _aovAsBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _comboAsAreaNotifier.dispose();
    _aovAsBarNotifier.dispose();
    super.dispose();
  }

  String _formatHour(int hour) {
    final h = hour % 24;
    final suffix = h >= 12 ? 'PM' : 'AM';
    final display = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$display:00 $suffix';
  }

  String _shortHour(int hour) {
    final h = hour % 24;
    final suffix = h >= 12 ? 'PM' : 'AM';
    final display = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$display $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.schedule_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyPeakHoursTitle,
          'No Peak Hours Data',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyPeakHoursSubtitle,
          'No orders match the selected date range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final warningColor = ReportThemeColors.warning(context);
    final infoColor = ReportThemeColors.info(context);

    final maxOrders = entries.fold<int>(
      1,
      (max, e) => e.orderCount > max ? e.orderCount : max,
    );
    final busiest = entries.reduce(
      (a, b) => a.orderCount >= b.orderCount ? a : b,
    );
    final totalOrders = entries.fold<int>(0, (s, e) => s + e.orderCount);
    final totalRevenue = entries.fold<double>(
      0.0,
      (s, e) => s + e.totalRevenue,
    );
    final overallAov = totalOrders > 0 ? totalRevenue / totalOrders : 0.0;
    final peakCutoff = (maxOrders * 0.75).ceil();

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageBusiestHour,
                'Busiest Hour: ${_formatHour(busiest.hour)}',
                params: {'hour': _formatHour(busiest.hour)},
              ),
              value: _formatHour(busiest.hour),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageOrdersRevenuePair,
                '${countFormat.format(busiest.orderCount)} orders, ${core.CurrencyFormatter.format(value: busiest.totalRevenue)} revenue',
                params: {
                  'count': countFormat.format(busiest.orderCount),
                  'amount': core.CurrencyFormatter.format(
                    value: busiest.totalRevenue,
                  ),
                },
              ),
              icon: Icons.schedule_rounded,
              accentColor: warningColor,
              onTap: widget.onHourTap != null
                  ? () => widget.onHourTap!(busiest)
                  : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePeakTotalOrders,
                'Total Orders',
              ),
              value: countFormat.format(totalOrders),
              icon: Icons.receipt_long_rounded,
              accentColor: colorScheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageChartRevenue,
                'Revenue',
              ),
              value: core.CurrencyFormatter.format(value: totalRevenue),
              icon: Icons.payments_rounded,
              accentColor: infoColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAvgOrderValue,
                'Avg Order Value',
              ),
              value: core.CurrencyFormatter.format(value: overallAov),
              icon: Icons.analytics_rounded,
              accentColor: ReportThemeColors.accentTeal(context),
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _comboAsAreaNotifier,
              builder: (context, asArea, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPagePeakComboTitle,
                    'Hourly Orders & Revenue Curve',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPagePeakComboSubtitle,
                    'Highlighted peak rush hours with revenue trend',
                  ),
                  icon: Icons.access_time_filled_rounded,
                  accentColor: warningColor,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: asArea
                          ? Icons.bar_chart_rounded
                          : Icons.show_chart_rounded,
                      tooltip: asArea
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
                      onPressed: () => _comboAsAreaNotifier.value = !asArea,
                    ),
                  ],
                  child: SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    legend: ReportChartHelpers.bottomLegend(context),
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      labelRotation: -40,
                    ),
                    primaryYAxis: NumericAxis(
                      minimum: 0,
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      numberFormat: countFormat,
                    ),
                    axes: <ChartAxis>[
                      NumericAxis(
                        name: 'revAxis',
                        opposedPosition: true,
                        minimum: 0,
                        axisLine: const AxisLine(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        majorGridLines: const MajorGridLines(width: 0),
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        numberFormat:
                            ReportChartHelpers.compactCurrencyFormat(),
                      ),
                    ],
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                    series: asArea
                        ? <CartesianSeries>[
                            SplineAreaSeries<PeakHourEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnOrders,
                                'Orders',
                              ),
                              dataSource: entries,
                              xValueMapper: (e, _) => _shortHour(e.hour),
                              yValueMapper: (e, _) => e.orderCount,
                              onPointTap: _handleTap(entries),
                              color: colorScheme.primary.withValues(
                                alpha: 0.16,
                              ),
                              borderColor: colorScheme.primary,
                              borderWidth: 2,
                              animationDuration: 0,
                            ),
                            SplineSeries<PeakHourEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartRevenue,
                                'Revenue',
                              ),
                              yAxisName: 'revAxis',
                              dataSource: entries,
                              xValueMapper: (e, _) => _shortHour(e.hour),
                              yValueMapper: (e, _) => e.totalRevenue,
                              onPointTap: _handleTap(entries),
                              color: infoColor,
                              width: 2.2,
                              animationDuration: 0,
                            ),
                          ]
                        : <CartesianSeries>[
                            ColumnSeries<PeakHourEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnOrders,
                                'Orders',
                              ),
                              dataSource: entries,
                              xValueMapper: (e, _) => _shortHour(e.hour),
                              yValueMapper: (e, _) => e.orderCount,
                              onPointTap: _handleTap(entries),
                              pointColorMapper: (e, _) =>
                                  e.orderCount >= peakCutoff
                                  ? warningColor
                                  : colorScheme.primary.withValues(alpha: 0.72),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
                              ),
                              animationDuration: 0,
                            ),
                            SplineSeries<PeakHourEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartRevenue,
                                'Revenue',
                              ),
                              yAxisName: 'revAxis',
                              dataSource: entries,
                              xValueMapper: (e, _) => _shortHour(e.hour),
                              yValueMapper: (e, _) => e.totalRevenue,
                              onPointTap: _handleTap(entries),
                              color: infoColor,
                              width: 2.2,
                              markerSettings: const MarkerSettings(
                                isVisible: true,
                                width: 5,
                                height: 5,
                              ),
                              animationDuration: 0,
                            ),
                          ],
                  ),
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _aovAsBarNotifier,
              builder: (context, asBar, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPagePeakAovTitle,
                    'Hourly Average Order Value',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPagePeakAovSubtitle,
                    'Average ticket size across operating hours',
                  ),
                  icon: Icons.trending_up_rounded,
                  accentColor: ReportThemeColors.accentTeal(context),
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: asBar
                          ? Icons.show_chart_rounded
                          : Icons.bar_chart_rounded,
                      tooltip: asBar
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
                      onPressed: () => _aovAsBarNotifier.value = !asBar,
                    ),
                  ],
                  child: SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      labelRotation: -40,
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
                    zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                    series: asBar
                        ? <CartesianSeries>[
                            ColumnSeries<PeakHourEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageAvgOrderValue,
                                'Avg Order Value',
                              ),
                              dataSource: entries,
                              xValueMapper: (e, _) => _shortHour(e.hour),
                              yValueMapper: (e, _) => e.averageOrderValue,
                              onPointTap: _handleTap(entries),
                              color: ReportThemeColors.accentTeal(context),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
                              ),
                              animationDuration: 0,
                            ),
                          ]
                        : <CartesianSeries>[
                            SplineAreaSeries<PeakHourEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageAvgOrderValue,
                                'Avg Order Value',
                              ),
                              dataSource: entries,
                              xValueMapper: (e, _) => _shortHour(e.hour),
                              yValueMapper: (e, _) => e.averageOrderValue,
                              onPointTap: _handleTap(entries),
                              color: ReportThemeColors.accentTeal(context)
                                  .withValues(alpha: 0.16),
                              borderColor: ReportThemeColors.accentTeal(
                                context,
                              ),
                              borderWidth: 2,
                              markerSettings: const MarkerSettings(
                                isVisible: true,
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
        for (final entry in entries)
          _buildHourCard(
            context,
            entry,
            maxOrders,
            peakCutoff,
            warningColor,
            countFormat,
          ),
      ],
    );
  }

  void Function(ChartPointDetails)? _handleTap(List<PeakHourEntry> list) {
    final cb = widget.onHourTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        cb(list[idx]);
      }
    };
  }

  Widget _buildHourCard(
    BuildContext context,
    PeakHourEntry entry,
    int maxOrders,
    int peakCutoff,
    Color warningColor,
    NumberFormat countFormat,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ratio = entry.orderCount / maxOrders;
    final entryRevFormatted = core.CurrencyFormatter.format(
      value: entry.totalRevenue,
    );
    final isPeak = entry.orderCount >= peakCutoff;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onHourTap != null ? () => widget.onHourTap!(entry) : null,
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatHour(entry.hour),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageOrdersRevenueShort,
                          '${countFormat.format(entry.orderCount)} orders, $entryRevFormatted',
                          params: {
                            'count': countFormat.format(entry.orderCount),
                            'amount': entryRevFormatted,
                          },
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (widget.onHourTap != null) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  color: isPeak ? warningColor : colorScheme.primary,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
