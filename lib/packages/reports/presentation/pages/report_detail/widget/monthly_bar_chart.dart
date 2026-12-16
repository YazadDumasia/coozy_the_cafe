import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/monthly_sales_entry.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_empty_view.dart';

class MonthlyBarChart extends StatelessWidget {
  const MonthlyBarChart({super.key, required this.entries, this.onEntryTap});
  final List<MonthlySalesEntry> entries;
  final ValueChanged<MonthlySalesEntry>? onEntryTap;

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
    final dataLabelStyle = theme.textTheme.labelSmall?.copyWith(
      color: ReportThemeColors.chartDataLabel(context),
      fontWeight: FontWeight.bold,
    );
    final currencyCompact = NumberFormat.compactCurrency(
      symbol: core.CurrencyFormatter.activeSymbol,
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
      series: <CartesianSeries>[
        ColumnSeries<MonthlySalesEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartNetSales,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Net Sales',
          dataSource: ordered,
          xValueMapper: (MonthlySalesEntry e, _) =>
              ReportDateUtils.formatChartLabel(
                period: e.saleMonth,
                format: SalesPeriodFormat.monthly,
              ),
          yValueMapper: (MonthlySalesEntry e, _) => e.netTotal,
          onPointTap: onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < ordered.length) {
                    onEntryTap!(ordered[idx]);
                  }
                },
          dataLabelMapper: (MonthlySalesEntry e, _) =>
              currencyCompact.format(e.netTotal),
          color: scheme.primary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          dataLabelSettings: DataLabelSettings(
            isVisible: ordered.length <= 12,
            labelAlignment: ChartDataLabelAlignment.top,
            overflowMode: OverflowMode.none,
            margin: EdgeInsets.zero,
            textStyle: dataLabelStyle,
          ),
        ),
        ColumnSeries<MonthlySalesEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartProfit,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Profit',
          dataSource: ordered,
          xValueMapper: (MonthlySalesEntry e, _) =>
              ReportDateUtils.formatChartLabel(
                period: e.saleMonth,
                format: SalesPeriodFormat.monthly,
              ),
          yValueMapper: (MonthlySalesEntry e, _) => e.monthlyProfit,
          onPointTap: onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < ordered.length) {
                    onEntryTap!(ordered[idx]);
                  }
                },
          dataLabelMapper: (MonthlySalesEntry e, _) =>
              currencyCompact.format(e.monthlyProfit),
          color: positiveColor.withValues(alpha: 0.8),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          dataLabelSettings: DataLabelSettings(
            isVisible: ordered.length <= 12,
            labelAlignment: ChartDataLabelAlignment.top,
            overflowMode: OverflowMode.none,
            margin: EdgeInsets.zero,
            textStyle: dataLabelStyle,
          ),
        ),
      ],
    );
  }
}
