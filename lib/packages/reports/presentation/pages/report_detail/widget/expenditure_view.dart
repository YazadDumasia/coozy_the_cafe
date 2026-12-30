import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/expenditure_summary_entry.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

enum _ExpTypeFilter { all, expense, income }

class ExpenditureView extends StatefulWidget {
  const ExpenditureView({
    super.key,
    required this.entries,
    this.format = SalesPeriodFormat.daily,
    this.onSliceTap,
  });

  final List<ExpenditureSummaryEntry> entries;
  final SalesPeriodFormat format;
  final void Function(String categoryName, String type)? onSliceTap;

  @override
  State<ExpenditureView> createState() => _ExpenditureViewState();
}

class _ExpenditureViewState extends State<ExpenditureView> {
  late final ValueNotifier<_ExpTypeFilter> _typeFilterNotifier;
  late final ValueNotifier<bool> _categoryAsBarNotifier;
  late final ValueNotifier<bool> _trendAsLineNotifier;

  @override
  void initState() {
    super.initState();
    _typeFilterNotifier = ValueNotifier<_ExpTypeFilter>(_ExpTypeFilter.all);
    _categoryAsBarNotifier = ValueNotifier<bool>(false);
    _trendAsLineNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _typeFilterNotifier.dispose();
    _categoryAsBarNotifier.dispose();
    _trendAsLineNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.account_balance_wallet_outlined,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyExpenditureTitle,
          'No Expenditure Recorded',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyExpenditureSubtitle,
          'No expense or expenditure entries found for the selected date range.',
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);
    final countFmt = NumberFormat.decimalPattern();

    final totalExpenses = widget.entries
        .where((e) => e.type.toUpperCase() != 'INCOME')
        .fold<double>(0.0, (s, e) => s + e.totalAmount);
    final totalIncome = widget.entries
        .where((e) => e.type.toUpperCase() == 'INCOME')
        .fold<double>(0.0, (s, e) => s + e.totalAmount);
    final netImpact = totalIncome - totalExpenses;
    final totalTxns = widget.entries.fold<int>(
      0,
      (s, e) => s + e.transactionCount,
    );
    final hasExpenses = totalExpenses > 0;
    final hasIncome = totalIncome > 0;

    final availableFilters = <_ExpTypeFilter>[
      _ExpTypeFilter.all,
      if (hasExpenses) _ExpTypeFilter.expense,
      if (hasIncome) _ExpTypeFilter.income,
    ];

    final allAggregated = _aggregateCategories(_ExpTypeFilter.all);
    final allTotal = allAggregated.fold<double>(0.0, (s, e) => s + e.amount);

    final periodTrend = _buildPeriodTrend();

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageExpTotalExpenses,
                'Total Expenses',
              ),
              value: core.CurrencyFormatter.format(value: totalExpenses),
              icon: Icons.arrow_circle_up_rounded,
              accentColor: warningColor,
              valueColor: totalExpenses > 0 ? scheme.error : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageExpOtherIncome,
                'Other Income',
              ),
              value: core.CurrencyFormatter.format(value: totalIncome),
              icon: Icons.arrow_circle_down_rounded,
              accentColor: positiveColor,
              valueColor: totalIncome > 0 ? positiveColor : null,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageExpNetImpact,
                'Net Cash Impact',
              ),
              value: core.CurrencyFormatter.format(value: netImpact),
              icon: Icons.account_balance_wallet_rounded,
              accentColor: netImpact >= 0 ? positiveColor : scheme.error,
              valueColor: netImpact >= 0 ? positiveColor : scheme.error,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageColumnTransactions,
                'Transactions',
              ),
              value: countFmt.format(totalTxns),
              icon: Icons.receipt_long_rounded,
              accentColor: scheme.primary,
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<_ExpTypeFilter>(
              valueListenable: _typeFilterNotifier,
              builder: (context, activeFilter, _) {
                final effectiveFilter = availableFilters.contains(activeFilter)
                    ? activeFilter
                    : _ExpTypeFilter.all;
                final categories = _aggregateCategories(effectiveFilter);
                final catTotal = categories.fold<double>(
                  0.0,
                  (s, e) => s + e.amount,
                );
                final filterName = switch (effectiveFilter) {
                  _ExpTypeFilter.all => ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageExpFilterAll,
                    'All Entries',
                  ),
                  _ExpTypeFilter.expense => ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageExpFilterExpense,
                    'Expenses Only',
                  ),
                  _ExpTypeFilter.income => ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageExpFilterIncome,
                    'Income Only',
                  ),
                };

                return ValueListenableBuilder<bool>(
                  valueListenable: _categoryAsBarNotifier,
                  builder: (context, asBar, _) {
                    return shared.AnalyticsChartCard(
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageExpCategoryShareTitle,
                        'Category Breakdown',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageExpCategoryShareSubtitle,
                        'Filter: $filterName',
                        params: {'filter': filterName},
                      ),
                      icon: Icons.pie_chart_outline_rounded,
                      accentColor: warningColor,
                      actions: [
                        if (availableFilters.length > 1)
                          shared.AnalyticsChartSwitchAction(
                            icon: Icons.filter_list_rounded,
                            tooltip: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageExpSwitchTypeFilter,
                              'Switch Expense / Income Filter',
                            ),
                            isSelected: effectiveFilter != _ExpTypeFilter.all,
                            onPressed: () {
                              final nextIdx =
                                  (availableFilters.indexOf(effectiveFilter) +
                                      1) %
                                  availableFilters.length;
                              _typeFilterNotifier.value =
                                  availableFilters[nextIdx];
                            },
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
                          onPressed: () =>
                              _categoryAsBarNotifier.value = !asBar,
                        ),
                      ],
                      child: categories.isEmpty
                          ? const ReportEmptyView()
                          : asBar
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
                                numberFormat:
                                    ReportChartHelpers.compactCurrencyFormat(),
                              ),
                              tooltipBehavior: ReportChartHelpers.tooltip(),
                              series: <CartesianSeries>[
                                BarSeries<_AggregatedExpenditure, String>(
                                  name: ReportChartHelpers.tr(
                                    context,
                                    shared.LocaleKeys.reportPageColumnAmount,
                                    'Amount',
                                  ),
                                  dataSource: categories
                                      .take(12)
                                      .toList()
                                      .reversed
                                      .toList(),
                                  xValueMapper: (e, _) => e.displayName,
                                  yValueMapper: (e, _) => e.amount,
                                  pointColorMapper: (e, _) =>
                                      e.type.toUpperCase() == 'INCOME'
                                      ? positiveColor
                                      : warningColor,
                                  onPointTap: _handleSliceTap(
                                    categories
                                        .take(12)
                                        .toList()
                                        .reversed
                                        .toList(),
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
                                DoughnutSeries<_AggregatedExpenditure, String>(
                                  dataSource: categories,
                                  xValueMapper: (e, _) => e.displayName,
                                  yValueMapper: (e, _) => e.amount,
                                  onPointTap: _handleSliceTap(categories),
                                  dataLabelMapper: (e, _) =>
                                      ReportChartHelpers.formatSharePct(
                                        e.amount,
                                        catTotal,
                                      ),
                                  dataLabelSettings: DataLabelSettings(
                                    isVisible: categories.length <= 12,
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
              valueListenable: _trendAsLineNotifier,
              builder: (context, asLine, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageExpTrendTitle,
                    'Income vs Expense Trend',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageExpTrendSubtitle,
                    'Cash inflows and outflows over time',
                  ),
                  icon: Icons.show_chart_rounded,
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
                      onPressed: () => _trendAsLineNotifier.value = !asLine,
                    ),
                  ],
                  child: periodTrend.isEmpty
                      ? const ReportEmptyView()
                      : SfCartesianChart(
                          plotAreaBorderWidth: 0,
                          legend: ReportChartHelpers.bottomLegend(context),
                          primaryXAxis: CategoryAxis(
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            majorGridLines: const MajorGridLines(width: 0),
                            labelRotation: periodTrend.length > 8 ? -40 : 0,
                          ),
                          primaryYAxis: NumericAxis(
                            minimum: 0,
                            axisLine: const AxisLine(width: 0),
                            majorTickLines: const MajorTickLines(size: 0),
                            majorGridLines: ReportChartHelpers.majorGridLines(
                              context,
                            ),
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            numberFormat:
                                ReportChartHelpers.compactCurrencyFormat(),
                          ),
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                          series: asLine
                              ? <CartesianSeries>[
                                  SplineAreaSeries<_PeriodCashFlow, String>(
                                    name: ReportChartHelpers.tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .reportPageExpTotalExpenses,
                                      'Total Expenses',
                                    ),
                                    dataSource: periodTrend,
                                    xValueMapper: (p, _) => p.label,
                                    yValueMapper: (p, _) => p.expense,
                                    color: scheme.error.withValues(alpha: 0.16),
                                    borderColor: scheme.error,
                                    borderWidth: 2,
                                    animationDuration: 0,
                                  ),
                                  SplineAreaSeries<_PeriodCashFlow, String>(
                                    name: ReportChartHelpers.tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .reportPageExpOtherIncome,
                                      'Other Income',
                                    ),
                                    dataSource: periodTrend,
                                    xValueMapper: (p, _) => p.label,
                                    yValueMapper: (p, _) => p.income,
                                    color: positiveColor.withValues(
                                      alpha: 0.16,
                                    ),
                                    borderColor: positiveColor,
                                    borderWidth: 2,
                                    animationDuration: 0,
                                  ),
                                ]
                              : <CartesianSeries>[
                                  ColumnSeries<_PeriodCashFlow, String>(
                                    name: ReportChartHelpers.tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .reportPageExpTotalExpenses,
                                      'Total Expenses',
                                    ),
                                    dataSource: periodTrend,
                                    xValueMapper: (p, _) => p.label,
                                    yValueMapper: (p, _) => p.expense,
                                    color: scheme.error.withValues(alpha: 0.85),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(5),
                                    ),
                                    animationDuration: 0,
                                  ),
                                  ColumnSeries<_PeriodCashFlow, String>(
                                    name: ReportChartHelpers.tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .reportPageExpOtherIncome,
                                      'Other Income',
                                    ),
                                    dataSource: periodTrend,
                                    xValueMapper: (p, _) => p.label,
                                    yValueMapper: (p, _) => p.income,
                                    color: positiveColor.withValues(
                                      alpha: 0.85,
                                    ),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(5),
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
        for (final item in allAggregated)
          _buildCategoryCard(
            context,
            item: item,
            total: allTotal,
            countFmt: countFmt,
            positiveColor: positiveColor,
          ),
      ],
    );
  }

  List<_AggregatedExpenditure> _aggregateCategories(_ExpTypeFilter filter) {
    final Map<String, _AggregatedExpenditure> map = {};
    for (final e in widget.entries) {
      final isIncome = e.type.toUpperCase() == 'INCOME';
      if (filter == _ExpTypeFilter.expense && isIncome) continue;
      if (filter == _ExpTypeFilter.income && !isIncome) continue;
      final key = '${e.categoryName}|${e.type}';
      final prev = map[key];
      map[key] = _AggregatedExpenditure(
        displayName: '${e.categoryName} (${e.type})',
        categoryName: e.categoryName,
        type: e.type,
        amount: (prev?.amount ?? 0.0) + e.totalAmount,
        txCount: (prev?.txCount ?? 0) + e.transactionCount,
      );
    }
    return map.values.toList()..sort((a, b) => b.amount.compareTo(a.amount));
  }

  List<_PeriodCashFlow> _buildPeriodTrend() {
    final Map<String, ({double exp, double inc, String? s, String? e})> byP =
        {};
    for (final entry in widget.entries) {
      if (entry.period.isEmpty) continue;
      final prev = byP[entry.period];
      final isIncome = entry.type.toUpperCase() == 'INCOME';
      byP[entry.period] = (
        exp: (prev?.exp ?? 0.0) + (isIncome ? 0.0 : entry.totalAmount),
        inc: (prev?.inc ?? 0.0) + (isIncome ? entry.totalAmount : 0.0),
        s: prev?.s ?? entry.startDate,
        e: prev?.e ?? entry.endDate,
      );
    }
    final keys = byP.keys.toList()..sort();
    return keys.map((k) {
      final row = byP[k]!;
      return _PeriodCashFlow(
        label: ReportDateUtils.formatChartLabel(
          period: k,
          format: widget.format,
          startDate: row.s,
          endDate: row.e,
        ),
        expense: row.exp,
        income: row.inc,
      );
    }).toList();
  }

  void Function(ChartPointDetails)? _handleSliceTap(
    List<_AggregatedExpenditure> list,
  ) {
    final cb = widget.onSliceTap;
    if (cb == null) return null;
    return (d) {
      final idx = d.pointIndex;
      if (idx != null && idx >= 0 && idx < list.length) {
        final item = list[idx];
        cb(item.categoryName, item.type);
      }
    };
  }

  Widget _buildCategoryCard(
    BuildContext context, {
    required _AggregatedExpenditure item,
    required double total,
    required NumberFormat countFmt,
    required Color positiveColor,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isIncome = item.type.toUpperCase() == 'INCOME';
    final badgeColor = isIncome ? positiveColor : scheme.error;
    final ratio = total > 0 ? (item.amount / total).clamp(0.0, 1.0) : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: widget.onSliceTap != null
            ? () => widget.onSliceTap!(item.categoryName, item.type)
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
                      item.categoryName,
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
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      item.type,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    core.CurrencyFormatter.format(value: item.amount),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: badgeColor,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (widget.onSliceTap != null) ...[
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
                  color: badgeColor,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${ReportChartHelpers.tr(context, shared.LocaleKeys.reportPageExpTxCount, '${countFmt.format(item.txCount)} entries', params: {'count': countFmt.format(item.txCount)})} · ${ReportChartHelpers.formatSharePct(item.amount, total)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AggregatedExpenditure {
  const _AggregatedExpenditure({
    required this.displayName,
    required this.categoryName,
    required this.type,
    required this.amount,
    required this.txCount,
  });

  final String displayName;
  final String categoryName;
  final String type;
  final double amount;
  final int txCount;
}

class _PeriodCashFlow {
  const _PeriodCashFlow({
    required this.label,
    required this.expense,
    required this.income,
  });

  final String label;
  final double expense;
  final double income;
}
