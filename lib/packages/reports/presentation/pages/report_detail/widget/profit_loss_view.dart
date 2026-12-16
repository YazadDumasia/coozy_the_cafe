import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/profit_loss_summary.dart';
import '../../../../domain/entities/report_category.dart';
import '../../../utils/report_theme_colors.dart';

class ProfitLossView extends StatelessWidget {
  const ProfitLossView({
    super.key,
    required this.summary,
    this.onTapSection,
    this.onTapInvoicesOverview,
  });

  final ProfitLossSummary summary;
  final ValueChanged<ReportType>? onTapSection;
  final VoidCallback? onTapInvoicesOverview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isNetPositive = summary.netProfit >= 0;
    final positiveColor = ReportThemeColors.positive(context);
    final netColor = isNetPositive ? positiveColor : colorScheme.error;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 24 ? bottomInset : 24.0;
    final countFormat = NumberFormat.decimalPattern();
    final scrollController = PrimaryScrollController.maybeOf(context);

    return Scrollbar(
      controller: scrollController,
      child: SingleChildScrollView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onTapInvoicesOverview,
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
                          context.tr(
                                shared.LocaleKeys.reportPageNetProfit,
                                track: shared.TrackConstants.reportPageTrack,
                              ) ??
                              'Net Profit',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (onTapInvoicesOverview != null)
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
                        context.tr(
                              shared.LocaleKeys.reportPagePnlNetMarginInvoices,
                              track: shared.TrackConstants.reportPageTrack,
                              params: {
                                'pct': summary.netMarginPct!.toStringAsFixed(1),
                                'count': countFormat.format(
                                  summary.totalInvoices,
                                ),
                              },
                            ) ??
                            'Net Margin: ${summary.netMarginPct!.toStringAsFixed(1)}% · ${countFormat.format(summary.totalInvoices)} invoices',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _SectionCard(
              title:
                  context.tr(
                    shared.LocaleKeys.reportPagePnlRevenueBreakdown,
                    track: shared.TrackConstants.reportPageTrack,
                  ) ??
                  'Revenue Breakdown',
              rows: [
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlGrossSales,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Gross Sales',
                  value: core.CurrencyFormatter.format(
                    value: summary.grossSales,
                  ),
                  onTap: onTapSection != null
                      ? () => onTapSection!(ReportType.dailySales)
                      : null,
                ),
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlDiscounts,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Discounts',
                  value:
                      '-${core.CurrencyFormatter.format(value: summary.totalDiscount)}',
                  valueColor: colorScheme.error,
                  onTap: onTapSection != null
                      ? () => onTapSection!(ReportType.discountAndTax)
                      : null,
                ),
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlTaxesCollected,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Taxes Collected',
                  value: core.CurrencyFormatter.format(value: summary.totalTax),
                  onTap: onTapSection != null
                      ? () => onTapSection!(ReportType.discountAndTax)
                      : null,
                ),
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlNetRevenue,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Net Revenue',
                  value: core.CurrencyFormatter.format(
                    value: summary.netRevenue,
                  ),
                  isBold: true,
                  onTap: onTapInvoicesOverview,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title:
                  context.tr(
                    shared.LocaleKeys.reportPagePnlCostGrossProfit,
                    track: shared.TrackConstants.reportPageTrack,
                  ) ??
                  'Cost & Gross Profit',
              rows: [
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlCogs,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Cost of Goods Sold (COGS)',
                  value:
                      '-${core.CurrencyFormatter.format(value: summary.totalCogs)}',
                  valueColor: colorScheme.error,
                  onTap: onTapSection != null
                      ? () => onTapSection!(ReportType.menuEngineering)
                      : null,
                ),
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlGrossProfit,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Gross Profit',
                  value: core.CurrencyFormatter.format(
                    value: summary.grossProfit,
                  ),
                  isBold: true,
                  subtitle: summary.grossMarginPct != null
                      ? (context.tr(
                              shared.LocaleKeys.reportPagePnlGrossMarginSub,
                              track: shared.TrackConstants.reportPageTrack,
                              params: {
                                'pct': summary.grossMarginPct!.toStringAsFixed(
                                  1,
                                ),
                              },
                            ) ??
                            '${summary.grossMarginPct!.toStringAsFixed(1)}% gross margin')
                      : null,
                  onTap: onTapSection != null
                      ? () => onTapSection!(ReportType.categorySales)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title:
                  context.tr(
                    shared.LocaleKeys.reportPagePnlOtherIncomeExpenses,
                    track: shared.TrackConstants.reportPageTrack,
                  ) ??
                  'Other Income, Expenses & Purchases',
              rows: [
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlOtherIncome,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Other Income (Cash / Rental / Register)',
                  value:
                      '+${core.CurrencyFormatter.format(value: summary.otherIncome)}',
                  valueColor: positiveColor,
                  onTap: onTapSection != null
                      ? () => onTapSection!(ReportType.expenditure)
                      : null,
                ),
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlOperatingExpenditure,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Operating Expenditure',
                  value:
                      '-${core.CurrencyFormatter.format(value: summary.totalExpenditure)}',
                  valueColor: colorScheme.error,
                  onTap: onTapSection != null
                      ? () => onTapSection!(ReportType.expenditure)
                      : null,
                ),
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlPurchasesOutflow,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Inventory Purchases (Cash Outflow)',
                  value: core.CurrencyFormatter.format(
                    value: summary.totalPurchases,
                  ),
                  onTap: onTapSection != null
                      ? () => onTapSection!(ReportType.purchases)
                      : null,
                ),
                _PnlRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPagePnlNetProfitFormula,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Net Profit (Gross Profit + Other Income - Expenses)',
                  value: core.CurrencyFormatter.format(
                    value: summary.netProfit,
                  ),
                  isBold: true,
                  valueColor: netColor,
                  onTap: onTapSection != null
                      ? () => onTapSection!(ReportType.salesDashboard)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
