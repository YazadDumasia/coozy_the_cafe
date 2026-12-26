import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/customer_insight_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class CustomerInsightsView extends StatefulWidget {
  const CustomerInsightsView({
    super.key,
    required this.entries,
    this.onCustomerTap,
  });

  final List<CustomerInsightEntry> entries;
  final ValueChanged<CustomerInsightEntry>? onCustomerTap;

  @override
  State<CustomerInsightsView> createState() => _CustomerInsightsViewState();
}

class _CustomerInsightsViewState extends State<CustomerInsightsView> {
  late final ValueNotifier<bool> _tierBySpendNotifier;
  late final ValueNotifier<bool> _tierAsBarNotifier;
  late final ValueNotifier<bool> _topByOrdersNotifier;

  @override
  void initState() {
    super.initState();
    _tierBySpendNotifier = ValueNotifier<bool>(false);
    _tierAsBarNotifier = ValueNotifier<bool>(false);
    _topByOrdersNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _tierBySpendNotifier.dispose();
    _tierAsBarNotifier.dispose();
    _topByOrdersNotifier.dispose();
    super.dispose();
  }

  Color _tierColor(BuildContext context, String tier) {
    final scheme = Theme.of(context).colorScheme;
    return switch (tier.toUpperCase()) {
      'VIP' => ReportThemeColors.accentPurple(context),
      'GOLD' => ReportThemeColors.warning(context),
      'SILVER' => ReportThemeColors.info(context),
      _ => scheme.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.people_alt_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyCustomerTitle,
          'No Customer Data',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyCustomerSubtitle,
          'No customer orders match the selected date range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();

    final repeatCustomers = entries
        .where((e) => e.customerId > 0 && e.orderCount > 1)
        .length;
    final identifiedCustomers = entries.where((e) => e.customerId > 0).length;
    final repeatRate = identifiedCustomers > 0
        ? (repeatCustomers / identifiedCustomers * 100).toStringAsFixed(1)
        : '0.0';
    final totalSpent = entries.fold<double>(0.0, (s, e) => s + e.totalSpent);
    final totalOrders = entries.fold<int>(0, (s, e) => s + e.orderCount);
    final overallAvg = totalOrders > 0 ? totalSpent / totalOrders : 0.0;

    final Map<String, ({int count, double spend})> tierMap = {};
    for (final e in entries) {
      final tier = e.loyaltyTier.trim().isEmpty ? 'Standard' : e.loyaltyTier;
      final prev = tierMap[tier];
      tierMap[tier] = (
        count: (prev?.count ?? 0) + 1,
        spend: (prev?.spend ?? 0.0) + e.totalSpent,
      );
    }
    final tierBuckets = tierMap.entries
        .map(
          (kv) => _TierBucket(
            tier: kv.key,
            count: kv.value.count,
            spend: kv.value.spend,
            color: _tierColor(context, kv.key),
          ),
        )
        .toList()
      ..sort((a, b) => b.spend.compareTo(a.spend));

    final topCustomers = entries.take(10).toList();

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageCustomerIdentified,
                'Identified Customers',
              ),
              value: countFormat.format(identifiedCustomers),
              icon: Icons.people_alt_rounded,
              accentColor: colorScheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageCustomerRepeatVisitors,
                'Repeat Visitors',
              ),
              value: countFormat.format(repeatCustomers),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageCustRepeatRate,
                '$repeatRate% repeat',
                params: {'pct': repeatRate},
              ),
              icon: Icons.repeat_rounded,
              accentColor: ReportThemeColors.positive(context),
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageCustomerTotalSpend,
                'Total Customer Spend',
              ),
              value: core.CurrencyFormatter.format(value: totalSpent),
              icon: Icons.payments_rounded,
              accentColor: ReportThemeColors.info(context),
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAvgOrderValue,
                'Avg Order Value',
              ),
              value: core.CurrencyFormatter.format(value: overallAvg),
              icon: Icons.receipt_rounded,
              accentColor: ReportThemeColors.warning(context),
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _tierBySpendNotifier,
              builder: (context, bySpend, _) {
                return ValueListenableBuilder<bool>(
                  valueListenable: _tierAsBarNotifier,
                  builder: (context, asBar, _) {
                    final total = tierBuckets.fold<double>(
                      0.0,
                      (s, b) => s + (bySpend ? b.spend : b.count),
                    );
                    return shared.AnalyticsChartCard(
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageCustTierTitle,
                        'Loyalty Tier Distribution',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageCustTierSubtitle,
                        'Customer count and spend across loyalty tiers',
                      ),
                      icon: Icons.stars_rounded,
                      accentColor: ReportThemeColors.accentPurple(context),
                      actions: [
                        shared.AnalyticsChartSwitchAction(
                          icon: Icons.swap_horiz_rounded,
                          tooltip: bySpend
                              ? ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToCount,
                                  'Switch to Count',
                                )
                              : ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToAmount,
                                  'Switch to Revenue Amount',
                                ),
                          isSelected: bySpend,
                          onPressed: () =>
                              _tierBySpendNotifier.value = !bySpend,
                        ),
                        shared.AnalyticsChartSwitchAction(
                          icon: asBar
                              ? Icons.pie_chart_outline_rounded
                              : Icons.bar_chart_rounded,
                          tooltip: asBar
                              ? ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToDoughnut,
                                  'Switch to Doughnut Chart',
                                )
                              : ReportChartHelpers.tr(
                                  context,
                                  shared.LocaleKeys.reportPageChartSwitchToBar,
                                  'Switch to Bar Chart',
                                ),
                          onPressed: () => _tierAsBarNotifier.value = !asBar,
                        ),
                      ],
                      child: asBar
                          ? SfCartesianChart(
                              plotAreaBorderWidth: 0,
                              primaryXAxis: CategoryAxis(
                                labelStyle: ReportChartHelpers.axisLabelStyle(
                                  context,
                                ),
                                majorGridLines: const MajorGridLines(width: 0),
                              ),
                              primaryYAxis: NumericAxis(
                                minimum: 0,
                                axisLine: const AxisLine(width: 0),
                                majorTickLines: const MajorTickLines(size: 0),
                                majorGridLines:
                                    ReportChartHelpers.majorGridLines(context),
                                labelStyle: ReportChartHelpers.axisLabelStyle(
                                  context,
                                ),
                                numberFormat: bySpend
                                    ? ReportChartHelpers.compactCurrencyFormat()
                                    : countFormat,
                              ),
                              tooltipBehavior: ReportChartHelpers.tooltip(),
                              series: <CartesianSeries>[
                                BarSeries<_TierBucket, String>(
                                  name: bySpend
                                      ? ReportChartHelpers.tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .reportPageColumnTotalSpent,
                                          'Total Spent',
                                        )
                                      : ReportChartHelpers.tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .reportPageColumnCustomer,
                                          'Customer',
                                        ),
                                  dataSource: tierBuckets.reversed.toList(),
                                  xValueMapper: (b, _) => b.tier,
                                  yValueMapper: (b, _) =>
                                      bySpend ? b.spend : b.count,
                                  pointColorMapper: (b, _) => b.color,
                                  borderRadius: const BorderRadius.horizontal(
                                    right: Radius.circular(6),
                                  ),
                                  animationDuration: 0,
                                ),
                              ],
                            )
                          : SfCircularChart(
                              legend: ReportChartHelpers.pieLegend(context),
                              tooltipBehavior: ReportChartHelpers.tooltip(),
                              series: <CircularSeries>[
                                DoughnutSeries<_TierBucket, String>(
                                  dataSource: tierBuckets,
                                  xValueMapper: (b, _) => b.tier,
                                  yValueMapper: (b, _) =>
                                      bySpend ? b.spend : b.count,
                                  pointColorMapper: (b, _) => b.color,
                                  dataLabelMapper: (b, _) =>
                                      ReportChartHelpers.formatSharePct(
                                        bySpend
                                            ? b.spend
                                            : b.count.toDouble(),
                                        total,
                                      ),
                                  dataLabelSettings: DataLabelSettings(
                                    isVisible: true,
                                    labelPosition:
                                        ChartDataLabelPosition.outside,
                                    textStyle:
                                        ReportChartHelpers.axisLabelStyle(
                                          context,
                                        ),
                                  ),
                                  innerRadius: '58%',
                                  animationDuration: 0,
                                ),
                              ],
                            ),
                    );
                  },
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _topByOrdersNotifier,
              builder: (context, byOrders, _) {
                final orderedTop = List<CustomerInsightEntry>.of(topCustomers)
                  ..sort(
                    (a, b) => byOrders
                        ? b.orderCount.compareTo(a.orderCount)
                        : b.totalSpent.compareTo(a.totalSpent),
                  );
                final reversed = orderedTop.reversed.toList();

                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageCustTopTitle,
                    'Top 10 Customers Leaderboard',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageCustTopSubtitle,
                    'Tap a customer bar to view full order & loyalty history',
                  ),
                  icon: Icons.leaderboard_rounded,
                  accentColor: colorScheme.primary,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: Icons.swap_horiz_rounded,
                      tooltip: byOrders
                          ? ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToAmount,
                              'Switch to Revenue Amount',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToCount,
                              'Switch to Count',
                            ),
                      isSelected: byOrders,
                      onPressed: () =>
                          _topByOrdersNotifier.value = !byOrders,
                    ),
                  ],
                  child: SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      maximumLabelWidth: 130,
                    ),
                    primaryYAxis: NumericAxis(
                      minimum: 0,
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      numberFormat: byOrders
                          ? countFormat
                          : ReportChartHelpers.compactCurrencyFormat(),
                    ),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    zoomPanBehavior: ReportChartHelpers.yZoomPan(),
                    series: <CartesianSeries>[
                      BarSeries<CustomerInsightEntry, String>(
                        name: byOrders
                            ? ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnOrders,
                                'Orders',
                              )
                            : ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnTotalSpent,
                                'Total Spent',
                              ),
                        dataSource: reversed,
                        xValueMapper: (e, _) => e.customerName,
                        yValueMapper: (e, _) =>
                            byOrders ? e.orderCount : e.totalSpent,
                        pointColorMapper: (e, _) =>
                            _tierColor(context, e.loyaltyTier),
                        onPointTap: widget.onCustomerTap == null
                            ? null
                            : (d) {
                                final idx = d.pointIndex;
                                if (idx != null &&
                                    idx >= 0 &&
                                    idx < reversed.length) {
                                  widget.onCustomerTap!(reversed[idx]);
                                }
                              },
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(6),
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
        const SizedBox(height: 16),
        for (final entry in entries)
          _buildCustomerCard(context, entry, countFormat),
      ],
    );
  }

  Widget _buildCustomerCard(
    BuildContext context,
    CustomerInsightEntry entry,
    NumberFormat countFormat,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tierColor = _tierColor(context, entry.loyaltyTier);
    final totalSpentFormatted = core.CurrencyFormatter.format(
      value: entry.totalSpent,
    );
    final avgOrderFormatted = core.CurrencyFormatter.format(
      value: entry.avgOrderValue,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onCustomerTap != null
            ? () => widget.onCustomerTap!(entry)
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.customerName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tierColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      entry.loyaltyTier,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: tierColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (widget.onCustomerTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageCustomerOrdersCount,
                      'Orders: ${countFormat.format(entry.orderCount)}',
                      params: {'count': countFormat.format(entry.orderCount)},
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageCustomerTotalSpentAmount,
                      'Total Spent: $totalSpentFormatted',
                      params: {'amount': totalSpentFormatted},
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageCustomerAvgOrder,
                      'Avg Order: $avgOrderFormatted',
                      params: {'amount': avgOrderFormatted},
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (entry.pointsBalance > 0)
                    Text(
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageCustomerPoints,
                        'Points: ${countFormat.format(entry.pointsBalance)}',
                        params: {
                          'points': countFormat.format(entry.pointsBalance),
                        },
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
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

class _TierBucket {
  const _TierBucket({
    required this.tier,
    required this.count,
    required this.spend,
    required this.color,
  });

  final String tier;
  final int count;
  final double spend;
  final Color color;
}
