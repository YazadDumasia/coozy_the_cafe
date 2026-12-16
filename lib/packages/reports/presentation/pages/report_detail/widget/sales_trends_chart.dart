import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_empty_view.dart';

class SalesTrendsChart extends StatefulWidget {
  const SalesTrendsChart({
    super.key,
    required this.entries,
    required this.format,
    this.onEntryTap,
  });

  final List<SalesTrendEntry> entries;
  final SalesPeriodFormat format;
  final ValueChanged<SalesTrendEntry>? onEntryTap;

  @override
  State<SalesTrendsChart> createState() => _SalesTrendsChartState();
}

class _SalesTrendsChartState extends State<SalesTrendsChart> {
  late final ValueNotifier<bool> _isBarChartNotifier;

  @override
  void initState() {
    super.initState();
    _isBarChartNotifier = ValueNotifier<bool>(
      widget.format != SalesPeriodFormat.daily,
    );
  }

  @override
  void didUpdateWidget(covariant SalesTrendsChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.format != widget.format) {
      _isBarChartNotifier.value = widget.format != SalesPeriodFormat.daily;
    }
  }

  @override
  void dispose() {
    _isBarChartNotifier.dispose();
    super.dispose();
  }

  String _formatLabel(SalesTrendEntry entry, SalesPeriodFormat format) {
    return ReportDateUtils.formatChartLabel(
      period: entry.period,
      format: format,
      startDate: entry.startDate,
      endDate: entry.endDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (widget.entries.isEmpty) {
      return const ReportEmptyView();
    }

    final positiveColor = ReportThemeColors.positive(context);
    final labelColor = ReportThemeColors.chartDataLabel(context);
    final axisLabelStyle = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurface,
    );
    final dataLabelStyle = theme.textTheme.labelSmall?.copyWith(
      color: labelColor,
      fontWeight: FontWeight.bold,
    );
    final currencyCompact = NumberFormat.compactCurrency(
      symbol: core.CurrencyFormatter.activeSymbol,
    );

    final ordered = widget.entries.reversed.toList();

    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 4),
            child: ValueListenableBuilder<bool>(
              valueListenable: _isBarChartNotifier,
              builder: (context, isBar, _) {
                return IconButton.outlined(
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  tooltip: isBar
                      ? (context.tr(
                              shared.LocaleKeys.reportPageChartSwitchToLine,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Switch to Line Chart')
                      : (context.tr(
                              shared.LocaleKeys.reportPageChartSwitchToBar,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Switch to Bar Chart'),
                  icon: Icon(
                    isBar ? Icons.show_chart_rounded : Icons.bar_chart_rounded,
                  ),
                  onPressed: () => _isBarChartNotifier.value = !isBar,
                );
              },
            ),
          ),
        ),
        Expanded(
          child: ValueListenableBuilder<bool>(
            valueListenable: _isBarChartNotifier,
            builder: (context, isBar, _) {
              return SfCartesianChart(
                plotAreaBorderWidth: 0,
                legend: const Legend(
                  isVisible: true,
                  position: LegendPosition.bottom,
                ),
                primaryXAxis: CategoryAxis(
                  labelStyle: axisLabelStyle,
                  majorGridLines: const MajorGridLines(width: 0),
                  labelRotation: ordered.length > 8 ? -45 : 0,
                  maximumLabelWidth: 120,
                ),
                primaryYAxis: NumericAxis(
                  minimum: 0,
                  labelStyle: axisLabelStyle,
                  numberFormat: currencyCompact,
                ),
                tooltipBehavior: TooltipBehavior(enable: true),
                zoomPanBehavior: ZoomPanBehavior(
                  enablePinching: true,
                  enablePanning: true,
                  enableDoubleTapZooming: true,
                  enableMouseWheelZooming: true,
                  enableSelectionZooming: true,
                  zoomMode: ZoomMode.x,
                ),
                series: isBar
                    ? <CartesianSeries>[
                        ColumnSeries<SalesTrendEntry, String>(
                          name:
                              context.tr(
                                shared.LocaleKeys.reportPageChartNetSales,
                                track: shared.TrackConstants.reportPageTrack,
                              ) ??
                              'Net Sales',
                          dataSource: ordered,
                          xValueMapper: (SalesTrendEntry e, _) =>
                              _formatLabel(e, widget.format),
                          yValueMapper: (SalesTrendEntry e, _) => e.netTotal,
                          onPointTap: widget.onEntryTap == null
                              ? null
                              : (details) {
                                  final idx = details.pointIndex;
                                  if (idx != null &&
                                      idx >= 0 &&
                                      idx < ordered.length) {
                                    widget.onEntryTap!(ordered[idx]);
                                  }
                                },
                          dataLabelMapper: (SalesTrendEntry e, _) =>
                              currencyCompact.format(e.netTotal),
                          color: scheme.primary,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                          dataLabelSettings: DataLabelSettings(
                            isVisible: ordered.length <= 12,
                            labelAlignment: ChartDataLabelAlignment.top,
                            overflowMode: OverflowMode.none,
                            textStyle: dataLabelStyle,
                          ),
                        ),
                        ColumnSeries<SalesTrendEntry, String>(
                          name:
                              context.tr(
                                shared.LocaleKeys.reportPageChartProfit,
                                track: shared.TrackConstants.reportPageTrack,
                              ) ??
                              'Profit',
                          dataSource: ordered,
                          xValueMapper: (SalesTrendEntry e, _) =>
                              _formatLabel(e, widget.format),
                          yValueMapper: (SalesTrendEntry e, _) => e.totalProfit,
                          onPointTap: widget.onEntryTap == null
                              ? null
                              : (details) {
                                  final idx = details.pointIndex;
                                  if (idx != null &&
                                      idx >= 0 &&
                                      idx < ordered.length) {
                                    widget.onEntryTap!(ordered[idx]);
                                  }
                                },
                          dataLabelMapper: (SalesTrendEntry e, _) =>
                              currencyCompact.format(e.totalProfit),
                          color: positiveColor.withValues(alpha: 0.85),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                          dataLabelSettings: DataLabelSettings(
                            isVisible: ordered.length <= 12,
                            labelAlignment: ChartDataLabelAlignment.top,
                            overflowMode: OverflowMode.none,
                            textStyle: dataLabelStyle,
                          ),
                        ),
                      ]
                    : <CartesianSeries>[
                        SplineAreaSeries<SalesTrendEntry, String>(
                          name:
                              context.tr(
                                shared.LocaleKeys.reportPageChartNetSales,
                                track: shared.TrackConstants.reportPageTrack,
                              ) ??
                              'Net Sales',
                          dataSource: ordered,
                          xValueMapper: (SalesTrendEntry e, _) =>
                              _formatLabel(e, widget.format),
                          yValueMapper: (SalesTrendEntry e, _) => e.netTotal,
                          onPointTap: widget.onEntryTap == null
                              ? null
                              : (details) {
                                  final idx = details.pointIndex;
                                  if (idx != null &&
                                      idx >= 0 &&
                                      idx < ordered.length) {
                                    widget.onEntryTap!(ordered[idx]);
                                  }
                                },
                          color: scheme.primary.withValues(alpha: 0.25),
                          borderColor: scheme.primary,
                          borderWidth: 2,
                          markerSettings: MarkerSettings(
                            isVisible: ordered.length <= 45,
                            color: scheme.primary,
                            borderColor: scheme.primary,
                            width: 6,
                            height: 6,
                          ),
                        ),
                        SplineSeries<SalesTrendEntry, String>(
                          name:
                              context.tr(
                                shared.LocaleKeys.reportPageChartProfit,
                                track: shared.TrackConstants.reportPageTrack,
                              ) ??
                              'Profit',
                          dataSource: ordered,
                          xValueMapper: (SalesTrendEntry e, _) =>
                              _formatLabel(e, widget.format),
                          yValueMapper: (SalesTrendEntry e, _) => e.totalProfit,
                          onPointTap: widget.onEntryTap == null
                              ? null
                              : (details) {
                                  final idx = details.pointIndex;
                                  if (idx != null &&
                                      idx >= 0 &&
                                      idx < ordered.length) {
                                    widget.onEntryTap!(ordered[idx]);
                                  }
                                },
                          color: positiveColor,
                          width: 2,
                          markerSettings: MarkerSettings(
                            isVisible: ordered.length <= 45,
                            color: positiveColor,
                            borderColor: positiveColor,
                            width: 6,
                            height: 6,
                          ),
                        ),
                      ],
              );
            },
          ),
        ),
      ],
    );
  }
}
