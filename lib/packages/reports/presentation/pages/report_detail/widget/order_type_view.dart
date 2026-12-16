import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/order_type_entry.dart';
import 'report_empty_view.dart';

class OrderTypeView extends StatelessWidget {
  const OrderTypeView({super.key, required this.entries, this.onOrderTypeTap});

  final List<OrderTypeEntry> entries;
  final ValueChanged<OrderTypeEntry>? onOrderTypeTap;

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
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 24 ? bottomInset : 24.0;
    final scrollController = PrimaryScrollController.maybeOf(context);
    final countFormat = NumberFormat.decimalPattern();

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
            final canceledFormatted = core.CurrencyFormatter.format(
              value: totalCanceledAmount,
            );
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
                    value: countFormat.format(totalCompleted),
                  ),
                  _SummaryStat(
                    label:
                        context.tr(
                          shared.LocaleKeys.reportPageOrderChannelRevenue,
                          track: shared.TrackConstants.reportPageTrack,
                        ) ??
                        'Channel Revenue',
                    value: core.CurrencyFormatter.format(value: totalRevenue),
                  ),
                  _SummaryStat(
                    label:
                        context.tr(
                          shared.LocaleKeys.reportPageOrderCanceledOrders,
                          track: shared.TrackConstants.reportPageTrack,
                        ) ??
                        'Canceled Orders',
                    value:
                        '${countFormat.format(totalCanceled)} ($canceledFormatted)',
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
          final avgTicketFormatted = core.CurrencyFormatter.format(
            value: entry.averageOrderValue,
          );
          final canceledAmtFormatted = core.CurrencyFormatter.format(
            value: entry.canceledAmount,
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: onOrderTypeTap != null
                  ? () => onOrderTypeTap!(entry)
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
                            entry.orderType,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${core.CurrencyFormatter.format(value: entry.totalRevenue)} (${sharePct.toStringAsFixed(1)}%)',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (onOrderTypeTap != null) ...[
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
                        value: totalRevenue > 0
                            ? (entry.totalRevenue / totalRevenue).clamp(
                                0.0,
                                1.0,
                              )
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
                                params: {
                                  'count': countFormat.format(
                                    entry.completedOrders,
                                  ),
                                },
                              ) ??
                              'Orders: ${countFormat.format(entry.completedOrders)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageOrderAvgTicket,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'amount': avgTicketFormatted},
                              ) ??
                              'Avg Ticket: $avgTicketFormatted',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (entry.canceledOrders > 0)
                          Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .reportPageOrderCanceledDetail,
                                  track: shared.TrackConstants.reportPageTrack,
                                  params: {
                                    'count': countFormat.format(
                                      entry.canceledOrders,
                                    ),
                                    'amount': canceledAmtFormatted,
                                  },
                                ) ??
                                'Canceled: ${countFormat.format(entry.canceledOrders)} ($canceledAmtFormatted)',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.error,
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
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
