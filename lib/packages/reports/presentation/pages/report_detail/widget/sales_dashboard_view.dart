import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/payment_mode_entry.dart';
import '../../../../domain/entities/report_category.dart';
import '../../../../domain/entities/sales_dashboard.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/entities/top_item_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'dashboard_kpi_card.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class SalesDashboardView extends StatefulWidget {
  const SalesDashboardView({
    super.key,
    required this.dashboard,
    this.trendEntries = const [],
    this.topItems = const [],
    this.paymentModes = const [],
    this.onTapReport,
    this.onTapTrendPeriod,
    this.onTapTopItem,
    this.onTapPaymentMode,
  });

  final SalesDashboard dashboard;
  final List<SalesTrendEntry> trendEntries;
  final List<TopItemEntry> topItems;
  final List<PaymentModeEntry> paymentModes;
  final ValueChanged<ReportType>? onTapReport;
  final ValueChanged<SalesTrendEntry>? onTapTrendPeriod;
  final ValueChanged<TopItemEntry>? onTapTopItem;
  final ValueChanged<PaymentModeEntry>? onTapPaymentMode;

  @override
  State<SalesDashboardView> createState() => _SalesDashboardViewState();
}

class _SalesDashboardViewState extends State<SalesDashboardView> {
  late final ValueNotifier<bool> _trendAsBarNotifier;
  late final ValueNotifier<bool> _allocationAsDonutNotifier;
  late final ValueNotifier<bool> _topItemsAsBarNotifier;
  late final ValueNotifier<bool> _paymentsAsBarNotifier;

  @override
  void initState() {
    super.initState();
    _trendAsBarNotifier = ValueNotifier<bool>(false);
    _allocationAsDonutNotifier = ValueNotifier<bool>(false);
    _topItemsAsBarNotifier = ValueNotifier<bool>(false);
    _paymentsAsBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _trendAsBarNotifier.dispose();
    _allocationAsDonutNotifier.dispose();
    _topItemsAsBarNotifier.dispose();
    _paymentsAsBarNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dashboard;
    if (d.totalInvoices == 0 &&
        d.totalSales == 0 &&
        widget.trendEntries.isEmpty) {
      return const ReportEmptyView();
    }

    final charts = <Widget>[
      _buildTrajectoryCard(context),
      _buildBridgeOrAllocationCard(context),
      if (widget.topItems.isNotEmpty) _buildTop5Card(context),
      if (widget.paymentModes.isNotEmpty) _buildPaymentMixCard(context),
    ];

    return shared.AnalyticsPageShell(
      children: [
        DashboardKpiCard(
          dashboard: widget.dashboard,
          onTapReport: widget.onTapReport,
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(children: charts),
      ],
    );
  }

  Widget _buildTrajectoryCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final ordered = widget.trendEntries.reversed.toList();

    return ValueListenableBuilder<bool>(
      valueListenable: _trendAsBarNotifier,
      builder: (context, isBar, _) {
        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageDashTrajectoryTitle,
            'Daily Revenue & Profit Trajectory',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageDashTrajectorySubtitle,
            'Day-by-day net sales vs gross profit',
          ),
          icon: Icons.trending_up_rounded,
          accentColor: scheme.primary,
          actions: [
            if (ordered.isNotEmpty)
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
                onPressed: () => _trendAsBarNotifier.value = !isBar,
              ),
          ],
          child: ordered.isEmpty
              ? const ReportEmptyView()
              : SfCartesianChart(
                  plotAreaBorderWidth: 0,
                  legend: ReportChartHelpers.bottomLegend(context),
                  primaryXAxis: CategoryAxis(
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    majorGridLines: const MajorGridLines(width: 0),
                    labelRotation: ordered.length > 8 ? -45 : 0,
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
                  series: isBar
                      ? <CartesianSeries>[
                          ColumnSeries<SalesTrendEntry, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartNetSales,
                              'Net Sales',
                            ),
                            dataSource: ordered,
                            xValueMapper: (e, _) =>
                                ReportDateUtils.formatChartLabel(
                                  period: e.period,
                                  format: SalesPeriodFormat.daily,
                                ),
                            yValueMapper: (e, _) => e.netTotal,
                            onPointTap: widget.onTapTrendPeriod == null
                                ? null
                                : (details) {
                                    final idx = details.pointIndex;
                                    if (idx != null &&
                                        idx >= 0 &&
                                        idx < ordered.length) {
                                      widget.onTapTrendPeriod!(ordered[idx]);
                                    }
                                  },
                            color: scheme.primary,
                            animationDuration: 0,
                          ),
                          ColumnSeries<SalesTrendEntry, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartProfit,
                              'Profit',
                            ),
                            dataSource: ordered,
                            xValueMapper: (e, _) =>
                                ReportDateUtils.formatChartLabel(
                                  period: e.period,
                                  format: SalesPeriodFormat.daily,
                                ),
                            yValueMapper: (e, _) => e.totalProfit,
                            color: positiveColor.withValues(alpha: 0.85),
                            animationDuration: 0,
                          ),
                        ]
                      : <CartesianSeries>[
                          SplineAreaSeries<SalesTrendEntry, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartNetSales,
                              'Net Sales',
                            ),
                            dataSource: ordered,
                            xValueMapper: (e, _) =>
                                ReportDateUtils.formatChartLabel(
                                  period: e.period,
                                  format: SalesPeriodFormat.daily,
                                ),
                            yValueMapper: (e, _) => e.netTotal,
                            onPointTap: widget.onTapTrendPeriod == null
                                ? null
                                : (details) {
                                    final idx = details.pointIndex;
                                    if (idx != null &&
                                        idx >= 0 &&
                                        idx < ordered.length) {
                                      widget.onTapTrendPeriod!(ordered[idx]);
                                    }
                                  },
                            color: scheme.primary.withValues(alpha: 0.16),
                            borderColor: scheme.primary,
                            borderWidth: 2,
                            animationDuration: 0,
                          ),
                          LineSeries<SalesTrendEntry, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartProfit,
                              'Profit',
                            ),
                            dataSource: ordered,
                            xValueMapper: (e, _) =>
                                ReportDateUtils.formatChartLabel(
                                  period: e.period,
                                  format: SalesPeriodFormat.daily,
                                ),
                            yValueMapper: (e, _) => e.totalProfit,
                            onPointTap: widget.onTapTrendPeriod == null
                                ? null
                                : (details) {
                                    final idx = details.pointIndex;
                                    if (idx != null &&
                                        idx >= 0 &&
                                        idx < ordered.length) {
                                      widget.onTapTrendPeriod!(ordered[idx]);
                                    }
                                  },
                            color: positiveColor,
                            width: 2,
                            animationDuration: 0,
                          ),
                        ],
                ),
        );
      },
    );
  }

  Widget _buildBridgeOrAllocationCard(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final infoColor = ReportThemeColors.info(context);
    final warningColor = ReportThemeColors.warning(context);
    final d = widget.dashboard;
    final exTaxProfit = d.netTotal - d.totalCost - d.totalTax;
    final exTaxLoss = exTaxProfit < 0 ? exTaxProfit.abs() : 0.0;

    final bridgePoints = <_BridgePoint>[
      _BridgePoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageGrossSales,
          'Gross Sales',
        ),
        value: d.totalSales,
        color: infoColor,
      ),
      _BridgePoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageTotalDiscount,
          'Discount',
        ),
        value: d.totalDiscount,
        color: warningColor,
      ),
      _BridgePoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageColumnTax,
          'Tax',
        ),
        value: d.totalTax,
        color: scheme.secondary,
      ),
      _BridgePoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageNetTotal,
          'Net Total',
        ),
        value: d.netTotal,
        color: scheme.primary,
      ),
      _BridgePoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageColumnCost,
          'Cost',
        ),
        value: d.totalCost,
        color: scheme.error.withValues(alpha: 0.85),
      ),
      _BridgePoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageChartProfit,
          'Profit',
        ),
        value: d.totalProfit,
        color: d.totalProfit >= 0 ? positiveColor : scheme.error,
      ),
    ];

    final allocationSlices = <_BridgePoint>[
      if (d.totalCost > 0)
        _BridgePoint(
          label: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageColumnCost,
            'Cost',
          ),
          value: d.totalCost,
          color: scheme.error.withValues(alpha: 0.82),
        ),
      if (d.totalTax > 0)
        _BridgePoint(
          label: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageColumnTax,
            'Tax',
          ),
          value: d.totalTax,
          color: infoColor,
        ),
      if (exTaxProfit > 0)
        _BridgePoint(
          label: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageDashExTaxProfit,
            'Profit (Ex-Tax)',
          ),
          value: exTaxProfit,
          color: positiveColor,
        ),
    ];
    final allocTotal = allocationSlices.fold<double>(
      0.0,
      (s, e) => s + e.value,
    );

    return ValueListenableBuilder<bool>(
      valueListenable: _allocationAsDonutNotifier,
      builder: (context, asDonut, _) {
        return shared.AnalyticsChartCard(
          title: asDonut
              ? ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageDashAllocationTitle,
                  'Revenue Allocation (Ex-Tax)',
                )
              : ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageDashBridgeTitle,
                  'Financial Bridge (Gross to Profit)',
                ),
          subtitle: asDonut
              ? ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageDashAllocationSubtitle,
                  'Share of net revenue across COGS, tax, and ex-tax profit',
                )
              : ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageDashBridgeSubtitle,
                  'How gross sales flow through discounts, tax, and COGS',
                ),
          icon: asDonut
              ? Icons.pie_chart_outline_rounded
              : Icons.bar_chart_rounded,
          accentColor: positiveColor,
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: asDonut
                  ? Icons.bar_chart_rounded
                  : Icons.pie_chart_outline_rounded,
              tooltip: asDonut
                  ? ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToWaterfall,
                      'Switch to Financial Bridge',
                    )
                  : ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToDoughnut,
                      'Switch to Doughnut Chart',
                    ),
              onPressed: () => _allocationAsDonutNotifier.value = !asDonut,
            ),
          ],
          footer: asDonut && exTaxLoss > 0
              ? Text(
                  ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageDashExTaxLossNote,
                    'Ex-tax net loss of ${core.CurrencyFormatter.format(value: exTaxLoss)} after deducting COGS and taxes.',
                    params: {
                      'amount': core.CurrencyFormatter.format(value: exTaxLoss),
                    },
                  ),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                )
              : null,
          child: asDonut
              ? (allocationSlices.isEmpty
                    ? const ReportEmptyView()
                    : SfCircularChart(
                        legend: ReportChartHelpers.pieLegend(context),
                        tooltipBehavior: ReportChartHelpers.tooltip(),
                        series: <CircularSeries>[
                          DoughnutSeries<_BridgePoint, String>(
                            dataSource: allocationSlices,
                            xValueMapper: (p, _) => p.label,
                            yValueMapper: (p, _) => p.value,
                            pointColorMapper: (p, _) => p.color,
                            dataLabelMapper: (p, _) =>
                                ReportChartHelpers.formatSharePct(
                                  p.value,
                                  allocTotal,
                                ),
                            dataLabelSettings: DataLabelSettings(
                              isVisible: true,
                              labelPosition: ChartDataLabelPosition.outside,
                              textStyle: ReportChartHelpers.axisLabelStyle(
                                context,
                              ),
                            ),
                            innerRadius: '58%',
                            animationDuration: 0,
                          ),
                        ],
                      ))
              : SfCartesianChart(
                  plotAreaBorderWidth: 0,
                  primaryXAxis: CategoryAxis(
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    majorGridLines: const MajorGridLines(width: 0),
                    labelRotation: -20,
                  ),
                  primaryYAxis: NumericAxis(
                    axisLine: const AxisLine(width: 0),
                    majorTickLines: const MajorTickLines(size: 0),
                    majorGridLines: ReportChartHelpers.majorGridLines(context),
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                  ),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  series: <CartesianSeries>[
                    ColumnSeries<_BridgePoint, String>(
                      name: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageColumnAmount,
                        'Amount',
                      ),
                      dataSource: bridgePoints,
                      xValueMapper: (p, _) => p.label,
                      yValueMapper: (p, _) => p.value,
                      pointColorMapper: (p, _) => p.color,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                      animationDuration: 0,
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildTop5Card(BuildContext context) {
    final palette = shared.AnalyticsChartPalette.colors(context);
    final items = widget.topItems.take(5).toList();
    final totalQty = items.fold<double>(0.0, (s, e) => s + e.totalQuantity);
    final countFmt = NumberFormat.decimalPattern();

    return ValueListenableBuilder<bool>(
      valueListenable: _topItemsAsBarNotifier,
      builder: (context, asBar, _) {
        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageDashTop5Title,
            'Top 5 Selling Items',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageDashTop5Subtitle,
            'Top menu performers by units sold',
          ),
          icon: Icons.star_rate_rounded,
          accentColor: ReportThemeColors.warning(context),
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: asBar
                  ? Icons.pie_chart_outline_rounded
                  : Icons.bar_chart_rounded,
              tooltip: asBar
                  ? ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToDoughnut,
                      'Switch to Doughnut Chart',
                    )
                  : ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToBar,
                      'Switch to Bar Chart',
                    ),
              onPressed: () => _topItemsAsBarNotifier.value = !asBar,
            ),
          ],
          child: asBar
              ? SfCartesianChart(
                  plotAreaBorderWidth: 0,
                  primaryXAxis: CategoryAxis(
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    majorGridLines: const MajorGridLines(width: 0),
                    maximumLabelWidth: 120,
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
                  series: <CartesianSeries>[
                    BarSeries<TopItemEntry, String>(
                      name: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageChartQtySold,
                        'Qty Sold',
                      ),
                      dataSource: items.reversed.toList(),
                      xValueMapper: (e, _) => e.itemName,
                      yValueMapper: (e, _) => e.totalQuantity,
                      onPointTap: widget.onTapTopItem == null
                          ? null
                          : (d) {
                              final reversed = items.reversed.toList();
                              final idx = d.pointIndex;
                              if (idx != null &&
                                  idx >= 0 &&
                                  idx < reversed.length) {
                                widget.onTapTopItem!(reversed[idx]);
                              }
                            },
                      pointColorMapper: (_, i) => palette[i % palette.length],
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(6),
                      ),
                      animationDuration: 0,
                    ),
                  ],
                )
              : SfCircularChart(
                  palette: palette,
                  legend: ReportChartHelpers.pieLegend(context),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  series: <CircularSeries>[
                    DoughnutSeries<TopItemEntry, String>(
                      dataSource: items,
                      xValueMapper: (e, _) => e.itemName,
                      yValueMapper: (e, _) => e.totalQuantity,
                      onPointTap: widget.onTapTopItem == null
                          ? null
                          : (d) {
                              final idx = d.pointIndex;
                              if (idx != null &&
                                  idx >= 0 &&
                                  idx < items.length) {
                                widget.onTapTopItem!(items[idx]);
                              }
                            },
                      dataLabelMapper: (e, _) =>
                          ReportChartHelpers.formatSharePct(
                            e.totalQuantity.toDouble(),
                            totalQty,
                          ),
                      dataLabelSettings: DataLabelSettings(
                        isVisible: true,
                        labelPosition: ChartDataLabelPosition.outside,
                        textStyle: ReportChartHelpers.axisLabelStyle(context),
                      ),
                      innerRadius: '58%',
                      animationDuration: 0,
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildPaymentMixCard(BuildContext context) {
    final palette = shared.AnalyticsChartPalette.colors(context);
    final entries = widget.paymentModes;
    final total = entries.fold<double>(0.0, (s, e) => s + e.totalAmount);

    return ValueListenableBuilder<bool>(
      valueListenable: _paymentsAsBarNotifier,
      builder: (context, asBar, _) {
        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageDashPaymentMixTitle,
            'Payment Methods Mix',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageDashPaymentMixSubtitle,
            'Collected revenue share by tender type',
          ),
          icon: Icons.payments_rounded,
          accentColor: ReportThemeColors.accentTeal(context),
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: asBar
                  ? Icons.pie_chart_outline_rounded
                  : Icons.bar_chart_rounded,
              tooltip: asBar
                  ? ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToDoughnut,
                      'Switch to Doughnut Chart',
                    )
                  : ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToBar,
                      'Switch to Bar Chart',
                    ),
              onPressed: () => _paymentsAsBarNotifier.value = !asBar,
            ),
          ],
          child: asBar
              ? SfCartesianChart(
                  plotAreaBorderWidth: 0,
                  primaryXAxis: CategoryAxis(
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    majorGridLines: const MajorGridLines(width: 0),
                    maximumLabelWidth: 120,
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
                  series: <CartesianSeries>[
                    BarSeries<PaymentModeEntry, String>(
                      name: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageColumnAmount,
                        'Amount',
                      ),
                      dataSource: entries.reversed.toList(),
                      xValueMapper: (e, _) => e.paymentMethodName,
                      yValueMapper: (e, _) => e.totalAmount,
                      onPointTap: widget.onTapPaymentMode == null
                          ? null
                          : (d) {
                              final reversed = entries.reversed.toList();
                              final idx = d.pointIndex;
                              if (idx != null &&
                                  idx >= 0 &&
                                  idx < reversed.length) {
                                widget.onTapPaymentMode!(reversed[idx]);
                              }
                            },
                      pointColorMapper: (_, i) => palette[i % palette.length],
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(6),
                      ),
                      animationDuration: 0,
                    ),
                  ],
                )
              : SfCircularChart(
                  palette: palette,
                  legend: ReportChartHelpers.pieLegend(context),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  series: <CircularSeries>[
                    DoughnutSeries<PaymentModeEntry, String>(
                      dataSource: entries,
                      xValueMapper: (e, _) => e.paymentMethodName,
                      yValueMapper: (e, _) => e.totalAmount,
                      onPointTap: widget.onTapPaymentMode == null
                          ? null
                          : (d) {
                              final idx = d.pointIndex;
                              if (idx != null &&
                                  idx >= 0 &&
                                  idx < entries.length) {
                                widget.onTapPaymentMode!(entries[idx]);
                              }
                            },
                      dataLabelMapper: (e, _) =>
                          ReportChartHelpers.formatSharePct(
                            e.totalAmount,
                            total,
                          ),
                      dataLabelSettings: DataLabelSettings(
                        isVisible: true,
                        labelPosition: ChartDataLabelPosition.outside,
                        textStyle: ReportChartHelpers.axisLabelStyle(context),
                      ),
                      innerRadius: '58%',
                      animationDuration: 0,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _BridgePoint {
  const _BridgePoint({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}
