import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/reports/presentation/utils/report_theme_colors.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'report_empty_view.dart';
import '../../../../domain/entities/purchase_summary_entry.dart';

class PurchaseSummaryBarChart extends StatefulWidget {
  const PurchaseSummaryBarChart({
    super.key,
    required this.entries,
    this.onEntryTap,
  });
  final List<PurchaseSummaryEntry> entries;
  final ValueChanged<PurchaseSummaryEntry>? onEntryTap;

  @override
  State<PurchaseSummaryBarChart> createState() =>
      _PurchaseSummaryBarChartState();
}

class _PurchaseSummaryBarChartState extends State<PurchaseSummaryBarChart> {
  late List<PurchaseSummaryEntry> _display;

  @override
  void initState() {
    super.initState();
    _rebuildData();
  }

  @override
  void didUpdateWidget(covariant PurchaseSummaryBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.entries, widget.entries)) {
      _rebuildData();
    }
  }

  void _rebuildData() {
    if (widget.entries.isEmpty) {
      _display = const [];
      return;
    }
    final Map<String, PurchaseSummaryEntry> aggregated = {};
    for (final e in widget.entries) {
      final existing = aggregated[e.itemName];
      if (existing != null) {
        aggregated[e.itemName] = PurchaseSummaryEntry(
          itemName: e.itemName,
          purchaseUnit: e.purchaseUnit,
          totalQty: existing.totalQty + e.totalQty,
          totalCost: existing.totalCost + e.totalCost,
          period: e.period,
          startDate: e.startDate,
          endDate: e.endDate,
        );
      } else {
        aggregated[e.itemName] = e;
      }
    }
    final sorted = aggregated.values.toList()
      ..sort((a, b) => b.totalCost.compareTo(a.totalCost));
    _display = sorted.take(12).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_display.isEmpty) {
      return ReportEmptyView(
        icon: Icons.shopping_bag_outlined,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyPurchasesTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Purchases Recorded',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyPurchasesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No purchase or procurement entries found for the selected date range.',
      );
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final display = _display;
    final compactCurrency = NumberFormat.compactCurrency(
      symbol: core.CurrencyFormatter.activeSymbol,
    );
    final qtyFormat = NumberFormat('#,##0.##');
    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      margin: const EdgeInsets.fromLTRB(12, 16, 16, 16),
      legend: Legend(
        isVisible: true,
        position: LegendPosition.bottom,
        textStyle: theme.textTheme.labelSmall?.copyWith(
          color: scheme.onSurface,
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
        numberFormat: compactCurrency,
        majorGridLines: MajorGridLines(
          color: scheme.outlineVariant.withValues(alpha: 0.4),
          dashArray: const <double>[4, 4],
        ),
      ),
      axes: <ChartAxis>[
        NumericAxis(
          name: 'qtyAxis',
          opposedPosition: true,
          minimum: 0,
          labelStyle: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurface,
          ),
          numberFormat: qtyFormat,
          majorGridLines: const MajorGridLines(width: 0),
        ),
      ],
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
        ColumnSeries<PurchaseSummaryEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartTotalSpent,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Total Spent',
          dataSource: display,
          xValueMapper: (PurchaseSummaryEntry e, _) => e.itemName,
          yValueMapper: (PurchaseSummaryEntry e, _) => e.totalCost,
          onPointTap: widget.onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < display.length) {
                    widget.onEntryTap!(display[idx]);
                  }
                },
          dataLabelMapper: (PurchaseSummaryEntry e, _) =>
              compactCurrency.format(e.totalCost).trim(),
          color: scheme.tertiary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          dataLabelSettings: DataLabelSettings(
            isVisible: display.length <= 12,
            labelAlignment: ChartDataLabelAlignment.top,
            textStyle: theme.textTheme.labelSmall?.copyWith(
              color: ReportThemeColors.chartDataLabel(context),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ColumnSeries<PurchaseSummaryEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartQtyBought,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Qty Bought',
          yAxisName: 'qtyAxis',
          dataSource: display,
          xValueMapper: (PurchaseSummaryEntry e, _) => e.itemName,
          yValueMapper: (PurchaseSummaryEntry e, _) => e.totalQty,
          onPointTap: widget.onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < display.length) {
                    widget.onEntryTap!(display[idx]);
                  }
                },
          dataLabelMapper: (PurchaseSummaryEntry e, _) =>
              e.totalQty == e.totalQty.toInt()
              ? '${e.totalQty.toInt()}'
              : '${e.totalQty}',
          color: scheme.primary.withValues(alpha: 0.7),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          dataLabelSettings: DataLabelSettings(
            isVisible: display.length <= 12,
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
