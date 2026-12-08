import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/discount_tax_entry.dart';
import 'report_empty_view.dart';

class DiscountTaxView extends StatelessWidget {
  const DiscountTaxView({super.key, required this.entries});

  final List<DiscountTaxEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.receipt_long_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyDiscountTaxTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Discount or Tax Data',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyDiscountTaxSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No invoices match the selected date range.',
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _HeaderMetric(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPageDiscountTaxTotalDiscounts,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Total Discounts',
                  value:
                      '₹${totalDiscount.toStringAsFixed(2)} (${avgDiscountRate.toStringAsFixed(1)}%)',
                  color: colorScheme.error,
                ),
                _HeaderMetric(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPageDiscountTaxTaxableAmount,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Taxable Amount',
                  value: '₹${totalTaxable.toStringAsFixed(2)}',
                ),
                _HeaderMetric(
                  label:
                      context.tr(
                        shared
                            .LocaleKeys
                            .reportPageDiscountTaxTotalTaxCollected,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Total Tax Collected',
                  value: '₹${totalTax.toStringAsFixed(2)}',
                  color: colorScheme.primary,
                ),
              ],
            ),
          );
        }

        final entry = entries[index - 1];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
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
                    entry.period,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageDiscountTaxInvoicesCount,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {'count': '${entry.invoiceCount}'},
                        ) ??
                        '${entry.invoiceCount} invoices',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageGrossAmount,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {
                            'amount': entry.grossSales.toStringAsFixed(2),
                          },
                        ) ??
                        'Gross: ₹${entry.grossSales.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageDiscountRateValue,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {
                            'amount': entry.totalDiscount.toStringAsFixed(2),
                            'rate': entry.discountRatePct.toStringAsFixed(1),
                          },
                        ) ??
                        'Discount: ₹${entry.totalDiscount.toStringAsFixed(2)} (${entry.discountRatePct.toStringAsFixed(1)}%)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: entry.totalDiscount > 0 ? colorScheme.error : null,
                    ),
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageTaxValue,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {'amount': entry.totalTax.toStringAsFixed(2)},
                        ) ??
                        'Tax: ₹${entry.totalTax.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageNetAmount,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {'amount': entry.netTotal.toStringAsFixed(2)},
                        ) ??
                        'Net: ₹${entry.netTotal.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeaderMetric extends StatelessWidget {
  const _HeaderMetric({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
