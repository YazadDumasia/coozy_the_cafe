import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/discount_tax_entry.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class DiscountTaxView extends StatefulWidget {
  const DiscountTaxView({super.key, required this.entries, this.onPeriodTap});

  final List<DiscountTaxEntry> entries;
  final ValueChanged<DiscountTaxEntry>? onPeriodTap;

  @override
  State<DiscountTaxView> createState() => _DiscountTaxViewState();
}

class _DiscountTaxViewState extends State<DiscountTaxView> {
  late final ValueNotifier<bool> _primaryAsLineNotifier;
  late final ValueNotifier<bool> _rateAsBarNotifier;

  @override
  void initState() {
    super.initState();
    _primaryAsLineNotifier = ValueNotifier<bool>(false);
    _rateAsBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _primaryAsLineNotifier.dispose();
    _rateAsBarNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.receipt_long_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyDiscountTaxTitle,
          'No Discount or Tax Data',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyDiscountTaxSubtitle,
          'No invoices match the selected date range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final infoColor = ReportThemeColors.info(context);
    final warningColor = ReportThemeColors.warning(context);

    final totalGross = entries.fold<double>(0.0, (s, e) => s + e.grossSales);
    final totalDiscount = entries.fold<double>(
      0.0,
      (s, e) => s + e.totalDiscount,
    );
    final totalTaxable = entries.fold<double>(
      0.0,
      (s, e) => s + e.taxableAmount,
    );
    final totalTax = entries.fold<double>(0.0, (s, e) => s + e.totalTax);
    final avgDiscountRate = totalGross > 0
        ? (totalDiscount / totalGross) * 100
        : 0.0;

    final ordered = entries.reversed.toList();

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageGrossSales,
                'Gross Sales',
              ),
              value: core.CurrencyFormatter.format(value: totalGross),
              icon: Icons.receipt_rounded,
              accentColor: infoColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageDiscountTaxTotalDiscounts,
                'Total Discounts',
              ),
              value: core.CurrencyFormatter.format(value: totalDiscount),
              subtitle: '${avgDiscountRate.toStringAsFixed(1)}%',
              icon: Icons.discount_rounded,
              accentColor: scheme.error,
              valueColor: totalDiscount > 0 ? scheme.error : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageDiscountTaxTaxableAmount,
                'Taxable Amount',
              ),
              value: core.CurrencyFormatter.format(value: totalTaxable),
              icon: Icons.account_balance_rounded,
              accentColor: scheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageDiscountTaxTotalTaxCollected,
                'Total Tax Collected',
              ),
              value: core.CurrencyFormatter.format(value: totalTax),
              icon: Icons.percent_rounded,
              accentColor: warningColor,
              valueColor: scheme.primary,
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _primaryAsLineNotifier,
              builder: (context, asLine, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageDiscTaxTrendTitle,
                    'Taxable Sales, Discounts & Tax',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageDiscTaxTrendSubtitle,
                    'Daily taxable base, tax collected, and discount deductions',
                  ),
                  icon: Icons.bar_chart_rounded,
                  accentColor: scheme.primary,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: asLine
                          ? Icons.bar_chart_rounded
                          : Icons.show_chart_rounded,
                      tooltip: asLine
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
                      onPressed: () => _primaryAsLineNotifier.value = !asLine,
                    ),
                  ],
                  child: SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    legend: ReportChartHelpers.bottomLegend(context),
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      labelRotation: ordered.length > 8 ? -40 : 0,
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
                    series: asLine
                        ? <CartesianSeries>[
                            LineSeries<DiscountTaxEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnTaxableAmount,
                                'Taxable Amount',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) =>
                                  ReportDateUtils.formatChartLabel(
                                    period: e.period,
                                    format: SalesPeriodFormat.daily,
                                  ),
                              yValueMapper: (e, _) => e.taxableAmount,
                              onPointTap: _handleTap(ordered),
                              color: scheme.primary,
                              width: 2,
                              animationDuration: 0,
                            ),
                            LineSeries<DiscountTaxEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnTax,
                                'Tax',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) =>
                                  ReportDateUtils.formatChartLabel(
                                    period: e.period,
                                    format: SalesPeriodFormat.daily,
                                  ),
                              yValueMapper: (e, _) => e.totalTax,
                              onPointTap: _handleTap(ordered),
                              color: warningColor,
                              width: 2,
                              animationDuration: 0,
                            ),
                            LineSeries<DiscountTaxEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageTotalDiscount,
                                'Discount',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) =>
                                  ReportDateUtils.formatChartLabel(
                                    period: e.period,
                                    format: SalesPeriodFormat.daily,
                                  ),
                              yValueMapper: (e, _) => e.totalDiscount,
                              onPointTap: _handleTap(ordered),
                              color: scheme.error,
                              width: 2,
                              animationDuration: 0,
                            ),
                          ]
                        : <CartesianSeries>[
                            ColumnSeries<DiscountTaxEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnTaxableAmount,
                                'Taxable Amount',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) =>
                                  ReportDateUtils.formatChartLabel(
                                    period: e.period,
                                    format: SalesPeriodFormat.daily,
                                  ),
                              yValueMapper: (e, _) => e.taxableAmount,
                              onPointTap: _handleTap(ordered),
                              color: scheme.primary,
                              animationDuration: 0,
                            ),
                            ColumnSeries<DiscountTaxEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnTax,
                                'Tax',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) =>
                                  ReportDateUtils.formatChartLabel(
                                    period: e.period,
                                    format: SalesPeriodFormat.daily,
                                  ),
                              yValueMapper: (e, _) => e.totalTax,
                              onPointTap: _handleTap(ordered),
                              color: warningColor,
                              animationDuration: 0,
                            ),
                            ColumnSeries<DiscountTaxEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageTotalDiscount,
                                'Discount',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) =>
                                  ReportDateUtils.formatChartLabel(
                                    period: e.period,
                                    format: SalesPeriodFormat.daily,
                                  ),
                              yValueMapper: (e, _) => e.totalDiscount,
                              onPointTap: _handleTap(ordered),
                              color: scheme.error,
                              animationDuration: 0,
                            ),
                          ],
                  ),
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _rateAsBarNotifier,
              builder: (context, asBar, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageDiscRateTrendTitle,
                    'Discount Rate % Leakage Trend',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageDiscRateTrendSubtitle,
                    'Daily discount percentage of gross sales',
                  ),
                  icon: Icons.trending_down_rounded,
                  accentColor: scheme.error,
                  actions: [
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
                      onPressed: () => _rateAsBarNotifier.value = !asBar,
                    ),
                  ],
                  child: SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      labelRotation: ordered.length > 8 ? -40 : 0,
                    ),
                    primaryYAxis: NumericAxis(
                      minimum: 0,
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      labelFormat: '{value}%',
                    ),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                    series: asBar
                        ? <CartesianSeries>[
                            ColumnSeries<DiscountTaxEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageDiscRateSeries,
                                'Discount Rate %',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) =>
                                  ReportDateUtils.formatChartLabel(
                                    period: e.period,
                                    format: SalesPeriodFormat.daily,
                                  ),
                              yValueMapper: (e, _) => e.discountRatePct,
                              onPointTap: _handleTap(ordered),
                              color: scheme.error.withValues(alpha: 0.8),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
                              ),
                              animationDuration: 0,
                            ),
                          ]
                        : <CartesianSeries>[
                            SplineAreaSeries<DiscountTaxEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageDiscRateSeries,
                                'Discount Rate %',
                              ),
                              dataSource: ordered,
                              xValueMapper: (e, _) =>
                                  ReportDateUtils.formatChartLabel(
                                    period: e.period,
                                    format: SalesPeriodFormat.daily,
                                  ),
                              yValueMapper: (e, _) => e.discountRatePct,
                              onPointTap: _handleTap(ordered),
                              color: scheme.error.withValues(alpha: 0.16),
                              borderColor: scheme.error,
                              borderWidth: 2,
                              markerSettings: MarkerSettings(
                                isVisible: ordered.length <= 45,
                                color: scheme.error,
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
          _buildDailyCard(context, entry, countFormat),
      ],
    );
  }

  void Function(ChartPointDetails)? _handleTap(List<DiscountTaxEntry> list) {
    final cb = widget.onPeriodTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        cb(list[idx]);
      }
    };
  }

  Widget _buildDailyCard(
    BuildContext context,
    DiscountTaxEntry entry,
    NumberFormat countFormat,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final formattedDate = ReportDateUtils.formatPeriod(
      period: entry.period,
      format: SalesPeriodFormat.daily,
    );
    final grossFormatted = core.CurrencyFormatter.format(
      value: entry.grossSales,
    );
    final discountFormatted = core.CurrencyFormatter.format(
      value: entry.totalDiscount,
    );
    final taxFormatted = core.CurrencyFormatter.format(value: entry.totalTax);
    final netFormatted = core.CurrencyFormatter.format(value: entry.netTotal);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onPeriodTap != null
            ? () => widget.onPeriodTap!(entry)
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formattedDate,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageDiscountTaxInvoicesCount,
                          '${countFormat.format(entry.invoiceCount)} invoices',
                          params: {
                            'count': countFormat.format(entry.invoiceCount),
                          },
                        ),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (widget.onPeriodTap != null) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ],
                  ),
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
                      shared.LocaleKeys.reportPageGrossAmount,
                      'Gross: $grossFormatted',
                      params: {'amount': grossFormatted},
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageDiscountRateValue,
                      'Discount: $discountFormatted (${entry.discountRatePct.toStringAsFixed(1)}%)',
                      params: {
                        'amount': discountFormatted,
                        'rate': entry.discountRatePct.toStringAsFixed(1),
                      },
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: entry.totalDiscount > 0 ? colorScheme.error : null,
                    ),
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageTaxValue,
                      'Tax: $taxFormatted',
                      params: {'amount': taxFormatted},
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageNetAmount,
                      'Net: $netFormatted',
                      params: {'amount': netFormatted},
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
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
}
