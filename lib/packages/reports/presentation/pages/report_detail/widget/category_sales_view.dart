import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/category_sales_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class CategorySalesView extends StatefulWidget {
  const CategorySalesView({
    super.key,
    required this.entries,
    this.onCategoryTap,
  });

  final List<CategorySalesEntry> entries;
  final ValueChanged<CategorySalesEntry>? onCategoryTap;

  @override
  State<CategorySalesView> createState() => _CategorySalesViewState();
}

class _CategorySalesViewState extends State<CategorySalesView> {
  late final ValueNotifier<bool> _shareByQtyNotifier;
  late final ValueNotifier<bool> _shareAsBarNotifier;

  @override
  void initState() {
    super.initState();
    _shareByQtyNotifier = ValueNotifier<bool>(false);
    _shareAsBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _shareByQtyNotifier.dispose();
    _shareAsBarNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.category_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyCategorySalesTitle,
          'No Category Sales Data',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyCategorySalesSubtitle,
          'No menu item sales match the selected date range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);

    final totalQty = entries.fold<int>(0, (s, e) => s + e.quantitySold);
    final totalRevenue = entries.fold<double>(0.0, (s, e) => s + e.totalAmount);
    final totalProfit = entries.fold<double>(0.0, (s, e) => s + e.profit);
    final maxQty = entries.fold<int>(
      1,
      (max, e) => e.quantitySold > max ? e.quantitySold : max,
    );
    final topCategory = entries.reduce(
      (a, b) => a.totalAmount >= b.totalAmount ? a : b,
    );

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageColumnItemsSold,
                'Items Sold',
              ),
              value: countFormat.format(totalQty),
              subtitle: '${countFormat.format(entries.length)} ${ReportChartHelpers.tr(context, shared.LocaleKeys.reportPageColumnCategory, 'Category')}',
              icon: Icons.category_rounded,
              accentColor: colorScheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageChartRevenue,
                'Revenue',
              ),
              value: core.CurrencyFormatter.format(value: totalRevenue),
              icon: Icons.payments_rounded,
              accentColor: ReportThemeColors.info(context),
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageChartProfit,
                'Profit',
              ),
              value: core.CurrencyFormatter.format(value: totalProfit),
              icon: Icons.trending_up_rounded,
              accentColor: totalProfit >= 0 ? positiveColor : colorScheme.error,
              valueColor: totalProfit >= 0 ? positiveColor : colorScheme.error,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageCatTopCategory,
                'Top Category',
              ),
              value: topCategory.categoryName,
              subtitle: core.CurrencyFormatter.format(
                value: topCategory.totalAmount,
              ),
              icon: Icons.star_rounded,
              accentColor: ReportThemeColors.warning(context),
              onTap: widget.onCategoryTap != null
                  ? () => widget.onCategoryTap!(topCategory)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _shareByQtyNotifier,
              builder: (context, byQty, _) {
                return ValueListenableBuilder<bool>(
                  valueListenable: _shareAsBarNotifier,
                  builder: (context, asBar, _) {
                    final slices =
                        ReportChartHelpers.buildTopSlices<CategorySalesEntry>(
                          context: context,
                          items: entries,
                          labelOf: (e) => e.categoryName,
                          valueOf: (e) =>
                              byQty ? e.quantitySold.toDouble() : e.totalAmount,
                          topCount: 5,
                        );
                    final sliceSum = slices.fold<double>(
                      0.0,
                      (s, e) => s + e.value,
                    );

                    return shared.AnalyticsChartCard(
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageCatShareTitle,
                        'Category Share',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageCatShareSubtitle,
                        'Top 5 categories compared with others',
                      ),
                      icon: Icons.pie_chart_outline_rounded,
                      accentColor: colorScheme.primary,
                      actions: [
                        shared.AnalyticsChartSwitchAction(
                          icon: Icons.swap_horiz_rounded,
                          tooltip: byQty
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
                                      .reportPageChartSwitchToQuantity,
                                  'Switch to Quantity',
                                ),
                          isSelected: byQty,
                          onPressed: () =>
                              _shareByQtyNotifier.value = !byQty,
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
                          onPressed: () => _shareAsBarNotifier.value = !asBar,
                        ),
                      ],
                      child: slices.isEmpty
                          ? const ReportEmptyView()
                          : asBar
                          ? SfCartesianChart(
                              plotAreaBorderWidth: 0,
                              primaryXAxis: CategoryAxis(
                                labelStyle: ReportChartHelpers.axisLabelStyle(
                                  context,
                                ),
                                majorGridLines: const MajorGridLines(width: 0),
                                maximumLabelWidth: 120,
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
                                numberFormat: byQty
                                    ? countFormat
                                    : ReportChartHelpers.compactCurrencyFormat(),
                              ),
                              tooltipBehavior: ReportChartHelpers.tooltip(),
                              series: <CartesianSeries>[
                                BarSeries<
                                  ReportChartSlice<CategorySalesEntry>,
                                  String
                                >(
                                  name: byQty
                                      ? ReportChartHelpers.tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .reportPageChartQtySold,
                                          'Qty Sold',
                                        )
                                      : ReportChartHelpers.tr(
                                          context,
                                          shared
                                              .LocaleKeys
                                              .reportPageChartRevenue,
                                          'Revenue',
                                        ),
                                  dataSource: slices.reversed.toList(),
                                  xValueMapper: (s, _) => s.label,
                                  yValueMapper: (s, _) => s.value,
                                  pointColorMapper: (_, i) =>
                                      palette[i % palette.length],
                                  onPointTap: (d) {
                                    final rev = slices.reversed.toList();
                                    final idx = d.pointIndex;
                                    if (idx != null &&
                                        idx >= 0 &&
                                        idx < rev.length) {
                                      final s = rev[idx];
                                      if (!s.isOthers &&
                                          s.source != null &&
                                          widget.onCategoryTap != null) {
                                        widget.onCategoryTap!(s.source!);
                                      }
                                    }
                                  },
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
                                DoughnutSeries<
                                  ReportChartSlice<CategorySalesEntry>,
                                  String
                                >(
                                  dataSource: slices,
                                  xValueMapper: (s, _) => s.label,
                                  yValueMapper: (s, _) => s.value,
                                  onPointTap: (d) {
                                    final idx = d.pointIndex;
                                    if (idx != null &&
                                        idx >= 0 &&
                                        idx < slices.length) {
                                      final s = slices[idx];
                                      if (!s.isOthers &&
                                          s.source != null &&
                                          widget.onCategoryTap != null) {
                                        widget.onCategoryTap!(s.source!);
                                      }
                                    }
                                  },
                                  dataLabelMapper: (s, _) =>
                                      ReportChartHelpers.formatSharePct(
                                        s.value,
                                        sliceSum,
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
                                  innerRadius: '56%',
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
                shared.LocaleKeys.reportPageCatCompareTitle,
                'Revenue, Cost & Profit by Category',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageCatCompareSubtitle,
                'Tap a category bar to view its menu items',
              ),
              icon: Icons.bar_chart_rounded,
              accentColor: ReportThemeColors.accentTeal(context),
              child: SfCartesianChart(
                plotAreaBorderWidth: 0,
                legend: ReportChartHelpers.bottomLegend(context),
                primaryXAxis: CategoryAxis(
                  labelStyle: ReportChartHelpers.axisLabelStyle(context),
                  majorGridLines: const MajorGridLines(width: 0),
                  labelRotation: entries.length > 5 ? -30 : 0,
                  maximumLabelWidth: 110,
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
                series: <CartesianSeries>[
                  ColumnSeries<CategorySalesEntry, String>(
                    name: ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartRevenue,
                      'Revenue',
                    ),
                    dataSource: entries.take(10).toList(),
                    xValueMapper: (e, _) => e.categoryName,
                    yValueMapper: (e, _) => e.totalAmount,
                    onPointTap: _handleBarTap(entries.take(10).toList()),
                    color: colorScheme.primary,
                    animationDuration: 0,
                  ),
                  ColumnSeries<CategorySalesEntry, String>(
                    name: ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageColumnCost,
                      'Cost',
                    ),
                    dataSource: entries.take(10).toList(),
                    xValueMapper: (e, _) => e.categoryName,
                    yValueMapper: (e, _) => e.totalCost,
                    onPointTap: _handleBarTap(entries.take(10).toList()),
                    color: ReportThemeColors.warning(context),
                    animationDuration: 0,
                  ),
                  ColumnSeries<CategorySalesEntry, String>(
                    name: ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartProfit,
                      'Profit',
                    ),
                    dataSource: entries.take(10).toList(),
                    xValueMapper: (e, _) => e.categoryName,
                    yValueMapper: (e, _) => e.profit,
                    onPointTap: _handleBarTap(entries.take(10).toList()),
                    color: positiveColor,
                    animationDuration: 0,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (int i = 0; i < entries.length; i++)
          _buildCategoryCard(
            context,
            entry: entries[i],
            color: palette[i % palette.length],
            totalQty: totalQty,
            maxQty: maxQty,
            countFormat: countFormat,
          ),
      ],
    );
  }

  void Function(ChartPointDetails)? _handleBarTap(
    List<CategorySalesEntry> list,
  ) {
    final cb = widget.onCategoryTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        cb(list[idx]);
      }
    };
  }

  Widget _buildCategoryCard(
    BuildContext context, {
    required CategorySalesEntry entry,
    required Color color,
    required int totalQty,
    required int maxQty,
    required NumberFormat countFormat,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sharePct = totalQty > 0 ? (entry.quantitySold / totalQty) * 100 : 0.0;
    final ratio = entry.quantitySold / maxQty;
    final revFormatted = core.CurrencyFormatter.format(
      value: entry.totalAmount,
    );
    final profitFormatted = core.CurrencyFormatter.format(value: entry.profit);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onCategoryTap != null
            ? () => widget.onCategoryTap!(entry)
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
                      entry.categoryName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageCategorySalesSoldShare,
                      '${countFormat.format(entry.quantitySold)} sold (${sharePct.toStringAsFixed(1)}%)',
                      params: {
                        'qty': countFormat.format(entry.quantitySold),
                        'pct': sharePct.toStringAsFixed(1),
                      },
                    ),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (widget.onCategoryTap != null) ...[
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
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  color: color,
                  backgroundColor: colorScheme.surfaceContainerHighest,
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
                      shared.LocaleKeys.reportPageRevenueValue,
                      'Revenue: $revFormatted',
                      params: {'amount': revFormatted},
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageProfitValue,
                      'Profit: $profitFormatted',
                      params: {'amount': profitFormatted},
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
