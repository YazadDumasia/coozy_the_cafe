import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/invoice_management/invoice_management.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class TodayInvoiceCard extends StatelessWidget {
  const TodayInvoiceCard({
    super.key,
    required this.invoice,
    required this.isSplitExpanded,
    required this.onTap,
    required this.onToggleSplit,
  });

  final InvoiceEntity invoice;
  final bool isSplitExpanded;
  final VoidCallback onTap;
  final VoidCallback onToggleSplit;

  IconData _paymentIcon(String rawMethod, InvoiceSplitSummary? split) {
    if (split != null && split.kind != InvoiceSplitKind.tenders) {
      return Icons.call_split;
    }
    final method = rawMethod.split(' + ').first.trim().toLowerCase();
    return switch (method) {
      'upi' || 'qr' || 'qr code' || 'online' => Icons.qr_code,
      'card' || 'debit card' || 'credit card' => Icons.credit_card,
      'bank' ||
      'net banking' ||
      'netbanking' ||
      'bank transfer' => Icons.account_balance,
      'wallet' || 'e-wallet' => Icons.account_balance_wallet,
      'cash' => Icons.payments,
      'cheque' || 'check' => Icons.receipt_long,
      'gift card' || 'voucher' => Icons.card_giftcard,
      _
          when method.contains('upi') ||
              method.contains('qr') ||
              method.contains('online') =>
        Icons.qr_code,
      _
          when method.contains('card') ||
              method.contains('debit') ||
              method.contains('credit') =>
        Icons.credit_card,
      _ when method.contains('bank') || method.contains('transfer') =>
        Icons.account_balance,
      _ when method.contains('wallet') => Icons.account_balance_wallet,
      _ => Icons.payment,
    };
  }

  String _cleanText(String? value) {
    if (value == null) return '';
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return '';
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final split = invoice.splitSummary;

    final fallbackCash =
        context.tr(
          shared.LocaleKeys.invoiceDefaultPaymentCash,
          track: shared.TrackConstants.invoicePageTrack,
        ) ??
        'Cash';
    final methodText = _cleanText(invoice.paymentMethodName).isNotEmpty
        ? _cleanText(invoice.paymentMethodName)
        : fallbackCash;

    final receiptTitle = invoice.hashId.trim().isNotEmpty
        ? invoice.hashId.trim()
        : 'MD-${invoice.id}';

    final timeStr = invoice.createdDate != null
        ? (core.DateUtil.localFormat(
                invoice.createdDate,
                core.DateUtil.timeFormat2,
              ) ??
              '')
        : '';

    final customerName = _cleanText(invoice.customerName);
    final phoneNumber = _cleanText(invoice.phoneNumber);
    final hasCustomer = customerName.isNotEmpty || phoneNumber.isNotEmpty;

    final isPartial = split?.kind == InvoiceSplitKind.partial;
    final iconAccent =
        methodText.toLowerCase().contains('cash') &&
            (split == null || split.kind == InvoiceSplitKind.tenders)
        ? colorScheme.tertiary
        : colorScheme.primary;
    final splitAccent = isPartial ? colorScheme.error : colorScheme.primary;

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: iconAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _paymentIcon(methodText, split),
                      color: iconAccent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                receiptTitle,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (invoice.orderId != null) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  context.tr(
                                        shared.LocaleKeys.invoiceOrderBadge,
                                        track: shared
                                            .TrackConstants
                                            .invoicePageTrack,
                                        params: {'id': '${invoice.orderId}'},
                                      ) ??
                                      'Order #${invoice.orderId}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSecondaryContainer,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              methodText,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            if (timeStr.isNotEmpty) ...[
                              Text(
                                '•',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                              Text(
                                timeStr,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (split != null) ...[
                          const SizedBox(height: 6),
                          _buildSplitChip(
                            context,
                            split: split,
                            accent: splitAccent,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              if (isPartial && split != null) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: split.progress,
                    minHeight: 5,
                    backgroundColor: splitAccent.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(splitAccent),
                  ),
                ),
                const SizedBox(height: 4),
                Builder(
                  builder: (context) {
                    final collectedText = core.CurrencyFormatter.format(
                      value: split.paidAmount,
                    );
                    final dueText = core.CurrencyFormatter.format(
                      value: split.dueAmount,
                    );
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            context.tr(
                                  shared.LocaleKeys.invoiceSplitCollectedLabel,
                                  track: shared.TrackConstants.invoicePageTrack,
                                  params: {'amount': collectedText},
                                ) ??
                                'Collected $collectedText',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            context.tr(
                                  shared.LocaleKeys.invoiceSplitDueLabel,
                                  track: shared.TrackConstants.invoicePageTrack,
                                  params: {'amount': dueText},
                                ) ??
                                'Due $dueText',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: splitAccent,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
              if (split != null && isSplitExpanded) ...[
                const SizedBox(height: 8),
                _buildSplitBreakdown(context, split: split),
              ],
              if (hasCustomer) ...[
                const SizedBox(height: 8),
                Divider(
                  height: 1,
                  thickness: 0.6,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 14,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        [
                          if (customerName.isNotEmpty) customerName,
                          if (phoneNumber.isNotEmpty) '($phoneNumber)',
                        ].join(' '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Divider(
                height: 1,
                thickness: 0.6,
                color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      isPartial
                          ? (context.tr(
                                  shared.LocaleKeys.invoiceSplitBillTotalLabel,
                                  track: shared.TrackConstants.invoicePageTrack,
                                ) ??
                                'Bill Total')
                          : (context.tr(
                                  shared.LocaleKeys.invoiceNetPaymentLabel,
                                  track: shared.TrackConstants.invoicePageTrack,
                                ) ??
                                'Net Payment'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      core.CurrencyFormatter.format(
                        value: invoice.netPaymentAmount,
                      ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSplitChip(
    BuildContext context, {
    required InvoiceSplitSummary split,
    required Color accent,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final label = switch (split.kind) {
      InvoiceSplitKind.partial
          when split.mode == InvoiceSplitMode.multiTender =>
        context.tr(
              shared.LocaleKeys.invoiceSplitTendersLabel,
              track: shared.TrackConstants.invoicePageTrack,
              params: {'count': '${split.totalCount}'},
            ) ??
            '${split.totalCount} payments',
      InvoiceSplitKind.partial =>
        context.tr(
              shared.LocaleKeys.invoiceSplitPartialLabel,
              track: shared.TrackConstants.invoicePageTrack,
              params: {
                'paid': '${split.paidCount}',
                'total': '${split.totalCount}',
              },
            ) ??
            'Split · ${split.paidCount}/${split.totalCount} paid',
      InvoiceSplitKind.guests =>
        context.tr(
              shared.LocaleKeys.invoiceSplitGuestsLabel,
              track: shared.TrackConstants.invoicePageTrack,
              params: {'count': '${split.totalCount}'},
            ) ??
            'Split · ${split.totalCount} guests',
      InvoiceSplitKind.tenders =>
        context.tr(
              shared.LocaleKeys.invoiceSplitTendersLabel,
              track: shared.TrackConstants.invoicePageTrack,
              params: {'count': '${split.totalCount}'},
            ) ??
            '${split.totalCount} payments',
    };

    final modeLabel = switch (split.mode) {
      InvoiceSplitMode.equal =>
        context.tr(
              shared.LocaleKeys.invoiceSplitModeEqual,
              track: shared.TrackConstants.invoicePageTrack,
            ) ??
            'Evenly',
      InvoiceSplitMode.byItems =>
        context.tr(
              shared.LocaleKeys.invoiceSplitModeItems,
              track: shared.TrackConstants.invoicePageTrack,
            ) ??
            'By Items',
      InvoiceSplitMode.multiTender =>
        context.tr(
              shared.LocaleKeys.invoiceSplitModeMulti,
              track: shared.TrackConstants.invoicePageTrack,
            ) ??
            'Multi-tender',
    };

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onToggleSplit,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '· $modeLabel',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              isSplitExpanded ? Icons.expand_less : Icons.expand_more,
              size: 14,
              color: accent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitBreakdown(
    BuildContext context, {
    required InvoiceSplitSummary split,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pendingLabel =
        context.tr(
          shared.LocaleKeys.invoiceSplitPendingLabel,
          track: shared.TrackConstants.invoicePageTrack,
        ) ??
        'Pending';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < split.parts.length; i++) ...[
            if (i > 0) const SizedBox(height: 5),
            Builder(
              builder: (context) {
                final part = split.parts[i];
                final dotColor = part.isPaid
                    ? colorScheme.tertiary
                    : colorScheme.error;
                final partTitle = part.guestIndex != null
                    ? (context.tr(
                            shared.LocaleKeys.invoiceSplitGuestTag,
                            track: shared.TrackConstants.invoicePageTrack,
                            params: {'share': '${part.guestIndex! + 1}'},
                          ) ??
                          'Guest ${part.guestIndex! + 1}')
                    : (part.method.isNotEmpty ? part.method : pendingLabel);
                final partMethod = part.guestIndex != null
                    ? (part.method.isNotEmpty ? part.method : pendingLabel)
                    : '';

                return Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        partMethod.isNotEmpty
                            ? '$partTitle ($partMethod)'
                            : partTitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      core.CurrencyFormatter.format(value: part.amount),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: part.isPaid
                            ? colorScheme.onSurface
                            : colorScheme.error,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
