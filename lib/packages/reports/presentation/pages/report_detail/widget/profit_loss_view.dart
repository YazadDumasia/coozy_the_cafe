import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/profit_loss_summary.dart';

class ProfitLossView extends StatelessWidget {
  const ProfitLossView({super.key, required this.summary});

  final ProfitLossSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isNetPositive = summary.netProfit >= 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: (isNetPositive ? Colors.green : colorScheme.error)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: (isNetPositive ? Colors.green : colorScheme.error)
                    .withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                const SizedBox(height: 6),
                Text(
                  '₹${summary.netProfit.toStringAsFixed(2)}',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isNetPositive ? Colors.green : colorScheme.error,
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
                            'count': '${summary.totalInvoices}',
                          },
                        ) ??
                        'Net Margin: ${summary.netMarginPct!.toStringAsFixed(1)}% · ${summary.totalInvoices} invoices',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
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
                value: '₹${summary.grossSales.toStringAsFixed(2)}',
              ),
              _PnlRow(
                label:
                    context.tr(
                      shared.LocaleKeys.reportPagePnlDiscounts,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Discounts',
                value: '-₹${summary.totalDiscount.toStringAsFixed(2)}',
                valueColor: colorScheme.error,
              ),
              _PnlRow(
                label:
                    context.tr(
                      shared.LocaleKeys.reportPagePnlTaxesCollected,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Taxes Collected',
                value: '₹${summary.totalTax.toStringAsFixed(2)}',
              ),
              _PnlRow(
                label:
                    context.tr(
                      shared.LocaleKeys.reportPagePnlNetRevenue,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Net Revenue',
                value: '₹${summary.netRevenue.toStringAsFixed(2)}',
                isBold: true,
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
                value: '-₹${summary.totalCogs.toStringAsFixed(2)}',
                valueColor: colorScheme.error,
              ),
              _PnlRow(
                label:
                    context.tr(
                      shared.LocaleKeys.reportPagePnlGrossProfit,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Gross Profit',
                value: '₹${summary.grossProfit.toStringAsFixed(2)}',
                isBold: true,
                subtitle: summary.grossMarginPct != null
                    ? (context.tr(
                            shared.LocaleKeys.reportPagePnlGrossMarginSub,
                            track: shared.TrackConstants.reportPageTrack,
                            params: {
                              'pct': summary.grossMarginPct!.toStringAsFixed(1),
                            },
                          ) ??
                          '${summary.grossMarginPct!.toStringAsFixed(1)}% gross margin')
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
                value: '+₹${summary.otherIncome.toStringAsFixed(2)}',
                valueColor: Colors.green,
              ),
              _PnlRow(
                label:
                    context.tr(
                      shared.LocaleKeys.reportPagePnlOperatingExpenditure,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Operating Expenditure',
                value: '-₹${summary.totalExpenditure.toStringAsFixed(2)}',
                valueColor: colorScheme.error,
              ),
              _PnlRow(
                label:
                    context.tr(
                      shared.LocaleKeys.reportPagePnlPurchasesOutflow,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Inventory Purchases (Cash Outflow)',
                value: '₹${summary.totalPurchases.toStringAsFixed(2)}',
              ),
              _PnlRow(
                label:
                    context.tr(
                      shared.LocaleKeys.reportPagePnlNetProfitFormula,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Net Profit (Gross Profit + Other Income - Expenses)',
                value: '₹${summary.netProfit.toStringAsFixed(2)}',
                isBold: true,
                valueColor: isNetPositive ? Colors.green : colorScheme.error,
              ),
            ],
          ),
        ],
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
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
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
            ),
          ),
        ],
      ),
    );
  }
}
