import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/demand_insights.dart';
import '../../../../domain/entities/report_category.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class InsightsDashboardView extends StatefulWidget {
  const InsightsDashboardView({
    super.key,
    required this.insights,
    this.onNavigateReport,
    this.onTapMenuItem,
    this.onTapInventoryItem,
    this.onTapPeakHour,
  });

  final DemandInsights insights;
  final ValueChanged<ReportType>? onNavigateReport;
  final ValueChanged<String>? onTapMenuItem;
  final ValueChanged<String>? onTapInventoryItem;
  final ValueChanged<int>? onTapPeakHour;

  @override
  State<InsightsDashboardView> createState() => _InsightsDashboardViewState();
}

class _InsightsDashboardViewState extends State<InsightsDashboardView> {
  late final ValueNotifier<bool> _forecastAsBarNotifier;
  late final ValueNotifier<bool> _peakAsAreaNotifier;
  late final ValueNotifier<bool> _peakMetricAsRevenueNotifier;
  late final ValueNotifier<bool> _burnAsDailyRateNotifier;
  late final ValueNotifier<bool> _matrixAsDonutNotifier;

  @override
  void initState() {
    super.initState();
    _forecastAsBarNotifier = ValueNotifier<bool>(false);
    _peakAsAreaNotifier = ValueNotifier<bool>(false);
    _peakMetricAsRevenueNotifier = ValueNotifier<bool>(false);
    _burnAsDailyRateNotifier = ValueNotifier<bool>(false);
    _matrixAsDonutNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _forecastAsBarNotifier.dispose();
    _peakAsAreaNotifier.dispose();
    _peakMetricAsRevenueNotifier.dispose();
    _burnAsDailyRateNotifier.dispose();
    _matrixAsDonutNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final insights = widget.insights;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final qtyFormat = NumberFormat('#,##0.##');
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);
    final tealColor = ReportThemeColors.accentTeal(context);
    final infoColor = ReportThemeColors.info(context);
    final purpleColor = ReportThemeColors.accentPurple(context);

    final urgentCount = insights.depletionForecasts
        .where((d) => d.isUrgentReorder)
        .length;
    final starCount = insights.menuMatrixItems
        .where((m) => m.category == MenuEngineeringCategory.star)
        .length;

    final burnItems = List<StockDepletionForecast>.from(
      insights.depletionForecasts,
    )..sort(
        (a, b) => a.estimatedDaysRemaining.compareTo(b.estimatedDaysRemaining),
      );
    final topBurnChart = burnItems.take(10).toList().reversed.toList();

    final matrixItems = insights.menuMatrixItems;
    final avgQty = matrixItems.isEmpty
        ? 0.0
        : matrixItems.fold<int>(0, (s, e) => s + e.totalQuantitySold) /
              matrixItems.length;
    final avgMargin = matrixItems.isEmpty
        ? 0.0
        : matrixItems.fold<double>(0.0, (s, e) => s + e.marginPercentage) /
              matrixItems.length;

    final quadrantSlices = [
      ReportChartSlice<MenuEngineeringCategory>(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageMenuStarLabel,
          'Star',
        ),
        value: matrixItems
            .where((m) => m.category == MenuEngineeringCategory.star)
            .length
            .toDouble(),
        source: MenuEngineeringCategory.star,
      ),
      ReportChartSlice<MenuEngineeringCategory>(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiWorkhorseLabel,
          'Workhorse',
        ),
        value: matrixItems
            .where((m) => m.category == MenuEngineeringCategory.plowhorse)
            .length
            .toDouble(),
        source: MenuEngineeringCategory.plowhorse,
      ),
      ReportChartSlice<MenuEngineeringCategory>(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiHiddenGemLabel,
          'Hidden Gem',
        ),
        value: matrixItems
            .where((m) => m.category == MenuEngineeringCategory.puzzle)
            .length
            .toDouble(),
        source: MenuEngineeringCategory.puzzle,
      ),
      ReportChartSlice<MenuEngineeringCategory>(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageAiUnderperformerLabel,
          'Underperformer',
        ),
        value: matrixItems
            .where((m) => m.category == MenuEngineeringCategory.dog)
            .length
            .toDouble(),
        source: MenuEngineeringCategory.dog,
      ),
    ].where((s) => s.value > 0).toList();

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiProjectedTomorrowTitle,
                'Projected Tomorrow Sales',
              ),
              value: core.CurrencyFormatter.format(
                value: insights.expectedTomorrowSales,
                decimalDigits: 0,
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiHoltWintersSub,
                'Forecast from recent sales',
              ),
              icon: Icons.show_chart_rounded,
              accentColor: scheme.primary,
              onTap: widget.onNavigateReport != null
                  ? () => widget.onNavigateReport!(ReportType.salesTrends)
                  : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiVelocityTrendTitle,
                'Sales Velocity Trend',
              ),
              value:
                  '${insights.growthTrendPercentage >= 0 ? '+' : ''}${insights.growthTrendPercentage.toStringAsFixed(1)}%',
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiVelocityMomentumSub,
                'Compared with previous period',
              ),
              icon: insights.growthTrendPercentage >= 0
                  ? Icons.trending_up_rounded
                  : Icons.trending_down_rounded,
              accentColor: insights.growthTrendPercentage >= 0
                  ? positiveColor
                  : warningColor,
              onTap: widget.onNavigateReport != null
                  ? () => widget.onNavigateReport!(ReportType.dailySales)
                  : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiUrgentStockoutsTitle,
                'Urgent Stockouts Risk',
              ),
              value: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiItemsCount,
                '${countFormat.format(urgentCount)} Items',
                params: {'count': countFormat.format(urgentCount)},
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiDepletingSoonSub,
                'Depleting in <= 2.5 days',
              ),
              icon: Icons.warning_amber_rounded,
              accentColor: urgentCount > 0 ? scheme.error : tealColor,
              onTap: widget.onNavigateReport != null
                  ? () => widget.onNavigateReport!(ReportType.inventoryStock)
                  : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiStarItemsTitle,
                'Star Menu Items',
              ),
              value: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiStarsCount,
                '${countFormat.format(starCount)} Stars',
                params: {'count': countFormat.format(starCount)},
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiStarItemsSub,
                'High profit + high sales volume',
              ),
              icon: Icons.star_rounded,
              accentColor: warningColor,
              onTap: widget.onNavigateReport != null
                  ? () => widget.onNavigateReport!(ReportType.menuEngineering)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            _buildProjectionCard(context, theme, scheme),
            _buildPeakHoursCard(context, theme, scheme, warningColor),
            _buildBurnRateCard(
              context,
              theme,
              scheme,
              topBurnChart,
              tealColor,
              warningColor,
            ),
            _buildMenuMatrixCard(
              context,
              theme,
              scheme,
              matrixItems,
              avgQty,
              avgMargin,
              quadrantSlices,
              warningColor,
              infoColor,
              purpleColor,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildDepletionActionCard(
          context,
          theme,
          scheme,
          insights.depletionForecasts,
          tealColor,
          qtyFormat,
        ),
        const SizedBox(height: 16),
        _buildMatrixActionCard(
          context,
          theme,
          scheme,
          matrixItems,
          warningColor,
          infoColor,
          purpleColor,
          countFormat,
        ),
      ],
    );
  }

  Widget _buildProjectionCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final points = widget.insights.salesForecasts;
    return ValueListenableBuilder<bool>(
      valueListenable: _forecastAsBarNotifier,
      builder: (context, asBar, _) {
        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiForecastTitle,
            'Next 7-Day Demand & Revenue Forecast',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiForecastSubtitle,
            'Projected revenue with confidence interval band',
          ),
          icon: Icons.trending_up_rounded,
          accentColor: scheme.primary,
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: asBar ? Icons.show_chart_rounded : Icons.bar_chart_rounded,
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
              onPressed: () => _forecastAsBarNotifier.value = !asBar,
            ),
          ],
          child: points.isEmpty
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
              : SfCartesianChart(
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
                            dataSource: points,
                            xValueMapper: (f, _) =>
                                ReportDateUtils.formatChartLabel(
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
                          ColumnSeries<SalesForecastPoint, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiUpperBoundSeries,
                              'Upper Bound',
                            ),
                            dataSource: points,
                            xValueMapper: (f, _) =>
                                ReportDateUtils.formatChartLabel(
                                  period: f.dateIso,
                                  format: SalesPeriodFormat.daily,
                                ),
                            yValueMapper: (f, _) => f.upperBound,
                            color: scheme.primary.withValues(alpha: 0.3),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            animationDuration: 0,
                          ),
                        ]
                      : <CartesianSeries<SalesForecastPoint, String>>[
                          AreaSeries<SalesForecastPoint, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiUpperBoundSeries,
                              'Upper Bound',
                            ),
                            dataSource: points,
                            xValueMapper: (f, _) =>
                                ReportDateUtils.formatChartLabel(
                                  period: f.dateIso,
                                  format: SalesPeriodFormat.daily,
                                ),
                            yValueMapper: (f, _) => f.upperBound,
                            color: scheme.primary.withValues(alpha: 0.14),
                            borderColor: scheme.primary.withValues(alpha: 0.0),
                            animationDuration: 0,
                          ),
                          LineSeries<SalesForecastPoint, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiPredictedSalesSeries,
                              'Predicted Sales',
                            ),
                            dataSource: points,
                            xValueMapper: (f, _) =>
                                ReportDateUtils.formatChartLabel(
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
                        ],
                ),
        );
      },
    );
  }

  Widget _buildPeakHoursCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    Color warningColor,
  ) {
    final hours = widget.insights.hourlyDemands;
    return ValueListenableBuilder<bool>(
      valueListenable: _peakAsAreaNotifier,
      builder: (context, asArea, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: _peakMetricAsRevenueNotifier,
          builder: (context, revenueAsPrimary, _) {
            final ordersLabel = ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageAiOrdersSeries,
              'Orders',
            );
            final revenueLabel = ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageChartRevenue,
              'Revenue',
            );
            void handlePointTap(ChartPointDetails details) {
              if (widget.onTapPeakHour == null) return;
              final idx = details.pointIndex;
              if (idx != null && idx >= 0 && idx < hours.length) {
                widget.onTapPeakHour!(hours[idx].hourOfDay);
              }
            }

            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiPeakHoursTitle,
                'Peak Rush Hours & Demand Curve',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiPeakHoursSubtitle,
                'Order concentration throughout the day for staffing & prep',
              ),
              icon: Icons.access_time_filled_rounded,
              accentColor: warningColor,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: revenueAsPrimary
                      ? Icons.receipt_long_rounded
                      : Icons.payments_rounded,
                  tooltip: revenueAsPrimary
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToCount,
                          'Switch to Order Count',
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToRevenue,
                          'Switch to Revenue',
                        ),
                  onPressed: () =>
                      _peakMetricAsRevenueNotifier.value = !revenueAsPrimary,
                ),
                shared.AnalyticsChartSwitchAction(
                  icon: asArea
                      ? Icons.bar_chart_rounded
                      : Icons.show_chart_rounded,
                  tooltip: asArea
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
                  onPressed: () => _peakAsAreaNotifier.value = !asArea,
                ),
              ],
              child: hours.isEmpty
                  ? ReportEmptyView(
                      icon: Icons.schedule_rounded,
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageEmptyPeakHoursTitle,
                        'No Peak Hours Data',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageEmptyPeakHoursSubtitle,
                        'No hourly order data is available yet.',
                      ),
                    )
                  : SfCartesianChart(
                      plotAreaBorderWidth: 0,
                      legend: ReportChartHelpers.bottomLegend(context),
                      primaryXAxis: CategoryAxis(
                        majorGridLines: const MajorGridLines(width: 0),
                        labelRotation: -45,
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      ),
                      primaryYAxis: NumericAxis(
                        minimum: 0,
                        axisLine: const AxisLine(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        majorGridLines: ReportChartHelpers.majorGridLines(
                          context,
                        ),
                        numberFormat: revenueAsPrimary
                            ? ReportChartHelpers.compactCurrencyFormat()
                            : NumberFormat.decimalPattern(),
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      ),
                      axes: <ChartAxis>[
                        NumericAxis(
                          name: 'secondaryAxis',
                          opposedPosition: true,
                          minimum: 0,
                          axisLine: const AxisLine(width: 0),
                          majorTickLines: const MajorTickLines(size: 0),
                          majorGridLines: const MajorGridLines(width: 0),
                          numberFormat: revenueAsPrimary
                              ? NumberFormat.decimalPattern()
                              : ReportChartHelpers.compactCurrencyFormat(),
                          labelStyle: ReportChartHelpers.axisLabelStyle(
                            context,
                          ),
                        ),
                      ],
                      tooltipBehavior: ReportChartHelpers.tooltip(),
                      series: <CartesianSeries<HourlyDemandPoint, String>>[
                        if (asArea)
                          SplineAreaSeries<HourlyDemandPoint, String>(
                            name: revenueAsPrimary ? revenueLabel : ordersLabel,
                            dataSource: hours,
                            xValueMapper: (h, _) => h.timeLabel,
                            yValueMapper: (h, _) =>
                                revenueAsPrimary ? h.totalSales : h.orderCount,
                            onPointTap: widget.onTapPeakHour == null
                                ? null
                                : handlePointTap,
                            color: warningColor.withValues(alpha: 0.22),
                            borderColor: warningColor,
                            borderWidth: 2.5,
                            markerSettings: const MarkerSettings(
                              isVisible: true,
                            ),
                            animationDuration: 0,
                          )
                        else
                          ColumnSeries<HourlyDemandPoint, String>(
                            name: revenueAsPrimary ? revenueLabel : ordersLabel,
                            dataSource: hours,
                            xValueMapper: (h, _) => h.timeLabel,
                            yValueMapper: (h, _) =>
                                revenueAsPrimary ? h.totalSales : h.orderCount,
                            onPointTap: widget.onTapPeakHour == null
                                ? null
                                : handlePointTap,
                            pointColorMapper: (h, _) => h.isPeakHour
                                ? warningColor
                                : scheme.primary.withValues(alpha: 0.65),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            animationDuration: 0,
                          ),
                        LineSeries<HourlyDemandPoint, String>(
                          name: revenueAsPrimary ? ordersLabel : revenueLabel,
                          yAxisName: 'secondaryAxis',
                          dataSource: hours,
                          xValueMapper: (h, _) => h.timeLabel,
                          yValueMapper: (h, _) =>
                              revenueAsPrimary ? h.orderCount : h.totalSales,
                          onPointTap: widget.onTapPeakHour == null
                              ? null
                              : handlePointTap,
                          color: scheme.tertiary,
                          width: 2.2,
                          markerSettings: const MarkerSettings(
                            isVisible: true,
                            width: 5,
                            height: 5,
                          ),
                          animationDuration: 0,
                        ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }

  Widget _buildBurnRateCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    List<StockDepletionForecast> topBurnChart,
    Color tealColor,
    Color warningColor,
  ) {
    return ValueListenableBuilder<bool>(
      valueListenable: _burnAsDailyRateNotifier,
      builder: (context, showDailyUsage, _) {
        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiBurnRateChartTitle,
            'Days Until Stockout Forecast',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiBurnRateChartSubtitle,
            'Urgent items sorted by fewest days remaining',
          ),
          icon: Icons.inventory_2_rounded,
          accentColor: tealColor,
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: showDailyUsage
                  ? Icons.timer_rounded
                  : Icons.speed_rounded,
              tooltip: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiSwitchBurnMetric,
                'Switch Days Left / Daily Usage',
              ),
              onPressed: () =>
                  _burnAsDailyRateNotifier.value = !showDailyUsage,
            ),
          ],
          child: topBurnChart.isEmpty
              ? ReportEmptyView(
                  icon: Icons.inventory_2_rounded,
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiInventoryEmptyTitle,
                    'No Inventory Stock Logged',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiInventoryEmptySubtitle,
                    'Add inventory items to view burn-rate runout charts.',
                  ),
                )
              : SfCartesianChart(
                  plotAreaBorderWidth: 0,
                  primaryXAxis: CategoryAxis(
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    majorGridLines: const MajorGridLines(width: 0),
                    maximumLabelWidth: 110,
                  ),
                  primaryYAxis: NumericAxis(
                    minimum: 0,
                    axisLine: const AxisLine(width: 0),
                    majorTickLines: const MajorTickLines(size: 0),
                    majorGridLines: ReportChartHelpers.majorGridLines(context),
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  ),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  series: <CartesianSeries<StockDepletionForecast, String>>[
                    BarSeries<StockDepletionForecast, String>(
                      name: showDailyUsage
                          ? ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiDailyUsageSeries,
                              'Daily Usage',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiBurnRateSeries,
                              'Days Remaining',
                            ),
                      dataSource: topBurnChart,
                      xValueMapper: (d, _) => d.inventoryName,
                      yValueMapper: (d, _) => showDailyUsage
                          ? d.dailyConsumptionRate
                          : math.min(d.estimatedDaysRemaining, 90),
                      pointColorMapper: (d, _) => d.isUrgentReorder
                          ? scheme.error
                          : (d.estimatedDaysRemaining <= 7
                                ? warningColor
                                : tealColor),
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(6),
                      ),
                      onPointTap: widget.onTapInventoryItem == null
                          ? null
                          : (details) {
                              final idx = details.pointIndex;
                              if (idx != null &&
                                  idx >= 0 &&
                                  idx < topBurnChart.length) {
                                widget.onTapInventoryItem!(
                                  topBurnChart[idx].inventoryName,
                                );
                              }
                            },
                      animationDuration: 0,
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildMenuMatrixCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    List<MenuEngineeringItem> matrixItems,
    double avgQty,
    double avgMargin,
    List<ReportChartSlice<MenuEngineeringCategory>> quadrantSlices,
    Color warningColor,
    Color infoColor,
    Color purpleColor,
  ) {
    return ValueListenableBuilder<bool>(
      valueListenable: _matrixAsDonutNotifier,
      builder: (context, asDonut, _) {
        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageBcgScatterTitle,
            'Popularity vs. Profit Margin Matrix',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageBcgScatterSubtitle,
            'Stars (top-right), Workhorses, Gems & Underperformers',
          ),
          icon: asDonut ? Icons.donut_large_rounded : Icons.scatter_plot_rounded,
          accentColor: purpleColor,
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: asDonut
                  ? Icons.scatter_plot_rounded
                  : Icons.donut_large_rounded,
              tooltip: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiSwitchBcgView,
                'Switch Matrix / Breakdown',
              ),
              onPressed: () => _matrixAsDonutNotifier.value = !asDonut,
            ),
          ],
          child: matrixItems.isEmpty
              ? ReportEmptyView(
                  icon: Icons.grid_view_rounded,
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiMatrixEmptyTitle,
                    'No Menu Sales Recorded',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiMatrixEmptySubtitle,
                    'Complete sales orders to classify dishes into the BCG matrix.',
                  ),
                )
              : asDonut
              ? SfCircularChart(
                  legend: ReportChartHelpers.pieLegend(context),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  series:
                      <
                        CircularSeries<
                          ReportChartSlice<MenuEngineeringCategory>,
                          String
                        >
                      >[
                        DoughnutSeries<
                          ReportChartSlice<MenuEngineeringCategory>,
                          String
                        >(
                          dataSource: quadrantSlices,
                          xValueMapper: (s, _) => s.label,
                          yValueMapper: (s, _) => s.value,
                          pointColorMapper: (s, _) => switch (s.source) {
                            MenuEngineeringCategory.star => warningColor,
                            MenuEngineeringCategory.plowhorse => infoColor,
                            MenuEngineeringCategory.puzzle => purpleColor,
                            MenuEngineeringCategory.dog || null =>
                              scheme.onSurfaceVariant,
                          },
                          innerRadius: '55%',
                          dataLabelSettings: DataLabelSettings(
                            isVisible: true,
                            textStyle: theme.textTheme.labelSmall,
                          ),
                          animationDuration: 0,
                        ),
                      ],
                )
              : SfCartesianChart(
                  plotAreaBorderWidth: 0,
                  primaryXAxis: NumericAxis(
                    minimum: 0,
                    title: AxisTitle(
                      text: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageChartQtySold,
                        'Qty Sold',
                      ),
                      textStyle: ReportChartHelpers.axisLabelStyle(context),
                    ),
                    majorGridLines: const MajorGridLines(width: 0),
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    plotBands: [
                      PlotBand(
                        start: avgQty,
                        end: avgQty,
                        borderColor: scheme.outline.withValues(alpha: 0.6),
                        borderWidth: 1,
                        dashArray: const <double>[4, 4],
                      ),
                    ],
                  ),
                  primaryYAxis: NumericAxis(
                    minimum: 0,
                    maximum: 100,
                    title: AxisTitle(
                      text: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageColumnMargin,
                        'Margin %',
                      ),
                      textStyle: ReportChartHelpers.axisLabelStyle(context),
                    ),
                    axisLine: const AxisLine(width: 0),
                    majorTickLines: const MajorTickLines(size: 0),
                    majorGridLines: ReportChartHelpers.majorGridLines(context),
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    plotBands: [
                      PlotBand(
                        start: avgMargin,
                        end: avgMargin,
                        borderColor: scheme.outline.withValues(alpha: 0.6),
                        borderWidth: 1,
                        dashArray: const <double>[4, 4],
                      ),
                    ],
                  ),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  series: <CartesianSeries<MenuEngineeringItem, num>>[
                    ScatterSeries<MenuEngineeringItem, num>(
                      name: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiMatrixTitle,
                        'BCG Matrix',
                      ),
                      dataSource: matrixItems,
                      xValueMapper: (m, _) => m.totalQuantitySold,
                      yValueMapper: (m, _) => m.marginPercentage,
                      pointColorMapper: (m, _) => switch (m.category) {
                        MenuEngineeringCategory.star => warningColor,
                        MenuEngineeringCategory.plowhorse => infoColor,
                        MenuEngineeringCategory.puzzle => purpleColor,
                        MenuEngineeringCategory.dog => scheme.onSurfaceVariant,
                      },
                      markerSettings: const MarkerSettings(
                        height: 11,
                        width: 11,
                      ),
                      onPointTap: widget.onTapMenuItem == null
                          ? null
                          : (details) {
                              final idx = details.pointIndex;
                              if (idx != null &&
                                  idx >= 0 &&
                                  idx < matrixItems.length) {
                                widget.onTapMenuItem!(matrixItems[idx].name);
                              }
                            },
                      animationDuration: 0,
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildDepletionActionCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    List<StockDepletionForecast> items,
    Color tealColor,
    NumberFormat qtyFormat,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.inventory_2_rounded, color: tealColor, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiBurnRateTitle,
                          'Inventory Burn Rate & Runout Forecast',
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiBurnRateSubtitle,
                          'Predicts days until raw stock depletion based on recent velocity',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              ReportEmptyView(
                icon: Icons.inventory_2_rounded,
                title: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiInventoryEmptyTitle,
                  'No Inventory Stock Logged',
                ),
                subtitle: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiInventoryEmptySubtitle,
                  'Add and track inventory items to view burn-rate forecasts.',
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < math.min(items.length, 6); i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Builder(
                      builder: (context) {
                        final item = items[i];
                        final statusColor = item.isUrgentReorder
                            ? scheme.error
                            : tealColor;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: widget.onTapInventoryItem != null
                              ? () => widget.onTapInventoryItem!(
                                  item.inventoryName,
                                )
                              : null,
                          title: Text(
                            item.inventoryName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            context.tr(
                                  shared.LocaleKeys.reportPageAiStockBurnLine,
                                  track: shared.TrackConstants.reportPageTrack,
                                  params: {
                                    'stock': qtyFormat.format(
                                      item.currentStock,
                                    ),
                                    'unit': item.unit,
                                    'rate': qtyFormat.format(
                                      item.dailyConsumptionRate,
                                    ),
                                  },
                                ) ??
                                'Stock: ${qtyFormat.format(item.currentStock)} ${item.unit}, ${qtyFormat.format(item.dailyConsumptionRate)} ${item.unit}/day used',
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.estimatedDaysRemaining > 90
                                  ? ReportChartHelpers.tr(
                                      context,
                                      shared.LocaleKeys.reportPageAiAmpleStock,
                                      'Ample Stock',
                                    )
                                  : (context.tr(
                                          shared
                                              .LocaleKeys
                                              .reportPageAiDaysLeft,
                                          track: shared
                                              .TrackConstants
                                              .reportPageTrack,
                                          params: {
                                            'days':
                                                '${item.estimatedDaysRemaining}',
                                          },
                                        ) ??
                                        '${item.estimatedDaysRemaining} Days left'),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatrixActionCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    List<MenuEngineeringItem> items,
    Color warningColor,
    Color infoColor,
    Color purpleColor,
    NumberFormat countFormat,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.grid_view_rounded, color: purpleColor, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiMatrixTitle,
                          'Smart Menu Engineering (BCG Matrix)',
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiMatrixSubtitle,
                          'Classifies dishes by Sales Volume vs Profit Margin',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (items.isEmpty)
              ReportEmptyView(
                icon: Icons.grid_view_rounded,
                title: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiMatrixEmptyTitle,
                  'No Menu Sales Recorded',
                ),
                subtitle: ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPageAiMatrixEmptySubtitle,
                  'Complete sales orders to classify dishes into the BCG matrix.',
                ),
              )
            else
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: items.take(12).map((item) {
                  final (badgeColor, label, icon) = switch (item.category) {
                    MenuEngineeringCategory.star => (
                      warningColor,
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageMenuStarLabel,
                        'Star',
                      ),
                      Icons.star_rounded,
                    ),
                    MenuEngineeringCategory.plowhorse => (
                      infoColor,
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiWorkhorseLabel,
                        'Workhorse',
                      ),
                      Icons.flash_on_rounded,
                    ),
                    MenuEngineeringCategory.puzzle => (
                      purpleColor,
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiHiddenGemLabel,
                        'Hidden Gem',
                      ),
                      Icons.lightbulb_rounded,
                    ),
                    MenuEngineeringCategory.dog => (
                      scheme.onSurfaceVariant,
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiUnderperformerLabel,
                        'Underperformer',
                      ),
                      Icons.low_priority_rounded,
                    ),
                  };

                  return InkWell(
                    onTap: widget.onTapMenuItem != null
                        ? () => widget.onTapMenuItem!(item.name)
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 18, color: badgeColor),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .reportPageAiMatrixItemSummary,
                                        track: shared
                                            .TrackConstants
                                            .reportPageTrack,
                                        params: {
                                          'label': label,
                                          'sold': countFormat.format(
                                            item.totalQuantitySold,
                                          ),
                                          'margin': '${item.marginPercentage}',
                                        },
                                      ) ??
                                      '$label · ${countFormat.format(item.totalQuantitySold)} sold · ${item.marginPercentage}% margin',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: badgeColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (widget.onTapMenuItem != null) ...[
                            const SizedBox(width: 4),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: badgeColor,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}
