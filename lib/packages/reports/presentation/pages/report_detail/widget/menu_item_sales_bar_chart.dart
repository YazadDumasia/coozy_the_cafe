import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/reports/presentation/utils/report_theme_colors.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'report_empty_view.dart';
import '../../../../domain/entities/menu_item_sales_entry.dart';

import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';

class MenuItemSalesBarChart extends StatefulWidget {
  const MenuItemSalesBarChart({
    super.key,
    required this.entries,
    this.format = SalesPeriodFormat.daily,
    this.onEntryTap,
  });
  final List<MenuItemSalesEntry> entries;
  final SalesPeriodFormat format;
  final ValueChanged<MenuItemSalesEntry>? onEntryTap;

  @override
  State<MenuItemSalesBarChart> createState() => _MenuItemSalesBarChartState();
}

class _MenuItemSalesBarChartState extends State<MenuItemSalesBarChart> {
  late bool _isSingleItem;
  late List<MenuItemSalesEntry> _display;

  @override
  void initState() {
    super.initState();
    _rebuildData();
  }

  @override
  void didUpdateWidget(covariant MenuItemSalesBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.entries, widget.entries)) {
      _rebuildData();
    }
  }

  void _rebuildData() {
    if (widget.entries.isEmpty) {
      _isSingleItem = false;
      _display = const [];
      return;
    }

    final uniqueItems = widget.entries.map((e) => e.itemName).toSet();
    _isSingleItem = uniqueItems.length == 1;

    if (_isSingleItem) {
      _display = widget.entries.reversed.toList();
    } else {
      // Aggregate by item name across periods
      final Map<String, MenuItemSalesEntry> aggregated = {};
      for (final e in widget.entries) {
        final existing = aggregated[e.itemName];
        if (existing != null) {
          final newQty = existing.quantitySold + e.quantitySold;
          final newTotal = existing.totalAmount + e.totalAmount;
          final newCost = existing.totalCost + e.totalCost;
          final newProfit = newTotal - newCost;
          aggregated[e.itemName] = MenuItemSalesEntry(
            itemName: e.itemName,
            saleDate: e.saleDate,
            quantitySold: newQty,
            totalAmount: newTotal,
            totalCost: newCost,
            totalProfit: newProfit,
            profitPercentage: newTotal > 0 ? (newProfit / newTotal) * 100 : 0,
            period: e.period,
            startDate: e.startDate,
            endDate: e.endDate,
          );
        } else {
          aggregated[e.itemName] = e;
        }
      }

      final sortedItems = aggregated.values.toList()
        ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

      _display = sortedItems.take(12).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_display.isEmpty) {
      return const ReportEmptyView();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final display = _display;
    final isSingleItem = _isSingleItem;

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
        numberFormat: NumberFormat.compactCurrency(
          symbol: core.CurrencyFormatter.activeSymbol,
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
        zoomMode: ZoomMode.x,
      ),
      series: <CartesianSeries>[
        ColumnSeries<MenuItemSalesEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartRevenue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Revenue',
          dataSource: display,
          xValueMapper: (MenuItemSalesEntry e, _) => isSingleItem
              ? ReportDateUtils.formatChartLabel(
                  period: e.period,
                  format: widget.format,
                  startDate: e.startDate,
                  endDate: e.endDate,
                )
              : e.itemName,
          yValueMapper: (MenuItemSalesEntry e, _) => e.totalAmount,
          onPointTap: widget.onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < display.length) {
                    widget.onEntryTap!(display[idx]);
                  }
                },
          color: scheme.primary,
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
        ColumnSeries<MenuItemSalesEntry, String>(
          name:
              context.tr(
                shared.LocaleKeys.reportPageChartProfit,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Profit',
          dataSource: display,
          xValueMapper: (MenuItemSalesEntry e, _) => isSingleItem
              ? ReportDateUtils.formatChartLabel(
                  period: e.period,
                  format: widget.format,
                  startDate: e.startDate,
                  endDate: e.endDate,
                )
              : e.itemName,
          yValueMapper: (MenuItemSalesEntry e, _) => e.totalProfit,
          onPointTap: widget.onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < display.length) {
                    widget.onEntryTap!(display[idx]);
                  }
                },
          color: ReportThemeColors.accentTeal(context),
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
