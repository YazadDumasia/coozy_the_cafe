import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/payment_mode_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class PaymentModeView extends StatefulWidget {
  const PaymentModeView({
    super.key,
    required this.entries,
    this.onEntryTap,
  });

  final List<PaymentModeEntry> entries;
  final ValueChanged<PaymentModeEntry>? onEntryTap;

  @override
  State<PaymentModeView> createState() => _PaymentModeViewState();
}

class _PaymentModeViewState extends State<PaymentModeView> {
  late final ValueNotifier<bool> _showCountMetricNotifier;
  late final ValueNotifier<bool> _showAsBarNotifier;

  @override
  void initState() {
    super.initState();
    _showCountMetricNotifier = ValueNotifier<bool>(false);
    _showAsBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _showCountMetricNotifier.dispose();
    _showAsBarNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) {
      return const ReportEmptyView(icon: Icons.payments_rounded);
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final countFmt = NumberFormat.decimalPattern();
    final entries = widget.entries;

    final totalAmount = entries.fold<double>(0.0, (s, e) => s + e.totalAmount);
    final totalTxns = entries.fold<int>(0, (s, e) => s + e.transactionCount);
    final overallAvg = totalTxns > 0 ? totalAmount / totalTxns : 0.0;
    final topMethod = entries.reduce(
      (a, b) => a.totalAmount >= b.totalAmount ? a : b,
    );

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePaymentTotalCollected,
                'Total Collected',
              ),
              value: core.CurrencyFormatter.format(value: totalAmount),
              icon: Icons.payments_rounded,
              accentColor: scheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageColumnTransactions,
                'Transactions',
              ),
              value: countFmt.format(totalTxns),
              icon: Icons.receipt_long_rounded,
              accentColor: ReportThemeColors.info(context),
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePaymentTopMethod,
                'Top Payment Method',
              ),
              value: topMethod.paymentMethodName,
              subtitle: ReportChartHelpers.formatSharePct(
                topMethod.totalAmount,
                totalAmount,
              ),
              icon: Icons.star_rounded,
              accentColor: ReportThemeColors.accentTeal(context),
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAvgOrderValue,
                'Avg Order Value',
              ),
              value: core.CurrencyFormatter.format(value: overallAvg),
              icon: Icons.analytics_rounded,
              accentColor: ReportThemeColors.warning(context),
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _showCountMetricNotifier,
              builder: (context, byCount, _) {
                return ValueListenableBuilder<bool>(
                  valueListenable: _showAsBarNotifier,
                  builder: (context, asBar, _) {
                    final metricTotal = byCount
                        ? totalTxns.toDouble()
                        : totalAmount;
                    return shared.AnalyticsChartCard(
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPagePaymentShareTitle,
                        'Payment Method Share',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPagePaymentShareSubtitle,
                        'Revenue and transaction distribution by payment mode',
                      ),
                      icon: Icons.pie_chart_outline_rounded,
                      accentColor: scheme.primary,
                      actions: [
                        shared.AnalyticsChartSwitchAction(
                          icon: Icons.swap_horiz_rounded,
                          tooltip: byCount
                              ? ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToAmount,
                                  'Switch to Revenue Amount',
                                )
                              : ReportChartHelpers.tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .reportPageChartSwitchToCount,
                                  'Switch to Count',
                                ),
                          isSelected: byCount,
                          onPressed: () =>
                              _showCountMetricNotifier.value = !byCount,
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
                          onPressed: () => _showAsBarNotifier.value = !asBar,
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
                                maximumLabelWidth: 130,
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
                                numberFormat: byCount
                                    ? countFmt
                                    : ReportChartHelpers.compactCurrencyFormat(),
                              ),
                              tooltipBehavior: ReportChartHelpers.tooltip(),
                              series: <CartesianSeries>[
                                BarSeries<PaymentModeEntry, String>(
                                  name: byCount
                                      ? ReportChartHelpers.tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .reportPageColumnTransactions,
                                          'Transactions',
                                        )
                                      : ReportChartHelpers.tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .reportPageColumnAmount,
                                          'Amount',
                                        ),
                                  dataSource: entries.reversed.toList(),
                                  xValueMapper: (e, _) => e.paymentMethodName,
                                  yValueMapper: (e, _) => byCount
                                      ? e.transactionCount
                                      : e.totalAmount,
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
                                DoughnutSeries<PaymentModeEntry, String>(
                                  dataSource: entries,
                                  xValueMapper: (e, _) => e.paymentMethodName,
                                  yValueMapper: (e, _) => byCount
                                      ? e.transactionCount
                                      : e.totalAmount,
                                  onPointTap: _handleTap(entries),
                                  dataLabelMapper: (e, _) =>
                                      ReportChartHelpers.formatSharePct(
                                        byCount
                                            ? e.transactionCount.toDouble()
                                            : e.totalAmount,
                                        metricTotal,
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
                shared.LocaleKeys.reportPagePaymentVolumeTitle,
                'Transactions & Avg Ticket',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePaymentVolumeSubtitle,
                'Transaction count vs average tender per method',
              ),
              icon: Icons.bar_chart_rounded,
              accentColor: ReportThemeColors.accentTeal(context),
              child: SfCartesianChart(
                plotAreaBorderWidth: 0,
                legend: ReportChartHelpers.bottomLegend(context),
                primaryXAxis: CategoryAxis(
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  majorGridLines: const MajorGridLines(width: 0),
                  labelRotation: entries.length > 5 ? -25 : 0,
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
                axes: <ChartAxis>[
                  NumericAxis(
                    name: 'avgAxis',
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
                  ColumnSeries<PaymentModeEntry, String>(
                    name: ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageColumnTransactions,
                      'Transactions',
                    ),
                    dataSource: entries,
                    xValueMapper: (e, _) => e.paymentMethodName,
                    yValueMapper: (e, _) => e.transactionCount,
                    onPointTap: _handleTap(entries),
                    color: ReportThemeColors.accentTeal(context),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                    animationDuration: 0,
                  ),
                  LineSeries<PaymentModeEntry, String>(
                    name: ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageAvgTicketSeries,
                      'Avg Ticket',
                    ),
                    yAxisName: 'avgAxis',
                    dataSource: entries,
                    xValueMapper: (e, _) => e.paymentMethodName,
                    yValueMapper: (e, _) => e.transactionCount > 0
                        ? e.totalAmount / e.transactionCount
                        : 0.0,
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
          _buildMethodCard(
            context,
            entry: entries[i],
            color: palette[i % palette.length],
            totalAmount: totalAmount,
            countFmt: countFmt,
          ),
      ],
    );
  }

  Widget _buildMethodCard(
    BuildContext context, {
    required PaymentModeEntry entry,
    required Color color,
    required double totalAmount,
    required NumberFormat countFmt,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ratio = totalAmount > 0
        ? (entry.totalAmount / totalAmount).clamp(0.0, 1.0)
        : 0.0;
    final sharePct = totalAmount > 0
        ? (entry.totalAmount / totalAmount * 100).toStringAsFixed(1)
        : '0.0';
    final avgTicket = entry.transactionCount > 0
        ? entry.totalAmount / entry.transactionCount
        : 0.0;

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
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.paymentMethodName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    core.CurrencyFormatter.format(value: entry.totalAmount),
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
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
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
                      shared.LocaleKeys.reportPagePaymentTxCountShort,
                      '${countFmt.format(entry.transactionCount)} txns ($sharePct%)',
                      params: {
                        'count': countFmt.format(entry.transactionCount),
                        'pct': sharePct,
                      },
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageOrderAvgTicket,
                      'Avg Ticket: ${core.CurrencyFormatter.format(value: avgTicket)}',
                      params: {
                        'amount': core.CurrencyFormatter.format(
                          value: avgTicket,
                        ),
                      },
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void Function(ChartPointDetails)? _handleTap(List<PaymentModeEntry> list) {
    final cb = widget.onEntryTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        cb(list[idx]);
      }
    };
  }
}
