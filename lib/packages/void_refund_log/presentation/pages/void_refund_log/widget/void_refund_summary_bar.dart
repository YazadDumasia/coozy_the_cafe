import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

import '../../../../domain/entities/void_refund_log_models.dart';

class VoidRefundSummaryBar extends StatelessWidget {
  final VoidRefundSummary summary;

  const VoidRefundSummaryBar({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final cards = [
      _MetricChip(
        icon: Icons.receipt_long_outlined,
        label:
            context.tr(
              shared.LocaleKeys.voidRefundLogEntriesCount,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Total Events',
        value: '${summary.totalEvents}',
        color: colorScheme.primary,
        bgColor: colorScheme.primaryContainer.withValues(alpha: 0.45),
      ),
      _MetricChip(
        icon: Icons.payments_outlined,
        label:
            context.tr(
              shared.LocaleKeys.voidRefundLogAmountAffected,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Amount Affected',
        value: core.CurrencyFormatter.format(
          value: summary.totalAmountAffected,
        ),
        color: colorScheme.error,
        bgColor: colorScheme.errorContainer.withValues(alpha: 0.45),
      ),
      _MetricChip(
        icon: Icons.remove_shopping_cart_outlined,
        label:
            context.tr(
              shared.LocaleKeys.voidRefundLogFilterItemVoid,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Removed Items',
        value: '${summary.itemVoidCount}',
        color: colorScheme.tertiary,
        bgColor: colorScheme.tertiaryContainer.withValues(alpha: 0.45),
      ),
      _MetricChip(
        icon: Icons.currency_exchange,
        label:
            context.tr(
              shared.LocaleKeys.voidRefundLogFilterRefund,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Refunds',
        value: '${summary.refundAndBillVoidCount}',
        color: colorScheme.secondary,
        bgColor: colorScheme.secondaryContainer.withValues(alpha: 0.45),
      ),
    ];

    if (isMobile) {
      return SizedBox(
        height: 76,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: true,
          itemCount: cards.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, index) => SizedBox(width: 155, child: cards[index]),
        ),
      );
    }

    return Row(
      children: [
        for (int i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: cards[i]),
        ],
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  const _MetricChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
