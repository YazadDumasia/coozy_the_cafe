import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/customer_insight_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_empty_view.dart';

class CustomerInsightsView extends StatelessWidget {
  const CustomerInsightsView({
    super.key,
    required this.entries,
    this.onCustomerTap,
  });

  final List<CustomerInsightEntry> entries;
  final ValueChanged<CustomerInsightEntry>? onCustomerTap;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.people_alt_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyCustomerTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Customer Data',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyCustomerSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No customer orders match the selected date range.',
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 24 ? bottomInset : 24.0;
    final scrollController = PrimaryScrollController.maybeOf(context);
    final countFormat = NumberFormat.decimalPattern();

    final repeatCustomers = entries
        .where((e) => e.customerId > 0 && e.orderCount > 1)
        .length;
    final identifiedCustomers = entries.where((e) => e.customerId > 0).length;
    final totalSpent = entries.fold<double>(0.0, (s, e) => s + e.totalSpent);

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
                runSpacing: 10,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageCustomerIdentified,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Identified Customers',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        countFormat.format(identifiedCustomers),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared
                                  .LocaleKeys
                                  .reportPageCustomerRepeatVisitors,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Repeat Visitors',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        countFormat.format(repeatCustomers),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageCustomerTotalSpend,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Total Customer Spend',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        core.CurrencyFormatter.format(value: totalSpent),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }

          final entry = entries[index - 1];
          final tierColor = switch (entry.loyaltyTier.toUpperCase()) {
            'VIP' => ReportThemeColors.accentPurple(context),
            'GOLD' => ReportThemeColors.warning(context),
            'SILVER' => ReportThemeColors.info(context),
            _ => colorScheme.primary,
          };
          final totalSpentFormatted = core.CurrencyFormatter.format(
            value: entry.totalSpent,
          );
          final avgOrderFormatted = core.CurrencyFormatter.format(
            value: entry.avgOrderValue,
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: onCustomerTap != null ? () => onCustomerTap!(entry) : null,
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
                            entry.customerName,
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
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tierColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            entry.loyaltyTier,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tierColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (onCustomerTap != null) ...[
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
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageCustomerOrdersCount,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {
                                  'count': countFormat.format(entry.orderCount),
                                },
                              ) ??
                              'Orders: ${countFormat.format(entry.orderCount)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          context.tr(
                                shared
                                    .LocaleKeys
                                    .reportPageCustomerTotalSpentAmount,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'amount': totalSpentFormatted},
                              ) ??
                              'Total Spent: $totalSpentFormatted',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageCustomerAvgOrder,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'amount': avgOrderFormatted},
                              ) ??
                              'Avg Order: $avgOrderFormatted',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (entry.pointsBalance > 0)
                          Text(
                            context.tr(
                                  shared.LocaleKeys.reportPageCustomerPoints,
                                  track: shared.TrackConstants.reportPageTrack,
                                  params: {
                                    'points': countFormat.format(
                                      entry.pointsBalance,
                                    ),
                                  },
                                ) ??
                                'Points: ${countFormat.format(entry.pointsBalance)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.primary,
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
