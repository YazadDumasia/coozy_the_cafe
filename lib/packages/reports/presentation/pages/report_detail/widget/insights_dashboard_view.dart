import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/demand_insights.dart';
import '../../../../domain/entities/report_category.dart';
import '../../../utils/report_theme_colors.dart';
import 'insights/insights_bcg_and_combos_card.dart';
import 'insights/insights_burn_rate_and_reorder_card.dart';
import 'insights/insights_dish_prep_card.dart';
import 'insights/insights_executive_brief_card.dart';
import 'insights/insights_forecast_card.dart';
import 'insights/insights_peak_hours_card.dart';
import 'insights/insights_what_if_models.dart';
import 'report_chart_helpers.dart';

class InsightsDashboardView extends StatefulWidget {
  const InsightsDashboardView({
    super.key,
    required this.insights,
    this.onNavigateReport,
    this.onTapMenuItem,
    this.onTapInventoryItem,
    this.onTapPeakHour,
    this.onAskAiAssistant,
    this.onOpenStockAlerts,
    this.onOpenPurchases,
    this.onOpenCombos,
    this.onOpenReservations,
  });

  final DemandInsights insights;
  final ValueChanged<ReportType>? onNavigateReport;
  final ValueChanged<String>? onTapMenuItem;
  final ValueChanged<String>? onTapInventoryItem;
  final ValueChanged<int>? onTapPeakHour;
  final ValueChanged<String>? onAskAiAssistant;
  final VoidCallback? onOpenStockAlerts;
  final VoidCallback? onOpenPurchases;
  final VoidCallback? onOpenCombos;
  final VoidCallback? onOpenReservations;

  @override
  State<InsightsDashboardView> createState() => _InsightsDashboardViewState();
}

class _InsightsDashboardViewState extends State<InsightsDashboardView> {
  late final ValueNotifier<InsightsSimulationParams> _simParamsNotifier;

  @override
  void initState() {
    super.initState();
    _simParamsNotifier = ValueNotifier<InsightsSimulationParams>(
      const InsightsSimulationParams(),
    );
  }

  @override
  void dispose() {
    _simParamsNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final insights = widget.insights;
    final scheme = Theme.of(context).colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);
    final tealColor = ReportThemeColors.accentTeal(context);

    final starCount = insights.menuMatrixItems
        .where((m) => m.category == MenuEngineeringCategory.star)
        .length;

    return ValueListenableBuilder<InsightsSimulationParams>(
      valueListenable: _simParamsNotifier,
      builder: (context, simParams, _) {
        final sim = InsightsSimulationSnapshot.compute(insights, simParams);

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
                    value: sim.projectedTomorrowSales,
                    decimalDigits: 0,
                  ),
                  subtitle: sim.projectedTomorrowOrders > 0
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiTomorrowOrdersSub,
                          '~${countFormat.format(sim.projectedTomorrowOrders)} orders expected tomorrow',
                          params: {
                            'count': countFormat.format(
                              sim.projectedTomorrowOrders,
                            ),
                          },
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiHoltWintersSub,
                          'Weekday-seasonal forecast',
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
                    '${countFormat.format(sim.urgentStockoutCount)} Items',
                    params: {
                      'count': countFormat.format(sim.urgentStockoutCount),
                    },
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiDepletingSoonSub,
                    'Depleting in <= ${simParams.bufferDays} days',
                    params: {'days': '${simParams.bufferDays}'},
                  ),
                  icon: Icons.warning_amber_rounded,
                  accentColor: sim.urgentStockoutCount > 0
                      ? scheme.error
                      : tealColor,
                  onTap: widget.onNavigateReport != null
                      ? () =>
                            widget.onNavigateReport!(ReportType.inventoryStock)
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
                      ? () =>
                            widget.onNavigateReport!(ReportType.menuEngineering)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 16),
            InsightsExecutiveBriefCard(
              insights: insights,
              params: simParams,
              snapshot: sim,
              onParamsChanged: (next) => _simParamsNotifier.value = next,
              onAskAiAssistant: widget.onAskAiAssistant,
            ),
            const SizedBox(height: 16),
            shared.ResponsiveChartGrid(
              children: [
                InsightsForecastCard(
                  insights: insights,
                  params: simParams,
                  snapshot: sim,
                ),
                InsightsPeakHoursCard(
                  insights: insights,
                  onTapPeakHour: widget.onTapPeakHour,
                  onOpenReservations: widget.onOpenReservations,
                ),
                InsightsDishPrepCard(
                  dishes: sim.dishForecasts,
                  onTapMenuItem: widget.onTapMenuItem,
                ),
                InsightsBurnRateChartCard(
                  insights: insights,
                  params: simParams,
                  snapshot: sim,
                  onTapInventoryItem: widget.onTapInventoryItem,
                ),
                InsightsReorderPlanCard(
                  params: simParams,
                  snapshot: sim,
                  onTapInventoryItem: widget.onTapInventoryItem,
                  onOpenStockAlerts: widget.onOpenStockAlerts,
                  onOpenPurchases: widget.onOpenPurchases,
                ),
                InsightsBcgMatrixCard(
                  matrixItems: insights.menuMatrixItems,
                  onTapMenuItem: widget.onTapMenuItem,
                ),
                InsightsMenuActionsCard(
                  matrixItems: insights.menuMatrixItems,
                  onTapMenuItem: widget.onTapMenuItem,
                  onNavigateReport: widget.onNavigateReport,
                ),
                InsightsComboOpportunitiesCard(
                  combos: insights.comboOpportunities,
                  onTapMenuItem: widget.onTapMenuItem,
                  onOpenCombos: widget.onOpenCombos,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
