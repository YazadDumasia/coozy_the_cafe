import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

import '../../../../domain/entities/void_refund_log_models.dart';

class VoidRefundLogCard extends StatelessWidget {
  final VoidRefundLogEntity entry;

  const VoidRefundLogCard({super.key, required this.entry});

  String _typeLabel(BuildContext context, VoidRefundEventType type) {
    switch (type) {
      case VoidRefundEventType.itemVoid:
        return context.tr(
              shared.LocaleKeys.voidRefundLogTypeItemVoid,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Item Removed';
      case VoidRefundEventType.orderCancel:
        return context.tr(
              shared.LocaleKeys.voidRefundLogTypeOrderCancel,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Order Cancelled';
      case VoidRefundEventType.invoiceVoid:
        return context.tr(
              shared.LocaleKeys.voidRefundLogTypeInvoiceVoid,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Bill Voided';
      case VoidRefundEventType.refund:
        return context.tr(
              shared.LocaleKeys.voidRefundLogTypeRefund,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Refund';
      case VoidRefundEventType.invoiceEdit:
        return context.tr(
              shared.LocaleKeys.voidRefundLogTypeInvoiceEdit,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Bill Edited';
      case VoidRefundEventType.all:
        return '';
    }
  }

  IconData _typeIcon(VoidRefundEventType type) {
    switch (type) {
      case VoidRefundEventType.itemVoid:
        return Icons.remove_circle_outline;
      case VoidRefundEventType.orderCancel:
        return Icons.cancel_outlined;
      case VoidRefundEventType.invoiceVoid:
        return Icons.receipt_long_outlined;
      case VoidRefundEventType.refund:
        return Icons.currency_exchange;
      case VoidRefundEventType.invoiceEdit:
        return Icons.edit_note_outlined;
      case VoidRefundEventType.all:
        return Icons.history;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isHighSeverity =
        entry.eventType == VoidRefundEventType.orderCancel ||
        entry.eventType == VoidRefundEventType.invoiceVoid ||
        entry.eventType == VoidRefundEventType.refund;

    final badgeBg = isHighSeverity
        ? colorScheme.errorContainer
        : colorScheme.tertiaryContainer;
    final badgeFg = isHighSeverity
        ? colorScheme.onErrorContainer
        : colorScheme.onTertiaryContainer;

    final targetTitle = entry.itemName != null && entry.itemName!.isNotEmpty
        ? entry.itemName!
        : (entry.invoiceId != null
              ? (context.tr(
                      shared.LocaleKeys.voidRefundLogReceiptLabel,
                      track: shared.TrackConstants.voidRefundLogPageTrack,
                      params: {'id': '${entry.invoiceId}'},
                    ) ??
                    'Receipt #${entry.invoiceId}')
              : (entry.orderId != null
                    ? (context.tr(
                            shared.LocaleKeys.voidRefundLogOrderLabel,
                            track: shared.TrackConstants.voidRefundLogPageTrack,
                            params: {'id': '${entry.orderId}'},
                          ) ??
                          'Order #${entry.orderId}')
                    : _typeLabel(context, entry.eventType)));

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: badgeBg,
                  foregroundColor: badgeFg,
                  child: Icon(_typeIcon(entry.eventType), size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            targetTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ).inExpandedRow(),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _typeLabel(context, entry.eventType),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: badgeFg,
                              ),
                            ),
                          ),
                          if (entry.quantity > 1)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                context.tr(
                                      shared.LocaleKeys.voidRefundLogQtyLabel,
                                      track: shared
                                          .TrackConstants
                                          .voidRefundLogPageTrack,
                                      params: {'qty': '${entry.quantity}'},
                                    ) ??
                                    'Qty ${entry.quantity}',
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                          if (entry.tableLabel != null &&
                              entry.tableLabel!.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer.withValues(
                                  alpha: 0.6,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                entry.tableLabel!,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (entry.amountAffected > 0) ...[
                  const SizedBox(width: 8),
                  Text(
                    core.CurrencyFormatter.format(value: entry.amountAffected),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.label_important_outline,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          entry.reasonLabel,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (entry.customNotes != null &&
                      entry.customNotes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      entry.customNotes!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 14,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      core.DateUtil.dateToString(
                            entry.createdAt,
                            core.DateUtil.dateFormat3,
                          ) ??
                          '',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                if (entry.orderId != null)
                  Text(
                    context.tr(
                          shared.LocaleKeys.voidRefundLogOrderLabel,
                          track: shared.TrackConstants.voidRefundLogPageTrack,
                          params: {'id': '${entry.orderId}'},
                        ) ??
                        'Order #${entry.orderId}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (entry.invoiceId != null)
                  Text(
                    context.tr(
                          shared.LocaleKeys.voidRefundLogReceiptLabel,
                          track: shared.TrackConstants.voidRefundLogPageTrack,
                          params: {'id': '${entry.invoiceId}'},
                        ) ??
                        'Receipt #${entry.invoiceId}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
