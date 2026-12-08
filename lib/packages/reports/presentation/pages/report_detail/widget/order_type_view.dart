import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/order_type_entry.dart';
import 'report_empty_view.dart';

class OrderTypeView extends StatelessWidget {
  const OrderTypeView({super.key, required this.entries});

  final List<OrderTypeEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.storefront_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyOrderTypeTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Order Channel Data',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyOrderTypeSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No orders match the selected date range.',
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final totalRevenue = entries.fold<double>(
      0.0,
      (sum, e) => sum + e.totalRevenue,
    );
    final totalCompleted = entries.fold<int>(
      0,
      (sum, e) => sum + e.completedOrders,
    );
    final totalCanceled = entries.fold<int>(
      0,
      (sum, e) => sum + e.canceledOrders,
    );
    final totalCanceledAmount = entries.fold<double>(
      0.0,
      (sum, e) => sum + e.canceledAmount,
    );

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
                _SummaryStat(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPageOrderCompletedOrders,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Completed Orders',
                  value: '$totalCompleted',
                ),
                _SummaryStat(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPageOrderChannelRevenue,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Channel Revenue',
                  value: '₹${totalRevenue.toStringAsFixed(2)}',
                ),
                _SummaryStat(
                  label:
                      context.tr(
                        shared.LocaleKeys.reportPageOrderCanceledOrders,
                        track: shared.TrackConstants.reportPageTrack,
                      ) ??
                      'Canceled Orders',
                  value:
                      '$totalCanceled (₹${totalCanceledAmount.toStringAsFixed(2)})',
                  valueColor: totalCanceled > 0 ? colorScheme.error : null,
                ),
              ],
            ),
          );
        }

        final entry = entries[index - 1];
        final sharePct = totalRevenue > 0
            ? (entry.totalRevenue / totalRevenue) * 100
            : 0.0;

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
                      entry.orderType,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '₹${entry.totalRevenue.toStringAsFixed(2)} (${sharePct.toStringAsFixed(1)}%)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: totalRevenue > 0
                      ? (entry.totalRevenue / totalRevenue).clamp(0.0, 1.0)
                      : 0.0,
                  minHeight: 7,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                ),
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
                          params: {'count': '${entry.completedOrders}'},
                        ) ??
                        'Orders: ${entry.completedOrders}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageOrderAvgTicket,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {
                            'amount': entry.averageOrderValue.toStringAsFixed(
                              2,
                            ),
                          },
                        ) ??
                        'Avg Ticket: ₹${entry.averageOrderValue.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (entry.canceledOrders > 0)
                    Text(
                      context.tr(
                            shared.LocaleKeys.reportPageOrderCanceledDetail,
                            track: shared.TrackConstants.reportPageTrack,
                            params: {
                              'count': '${entry.canceledOrders}',
                              'amount': entry.canceledAmount.toStringAsFixed(2),
                            },
                          ) ??
                          'Canceled: ${entry.canceledOrders} (₹${entry.canceledAmount.toStringAsFixed(2)})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.error,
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

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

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
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
