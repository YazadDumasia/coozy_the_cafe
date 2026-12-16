import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/reports/presentation/utils/report_theme_colors.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'report_empty_view.dart';
import '../../../../domain/entities/stock_adjustment_entry.dart';

class StockAdjustmentsBarChart extends StatefulWidget {
  const StockAdjustmentsBarChart({
    super.key,
    required this.entries,
    this.onItemTap,
  });
  final List<StockAdjustmentEntry> entries;
  final void Function(int? inventoryId, String itemName)? onItemTap;

  @override
  State<StockAdjustmentsBarChart> createState() =>
      _StockAdjustmentsBarChartState();
}

class _StockAdjustmentsBarChartState extends State<StockAdjustmentsBarChart> {
  List<_AggregatedAdjustment> _chartData = const [];
  Locale? _cachedLocale;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.maybeLocaleOf(context);
    if (!_initialized || _cachedLocale != locale) {
      _cachedLocale = locale;
      _initialized = true;
      _rebuildData();
    }
  }

  @override
  void didUpdateWidget(covariant StockAdjustmentsBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.entries, widget.entries)) {
      _rebuildData();
    }
  }

  void _rebuildData() {
    if (widget.entries.isEmpty) {
      _chartData = const [];
      return;
    }
    // Aggregate total additions and total deductions per inventory item
    final Map<String, _AggregatedAdjustment> itemMap = {};
    for (final e in widget.entries) {
      final name = e.inventoryName.isNotEmpty
          ? e.inventoryName
          : (context.tr(
                  shared.LocaleKeys.reportPageChartItemFallback,
                  track: shared.TrackConstants.reportPageTrack,
                  params: {'id': '${e.inventoryId ?? e.id}'},
                ) ??
                'Item #${e.inventoryId ?? e.id}');
      final current = itemMap.putIfAbsent(
        name,
        () => _AggregatedAdjustment(name: name, inventoryId: e.inventoryId),
      );
      if (e.isAddition) {
        current.addedQty += e.adjustedQty;
      } else {
        current.removedQty += e.adjustedQty;
      }
    }

    // Sort by largest net volume of adjustments and take top 15
    final display = itemMap.values.toList()
      ..sort(
        (a, b) =>
            (b.addedQty + b.removedQty).compareTo(a.addedQty + a.removedQty),
      );
    _chartData = display.take(15).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_chartData.isEmpty) {
      return ReportEmptyView(
        icon: Icons.tune_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyStockAdjustmentsTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Adjustments Recorded',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyStockAdjustmentsSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No manual inventory adjustments were logged for this range.',
      );
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final chartData = _chartData;

    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      margin: const EdgeInsets.fromLTRB(12, 16, 16, 16),
      legend: Legend(
        isVisible: true,
        position: LegendPosition.top,
        textStyle: theme.textTheme.bodySmall?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
      ),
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
        numberFormat: NumberFormat('#,##0.##'),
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
        ColumnSeries<_AggregatedAdjustment, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartAddedStock,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Added Stock',
          dataSource: chartData,
          xValueMapper: (_AggregatedAdjustment a, _) => a.name,
          yValueMapper: (_AggregatedAdjustment a, _) => a.addedQty,
          onPointTap: widget.onItemTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < chartData.length) {
                    final item = chartData[idx];
                    widget.onItemTap!(item.inventoryId, item.name);
                  }
                },
          dataLabelMapper: (_AggregatedAdjustment a, _) => a.addedQty > 0
              ? (a.addedQty == a.addedQty.toInt()
                    ? '${a.addedQty.toInt()}'
                    : '${a.addedQty}')
              : '',
          color: ReportThemeColors.positive(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
          dataLabelSettings: DataLabelSettings(
            isVisible: chartData.length <= 15,
            labelAlignment: ChartDataLabelAlignment.top,
            textStyle: theme.textTheme.labelSmall?.copyWith(
              color: ReportThemeColors.chartDataLabel(context),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ColumnSeries<_AggregatedAdjustment, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartRemovedWasteStock,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Removed / Waste Stock',
          dataSource: chartData,
          xValueMapper: (_AggregatedAdjustment a, _) => a.name,
          yValueMapper: (_AggregatedAdjustment a, _) => a.removedQty,
          onPointTap: widget.onItemTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < chartData.length) {
                    final item = chartData[idx];
                    widget.onItemTap!(item.inventoryId, item.name);
                  }
                },
          dataLabelMapper: (_AggregatedAdjustment a, _) => a.removedQty > 0
              ? (a.removedQty == a.removedQty.toInt()
                    ? '${a.removedQty.toInt()}'
                    : '${a.removedQty}')
              : '',
          color: ReportThemeColors.warning(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
          dataLabelSettings: DataLabelSettings(
            isVisible: chartData.length <= 15,
            labelAlignment: ChartDataLabelAlignment.top,
            textStyle: theme.textTheme.labelSmall?.copyWith(
              color: ReportThemeColors.chartDataLabel(context),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _AggregatedAdjustment {
  _AggregatedAdjustment({required this.name, this.inventoryId});

  final String name;
  final int? inventoryId;
  double addedQty = 0.0;
  double removedQty = 0.0;
}
