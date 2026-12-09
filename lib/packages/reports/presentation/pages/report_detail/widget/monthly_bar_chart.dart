import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'report_empty_view.dart';
import '../../../../domain/entities/monthly_sales_entry.dart';

class MonthlyBarChart extends StatelessWidget {
  const MonthlyBarChart({super.key, required this.entries});
  final List<MonthlySalesEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const ReportEmptyView();
    }
    final scheme = Theme.of(context).colorScheme;
    final ordered = entries.reversed.toList();
    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      legend: const Legend(isVisible: true, position: LegendPosition.bottom),
      primaryXAxis: CategoryAxis(
        labelStyle: TextStyle(color: scheme.onSurface, fontSize: 10),
        majorGridLines: const MajorGridLines(width: 0),
        maximumLabelWidth: 120,
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        labelStyle: TextStyle(color: scheme.onSurface, fontSize: 10),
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
          xValueMapper: (MonthlySalesEntry e, _) => e.saleMonth,
          yValueMapper: (MonthlySalesEntry e, _) => e.netTotal,
          color: scheme.primary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          dataLabelSettings: const DataLabelSettings(
            isVisible: true,
            labelAlignment: ChartDataLabelAlignment.top,
            overflowMode: OverflowMode.none,
            margin: EdgeInsets.zero,
            textStyle: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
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
          xValueMapper: (MonthlySalesEntry e, _) => e.saleMonth,
          yValueMapper: (MonthlySalesEntry e, _) => e.monthlyProfit,
          color: Colors.green.withValues(alpha: 0.8),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          dataLabelSettings: const DataLabelSettings(
            isVisible: true,
            labelAlignment: ChartDataLabelAlignment.top,
            overflowMode: OverflowMode.none,
            margin: EdgeInsets.zero,
            textStyle: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
