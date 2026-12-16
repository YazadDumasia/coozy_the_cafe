import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/daily_sales_entry.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_empty_view.dart';

class SalesLineChart extends StatelessWidget {
  const SalesLineChart({super.key, required this.entries, this.onEntryTap});
  final List<DailySalesEntry> entries;
  final ValueChanged<DailySalesEntry>? onEntryTap;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const ReportEmptyView();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final axisLabelStyle = theme.textTheme.labelSmall?.copyWith(
      color: scheme.onSurface,
    );
    final ordered = entries.reversed.toList();

    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      legend: const Legend(isVisible: true, position: LegendPosition.bottom),
      primaryXAxis: CategoryAxis(
        labelStyle: axisLabelStyle,
        majorGridLines: const MajorGridLines(width: 0),
        maximumLabelWidth: 120,
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        labelStyle: axisLabelStyle,
        numberFormat: NumberFormat.compactCurrency(
          symbol: core.CurrencyFormatter.activeSymbol,
        ),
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
      series: <CartesianSeries>[
        SplineAreaSeries<DailySalesEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartNetSales,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Net Sales',
          dataSource: ordered,
          xValueMapper: (DailySalesEntry e, _) =>
              ReportDateUtils.formatChartLabel(
                period: e.saleDate,
                format: SalesPeriodFormat.daily,
              ),
          yValueMapper: (DailySalesEntry e, _) => e.netTotal,
          onPointTap: onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < ordered.length) {
                    onEntryTap!(ordered[idx]);
                  }
                },
          color: scheme.primary.withValues(alpha: 0.3),
          borderColor: scheme.primary,
          borderWidth: 2,
          markerSettings: MarkerSettings(
            isVisible: ordered.length <= 45,
            color: scheme.primary,
            borderColor: scheme.primary,
          ),
        ),
        SplineSeries<DailySalesEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartProfit,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Profit',
          dataSource: ordered,
          xValueMapper: (DailySalesEntry e, _) =>
              ReportDateUtils.formatChartLabel(
                period: e.saleDate,
                format: SalesPeriodFormat.daily,
              ),
          yValueMapper: (DailySalesEntry e, _) => e.dailyProfit,
          onPointTap: onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < ordered.length) {
                    onEntryTap!(ordered[idx]);
                  }
                },
          color: positiveColor,
          width: 2,
          markerSettings: MarkerSettings(
            isVisible: ordered.length <= 45,
            color: positiveColor,
            borderColor: positiveColor,
          ),
        ),
      ],
    );
  }
}
