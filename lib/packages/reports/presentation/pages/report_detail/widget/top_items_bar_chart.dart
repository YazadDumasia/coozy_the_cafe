import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/top_item_entry.dart';
import 'report_empty_view.dart';

class TopItemsBarChart extends StatelessWidget {
  const TopItemsBarChart({super.key, required this.items, this.onItemTap});
  final List<TopItemEntry> items;
  final ValueChanged<TopItemEntry>? onItemTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const ReportEmptyView();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final display = items.take(10).toList().reversed.toList();
    final qtyFmt = NumberFormat.decimalPattern();

    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      margin: const EdgeInsets.fromLTRB(12, 16, 24, 16),
      primaryXAxis: CategoryAxis(
        labelStyle: theme.textTheme.labelSmall?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        majorGridLines: const MajorGridLines(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        axisLine: const AxisLine(width: 0),
        labelRotation: 0,
        maximumLabelWidth: 160,
        labelIntersectAction: AxisLabelIntersectAction.none,
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        labelStyle: theme.textTheme.labelSmall?.copyWith(
          color: scheme.onSurface,
        ),
        majorGridLines: MajorGridLines(
          color: scheme.outlineVariant.withValues(alpha: 0.4),
          dashArray: const <double>[4, 4],
        ),
      ),
      tooltipBehavior: TooltipBehavior(enable: true),
      zoomPanBehavior: ZoomPanBehavior(
        enablePinching: true,
        enablePanning: true,
        enableDoubleTapZooming: true,
        enableMouseWheelZooming: true,
        enableSelectionZooming: true,
        zoomMode: ZoomMode.y,
      ),
      series: <CartesianSeries>[
        BarSeries<TopItemEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartQtySold,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Qty Sold',
          dataSource: display,
          xValueMapper: (TopItemEntry e, _) => e.itemName,
          yValueMapper: (TopItemEntry e, _) => e.totalQuantity,
          onPointTap: onItemTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < display.length) {
                    onItemTap!(display[idx]);
                  }
                },
          dataLabelMapper: (TopItemEntry e, _) =>
              qtyFmt.format(e.totalQuantity),
          color: scheme.primary,
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(6),
          ),
          dataLabelSettings: DataLabelSettings(
            isVisible: true,
            labelAlignment: ChartDataLabelAlignment.outer,
            textStyle: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
