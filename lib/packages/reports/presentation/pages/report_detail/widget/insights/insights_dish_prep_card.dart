import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/demand_insights.dart';
import '../../../../utils/report_theme_colors.dart';
import '../report_chart_helpers.dart';
import '../report_empty_view.dart';

class InsightsDishPrepCard extends StatefulWidget {
  const InsightsDishPrepCard({
    super.key,
    required this.dishes,
    this.onTapMenuItem,
  });

  final List<DishDemandForecast> dishes;
  final ValueChanged<String>? onTapMenuItem;

  @override
  State<InsightsDishPrepCard> createState() => _InsightsDishPrepCardState();
}

class _InsightsDishPrepCardState extends State<InsightsDishPrepCard> {
  late final ValueNotifier<bool> _sevenDayNotifier;

  @override
  void initState() {
    super.initState();
    _sevenDayNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _sevenDayNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);
    final infoColor = ReportThemeColors.info(context);
    final purpleColor = ReportThemeColors.accentPurple(context);
    final countFmt = NumberFormat.decimalPattern();

    final sorted = List<DishDemandForecast>.from(widget.dishes);

    return ValueListenableBuilder<bool>(
      valueListenable: _sevenDayNotifier,
      builder: (context, showSevenDay, _) {
        final topChart =
            (List<DishDemandForecast>.from(sorted)..sort((a, b) {
                  final valA = showSevenDay
                      ? a.sevenDayPredictedUnits
                      : a.tomorrowPredictedUnits;
                  final valB = showSevenDay
                      ? b.sevenDayPredictedUnits
                      : b.tomorrowPredictedUnits;
                  return valB.compareTo(valA);
                }))
                .take(8)
                .toList()
                .reversed
                .toList();

        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiDishPrepTitle,
            'Dish Prep & Unit Demand Forecast',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiDishPrepSubtitle,
            'Expected unit demand per dish for kitchen prep & batching',
          ),
          icon: Icons.restaurant_menu_rounded,
          accentColor: positiveColor,
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: showSevenDay
                  ? Icons.today_rounded
                  : Icons.date_range_rounded,
              tooltip: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiDishPrepSwitchHorizon,
                'Switch Tomorrow / 7-Day Prep',
              ),
              isSelected: showSevenDay,
              onPressed: () => _sevenDayNotifier.value = !showSevenDay,
            ),
          ],
          footer: sorted.isEmpty
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Divider(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: sorted.take(6).map((dish) {
                        final badgeColor = switch (dish.category) {
                          MenuEngineeringCategory.star => warningColor,
                          MenuEngineeringCategory.plowhorse => infoColor,
                          MenuEngineeringCategory.puzzle => purpleColor,
                          MenuEngineeringCategory.dog =>
                            scheme.onSurfaceVariant,
                        };
                        return InkWell(
                          onTap: widget.onTapMenuItem != null
                              ? () => widget.onTapMenuItem!(dish.itemName)
                              : null,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest.withValues(
                                alpha: 0.45,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: badgeColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  dish.itemName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ReportChartHelpers.tr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .reportPageAiDishPrepItemSub,
                                    '${countFmt.format(dish.tomorrowPredictedUnits)} tomorrow · ${countFmt.format(dish.sevenDayPredictedUnits)} in 7d · Avg ${dish.recentDailyAverage.toStringAsFixed(1)}/day',
                                    params: {
                                      'tomorrow': countFmt.format(
                                        dish.tomorrowPredictedUnits,
                                      ),
                                      'week': countFmt.format(
                                        dish.sevenDayPredictedUnits,
                                      ),
                                      'avg': dish.recentDailyAverage
                                          .toStringAsFixed(1),
                                    },
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
          child: sorted.isEmpty
              ? ReportEmptyView(
                  icon: Icons.restaurant_menu_rounded,
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiDishPrepEmptyTitle,
                    'No Dish Demand Data Yet',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiDishPrepEmptySubtitle,
                    'Record menu item sales to forecast tomorrow\'s and 7-day prep quantities.',
                  ),
                )
              : SfCartesianChart(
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
                  series: <CartesianSeries<DishDemandForecast, String>>[
                    BarSeries<DishDemandForecast, String>(
                      name: showSevenDay
                          ? ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiDishSevenDaySeries,
                              '7-Day Units',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiDishTomorrowSeries,
                              'Tomorrow Units',
                            ),
                      dataSource: topChart,
                      xValueMapper: (d, _) => d.itemName,
                      yValueMapper: (d, _) => showSevenDay
                          ? d.sevenDayPredictedUnits
                          : d.tomorrowPredictedUnits,
                      pointColorMapper: (d, _) => switch (d.category) {
                        MenuEngineeringCategory.star => warningColor,
                        MenuEngineeringCategory.plowhorse => infoColor,
                        MenuEngineeringCategory.puzzle => purpleColor,
                        MenuEngineeringCategory.dog => positiveColor,
                      },
                      dataLabelSettings: DataLabelSettings(
                        isVisible: true,
                        textStyle: ReportChartHelpers.axisLabelStyle(context),
                      ),
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(6),
                      ),
                      onPointTap: widget.onTapMenuItem == null
                          ? null
                          : (details) {
                              final idx = details.pointIndex;
                              if (idx != null &&
                                  idx >= 0 &&
                                  idx < topChart.length) {
                                widget.onTapMenuItem!(topChart[idx].itemName);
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
}
