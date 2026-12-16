import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/reports/presentation/utils/report_theme_colors.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'report_empty_view.dart';
import '../../../../domain/entities/inventory_stock_entry.dart';

class InventoryStockBarChart extends StatelessWidget {
  const InventoryStockBarChart({
    super.key,
    required this.entries,
    this.onEntryTap,
  });
  final List<InventoryStockEntry> entries;
  final ValueChanged<InventoryStockEntry>? onEntryTap;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.inventory_2_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyInventoryTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Inventory Items Found',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyInventorySubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No inventory items are currently tracked in the database.',
      );
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stockFormat = NumberFormat('#,##0.##');
    // Take top 15 items by lowest stock to highlight items needing restock
    final display = entries.take(15).toList();
    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      margin: const EdgeInsets.fromLTRB(12, 16, 16, 16),
      primaryXAxis: CategoryAxis(
        labelStyle: theme.textTheme.labelSmall?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
        majorGridLines: const MajorGridLines(width: 0),
        labelRotation: -30,
        maximumLabelWidth: 140,
        labelIntersectAction: AxisLabelIntersectAction.none,
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        labelStyle: theme.textTheme.labelSmall?.copyWith(
          color: scheme.onSurface,
        ),
        numberFormat: stockFormat,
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
        zoomMode: ZoomMode.x,
      ),
      series: <CartesianSeries>[
        ColumnSeries<InventoryStockEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartCurrentStock,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Current Stock',
          dataSource: display,
          xValueMapper: (InventoryStockEntry e, _) => e.name,
          yValueMapper: (InventoryStockEntry e, _) => e.currentStock,
          onPointTap: onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < display.length) {
                    onEntryTap!(display[idx]);
                  }
                },
          dataLabelMapper: (InventoryStockEntry e, _) =>
              stockFormat.format(e.currentStock),
          pointColorMapper: (InventoryStockEntry e, _) => e.isOutOfStock
              ? scheme.error
              : (e.isLowStock
                    ? ReportThemeColors.warning(context)
                    : scheme.primary),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          dataLabelSettings: DataLabelSettings(
            isVisible: true,
            labelAlignment: ChartDataLabelAlignment.top,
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
