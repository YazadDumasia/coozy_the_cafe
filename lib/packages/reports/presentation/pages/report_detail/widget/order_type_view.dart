import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/order_type_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class OrderTypeView extends StatefulWidget {
  const OrderTypeView({super.key, required this.entries, this.onOrderTypeTap});

  final List<OrderTypeEntry> entries;
  final ValueChanged<OrderTypeEntry>? onOrderTypeTap;

  @override
  State<OrderTypeView> createState() => _OrderTypeViewState();
}

class _OrderTypeViewState extends State<OrderTypeView> {
  late final ValueNotifier<bool> _byOrdersNotifier;
  late final ValueNotifier<bool> _asBarNotifier;

  @override
  void initState() {
    super.initState();
    _byOrdersNotifier = ValueNotifier<bool>(false);
    _asBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _byOrdersNotifier.dispose();
    _asBarNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.storefront_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyOrderTypeTitle,
          'No Order Channel Data',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyOrderTypeSubtitle,
          'No orders match the selected date range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final countFmt = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);

    final totalRevenue = entries.fold<double>(
      0.0,
      (sum, e) => sum + e.totalRevenue,
    );
    final totalCompleted = entries.fold<int>(
      0,
      (sum, e) => sum + e.completedOrders,
    );
    final totalCanceled = entries.fold<int>(
      0,
      (sum, e) => sum + e.canceledOrders,
    );
    final totalCanceledAmount = entries.fold<double>(
      0.0,
      (sum, e) => sum + e.canceledAmount,
    );
    final overallAov = totalCompleted > 0 ? totalRevenue / totalCompleted : 0.0;

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageOrderCompletedOrders,
                'Completed Orders',
              ),
              value: countFmt.format(totalCompleted),
              icon: Icons.check_circle_outline_rounded,
              accentColor: positiveColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageOrderChannelRevenue,
                'Channel Revenue',
              ),
              value: core.CurrencyFormatter.format(value: totalRevenue),
              icon: Icons.storefront_rounded,
              accentColor: scheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAvgOrderValue,
                'Avg Order Value',
              ),
              value: core.CurrencyFormatter.format(value: overallAov),
              icon: Icons.receipt_rounded,
              accentColor: ReportThemeColors.info(context),
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageOrderCanceledOrders,
                'Canceled Orders',
              ),
              value: countFmt.format(totalCanceled),
              subtitle: core.CurrencyFormatter.format(
                value: totalCanceledAmount,
              ),
              icon: Icons.cancel_outlined,
              accentColor: totalCanceled > 0
                  ? scheme.error
                  : scheme.onSurfaceVariant,
              valueColor: totalCanceled > 0 ? scheme.error : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _byOrdersNotifier,
              builder: (context, byOrders, _) {
                return ValueListenableBuilder<bool>(
                  valueListenable: _asBarNotifier,
                  builder: (context, asBar, _) {
                    final totalMetric = byOrders
                        ? totalCompleted.toDouble()
                        : totalRevenue;
                    return shared.AnalyticsChartCard(
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageOrderShareTitle,
                        'Channel Revenue Share',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageOrderShareSubtitle,
                        'Dine-in, takeaway, and delivery contribution',
                      ),
                      icon: Icons.pie_chart_outline_rounded,
                      accentColor: scheme.primary,
                      actions: [
                        shared.AnalyticsChartSwitchAction(
                          icon: Icons.swap_horiz_rounded,
                          tooltip: byOrders
                              ? ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToRevenue,
                                  'Switch to Revenue',
                                )
                              : ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToCount,
                                  'Switch to Count',
                                ),
                          isSelected: byOrders,
                          onPressed: () =>
                              _byOrdersNotifier.value = !byOrders,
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
                          onPressed: () => _asBarNotifier.value = !asBar,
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
                                numberFormat: byOrders
                                    ? countFmt
                                    : ReportChartHelpers.compactCurrencyFormat(),
                              ),
                              tooltipBehavior: ReportChartHelpers.tooltip(),
                              series: <CartesianSeries>[
                                BarSeries<OrderTypeEntry, String>(
                                  name: byOrders
                                      ? ReportChartHelpers.tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .reportPageColumnCompleted,
                                          'Completed',
                                        )
                                      : ReportChartHelpers.tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .reportPageChartRevenue,
                                          'Revenue',
                                        ),
                                  dataSource: entries.reversed.toList(),
                                  xValueMapper: (e, _) => e.orderType,
                                  yValueMapper: (e, _) => byOrders
                                      ? e.completedOrders
                                      : e.totalRevenue,
                                  pointColorMapper: (_, i) =>
                                      palette[i % palette.length],
                                  onPointTap: _handleTap(
                                    entries.reversed.toList(),
                                  ),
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
                                DoughnutSeries<OrderTypeEntry, String>(
                                  dataSource: entries,
                                  xValueMapper: (e, _) => e.orderType,
                                  yValueMapper: (e, _) => byOrders
                                      ? e.completedOrders
                                      : e.totalRevenue,
                                  onPointTap: _handleTap(entries),
                                  dataLabelMapper: (e, _) =>
                                      ReportChartHelpers.formatSharePct(
                                        byOrders
                                            ? e.completedOrders.toDouble()
                                            : e.totalRevenue,
                                        totalMetric,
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
            shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageOrderVsCanceledTitle,
                'Completed vs Canceled & Avg Ticket',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageOrderVsCanceledSubtitle,
                'Fulfillment volume compared with cancellation counts',
              ),
              icon: Icons.bar_chart_rounded,
              accentColor: ReportThemeColors.accentTeal(context),
              child: SfCartesianChart(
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
                axes: <ChartAxis>[
                  NumericAxis(
                    name: 'aovAxis',
                    opposedPosition: true,
                    minimum: 0,
                    axisLine: const AxisLine(width: 0),
                    majorTickLines: const MajorTickLines(size: 0),
                    majorGridLines: const MajorGridLines(width: 0),
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                  ),
                ],
                tooltipBehavior: ReportChartHelpers.tooltip(),
                series: <CartesianSeries>[
                  ColumnSeries<OrderTypeEntry, String>(
                    name: ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageColumnCompleted,
                      'Completed',
                    ),
                    dataSource: entries,
                    xValueMapper: (e, _) => e.orderType,
                    yValueMapper: (e, _) => e.completedOrders,
                    onPointTap: _handleTap(entries),
                    color: positiveColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                    animationDuration: 0,
                  ),
                  ColumnSeries<OrderTypeEntry, String>(
                    name: ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageColumnCanceled,
                      'Canceled',
                    ),
                    dataSource: entries,
                    xValueMapper: (e, _) => e.orderType,
                    yValueMapper: (e, _) => e.canceledOrders,
                    onPointTap: _handleTap(entries),
                    color: scheme.error,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                    animationDuration: 0,
                  ),
                  LineSeries<OrderTypeEntry, String>(
                    name: ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageAvgTicketSeries,
                      'Avg Ticket',
                    ),
                    yAxisName: 'aovAxis',
                    dataSource: entries,
                    xValueMapper: (e, _) => e.orderType,
                    yValueMapper: (e, _) => e.averageOrderValue,
                    onPointTap: _handleTap(entries),
                    color: ReportThemeColors.warning(context),
                    width: 2.2,
                    markerSettings: MarkerSettings(
                      isVisible: true,
                      color: ReportThemeColors.warning(context),
                    ),
                    animationDuration: 0,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (int i = 0; i < entries.length; i++)
          _buildChannelCard(
            context,
            entry: entries[i],
            color: palette[i % palette.length],
            totalRevenue: totalRevenue,
            countFmt: countFmt,
          ),
      ],
    );
  }

  Widget _buildChannelCard(
    BuildContext context, {
    required OrderTypeEntry entry,
    required Color color,
    required double totalRevenue,
    required NumberFormat countFmt,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sharePct = totalRevenue > 0
        ? (entry.totalRevenue / totalRevenue) * 100
        : 0.0;
    final avgTicketFormatted = core.CurrencyFormatter.format(
      value: entry.averageOrderValue,
    );
    final canceledAmtFormatted = core.CurrencyFormatter.format(
      value: entry.canceledAmount,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onOrderTypeTap != null
            ? () => widget.onOrderTypeTap!(entry)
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
                      entry.orderType,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${core.CurrencyFormatter.format(value: entry.totalRevenue)} (${sharePct.toStringAsFixed(1)}%)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (widget.onOrderTypeTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: totalRevenue > 0
                      ? (entry.totalRevenue / totalRevenue).clamp(0.0, 1.0)
                      : 0.0,
                  minHeight: 7,
                  color: color,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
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
                      'Orders: ${countFmt.format(entry.completedOrders)}',
                      params: {'count': countFmt.format(entry.completedOrders)},
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageOrderAvgTicket,
                      'Avg Ticket: $avgTicketFormatted',
                      params: {'amount': avgTicketFormatted},
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (entry.canceledOrders > 0)
                    Text(
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageOrderCanceledDetail,
                        'Canceled: ${countFmt.format(entry.canceledOrders)} ($canceledAmtFormatted)',
                        params: {
                          'count': countFmt.format(entry.canceledOrders),
                          'amount': canceledAmtFormatted,
                        },
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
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

  void Function(ChartPointDetails)? _handleTap(List<OrderTypeEntry> list) {
    final cb = widget.onOrderTypeTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        cb(list[idx]);
      }
    };
  }
}
