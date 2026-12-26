import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/expenditure_summary_entry.dart';
import '../../../../domain/entities/profit_loss_summary.dart';
import '../../../../domain/entities/report_category.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class ProfitLossView extends StatefulWidget {
  const ProfitLossView({
    super.key,
    required this.summary,
    this.trendEntries = const [],
    this.expenditureEntries = const [],
    this.onTapSection,
    this.onTapInvoicesOverview,
  });

  final ProfitLossSummary summary;
  final List<SalesTrendEntry> trendEntries;
  final List<ExpenditureSummaryEntry> expenditureEntries;
  final ValueChanged<ReportType>? onTapSection;
  final VoidCallback? onTapInvoicesOverview;

  @override
  State<ProfitLossView> createState() => _ProfitLossViewState();
}

class _ProfitLossViewState extends State<ProfitLossView> {
  late final ValueNotifier<bool> _bridgeAsDonutNotifier;
  late final ValueNotifier<bool> _trendAsAreaNotifier;
  late final ValueNotifier<bool> _expenseAsBarNotifier;

  @override
  void initState() {
    super.initState();
    _bridgeAsDonutNotifier = ValueNotifier<bool>(false);
    _trendAsAreaNotifier = ValueNotifier<bool>(false);
    _expenseAsBarNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _bridgeAsDonutNotifier.dispose();
    _trendAsAreaNotifier.dispose();
    _expenseAsBarNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final summary = widget.summary;
    final isNetPositive = summary.netProfit >= 0;
    final positiveColor = ReportThemeColors.positive(context);
    final netColor = isNetPositive ? positiveColor : colorScheme.error;
    final countFormat = NumberFormat.decimalPattern();

    final chartCards = <Widget>[
      _buildBridgeOrAllocationCard(context),
      if (widget.trendEntries.isNotEmpty ||
          widget.expenditureEntries.isNotEmpty)
        _buildTrendCard(context),
      if (_buildExpenseCategories().isNotEmpty)
        _buildExpenseCategoriesCard(context),
    ];

    return shared.AnalyticsPageShell(
      children: [
        InkWell(
          onTap: widget.onTapInvoicesOverview,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: netColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: netColor.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageNetProfit,
                        'Net Profit',
                      ),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (widget.onTapInvoicesOverview != null)
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: netColor,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  core.CurrencyFormatter.format(value: summary.netProfit),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: netColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (summary.netMarginPct != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPagePnlNetMarginInvoices,
                      'Net Margin: ${summary.netMarginPct!.toStringAsFixed(1)}% · ${countFormat.format(summary.totalInvoices)} invoices',
                      params: {
                        'pct': summary.netMarginPct!.toStringAsFixed(1),
                        'count': countFormat.format(summary.totalInvoices),
                      },
                    ),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          leadFullWidthFirst: chartCards.length >= 3,
          children: chartCards,
        ),
        const SizedBox(height: 20),
        _SectionCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePnlRevenueBreakdown,
            'Revenue Breakdown',
          ),
          rows: [
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlGrossSales,
                'Gross Sales',
              ),
              value: core.CurrencyFormatter.format(value: summary.grossSales),
              onTap: widget.onTapSection != null
                  ? () => widget.onTapSection!(ReportType.dailySales)
                  : null,
            ),
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlDiscounts,
                'Discounts',
              ),
              value:
                  '-${core.CurrencyFormatter.format(value: summary.totalDiscount)}',
              valueColor: colorScheme.error,
              onTap: widget.onTapSection != null
                  ? () => widget.onTapSection!(ReportType.discountAndTax)
                  : null,
            ),
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlTaxesCollected,
                'Taxes Collected',
              ),
              value: core.CurrencyFormatter.format(value: summary.totalTax),
              onTap: widget.onTapSection != null
                  ? () => widget.onTapSection!(ReportType.discountAndTax)
                  : null,
            ),
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlNetRevenue,
                'Net Revenue',
              ),
              value: core.CurrencyFormatter.format(value: summary.netRevenue),
              isBold: true,
              onTap: widget.onTapInvoicesOverview,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePnlCostGrossProfit,
            'Cost & Gross Profit',
          ),
          rows: [
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlCogs,
                'Cost of Goods Sold (COGS)',
              ),
              value:
                  '-${core.CurrencyFormatter.format(value: summary.totalCogs)}',
              valueColor: colorScheme.error,
              onTap: widget.onTapSection != null
                  ? () => widget.onTapSection!(ReportType.menuEngineering)
                  : null,
            ),
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlGrossProfit,
                'Gross Profit',
              ),
              value: core.CurrencyFormatter.format(value: summary.grossProfit),
              isBold: true,
              subtitle: summary.grossMarginPct != null
                  ? ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPagePnlGrossMarginSub,
                      '${summary.grossMarginPct!.toStringAsFixed(1)}% gross margin',
                      params: {
                        'pct': summary.grossMarginPct!.toStringAsFixed(1),
                      },
                    )
                  : null,
              onTap: widget.onTapSection != null
                  ? () => widget.onTapSection!(ReportType.categorySales)
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _SectionCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePnlOtherIncomeExpenses,
            'Other Income, Expenses & Purchases',
          ),
          rows: [
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlOtherIncome,
                'Other Income (Cash / Rental / Register)',
              ),
              value:
                  '+${core.CurrencyFormatter.format(value: summary.otherIncome)}',
              valueColor: positiveColor,
              onTap: widget.onTapSection != null
                  ? () => widget.onTapSection!(ReportType.expenditure)
                  : null,
            ),
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlOperatingExpenditure,
                'Operating Expenditure',
              ),
              value:
                  '-${core.CurrencyFormatter.format(value: summary.totalExpenditure)}',
              valueColor: colorScheme.error,
              onTap: widget.onTapSection != null
                  ? () => widget.onTapSection!(ReportType.expenditure)
                  : null,
            ),
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlPurchasesOutflow,
                'Inventory Purchases (Cash Outflow)',
              ),
              value: core.CurrencyFormatter.format(
                value: summary.totalPurchases,
              ),
              onTap: widget.onTapSection != null
                  ? () => widget.onTapSection!(ReportType.purchases)
                  : null,
            ),
            _PnlRow(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPagePnlNetProfitFormula,
                'Net Profit (Gross Profit + Other Income - Expenses)',
              ),
              value: core.CurrencyFormatter.format(value: summary.netProfit),
              isBold: true,
              valueColor: netColor,
              onTap: widget.onTapSection != null
                  ? () => widget.onTapSection!(ReportType.salesDashboard)
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBridgeOrAllocationCard(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final infoColor = ReportThemeColors.info(context);
    final warningColor = ReportThemeColors.warning(context);
    final s = widget.summary;

    final bridge = <_PnlChartPoint>[
      _PnlChartPoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPagePnlGrossSales,
          'Gross Sales',
        ),
        value: s.grossSales,
        color: infoColor,
      ),
      _PnlChartPoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPagePnlDiscounts,
          'Discounts',
        ),
        value: s.totalDiscount,
        color: warningColor,
      ),
      _PnlChartPoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPagePnlNetRevenue,
          'Net Revenue',
        ),
        value: s.netRevenue,
        color: scheme.primary,
      ),
      _PnlChartPoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageColumnCost,
          'COGS',
        ),
        value: s.totalCogs,
        color: scheme.error.withValues(alpha: 0.78),
      ),
      _PnlChartPoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPagePnlGrossProfit,
          'Gross Profit',
        ),
        value: s.grossProfit,
        color: s.grossProfit >= 0
            ? ReportThemeColors.accentTeal(context)
            : scheme.error,
      ),
      _PnlChartPoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageExpOtherIncome,
          'Other Income',
        ),
        value: s.otherIncome,
        color: positiveColor.withValues(alpha: 0.75),
      ),
      _PnlChartPoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageExpTotalExpenses,
          'Expenses',
        ),
        value: s.totalExpenditure,
        color: scheme.error,
      ),
      _PnlChartPoint(
        label: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageNetProfit,
          'Net Profit',
        ),
        value: s.netProfit,
        color: s.netProfit >= 0 ? positiveColor : scheme.error,
      ),
    ];

    final clampedProfit = s.netProfit > 0 ? s.netProfit : 0.0;
    final split = <_PnlChartPoint>[
      if (s.totalCogs > 0)
        _PnlChartPoint(
          label: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePnlCogs,
            'COGS',
          ),
          value: s.totalCogs,
          color: warningColor,
        ),
      if (s.totalExpenditure > 0)
        _PnlChartPoint(
          label: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePnlOperatingExpenditure,
            'Operating Expenditure',
          ),
          value: s.totalExpenditure,
          color: scheme.error,
        ),
      if (clampedProfit > 0)
        _PnlChartPoint(
          label: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageNetProfit,
            'Net Profit',
          ),
          value: clampedProfit,
          color: positiveColor,
        ),
    ];
    final splitTotal = split.fold<double>(0.0, (sum, e) => sum + e.value);

    return ValueListenableBuilder<bool>(
      valueListenable: _bridgeAsDonutNotifier,
      builder: (context, asDonut, _) {
        return shared.AnalyticsChartCard(
          title: asDonut
              ? ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPagePnlMarginSplitTitle,
                  'Cost & Profit Allocation',
                )
              : ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPagePnlBridgeTitle,
                  'Profit & Loss Bridge',
                ),
          subtitle: asDonut
              ? ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPagePnlMarginSplitSubtitle,
                  'COGS, operating expenditure, and net profit share',
                )
              : ReportChartHelpers.tr(
                  context,
                  shared.LocaleKeys.reportPagePnlBridgeSubtitle,
                  'Gross sales to net profit waterfall breakdown',
                ),
          icon: asDonut
              ? Icons.pie_chart_outline_rounded
              : Icons.account_balance_rounded,
          accentColor: s.netProfit >= 0 ? positiveColor : scheme.error,
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: asDonut
                  ? Icons.bar_chart_rounded
                  : Icons.pie_chart_outline_rounded,
              tooltip: asDonut
                  ? ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToWaterfall,
                      'Switch to Financial Bridge',
                    )
                  : ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToDoughnut,
                      'Switch to Doughnut Chart',
                    ),
              onPressed: () => _bridgeAsDonutNotifier.value = !asDonut,
            ),
          ],
          footer: asDonut && s.netProfit < 0
              ? Text(
                  ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPagePnlNetLossNote,
                    'Operating loss of ${core.CurrencyFormatter.format(value: s.netProfit.abs())} in the selected range.',
                    params: {
                      'amount': core.CurrencyFormatter.format(
                        value: s.netProfit.abs(),
                      ),
                    },
                  ),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                )
              : null,
          child: asDonut
              ? (split.isEmpty
                    ? const ReportEmptyView()
                    : SfCircularChart(
                        legend: ReportChartHelpers.pieLegend(context),
                        tooltipBehavior: ReportChartHelpers.tooltip(),
                        series: <CircularSeries>[
                          DoughnutSeries<_PnlChartPoint, String>(
                            dataSource: split,
                            xValueMapper: (p, _) => p.label,
                            yValueMapper: (p, _) => p.value,
                            pointColorMapper: (p, _) => p.color,
                            dataLabelMapper: (p, _) =>
                                ReportChartHelpers.formatSharePct(
                                  p.value,
                                  splitTotal,
                                ),
                            dataLabelSettings: DataLabelSettings(
                              isVisible: true,
                              labelPosition: ChartDataLabelPosition.outside,
                              textStyle: ReportChartHelpers.axisLabelStyle(
                                context,
                              ),
                            ),
                            innerRadius: '58%',
                            animationDuration: 0,
                          ),
                        ],
                      ))
              : SfCartesianChart(
                  plotAreaBorderWidth: 0,
                  primaryXAxis: CategoryAxis(
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    majorGridLines: const MajorGridLines(width: 0),
                    labelRotation: -28,
                    maximumLabelWidth: 110,
                  ),
                  primaryYAxis: NumericAxis(
                    axisLine: const AxisLine(width: 0),
                    majorTickLines: const MajorTickLines(size: 0),
                    majorGridLines: ReportChartHelpers.majorGridLines(context),
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                  ),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  series: <CartesianSeries>[
                    ColumnSeries<_PnlChartPoint, String>(
                      name: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageColumnAmount,
                        'Amount',
                      ),
                      dataSource: bridge,
                      xValueMapper: (p, _) => p.label,
                      yValueMapper: (p, _) => p.value,
                      pointColorMapper: (p, _) => p.color,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                      ),
                      animationDuration: 0,
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _buildTrendCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final positiveColor = ReportThemeColors.positive(context);

    final Map<String, double> revByPeriod = {};
    final Map<String, double> profitByPeriod = {};
    final Map<String, double> expenseByPeriod = {};
    for (final t in widget.trendEntries) {
      revByPeriod[t.period] = (revByPeriod[t.period] ?? 0.0) + t.netTotal;
      profitByPeriod[t.period] =
          (profitByPeriod[t.period] ?? 0.0) + t.totalProfit;
    }
    for (final e in widget.expenditureEntries) {
      if (e.type.toUpperCase() == 'EXPENSE' && e.period.isNotEmpty) {
        expenseByPeriod[e.period] =
            (expenseByPeriod[e.period] ?? 0.0) + e.totalAmount;
      }
    }

    final periods =
        {...revByPeriod.keys, ...expenseByPeriod.keys}.toList()..sort();
    final points = periods
        .map(
          (p) => _PnlTrendPoint(
            label: ReportDateUtils.formatChartLabel(
              period: p,
              format: SalesPeriodFormat.daily,
            ),
            revenue: revByPeriod[p] ?? 0.0,
            expense: expenseByPeriod[p] ?? 0.0,
            profit: profitByPeriod[p] ?? 0.0,
          ),
        )
        .toList();

    return ValueListenableBuilder<bool>(
      valueListenable: _trendAsAreaNotifier,
      builder: (context, asArea, _) {
        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePnlTrendTitle,
            'Revenue vs Expense & Profit Trend',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePnlTrendSubtitle,
            'Daily net revenue, operating spend, and gross profit',
          ),
          icon: Icons.timeline_rounded,
          accentColor: scheme.primary,
          actions: [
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
              onPressed: () => _trendAsAreaNotifier.value = !asArea,
            ),
          ],
          child: points.isEmpty
              ? const ReportEmptyView()
              : SfCartesianChart(
                  plotAreaBorderWidth: 0,
                  legend: ReportChartHelpers.bottomLegend(context),
                  primaryXAxis: CategoryAxis(
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    majorGridLines: const MajorGridLines(width: 0),
                    labelRotation: points.length > 8 ? -40 : 0,
                  ),
                  primaryYAxis: NumericAxis(
                    axisLine: const AxisLine(width: 0),
                    majorTickLines: const MajorTickLines(size: 0),
                    majorGridLines: ReportChartHelpers.majorGridLines(context),
                    labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                  ),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                  series: asArea
                      ? <CartesianSeries>[
                          AreaSeries<_PnlTrendPoint, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartNetSales,
                              'Net Sales',
                            ),
                            dataSource: points,
                            xValueMapper: (p, _) => p.label,
                            yValueMapper: (p, _) => p.revenue,
                            color: scheme.primary.withValues(alpha: 0.16),
                            borderColor: scheme.primary,
                            borderWidth: 2,
                            animationDuration: 0,
                          ),
                          AreaSeries<_PnlTrendPoint, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageExpTotalExpenses,
                              'Total Expenses',
                            ),
                            dataSource: points,
                            xValueMapper: (p, _) => p.label,
                            yValueMapper: (p, _) => p.expense,
                            color: scheme.error.withValues(alpha: 0.16),
                            borderColor: scheme.error,
                            borderWidth: 2,
                            animationDuration: 0,
                          ),
                          LineSeries<_PnlTrendPoint, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartProfit,
                              'Profit',
                            ),
                            dataSource: points,
                            xValueMapper: (p, _) => p.label,
                            yValueMapper: (p, _) => p.profit,
                            color: positiveColor,
                            width: 2,
                            animationDuration: 0,
                          ),
                        ]
                      : <CartesianSeries>[
                          ColumnSeries<_PnlTrendPoint, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartNetSales,
                              'Net Sales',
                            ),
                            dataSource: points,
                            xValueMapper: (p, _) => p.label,
                            yValueMapper: (p, _) => p.revenue,
                            color: scheme.primary,
                            animationDuration: 0,
                          ),
                          ColumnSeries<_PnlTrendPoint, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageExpTotalExpenses,
                              'Total Expenses',
                            ),
                            dataSource: points,
                            xValueMapper: (p, _) => p.label,
                            yValueMapper: (p, _) => p.expense,
                            color: scheme.error.withValues(alpha: 0.85),
                            animationDuration: 0,
                          ),
                          LineSeries<_PnlTrendPoint, String>(
                            name: ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartProfit,
                              'Profit',
                            ),
                            dataSource: points,
                            xValueMapper: (p, _) => p.label,
                            yValueMapper: (p, _) => p.profit,
                            color: positiveColor,
                            width: 2.2,
                            animationDuration: 0,
                          ),
                        ],
                ),
        );
      },
    );
  }

  List<_ExpenseCatPoint> _buildExpenseCategories() {
    final Map<String, double> totals = {};
    for (final e in widget.expenditureEntries) {
      if (e.type.toUpperCase() != 'INCOME' && e.totalAmount > 0) {
        totals[e.categoryName] =
            (totals[e.categoryName] ?? 0.0) + e.totalAmount;
      }
    }
    return totals.entries
        .map((e) => _ExpenseCatPoint(category: e.key, amount: e.value))
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
  }

  Widget _buildExpenseCategoriesCard(BuildContext context) {
    final palette = shared.AnalyticsChartPalette.colors(context);
    final raw = _buildExpenseCategories();
    final slices = ReportChartHelpers.buildTopSlices<_ExpenseCatPoint>(
      context: context,
      items: raw,
      labelOf: (e) => e.category,
      valueOf: (e) => e.amount,
      topCount: 5,
    );
    final total = slices.fold<double>(0.0, (s, e) => s + e.value);

    return ValueListenableBuilder<bool>(
      valueListenable: _expenseAsBarNotifier,
      builder: (context, asBar, _) {
        return shared.AnalyticsChartCard(
          title: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePnlExpenseMixTitle,
            'Top Operating Expense Categories',
          ),
          subtitle: ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPagePnlExpenseMixSubtitle,
            'Highest expense drivers in the selected period',
          ),
          icon: Icons.pie_chart_outline_rounded,
          accentColor: ReportThemeColors.warning(context),
          actions: [
            shared.AnalyticsChartSwitchAction(
              icon: asBar
                  ? Icons.pie_chart_outline_rounded
                  : Icons.bar_chart_rounded,
              tooltip: asBar
                  ? ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToDoughnut,
                      'Switch to Doughnut Chart',
                    )
                  : ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageChartSwitchToBar,
                      'Switch to Bar Chart',
                    ),
              onPressed: () => _expenseAsBarNotifier.value = !asBar,
            ),
          ],
          child: asBar
              ? SfCartesianChart(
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
                    numberFormat: ReportChartHelpers.compactCurrencyFormat(),
                  ),
                  tooltipBehavior: ReportChartHelpers.tooltip(),
                  series: <CartesianSeries>[
                    BarSeries<ReportChartSlice<_ExpenseCatPoint>, String>(
                      name: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageColumnAmount,
                        'Amount',
                      ),
                      dataSource: slices.reversed.toList(),
                      xValueMapper: (s, _) => s.label,
                      yValueMapper: (s, _) => s.value,
                      pointColorMapper: (_, i) => palette[i % palette.length],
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
                    DoughnutSeries<ReportChartSlice<_ExpenseCatPoint>, String>(
                      dataSource: slices,
                      xValueMapper: (s, _) => s.label,
                      yValueMapper: (s, _) => s.value,
                      dataLabelMapper: (s, _) =>
                          ReportChartHelpers.formatSharePct(s.value, total),
                      dataLabelSettings: DataLabelSettings(
                        isVisible: true,
                        labelPosition: ChartDataLabelPosition.outside,
                        textStyle: ReportChartHelpers.axisLabelStyle(context),
                      ),
                      innerRadius: '58%',
                      animationDuration: 0,
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _PnlChartPoint {
  const _PnlChartPoint({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

class _PnlTrendPoint {
  const _PnlTrendPoint({
    required this.label,
    required this.revenue,
    required this.expense,
    required this.profit,
  });

  final String label;
  final double revenue;
  final double expense;
  final double profit;
}

class _ExpenseCatPoint {
  const _ExpenseCatPoint({required this.category, required this.amount});

  final String category;
  final double amount;
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.rows});

  final String title;
  final List<_PnlRow> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.primary,
            ),
          ),
          const Divider(height: 20),
          ...rows,
        ],
      ),
    );
  }
}

class _PnlRow extends StatelessWidget {
  const _PnlRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
    this.subtitle,
    this.onTap,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: isBold ? FontWeight.w700 : FontWeight.normal,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
