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
import 'report_empty_view.dart';

class InsightsDashboardView extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 32 ? bottomInset : 32.0;
    final scrollController = PrimaryScrollController.maybeOf(context);

    return Scrollbar(
      controller: scrollController,
      child: SingleChildScrollView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSummaryCards(context, theme, scheme),
            const SizedBox(height: 24),
            _buildProjectionSection(context, theme, scheme),
            const SizedBox(height: 24),
            _buildHourlyPeakSection(context, theme, scheme),
            const SizedBox(height: 24),
            _buildDepletionSection(context, theme, scheme),
            const SizedBox(height: 24),
            _buildMenuMatrixSection(context, theme, scheme),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final isDesktop = shared.ResponsiveLayout.isDesktop(context);
    final isTablet = shared.ResponsiveLayout.isTablet(context);
    final countFormat = NumberFormat.decimalPattern();
    final urgentCount = insights.depletionForecasts
        .where((d) => d.isUrgentReorder)
        .length;
    final starCount = insights.menuMatrixItems
        .where((m) => m.category == MenuEngineeringCategory.star)
        .length;

    final cards = [
      _KpiMiniCard(
        title:
            context.tr(
              shared.LocaleKeys.reportPageAiProjectedTomorrowTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Projected Tomorrow Sales',
        value: core.CurrencyFormatter.format(
          value: insights.expectedTomorrowSales,
          decimalDigits: 0,
        ),
        icon: Icons.auto_awesome_rounded,
        color: scheme.primary,
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageAiHoltWintersSub,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Holt-Winters double exponential forecast',
        onTap: onNavigateReport != null
            ? () => onNavigateReport!(ReportType.salesTrends)
            : null,
      ),
      _KpiMiniCard(
        title:
            context.tr(
              shared.LocaleKeys.reportPageAiVelocityTrendTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Sales Velocity Trend',
        value:
            '${insights.growthTrendPercentage >= 0 ? '+' : ''}${insights.growthTrendPercentage.toStringAsFixed(1)}%',
        icon: insights.growthTrendPercentage >= 0
            ? Icons.trending_up_rounded
            : Icons.trending_down_rounded,
        color: insights.growthTrendPercentage >= 0
            ? ReportThemeColors.positive(context)
            : ReportThemeColors.warning(context),
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageAiVelocityMomentumSub,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Period-over-period momentum',
        onTap: onNavigateReport != null
            ? () => onNavigateReport!(ReportType.dailySales)
            : null,
      ),
      _KpiMiniCard(
        title:
            context.tr(
              shared.LocaleKeys.reportPageAiUrgentStockoutsTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Urgent Stockouts Risk',
        value:
            context.tr(
              shared.LocaleKeys.reportPageAiItemsCount,
              track: shared.TrackConstants.reportPageTrack,
              params: {'count': countFormat.format(urgentCount)},
            ) ??
            '${countFormat.format(urgentCount)} Items',
        icon: Icons.warning_amber_rounded,
        color: urgentCount > 0
            ? scheme.error
            : ReportThemeColors.accentTeal(context),
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageAiDepletingSoonSub,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Depleting in ≤ 2.5 days',
        onTap: onNavigateReport != null
            ? () => onNavigateReport!(ReportType.inventoryStock)
            : null,
      ),
      _KpiMiniCard(
        title:
            context.tr(
              shared.LocaleKeys.reportPageAiStarItemsTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Star Menu Items',
        value:
            context.tr(
              shared.LocaleKeys.reportPageAiStarsCount,
              track: shared.TrackConstants.reportPageTrack,
              params: {'count': countFormat.format(starCount)},
            ) ??
            '${countFormat.format(starCount)} Stars',
        icon: Icons.star_rounded,
        color: ReportThemeColors.warning(context),
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageAiStarItemsSub,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'High profit + high sales volume',
        onTap: onNavigateReport != null
            ? () => onNavigateReport!(ReportType.menuEngineering)
            : null,
      ),
    ];

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: cards
            .map(
              (c) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: c,
                ),
              ),
            )
            .toList(),
      );
    }

    if (isTablet) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 12),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }

    return Column(
      children: cards
          .map(
            (c) =>
                Padding(padding: const EdgeInsets.only(bottom: 10), child: c),
          )
          .toList(),
    );
  }

  Widget _buildProjectionSection(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final points = insights.salesForecasts;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.trending_up_rounded,
                  color: scheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageAiForecastTitle,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Next 7-Day Demand & Revenue Forecast',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageAiForecastSubtitle,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Projected revenue with confidence interval band',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 260,
              child: points.isEmpty
                  ? ReportEmptyView(
                      icon: Icons.trending_up_rounded,
                      title:
                          context.tr(
                            shared.LocaleKeys.reportPageAiForecastEmptyTitle,
                            track: shared.TrackConstants.reportPageTrack,
                          ) ??
                          'No Forecast Data Available',
                      subtitle:
                          context.tr(
                            shared.LocaleKeys.reportPageAiForecastEmptySubtitle,
                            track: shared.TrackConstants.reportPageTrack,
                          ) ??
                          'Need more historical sales data to project the next 7 days.',
                    )
                  : SfCartesianChart(
                      primaryXAxis: CategoryAxis(
                        labelStyle: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurface,
                        ),
                        majorGridLines: const MajorGridLines(width: 0),
                      ),
                      primaryYAxis: NumericAxis(
                        axisLine: const AxisLine(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        labelStyle: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurface,
                        ),
                        numberFormat: NumberFormat.compactCurrency(
                          symbol: core.CurrencyFormatter.activeSymbol,
                        ),
                      ),
                      tooltipBehavior: TooltipBehavior(enable: true),
                      series: <CartesianSeries<SalesForecastPoint, String>>[
                        SplineAreaSeries<SalesForecastPoint, String>(
                          name:
                              context.tr(
                                shared.LocaleKeys.reportPageAiUpperBoundSeries,
                                track: shared.TrackConstants.reportPageTrack,
                              ) ??
                              'Upper Bound',
                          dataSource: points,
                          xValueMapper: (f, _) =>
                              ReportDateUtils.formatChartLabel(
                                period: f.dateIso,
                                format: SalesPeriodFormat.daily,
                              ),
                          yValueMapper: (f, _) => f.upperBound,
                          color: scheme.primary.withValues(alpha: 0.1),
                          borderColor: scheme.primary.withValues(alpha: 0),
                        ),
                        SplineSeries<SalesForecastPoint, String>(
                          name:
                              context.tr(
                                shared
                                    .LocaleKeys
                                    .reportPageAiPredictedSalesSeries,
                                track: shared.TrackConstants.reportPageTrack,
                              ) ??
                              'Predicted Sales',
                          dataSource: points,
                          xValueMapper: (f, _) =>
                              ReportDateUtils.formatChartLabel(
                                period: f.dateIso,
                                format: SalesPeriodFormat.daily,
                              ),
                          yValueMapper: (f, _) => f.predictedSales,
                          color: scheme.primary,
                          width: 3,
                          markerSettings: const MarkerSettings(
                            isVisible: true,
                            height: 6,
                            width: 6,
                            shape: DataMarkerType.circle,
                          ),
                          dataLabelSettings: DataLabelSettings(
                            isVisible: true,
                            labelAlignment: ChartDataLabelAlignment.top,
                            textStyle: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlyPeakSection(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final hours = insights.hourlyDemands;
    final warningColor = ReportThemeColors.warning(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.access_time_filled_rounded,
                  color: warningColor,
                  size: 24,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageAiPeakHoursTitle,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Peak Rush Hours & Demand Curve',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageAiPeakHoursSubtitle,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Order concentration throughout the day for staffing & kitchen prep optimization',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 220,
              child: SfCartesianChart(
                primaryXAxis: CategoryAxis(
                  majorGridLines: const MajorGridLines(width: 0),
                  labelRotation: -45,
                  labelStyle: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
                primaryYAxis: NumericAxis(
                  axisLine: const AxisLine(width: 0),
                  majorTickLines: const MajorTickLines(size: 0),
                  labelStyle: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurface,
                  ),
                ),
                tooltipBehavior: TooltipBehavior(enable: true),
                series: <CartesianSeries<HourlyDemandPoint, String>>[
                  ColumnSeries<HourlyDemandPoint, String>(
                    name:
                        context.tr(
                          shared.LocaleKeys.reportPageAiOrdersSeries,
                          track: shared.TrackConstants.reportPageTrack,
                        ) ??
                        'Orders',
                    dataSource: hours,
                    xValueMapper: (h, _) => h.timeLabel,
                    yValueMapper: (h, _) => h.orderCount,
                    onPointTap: onTapPeakHour == null
                        ? null
                        : (details) {
                            final idx = details.pointIndex;
                            if (idx != null && idx >= 0 && idx < hours.length) {
                              onTapPeakHour!(hours[idx].hourOfDay);
                            }
                          },
                    pointColorMapper: (h, _) => h.isPeakHour
                        ? warningColor
                        : scheme.primary.withValues(alpha: 0.6),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDepletionSection(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final items = insights.depletionForecasts;
    final tealColor = ReportThemeColors.accentTeal(context);
    final qtyFormat = NumberFormat('#,##0.##');

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.inventory_2_rounded, color: tealColor, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageAiBurnRateTitle,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Inventory Burn Rate & Runout Forecast',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageAiBurnRateSubtitle,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Predicts days until raw stock depletion based on recent consumption velocity',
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
                title:
                    context.tr(
                      shared.LocaleKeys.reportPageAiInventoryEmptyTitle,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'No Inventory Stock Logged',
                subtitle:
                    context.tr(
                      shared.LocaleKeys.reportPageAiInventoryEmptySubtitle,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Add and track inventory items to view burn-rate runout forecasts.',
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (
                    int i = 0;
                    i < (items.length < 6 ? items.length : 6);
                    i++
                  ) ...[
                    if (i > 0) const Divider(height: 1),
                    Builder(
                      builder: (context) {
                        final item = items[i];
                        final statusColor = item.isUrgentReorder
                            ? scheme.error
                            : tealColor;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          onTap: onTapInventoryItem != null
                              ? () => onTapInventoryItem!(item.inventoryName)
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
                                'Stock: ${qtyFormat.format(item.currentStock)} ${item.unit} • Burn rate: ${qtyFormat.format(item.dailyConsumptionRate)} ${item.unit}/day',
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
                                  ? (context.tr(
                                          shared
                                              .LocaleKeys
                                              .reportPageAiAmpleStock,
                                          track: shared
                                              .TrackConstants
                                              .reportPageTrack,
                                        ) ??
                                        'Ample Stock')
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

  Widget _buildMenuMatrixSection(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final items = insights.menuMatrixItems;
    final purpleColor = ReportThemeColors.accentPurple(context);
    final warningColor = ReportThemeColors.warning(context);
    final infoColor = ReportThemeColors.info(context);
    final countFormat = NumberFormat.decimalPattern();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.grid_view_rounded, color: purpleColor, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageAiMatrixTitle,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Smart Menu Engineering (BCG Matrix)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageAiMatrixSubtitle,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Classifies dishes by Sales Volume vs Profit Margin to optimize pricing & menu placement',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (items.isEmpty)
              ReportEmptyView(
                icon: Icons.grid_view_rounded,
                title:
                    context.tr(
                      shared.LocaleKeys.reportPageAiMatrixEmptyTitle,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'No Menu Sales Recorded',
                subtitle:
                    context.tr(
                      shared.LocaleKeys.reportPageAiMatrixEmptySubtitle,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Complete sales orders to classify dishes into the BCG matrix.',
              )
            else
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: items.take(12).map((item) {
                  final (badgeColor, label, icon) = switch (item.category) {
                    MenuEngineeringCategory.star => (
                      warningColor,
                      context.tr(
                            shared.LocaleKeys.reportPageMenuStarLabel,
                            track: shared.TrackConstants.reportPageTrack,
                          ) ??
                          'Star',
                      Icons.star_rounded,
                    ),
                    MenuEngineeringCategory.plowhorse => (
                      infoColor,
                      context.tr(
                            shared.LocaleKeys.reportPageAiWorkhorseLabel,
                            track: shared.TrackConstants.reportPageTrack,
                          ) ??
                          'Workhorse',
                      Icons.flash_on_rounded,
                    ),
                    MenuEngineeringCategory.puzzle => (
                      purpleColor,
                      context.tr(
                            shared.LocaleKeys.reportPageAiHiddenGemLabel,
                            track: shared.TrackConstants.reportPageTrack,
                          ) ??
                          'Hidden Gem',
                      Icons.lightbulb_rounded,
                    ),
                    MenuEngineeringCategory.dog => (
                      scheme.onSurfaceVariant,
                      context.tr(
                            shared.LocaleKeys.reportPageAiUnderperformerLabel,
                            track: shared.TrackConstants.reportPageTrack,
                          ) ??
                          'Underperformer',
                      Icons.low_priority_rounded,
                    ),
                  };

                  return InkWell(
                    onTap: onTapMenuItem != null
                        ? () => onTapMenuItem!(item.name)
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
                                      '$label • ${countFormat.format(item.totalQuantitySold)} sold • ${item.marginPercentage}% margin',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: badgeColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (onTapMenuItem != null) ...[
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

class _KpiMiniCard extends StatelessWidget {
  const _KpiMiniCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.subtitle,
    this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
