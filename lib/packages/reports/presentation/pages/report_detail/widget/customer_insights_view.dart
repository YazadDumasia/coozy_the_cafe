import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/customer_insight_entry.dart';
import 'report_empty_view.dart';

class CustomerInsightsView extends StatelessWidget {
  const CustomerInsightsView({super.key, required this.entries});

  final List<CustomerInsightEntry> entries;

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

    final repeatCustomers = entries
        .where((e) => e.customerId > 0 && e.orderCount > 1)
        .length;
    final identifiedCustomers = entries.where((e) => e.customerId > 0).length;
    final totalSpent = entries.fold<double>(0.0, (s, e) => s + e.totalSpent);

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
                      '$identifiedCustomers',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                            shared.LocaleKeys.reportPageCustomerRepeatVisitors,
                            track: shared.TrackConstants.reportPageTrack,
                          ) ??
                          'Repeat Visitors',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '$repeatCustomers',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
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
                      '₹${totalSpent.toStringAsFixed(2)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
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
          'VIP' => Colors.purple,
          'GOLD' => Colors.amber.shade700,
          'SILVER' => Colors.blueGrey,
          _ => colorScheme.primary,
        };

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
                children: [
                  Expanded(
                    child: Text(
                      entry.customerName,
                      maxLines: 1,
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
                          params: {'count': '${entry.orderCount}'},
                        ) ??
                        'Orders: ${entry.orderCount}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageCustomerTotalSpentAmount,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {
                            'amount': entry.totalSpent.toStringAsFixed(2),
                          },
                        ) ??
                        'Total Spent: ₹${entry.totalSpent.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageCustomerAvgOrder,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {
                            'amount': entry.avgOrderValue.toStringAsFixed(2),
                          },
                        ) ??
                        'Avg Order: ₹${entry.avgOrderValue.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (entry.pointsBalance > 0)
                    Text(
                      context.tr(
                            shared.LocaleKeys.reportPageCustomerPoints,
                            track: shared.TrackConstants.reportPageTrack,
                            params: {'points': '${entry.pointsBalance}'},
                          ) ??
                          'Points: ${entry.pointsBalance}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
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
