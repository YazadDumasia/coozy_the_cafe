import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

import '../../../../domain/entities/split_bill_models.dart';

class SplitBillEqualView extends StatelessWidget {
  final SplitBillSession session;
  final ValueChanged<int> onGuestCountChanged;
  final ValueChanged<int> onPayGuest;

  const SplitBillEqualView({
    super.key,
    required this.session,
    required this.onGuestCountChanged,
    required this.onPayGuest,
  });

  static const List<int> _quickCounts = [2, 3, 4, 5];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLocked = session.hasAnyPaidShare;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Guest Count Selector Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.checkoutSplitGuestCountLabel,
                            track: shared.TrackConstants.checkoutPageTrack,
                          ) ??
                          'Number of Guests',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: isLocked || session.guestCount <= 2
                        ? null
                        : () => onGuestCountChanged(session.guestCount - 1),
                    icon: const Icon(Icons.remove, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '${session.guestCount}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: isLocked
                        ? null
                        : () => onGuestCountChanged(session.guestCount + 1),
                    icon: const Icon(Icons.add, size: 18),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickCounts.map((count) {
                  return ChoiceChip(
                    label: Text('$count'),
                    selected: session.guestCount == count,
                    onSelected: isLocked
                        ? null
                        : (_) => onGuestCountChanged(count),
                  );
                }).toList(),
              ),
              if (isLocked) ...[
                const SizedBox(height: 8),
                Text(
                  context.tr(
                        shared.LocaleKeys.checkoutSplitLockedHint,
                        track: shared.TrackConstants.checkoutPageTrack,
                      ) ??
                      'Split mode and guest count are locked after the first guest has paid.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Guest Share Cards
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          addAutomaticKeepAlives: false,
          addRepaintBoundaries: true,
          itemCount: session.shares.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final share = session.shares[index];
            return _GuestShareTile(
              share: share,
              onPay: share.isPaid ? null : () => onPayGuest(share.guestIndex),
            );
          },
        ),
      ],
    );
  }
}

class _GuestShareTile extends StatelessWidget {
  final SplitGuestShare share;
  final VoidCallback? onPay;

  const _GuestShareTile({required this.share, this.onPay});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final guestNumber = '${share.guestIndex + 1}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: share.isPaid
            ? colorScheme.primaryContainer.withValues(alpha: 0.35)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: share.isPaid
              ? colorScheme.primary.withValues(alpha: 0.5)
              : colorScheme.outlineVariant,
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: share.isPaid
                    ? colorScheme.primary
                    : colorScheme.surfaceContainerHighest,
                child: Icon(
                  share.isPaid ? Icons.check : Icons.person_outline,
                  size: 18,
                  color: share.isPaid
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                            shared.LocaleKeys.checkoutSplitGuestLabel,
                            track: shared.TrackConstants.checkoutPageTrack,
                            params: {'index': guestNumber},
                          ) ??
                          'Guest $guestNumber',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      share.isPaid
                          ? (context.tr(
                                  shared.LocaleKeys.checkoutSplitGuestPaidBadge,
                                  track:
                                      shared.TrackConstants.checkoutPageTrack,
                                  params: {'method': share.paidMethodsSummary},
                                ) ??
                                'Paid (${share.paidMethodsSummary})')
                          : (context.tr(
                                  shared
                                      .LocaleKeys
                                      .checkoutSplitGuestUnpaidBadge,
                                  track:
                                      shared.TrackConstants.checkoutPageTrack,
                                ) ??
                                'Unpaid'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: share.isPaid
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                        fontWeight: share.isPaid
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                core.CurrencyFormatter.format(value: share.allocatedTotal),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: share.isPaid
                      ? colorScheme.primary
                      : colorScheme.onSurface,
                ),
              ),
              if (!share.isPaid) ...[
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: onPay,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.checkoutSplitGuestPayBtn,
                          track: shared.TrackConstants.checkoutPageTrack,
                        ) ??
                        'Pay Share',
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
