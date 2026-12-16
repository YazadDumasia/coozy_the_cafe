import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/discount_tax_entry.dart';
import '../../../../domain/entities/sales_trend_entry.dart';
import '../../../../domain/utils/report_date_utils.dart';
import 'report_empty_view.dart';

class DiscountTaxView extends StatelessWidget {
  const DiscountTaxView({super.key, required this.entries, this.onPeriodTap});

  final List<DiscountTaxEntry> entries;
  final ValueChanged<DiscountTaxEntry>? onPeriodTap;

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
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 24 ? bottomInset : 24.0;
    final scrollController = PrimaryScrollController.maybeOf(context);
    final countFormat = NumberFormat.decimalPattern();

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

    return Scrollbar(
      controller: scrollController,
      child: ListView.builder(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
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
                        '${core.CurrencyFormatter.format(value: totalDiscount)} (${avgDiscountRate.toStringAsFixed(1)}%)',
                    color: colorScheme.error,
                  ),
                  _HeaderMetric(
                    label:
                        context.tr(
                          shared.LocaleKeys.reportPageDiscountTaxTaxableAmount,
                          track: shared.TrackConstants.reportPageTrack,
                        ) ??
                        'Taxable Amount',
                    value: core.CurrencyFormatter.format(value: totalTaxable),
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
                    value: core.CurrencyFormatter.format(value: totalTax),
                    color: colorScheme.primary,
                  ),
                ],
              ),
            );
          }

          final entry = entries[index - 1];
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
          final taxFormatted = core.CurrencyFormatter.format(
            value: entry.totalTax,
          );
          final netFormatted = core.CurrencyFormatter.format(
            value: entry.netTotal,
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: onPeriodTap != null ? () => onPeriodTap!(entry) : null,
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
                              context.tr(
                                    shared
                                        .LocaleKeys
                                        .reportPageDiscountTaxInvoicesCount,
                                    track:
                                        shared.TrackConstants.reportPageTrack,
                                    params: {
                                      'count': countFormat.format(
                                        entry.invoiceCount,
                                      ),
                                    },
                                  ) ??
                                  '${countFormat.format(entry.invoiceCount)} invoices',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (onPeriodTap != null) ...[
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
                          context.tr(
                                shared.LocaleKeys.reportPageGrossAmount,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'amount': grossFormatted},
                              ) ??
                              'Gross: $grossFormatted',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageDiscountRateValue,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {
                                  'amount': discountFormatted,
                                  'rate': entry.discountRatePct.toStringAsFixed(
                                    1,
                                  ),
                                },
                              ) ??
                              'Discount: $discountFormatted (${entry.discountRatePct.toStringAsFixed(1)}%)',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: entry.totalDiscount > 0
                                ? colorScheme.error
                                : null,
                          ),
                        ),
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageTaxValue,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'amount': taxFormatted},
                              ) ??
                              'Tax: $taxFormatted',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageNetAmount,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'amount': netFormatted},
                              ) ??
                              'Net: $netFormatted',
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
        },
      ),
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
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
