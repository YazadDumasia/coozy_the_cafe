import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/menu_item_sales_entry.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class MenuItemSalesView extends StatefulWidget {
  const MenuItemSalesView({
    super.key,
    required this.entries,
    this.format = SalesPeriodFormat.daily,
    this.onEntryTap,
  });

  final List<MenuItemSalesEntry> entries;
  final SalesPeriodFormat format;
  final ValueChanged<MenuItemSalesEntry>? onEntryTap;

  @override
  State<MenuItemSalesView> createState() => _MenuItemSalesViewState();
}

class _MenuItemSalesViewState extends State<MenuItemSalesView> {
  late final ValueNotifier<bool> _primaryToggleNotifier;
  late final ValueNotifier<bool> _secondaryToggleNotifier;
  late bool _isSingleItem;
  late List<MenuItemSalesEntry> _display;

  @override
  void initState() {
    super.initState();
    _primaryToggleNotifier = ValueNotifier<bool>(false);
    _secondaryToggleNotifier = ValueNotifier<bool>(false);
    _rebuildData();
  }

  @override
  void didUpdateWidget(covariant MenuItemSalesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.entries, widget.entries) ||
        oldWidget.format != widget.format) {
      _rebuildData();
    }
  }

  @override
  void dispose() {
    _primaryToggleNotifier.dispose();
    _secondaryToggleNotifier.dispose();
    super.dispose();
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
      _display = aggregated.values.toList()
        ..sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_display.isEmpty) {
      return const ReportEmptyView();
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final tealColor = ReportThemeColors.accentTeal(context);
    final countFmt = NumberFormat.decimalPattern();

    final totalUnits = _display.fold<int>(0, (s, e) => s + e.quantitySold);
    final totalRevenue = _display.fold<double>(
      0.0,
      (s, e) => s + e.totalAmount,
    );
    final totalProfit = _display.fold<double>(0.0, (s, e) => s + e.totalProfit);
    final overallMargin = totalRevenue > 0
        ? (totalProfit / totalRevenue) * 100
        : 0.0;

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageTopItemsTotalSold,
                'Total Units Sold',
              ),
              value: countFmt.format(totalUnits),
              icon: Icons.shopping_bag_rounded,
              accentColor: scheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageChartRevenue,
                'Revenue',
              ),
              value: core.CurrencyFormatter.format(value: totalRevenue),
              icon: Icons.payments_rounded,
              accentColor: ReportThemeColors.info(context),
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageChartProfit,
                'Profit',
              ),
              value: core.CurrencyFormatter.format(value: totalProfit),
              icon: Icons.trending_up_rounded,
              accentColor: totalProfit >= 0 ? positiveColor : scheme.error,
              valueColor: totalProfit >= 0 ? positiveColor : scheme.error,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSalesOverallMargin,
                'Overall Margin',
              ),
              value: '${overallMargin.toStringAsFixed(1)}%',
              icon: Icons.percent_rounded,
              accentColor: tealColor,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_isSingleItem)
          _buildSingleItemCharts(context, countFmt, tealColor)
        else
          _buildAllItemsCharts(context, countFmt, tealColor),
        const SizedBox(height: 16),
        for (final entry
            in (_isSingleItem ? _display.reversed.toList() : _display))
          _buildBreakdownCard(context, entry, countFmt, positiveColor),
      ],
    );
  }

  Widget _buildSingleItemCharts(
    BuildContext context,
    NumberFormat countFmt,
    Color tealColor,
  ) {
    final scheme = Theme.of(context).colorScheme;
    String periodLabel(MenuItemSalesEntry e) =>
        ReportDateUtils.formatChartLabel(
          period: e.period,
          format: widget.format,
          startDate: e.startDate,
          endDate: e.endDate,
        );

    return shared.ResponsiveChartGrid(
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: _primaryToggleNotifier,
          builder: (context, asLine, _) {
            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSalesTrendTitle,
                'Item Revenue & Profit Trend',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSalesTrendSubtitle,
                'Period-by-period sales and profit',
              ),
              icon: Icons.show_chart_rounded,
              accentColor: scheme.primary,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: asLine
                      ? Icons.bar_chart_rounded
                      : Icons.show_chart_rounded,
                  tooltip: asLine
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
                  onPressed: () => _primaryToggleNotifier.value = !asLine,
                ),
              ],
              child: SfCartesianChart(
                plotAreaBorderWidth: 0,
                legend: ReportChartHelpers.bottomLegend(context),
                primaryXAxis: CategoryAxis(
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  majorGridLines: const MajorGridLines(width: 0),
                  labelRotation: _display.length > 8 ? -35 : 0,
                ),
                primaryYAxis: NumericAxis(
                  minimum: 0,
                  axisLine: const AxisLine(width: 0),
                  majorTickLines: const MajorTickLines(size: 0),
                  majorGridLines: ReportChartHelpers.majorGridLines(context),
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                ),
                tooltipBehavior: ReportChartHelpers.tooltip(),
                zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                series: asLine
                    ? <CartesianSeries>[
                        AreaSeries<MenuItemSalesEntry, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartRevenue,
                            'Revenue',
                          ),
                          dataSource: _display,
                          xValueMapper: (e, _) => periodLabel(e),
                          yValueMapper: (e, _) => e.totalAmount,
                          onPointTap: _handleTap(_display),
                          color: scheme.primary.withValues(alpha: 0.16),
                          borderColor: scheme.primary,
                          borderWidth: 2,
                          animationDuration: 0,
                        ),
                        LineSeries<MenuItemSalesEntry, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartProfit,
                            'Profit',
                          ),
                          dataSource: _display,
                          xValueMapper: (e, _) => periodLabel(e),
                          yValueMapper: (e, _) => e.totalProfit,
                          onPointTap: _handleTap(_display),
                          color: tealColor,
                          width: 2,
                          animationDuration: 0,
                        ),
                      ]
                    : <CartesianSeries>[
                        ColumnSeries<MenuItemSalesEntry, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartRevenue,
                            'Revenue',
                          ),
                          dataSource: _display,
                          xValueMapper: (e, _) => periodLabel(e),
                          yValueMapper: (e, _) => e.totalAmount,
                          onPointTap: _handleTap(_display),
                          color: scheme.primary,
                          animationDuration: 0,
                        ),
                        ColumnSeries<MenuItemSalesEntry, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartProfit,
                            'Profit',
                          ),
                          dataSource: _display,
                          xValueMapper: (e, _) => periodLabel(e),
                          yValueMapper: (e, _) => e.totalProfit,
                          onPointTap: _handleTap(_display),
                          color: tealColor,
                          animationDuration: 0,
                        ),
                      ],
              ),
            );
          },
        ),
        ValueListenableBuilder<bool>(
          valueListenable: _secondaryToggleNotifier,
          builder: (context, asLine, _) {
            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSalesUnitsTitle,
                'Units Sold Trend',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSalesUnitsSubtitle,
                'Quantity sold per period',
              ),
              icon: Icons.bar_chart_rounded,
              accentColor: tealColor,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: asLine
                      ? Icons.bar_chart_rounded
                      : Icons.show_chart_rounded,
                  tooltip: asLine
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
                  onPressed: () => _secondaryToggleNotifier.value = !asLine,
                ),
              ],
              child: SfCartesianChart(
                plotAreaBorderWidth: 0,
                primaryXAxis: CategoryAxis(
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  majorGridLines: const MajorGridLines(width: 0),
                  labelRotation: _display.length > 8 ? -35 : 0,
                ),
                primaryYAxis: NumericAxis(
                  minimum: 0,
                  axisLine: const AxisLine(width: 0),
                  majorTickLines: const MajorTickLines(size: 0),
                  majorGridLines: ReportChartHelpers.majorGridLines(context),
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  numberFormat: countFmt,
                ),
                tooltipBehavior: ReportChartHelpers.tooltip(),
                zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                series: asLine
                    ? <CartesianSeries>[
                        LineSeries<MenuItemSalesEntry, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartQtySold,
                            'Qty Sold',
                          ),
                          dataSource: _display,
                          xValueMapper: (e, _) => periodLabel(e),
                          yValueMapper: (e, _) => e.quantitySold,
                          onPointTap: _handleTap(_display),
                          color: tealColor,
                          width: 2.2,
                          markerSettings: const MarkerSettings(isVisible: true),
                          animationDuration: 0,
                        ),
                      ]
                    : <CartesianSeries>[
                        ColumnSeries<MenuItemSalesEntry, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartQtySold,
                            'Qty Sold',
                          ),
                          dataSource: _display,
                          xValueMapper: (e, _) => periodLabel(e),
                          yValueMapper: (e, _) => e.quantitySold,
                          onPointTap: _handleTap(_display),
                          color: tealColor,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                          animationDuration: 0,
                        ),
                      ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAllItemsCharts(
    BuildContext context,
    NumberFormat countFmt,
    Color tealColor,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final top12 = _display.take(12).toList();

    return shared.ResponsiveChartGrid(
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: _primaryToggleNotifier,
          builder: (context, byQty, _) {
            final slices =
                ReportChartHelpers.buildTopSlices<MenuItemSalesEntry>(
                  context: context,
                  items: _display,
                  labelOf: (e) => e.itemName,
                  valueOf: (e) =>
                      byQty ? e.quantitySold.toDouble() : e.totalAmount,
                  topCount: 5,
                );
            final total = slices.fold<double>(0.0, (s, e) => s + e.value);

            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSalesTop5Title,
                'Top 5 Items Share',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSalesTop5Subtitle,
                'Top dishes across the selected range',
              ),
              icon: Icons.pie_chart_outline_rounded,
              accentColor: scheme.primary,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: Icons.swap_horiz_rounded,
                  tooltip: byQty
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToRevenue,
                          'Switch to Revenue',
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToQuantity,
                          'Switch to Quantity',
                        ),
                  isSelected: byQty,
                  onPressed: () => _primaryToggleNotifier.value = !byQty,
                ),
              ],
              child: slices.isEmpty
                  ? const ReportEmptyView()
                  : SfCircularChart(
                      palette: palette,
                      legend: ReportChartHelpers.pieLegend(context),
                      tooltipBehavior: ReportChartHelpers.tooltip(),
                      series: <CircularSeries>[
                        DoughnutSeries<
                          ReportChartSlice<MenuItemSalesEntry>,
                          String
                        >(
                          dataSource: slices,
                          xValueMapper: (s, _) => s.label,
                          yValueMapper: (s, _) => s.value,
                          onPointTap: (d) {
                            final idx = d.pointIndex;
                            if (idx != null &&
                                idx >= 0 &&
                                idx < slices.length) {
                              final s = slices[idx];
                              if (!s.isOthers &&
                                  s.source != null &&
                                  widget.onEntryTap != null) {
                                widget.onEntryTap!(s.source!);
                              }
                            }
                          },
                          dataLabelMapper: (s, _) =>
                              ReportChartHelpers.formatSharePct(s.value, total),
                          dataLabelSettings: DataLabelSettings(
                            isVisible: true,
                            labelPosition: ChartDataLabelPosition.outside,
                            textStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                          ),
                          innerRadius: '56%',
                          animationDuration: 0,
                        ),
                      ],
                    ),
            );
          },
        ),
        ValueListenableBuilder<bool>(
          valueListenable: _secondaryToggleNotifier,
          builder: (context, showMargin, _) {
            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSalesCompareTitle,
                'Top Items Revenue vs Profit',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMenuSalesCompareSubtitle,
                'Compare top 12 menu items revenue, profit, and margin %',
              ),
              icon: Icons.bar_chart_rounded,
              accentColor: tealColor,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: Icons.percent_rounded,
                  tooltip: showMargin
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToRevenue,
                          'Switch to Revenue',
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToMargin,
                          'Switch to Margin %',
                        ),
                  isSelected: showMargin,
                  onPressed: () => _secondaryToggleNotifier.value = !showMargin,
                ),
              ],
              child: showMargin
                  ? SfCartesianChart(
                      plotAreaBorderWidth: 0,
                      primaryXAxis: CategoryAxis(
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        majorGridLines: const MajorGridLines(width: 0),
                        maximumLabelWidth: 130,
                      ),
                      primaryYAxis: NumericAxis(
                        axisLine: const AxisLine(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        majorGridLines: ReportChartHelpers.majorGridLines(
                          context,
                        ),
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        labelFormat: '{value}%',
                      ),
                      tooltipBehavior: ReportChartHelpers.tooltip(),
                      zoomPanBehavior: ReportChartHelpers.yZoomPan(),
                      series: <CartesianSeries>[
                        BarSeries<MenuItemSalesEntry, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageMenuSalesMarginPct,
                            'Margin %',
                          ),
                          dataSource: top12.reversed.toList(),
                          xValueMapper: (e, _) => e.itemName,
                          yValueMapper: (e, _) => e.profitPercentage ?? 0.0,
                          onPointTap: _handleTap(top12.reversed.toList()),
                          color: tealColor,
                          borderRadius: const BorderRadius.horizontal(
                            right: Radius.circular(6),
                          ),
                          animationDuration: 0,
                        ),
                      ],
                    )
                  : SfCartesianChart(
                      plotAreaBorderWidth: 0,
                      legend: ReportChartHelpers.bottomLegend(context),
                      primaryXAxis: CategoryAxis(
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        majorGridLines: const MajorGridLines(width: 0),
                        labelRotation: -30,
                        maximumLabelWidth: 120,
                      ),
                      primaryYAxis: NumericAxis(
                        minimum: 0,
                        axisLine: const AxisLine(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        majorGridLines: ReportChartHelpers.majorGridLines(
                          context,
                        ),
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                        numberFormat:
                            ReportChartHelpers.compactCurrencyFormat(),
                      ),
                      tooltipBehavior: ReportChartHelpers.tooltip(),
                      zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                      series: <CartesianSeries>[
                        ColumnSeries<MenuItemSalesEntry, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartRevenue,
                            'Revenue',
                          ),
                          dataSource: top12,
                          xValueMapper: (e, _) => e.itemName,
                          yValueMapper: (e, _) => e.totalAmount,
                          onPointTap: _handleTap(top12),
                          color: scheme.primary,
                          animationDuration: 0,
                        ),
                        ColumnSeries<MenuItemSalesEntry, String>(
                          name: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageChartProfit,
                            'Profit',
                          ),
                          dataSource: top12,
                          xValueMapper: (e, _) => e.itemName,
                          yValueMapper: (e, _) => e.totalProfit,
                          onPointTap: _handleTap(top12),
                          color: tealColor,
                          animationDuration: 0,
                        ),
                      ],
                    ),
            );
          },
        ),
      ],
    );
  }

  void Function(ChartPointDetails)? _handleTap(List<MenuItemSalesEntry> list) {
    final cb = widget.onEntryTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        cb(list[idx]);
      }
    };
  }

  Widget _buildBreakdownCard(
    BuildContext context,
    MenuItemSalesEntry entry,
    NumberFormat countFmt,
    Color positiveColor,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = _isSingleItem
        ? ReportDateUtils.formatPeriod(
            period: entry.period,
            format: widget.format,
            startDate: entry.startDate,
            endDate: entry.endDate,
          )
        : entry.itemName;
    final revStr = core.CurrencyFormatter.format(value: entry.totalAmount);
    final profitStr = core.CurrencyFormatter.format(value: entry.totalProfit);
    final marginStr = (entry.profitPercentage ?? 0.0).toStringAsFixed(1);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onEntryTap != null
            ? () => widget.onEntryTap!(entry)
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    revStr,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (widget.onEntryTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageMenuSoldQty,
                      'Sold: ${countFmt.format(entry.quantitySold)}',
                      params: {'qty': countFmt.format(entry.quantitySold)},
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageMenuProfitMarginValue,
                      'Profit: $profitStr ($marginStr%)',
                      params: {'profit': profitStr, 'pct': marginStr},
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: entry.totalProfit >= 0
                          ? positiveColor
                          : scheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
