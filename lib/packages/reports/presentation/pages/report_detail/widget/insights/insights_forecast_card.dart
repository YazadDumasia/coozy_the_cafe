import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/demand_insights.dart';
import '../../../../../domain/entities/sales_trend_entry.dart';
import '../../../../../domain/utils/report_date_utils.dart';
import '../../../../utils/report_theme_colors.dart';
import '../report_chart_helpers.dart';
import '../report_empty_view.dart';
import 'insights_what_if_models.dart';

enum ForecastChartMetric { revenue, orders, weekday }

class InsightsForecastCard extends StatefulWidget {
  const InsightsForecastCard({
    super.key,
    required this.insights,
    required this.params,
    required this.snapshot,
  });

  final DemandInsights insights;
  final InsightsSimulationParams params;
  final InsightsSimulationSnapshot snapshot;

  @override
  State<InsightsForecastCard> createState() => _InsightsForecastCardState();
}

class _InsightsForecastCardState extends State<InsightsForecastCard> {
  late final ValueNotifier<ForecastChartMetric> _metricNotifier;
  late final ValueNotifier<bool> _asBarNotifier;

  @override
  void initState() {
    super.initState();
    _metricNotifier = ValueNotifier<ForecastChartMetric>(
      ForecastChartMetric.revenue,
    );
    _asBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _metricNotifier.dispose();
    _asBarNotifier.dispose();
    super.dispose();
  }

  String _weekdayLabel(int weekday) {
    // 2026-01-05 is a Monday.
    final ref = DateTime(2026, 1, 5).add(Duration(days: weekday - 1));
    return DateFormat.E().format(ref);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final warningColor = ReportThemeColors.warning(context);
    final infoColor = ReportThemeColors.info(context);
    final countFmt = NumberFormat.decimalPattern();

    final basePoints = widget.insights.salesForecasts;
    final simPoints = widget.snapshot.salesForecasts;
    final weekdayPoints = widget.insights.weekdayPatterns;
    final hasShift = widget.params.demandShiftPct != 0;

    return ValueListenableBuilder<ForecastChartMetric>(
      valueListenable: _metricNotifier,
      builder: (context, metric, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: _asBarNotifier,
          builder: (context, asBar, _) {
            final (title, subtitle, icon) = switch (metric) {
              ForecastChartMetric.revenue => (
                ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiForecastTitle,
                  'Next 7-Day Demand & Revenue Forecast',
                ),
                ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiForecastSubtitle,
                  'Projected revenue with 80% confidence band',
                ),
                Icons.trending_up_rounded,
              ),
              ForecastChartMetric.orders => (
                ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiForecastOrdersTitle,
                  'Next 7-Day Order Volume Forecast',
                ),
                ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiForecastOrdersSubtitle,
                  'Expected daily order volume with weekday seasonality',
                ),
                Icons.receipt_long_rounded,
              ),
              ForecastChartMetric.weekday => (
                ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiWeekdayPatternTitle,
                  'Day-of-Week Demand Pattern',
                ),
                ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiWeekdayPatternSubtitle,
                  'Average daily revenue by weekday across selected range',
                ),
                Icons.calendar_view_week_rounded,
              ),
            };

            final isEmpty = metric == ForecastChartMetric.weekday
                ? weekdayPoints.isEmpty
                : (!widget.insights.hasSalesHistory || basePoints.isEmpty);

            return shared.AnalyticsChartCard(
              title: title,
              subtitle: subtitle,
              icon: icon,
              accentColor: scheme.primary,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: switch (metric) {
                    ForecastChartMetric.revenue => Icons.payments_rounded,
                    ForecastChartMetric.orders => Icons.receipt_long_rounded,
                    ForecastChartMetric.weekday =>
                      Icons.calendar_view_week_rounded,
                  },
                  tooltip: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiSwitchForecastMetric,
                    'Switch Revenue / Orders / Weekday',
                  ),
                  isSelected: metric != ForecastChartMetric.revenue,
                  onPressed: () {
                    final next = switch (metric) {
                      ForecastChartMetric.revenue => ForecastChartMetric.orders,
                      ForecastChartMetric.orders => ForecastChartMetric.weekday,
                      ForecastChartMetric.weekday =>
                        ForecastChartMetric.revenue,
                    };
                    _metricNotifier.value = next;
                  },
                ),
                if (metric != ForecastChartMetric.weekday)
                  shared.AnalyticsChartSwitchAction(
                    icon: asBar
                        ? Icons.show_chart_rounded
                        : Icons.bar_chart_rounded,
                    tooltip: asBar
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
                    isSelected: asBar,
                    onPressed: () => _asBarNotifier.value = !asBar,
                  ),
              ],
              footer: isEmpty
                  ? null
                  : Text(
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAi7DayProjectedTotal,
                        '7-Day Projected: ${core.CurrencyFormatter.format(value: widget.snapshot.sevenDayProjectedRevenue, decimalDigits: 0)} (${countFmt.format(widget.snapshot.sevenDayProjectedOrders)} orders)',
                        params: {
                          'amount': core.CurrencyFormatter.format(
                            value: widget.snapshot.sevenDayProjectedRevenue,
                            decimalDigits: 0,
                          ),
                          'orders': countFmt.format(
                            widget.snapshot.sevenDayProjectedOrders,
                          ),
                        },
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
              child: isEmpty
                  ? ReportEmptyView(
                      icon: Icons.trending_up_rounded,
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiForecastEmptyTitle,
                        'No Forecast Data Available',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiForecastEmptySubtitle,
                        'Need more historical sales data to project the next 7 days.',
                      ),
                    )
                  : switch (metric) {
                      ForecastChartMetric.weekday => _buildWeekdayChart(
                        context,
                        weekdayPoints,
                        scheme,
                        warningColor,
                      ),
                      ForecastChartMetric.orders => _buildOrdersChart(
                        context,
                        basePoints,
                        simPoints,
                        hasShift,
                        asBar,
                        infoColor,
                        warningColor,
                        countFmt,
                      ),
                      ForecastChartMetric.revenue => _buildRevenueChart(
                        context,
                        basePoints,
                        simPoints,
                        hasShift,
                        asBar,
                        scheme,
                        warningColor,
                      ),
                    },
            );
          },
        );
      },
    );
  }

  Widget _buildRevenueChart(
    BuildContext context,
    List<SalesForecastPoint> basePoints,
    List<SalesForecastPoint> simPoints,
    bool hasShift,
    bool asBar,
    ColorScheme scheme,
    Color warningColor,
  ) {
    final activePoints = hasShift ? simPoints : basePoints;

    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      legend: ReportChartHelpers.bottomLegend(context),
      primaryXAxis: CategoryAxis(
        labelStyle: ReportChartHelpers.axisLabelStyle(context),
        majorGridLines: const MajorGridLines(width: 0),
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
      series: asBar
          ? <CartesianSeries<SalesForecastPoint, String>>[
              ColumnSeries<SalesForecastPoint, String>(
                name: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiPredictedSalesSeries,
                  'Predicted Sales',
                ),
                dataSource: basePoints,
                xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                  period: f.dateIso,
                  format: SalesPeriodFormat.daily,
                ),
                yValueMapper: (f, _) => f.predictedSales,
                color: scheme.primary,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
                animationDuration: 0,
              ),
              if (hasShift)
                ColumnSeries<SalesForecastPoint, String>(
                  name: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiSimulatedSalesSeries,
                    'Simulated (${widget.params.shiftLabel})',
                    params: {'shift': widget.params.shiftLabel},
                  ),
                  dataSource: simPoints,
                  xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                    period: f.dateIso,
                    format: SalesPeriodFormat.daily,
                  ),
                  yValueMapper: (f, _) => f.predictedSales,
                  color: warningColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  animationDuration: 0,
                )
              else
                ColumnSeries<SalesForecastPoint, String>(
                  name: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiUpperBoundSeries,
                    'Upper Bound',
                  ),
                  dataSource: basePoints,
                  xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                    period: f.dateIso,
                    format: SalesPeriodFormat.daily,
                  ),
                  yValueMapper: (f, _) => f.upperBound,
                  color: scheme.primary.withValues(alpha: 0.28),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  animationDuration: 0,
                ),
            ]
          : <CartesianSeries<SalesForecastPoint, String>>[
              RangeAreaSeries<SalesForecastPoint, String>(
                name: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiConfidenceBandSeries,
                  '80% Confidence Band',
                ),
                dataSource: activePoints,
                xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                  period: f.dateIso,
                  format: SalesPeriodFormat.daily,
                ),
                highValueMapper: (f, _) => f.upperBound,
                lowValueMapper: (f, _) => f.lowerBound,
                color: (hasShift ? warningColor : scheme.primary).withValues(
                  alpha: 0.16,
                ),
                borderColor: (hasShift ? warningColor : scheme.primary)
                    .withValues(alpha: 0.35),
                borderWidth: 1,
                animationDuration: 0,
              ),
              LineSeries<SalesForecastPoint, String>(
                name: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiPredictedSalesSeries,
                  'Predicted Sales',
                ),
                dataSource: basePoints,
                xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                  period: f.dateIso,
                  format: SalesPeriodFormat.daily,
                ),
                yValueMapper: (f, _) => f.predictedSales,
                color: scheme.primary,
                width: 2.5,
                markerSettings: const MarkerSettings(
                  isVisible: true,
                  height: 6,
                  width: 6,
                ),
                animationDuration: 0,
              ),
              if (hasShift)
                LineSeries<SalesForecastPoint, String>(
                  name: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiSimulatedSalesSeries,
                    'Simulated (${widget.params.shiftLabel})',
                    params: {'shift': widget.params.shiftLabel},
                  ),
                  dataSource: simPoints,
                  xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                    period: f.dateIso,
                    format: SalesPeriodFormat.daily,
                  ),
                  yValueMapper: (f, _) => f.predictedSales,
                  color: warningColor,
                  width: 2.5,
                  dashArray: const <double>[6, 4],
                  markerSettings: const MarkerSettings(
                    isVisible: true,
                    height: 6,
                    width: 6,
                  ),
                  animationDuration: 0,
                ),
            ],
    );
  }

  Widget _buildOrdersChart(
    BuildContext context,
    List<SalesForecastPoint> basePoints,
    List<SalesForecastPoint> simPoints,
    bool hasShift,
    bool asBar,
    Color infoColor,
    Color warningColor,
    NumberFormat countFmt,
  ) {
    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      legend: ReportChartHelpers.bottomLegend(context),
      primaryXAxis: CategoryAxis(
        labelStyle: ReportChartHelpers.axisLabelStyle(context),
        majorGridLines: const MajorGridLines(width: 0),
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
      series: asBar
          ? <CartesianSeries<SalesForecastPoint, String>>[
              ColumnSeries<SalesForecastPoint, String>(
                name: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiPredictedOrdersSeries,
                  'Predicted Orders',
                ),
                dataSource: basePoints,
                xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                  period: f.dateIso,
                  format: SalesPeriodFormat.daily,
                ),
                yValueMapper: (f, _) => f.predictedOrders,
                color: infoColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
                animationDuration: 0,
              ),
              if (hasShift)
                ColumnSeries<SalesForecastPoint, String>(
                  name: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiSimulatedSalesSeries,
                    'Simulated (${widget.params.shiftLabel})',
                    params: {'shift': widget.params.shiftLabel},
                  ),
                  dataSource: simPoints,
                  xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                    period: f.dateIso,
                    format: SalesPeriodFormat.daily,
                  ),
                  yValueMapper: (f, _) => f.predictedOrders,
                  color: warningColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  animationDuration: 0,
                ),
            ]
          : <CartesianSeries<SalesForecastPoint, String>>[
              SplineAreaSeries<SalesForecastPoint, String>(
                name: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiPredictedOrdersSeries,
                  'Predicted Orders',
                ),
                dataSource: basePoints,
                xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                  period: f.dateIso,
                  format: SalesPeriodFormat.daily,
                ),
                yValueMapper: (f, _) => f.predictedOrders,
                color: infoColor.withValues(alpha: 0.16),
                borderColor: infoColor,
                borderWidth: 2.5,
                markerSettings: const MarkerSettings(isVisible: true),
                animationDuration: 0,
              ),
              if (hasShift)
                LineSeries<SalesForecastPoint, String>(
                  name: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiSimulatedSalesSeries,
                    'Simulated (${widget.params.shiftLabel})',
                    params: {'shift': widget.params.shiftLabel},
                  ),
                  dataSource: simPoints,
                  xValueMapper: (f, _) => ReportDateUtils.formatChartLabel(
                    period: f.dateIso,
                    format: SalesPeriodFormat.daily,
                  ),
                  yValueMapper: (f, _) => f.predictedOrders,
                  color: warningColor,
                  width: 2.5,
                  dashArray: const <double>[6, 4],
                  markerSettings: const MarkerSettings(isVisible: true),
                  animationDuration: 0,
                ),
            ],
    );
  }

  Widget _buildWeekdayChart(
    BuildContext context,
    List<WeekdayPatternPoint> weekdayPoints,
    ColorScheme scheme,
    Color warningColor,
  ) {
    return SfCartesianChart(
      plotAreaBorderWidth: 0,
      primaryXAxis: CategoryAxis(
        labelStyle: ReportChartHelpers.axisLabelStyle(context),
        majorGridLines: const MajorGridLines(width: 0),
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
      series: <CartesianSeries<WeekdayPatternPoint, String>>[
        ColumnSeries<WeekdayPatternPoint, String>(
          name: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiWeekdayIndexSeries,
            'Relative Demand',
          ),
          dataSource: weekdayPoints,
          xValueMapper: (w, _) => _weekdayLabel(w.weekday),
          yValueMapper: (w, _) => w.averageSales,
          pointColorMapper: (w, _) => w.relativeIndex >= 1.1
              ? warningColor
              : scheme.primary.withValues(alpha: 0.78),
          dataLabelSettings: DataLabelSettings(
            isVisible: true,
            textStyle: ReportChartHelpers.axisLabelStyle(context),
          ),
          dataLabelMapper: (w, _) => '${(w.relativeIndex * 100).round()}%',
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          animationDuration: 0,
        ),
      ],
    );
  }
}
