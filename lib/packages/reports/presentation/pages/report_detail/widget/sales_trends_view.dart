import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/daily_sales_entry.dart';
import '../../../../domain/entities/monthly_sales_entry.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class SalesTrendsView extends StatefulWidget {
  const SalesTrendsView({
    super.key,
    required this.entries,
    required this.format,
    this.onEntryTap,
  });

  factory SalesTrendsView.fromDaily({
    Key? key,
    required List<DailySalesEntry> entries,
    ValueChanged<SalesTrendEntry>? onEntryTap,
  }) {
    return SalesTrendsView(
      key: key,
      format: SalesPeriodFormat.daily,
      onEntryTap: onEntryTap,
      entries: entries
          .map(
            (e) => SalesTrendEntry(
              period: e.saleDate,
              totalInvoices: e.totalInvoices,
              totalSales: e.totalSales,
              totalTax: e.totalTax,
              totalDiscount: e.totalDiscount,
              netTotal: e.netTotal,
              totalCost: e.dailyCost,
              totalProfit: e.dailyProfit,
              profitPercentage: e.profitPercentage,
            ),
          )
          .toList(),
    );
  }

  factory SalesTrendsView.fromMonthly({
    Key? key,
    required List<MonthlySalesEntry> entries,
    ValueChanged<SalesTrendEntry>? onEntryTap,
  }) {
    return SalesTrendsView(
      key: key,
      format: SalesPeriodFormat.monthly,
      onEntryTap: onEntryTap,
      entries: entries
          .map(
            (e) => SalesTrendEntry(
              period: e.saleMonth,
              totalInvoices: e.totalInvoices,
              totalSales: e.totalSales,
              totalTax: e.totalTax,
              totalDiscount: e.totalDiscount,
              netTotal: e.netTotal,
              totalCost: e.monthlyCost,
              totalProfit: e.monthlyProfit,
              profitPercentage: e.profitPercentage,
            ),
          )
          .toList(),
    );
  }

  final List<SalesTrendEntry> entries;
  final SalesPeriodFormat format;
  final ValueChanged<SalesTrendEntry>? onEntryTap;

  @override
  State<SalesTrendsView> createState() => _SalesTrendsViewState();
}

class _SalesTrendsViewState extends State<SalesTrendsView> {
  late final ValueNotifier<bool> _isBarPrimaryNotifier;
  late final ValueNotifier<bool> _showDeductionsSecondaryNotifier;

  @override
  void initState() {
    super.initState();
    _isBarPrimaryNotifier = ValueNotifier<bool>(
      widget.format != SalesPeriodFormat.daily,
    );
    _showDeductionsSecondaryNotifier = ValueNotifier<bool>(false);
  }

  @override
  void didUpdateWidget(covariant SalesTrendsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.format != widget.format) {
      _isBarPrimaryNotifier.value = widget.format != SalesPeriodFormat.daily;
    }
  }

  @override
  void dispose() {
    _isBarPrimaryNotifier.dispose();
    _showDeductionsSecondaryNotifier.dispose();
    super.dispose();
  }

  String _formatLabel(SalesTrendEntry entry) =>
      ReportDateUtils.formatChartLabel(
        period: entry.period,
        format: widget.format,
        startDate: entry.startDate,
        endDate: entry.endDate,
      );

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) {
      return const ReportEmptyView();
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final infoColor = ReportThemeColors.info(context);
    final warningColor = ReportThemeColors.warning(context);
    final countFmt = NumberFormat.decimalPattern();
    final ordered = widget.entries.reversed.toList();

    final totalNet = ordered.fold<double>(0.0, (s, e) => s + e.netTotal);
    final totalGross = ordered.fold<double>(0.0, (s, e) => s + e.totalSales);
    final totalProfit = ordered.fold<double>(0.0, (s, e) => s + e.totalProfit);
    final totalDiscount = ordered.fold<double>(
      0.0,
      (s, e) => s + e.totalDiscount,
    );
    final totalInvoices = ordered.fold<int>(0, (s, e) => s + e.totalInvoices);
    final avgCheck = totalInvoices > 0 ? totalNet / totalInvoices : 0.0;
    final marginPct = totalNet > 0 ? (totalProfit / totalNet) * 100 : 0.0;

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageNetTotal,
                'Net Total',
              ),
              value: core.CurrencyFormatter.format(value: totalNet),
              icon: Icons.payments_rounded,
              accentColor: scheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageTotalProfit,
                'Total Profit',
              ),
              value: core.CurrencyFormatter.format(value: totalProfit),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageMarginBadge,
                '${marginPct.toStringAsFixed(1)}% margin',
                params: {'pct': marginPct.toStringAsFixed(1)},
              ),
              icon: Icons.trending_up_rounded,
              accentColor: totalProfit >= 0 ? positiveColor : scheme.error,
              valueColor: totalProfit >= 0 ? positiveColor : scheme.error,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageGrossSales,
                'Gross Sales',
              ),
              value: core.CurrencyFormatter.format(value: totalGross),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageDiscountRateValue,
                'Discount: ${core.CurrencyFormatter.format(value: totalDiscount)} (${totalGross > 0 ? (totalDiscount / totalGross * 100).toStringAsFixed(1) : '0.0'}%)',
                params: {
                  'amount': core.CurrencyFormatter.format(value: totalDiscount),
                  'rate': totalGross > 0
                      ? (totalDiscount / totalGross * 100).toStringAsFixed(1)
                      : '0.0',
                },
              ),
              icon: Icons.receipt_rounded,
              accentColor: infoColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageTotalInvoices,
                'Total Invoices',
              ),
              value: countFmt.format(totalInvoices),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageOrderAvgTicket,
                'Avg Ticket: ${core.CurrencyFormatter.format(value: avgCheck)}',
                params: {
                  'amount': core.CurrencyFormatter.format(value: avgCheck),
                },
              ),
              icon: Icons.receipt_long_rounded,
              accentColor: warningColor,
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _isBarPrimaryNotifier,
              builder: (context, isBar, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageSalesTrendChartTitle,
                    'Revenue & Profit Trend',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageSalesTrendChartSubtitle,
                    'Net sales and gross profit across selected periods',
                  ),
                  icon: Icons.show_chart_rounded,
                  accentColor: scheme.primary,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: isBar
                          ? Icons.show_chart_rounded
                          : Icons.bar_chart_rounded,
                      tooltip: isBar
                          ? ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToLine,
                              'Switch to Line Chart',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToBar,
                              'Switch to Bar Chart',
                            ),
                      onPressed: () => _isBarPrimaryNotifier.value = !isBar,
                    ),
                  ],
                  child: SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    legend: ReportChartHelpers.bottomLegend(context),
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      labelRotation: ordered.length > 8 ? -45 : 0,
                      maximumLabelWidth: 110,
                    ),
                    primaryYAxis: NumericAxis(
                      minimum: 0,
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                    ),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                    series: isBar
                        ? <CartesianSeries>[
                            ColumnSeries<SalesTrendEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartNetSales,
                                'Net Sales',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) => _formatLabel(e),
                              yValueMapper: (e, _) => e.netTotal,
                              onPointTap: _handlePointTap(ordered),
                              color: scheme.primary,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                              animationDuration: 0,
                            ),
                            ColumnSeries<SalesTrendEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartProfit,
                                'Profit',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) => _formatLabel(e),
                              yValueMapper: (e, _) => e.totalProfit,
                              onPointTap: _handlePointTap(ordered),
                              color: positiveColor.withValues(alpha: 0.85),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                              animationDuration: 0,
                            ),
                          ]
                        : <CartesianSeries>[
                            AreaSeries<SalesTrendEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartNetSales,
                                'Net Sales',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) => _formatLabel(e),
                              yValueMapper: (e, _) => e.netTotal,
                              onPointTap: _handlePointTap(ordered),
                              color: scheme.primary.withValues(alpha: 0.16),
                              borderColor: scheme.primary,
                              borderWidth: 2,
                              animationDuration: 0,
                              markerSettings: MarkerSettings(
                                isVisible: ordered.length <= 45,
                                shape: DataMarkerType.circle,
                                color: scheme.primary,
                                width: 6,
                                height: 6,
                              ),
                            ),
                            LineSeries<SalesTrendEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageChartProfit,
                                'Profit',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) => _formatLabel(e),
                              yValueMapper: (e, _) => e.totalProfit,
                              onPointTap: _handlePointTap(ordered),
                              color: positiveColor,
                              width: 2,
                              animationDuration: 0,
                              markerSettings: MarkerSettings(
                                isVisible: ordered.length <= 45,
                                shape: DataMarkerType.rectangle,
                                color: positiveColor,
                                width: 6,
                                height: 6,
                              ),
                            ),
                          ],
                  ),
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _showDeductionsSecondaryNotifier,
              builder: (context, showDeductions, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageSalesVolumeChartTitle,
                    'Order Volume & Avg Ticket',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageSalesVolumeChartSubtitle,
                    'Invoices count, average check, tax & discounts',
                  ),
                  icon: Icons.receipt_long_rounded,
                  accentColor: infoColor,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: showDeductions
                          ? Icons.receipt_long_rounded
                          : Icons.discount_rounded,
                      tooltip: showDeductions
                          ? ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToCount,
                              'Switch to Count',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToAmount,
                              'Switch to Revenue Amount',
                            ),
                      isSelected: showDeductions,
                      onPressed: () => _showDeductionsSecondaryNotifier.value =
                          !showDeductions,
                    ),
                  ],
                  child: showDeductions
                      ? SfCartesianChart(
                          plotAreaBorderWidth: 0,
                          legend: ReportChartHelpers.bottomLegend(context),
                          primaryXAxis: CategoryAxis(
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            majorGridLines: const MajorGridLines(width: 0),
                            labelRotation: ordered.length > 8 ? -45 : 0,
                            maximumLabelWidth: 110,
                          ),
                          primaryYAxis: NumericAxis(
                            minimum: 0,
                            axisLine: const AxisLine(width: 0),
                            majorTickLines: const MajorTickLines(size: 0),
                            majorGridLines: ReportChartHelpers.majorGridLines(
                              context,
                            ),
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            numberFormat:
                                ReportChartHelpers.compactCurrencyFormat(),
                          ),
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                          series: <CartesianSeries>[
                            ColumnSeries<SalesTrendEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnTax,
                                'Tax',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) => _formatLabel(e),
                              yValueMapper: (e, _) => e.totalTax,
                              onPointTap: _handlePointTap(ordered),
                              color: infoColor,
                              animationDuration: 0,
                            ),
                            ColumnSeries<SalesTrendEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageTotalDiscount,
                                'Discount',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) => _formatLabel(e),
                              yValueMapper: (e, _) => e.totalDiscount,
                              onPointTap: _handlePointTap(ordered),
                              color: warningColor,
                              animationDuration: 0,
                            ),
                          ],
                        )
                      : SfCartesianChart(
                          plotAreaBorderWidth: 0,
                          legend: ReportChartHelpers.bottomLegend(context),
                          primaryXAxis: CategoryAxis(
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            majorGridLines: const MajorGridLines(width: 0),
                            labelRotation: ordered.length > 8 ? -45 : 0,
                            maximumLabelWidth: 110,
                          ),
                          primaryYAxis: NumericAxis(
                            minimum: 0,
                            axisLine: const AxisLine(width: 0),
                            majorTickLines: const MajorTickLines(size: 0),
                            majorGridLines: ReportChartHelpers.majorGridLines(
                              context,
                            ),
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            numberFormat: countFmt,
                          ),
                          axes: <ChartAxis>[
                            NumericAxis(
                              name: 'aovAxis',
                              opposedPosition: true,
                              minimum: 0,
                              axisLine: const AxisLine(width: 0),
                              majorTickLines: const MajorTickLines(size: 0),
                              majorGridLines: const MajorGridLines(width: 0),
                              labelStyle: ReportChartHelpers.axisLabelStyle(
                                context,
                              ),
                              numberFormat:
                                  ReportChartHelpers.compactCurrencyFormat(),
                            ),
                          ],
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                          series: <CartesianSeries>[
                            ColumnSeries<SalesTrendEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnInvoices,
                                'Invoices',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) => _formatLabel(e),
                              yValueMapper: (e, _) => e.totalInvoices,
                              onPointTap: _handlePointTap(ordered),
                              color: infoColor.withValues(alpha: 0.78),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                              animationDuration: 0,
                            ),
                            LineSeries<SalesTrendEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageAvgTicketSeries,
                                'Avg Ticket',
                              ),
                              yAxisName: 'aovAxis',
                              dataSource: ordered,
                              xValueMapper: (e, _) => _formatLabel(e),
                              yValueMapper: (e, _) => e.totalInvoices > 0
                                  ? e.netTotal / e.totalInvoices
                                  : 0.0,
                              onPointTap: _handlePointTap(ordered),
                              color: warningColor,
                              width: 2.2,
                              markerSettings: MarkerSettings(
                                isVisible: ordered.length <= 45,
                                color: warningColor,
                                width: 6,
                                height: 6,
                              ),
                              animationDuration: 0,
                            ),
                          ],
                        ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  void Function(ChartPointDetails)? _handlePointTap(
    List<SalesTrendEntry> ordered,
  ) {
    final cb = widget.onEntryTap;
    if (cb == null) return null;
    return (details) {
      final idx = details.pointIndex;
      if (idx != null && idx >= 0 && idx < ordered.length) {
        cb(ordered[idx]);
      }
    };
  }
}
