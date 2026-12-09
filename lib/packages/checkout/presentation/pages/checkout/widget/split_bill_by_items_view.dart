import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

import '../../../../domain/entities/cart_item.dart';
import '../../../../domain/entities/split_bill_models.dart';
import '../../../../domain/usecases/split_bill_calculator.dart';

class SplitBillByItemsView extends StatefulWidget {
  final List<CartItem> cartItems;
  final SplitBillSession session;
  final SplitBillCalculator calculator;
  final ValueChanged<int> onGuestCountChanged;
  final void Function(int guestIndex, String cartItemId, int quantity)
  onQuantityUpdated;
  final ValueChanged<int> onAssignRemainingToGuest;
  final ValueChanged<int> onPayGuest;

  const SplitBillByItemsView({
    super.key,
    required this.cartItems,
    required this.session,
    required this.calculator,
    required this.onGuestCountChanged,
    required this.onQuantityUpdated,
    required this.onAssignRemainingToGuest,
    required this.onPayGuest,
  });

  @override
  State<SplitBillByItemsView> createState() => _SplitBillByItemsViewState();
}

class _SplitBillByItemsViewState extends State<SplitBillByItemsView> {
  final ValueNotifier<int> _selectedGuestNotifier = ValueNotifier<int>(0);

  @override
  void dispose() {
    _selectedGuestNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (widget.cartItems.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0),
        child: Center(
          child: Text(
            context.tr(
                  shared.LocaleKeys.checkoutSplitItemsEmptyMsg,
                  track: shared.TrackConstants.checkoutPageTrack,
                ) ??
                'Add items to the order before splitting the bill.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final unassignedUnits = widget.calculator.totalUnassignedUnits(
      widget.session,
      widget.cartItems,
    );
    final unpaidGuestCount = widget.session.shares
        .where((s) => !s.isPaid)
        .length;

    return ValueListenableBuilder<int>(
      valueListenable: _selectedGuestNotifier,
      builder: (context, selectedGuestIndex, _) {
        final safeGuestIndex =
            selectedGuestIndex >= 0 &&
                selectedGuestIndex < widget.session.shares.length
            ? selectedGuestIndex
            : 0;
        final activeShare = widget.session.shares[safeGuestIndex];

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Guest Selector Chips + Add/Remove Guest
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ...widget.session.shares.map((share) {
                  final guestNumber = '${share.guestIndex + 1}';
                  final isSelected = share.guestIndex == safeGuestIndex;
                  final guestLabel =
                      context.tr(
                        shared.LocaleKeys.checkoutSplitGuestLabel,
                        track: shared.TrackConstants.checkoutPageTrack,
                        params: {'index': guestNumber},
                      ) ??
                      'Guest $guestNumber';
                  final amtLabel = core.CurrencyFormatter.format(
                    value: share.allocatedTotal,
                  );

                  return ChoiceChip(
                    avatar: share.isPaid
                        ? Icon(
                            Icons.check_circle,
                            size: 16,
                            color: colorScheme.primary,
                          )
                        : null,
                    label: Text('$guestLabel ($amtLabel)'),
                    selected: isSelected,
                    onSelected: (_) {
                      _selectedGuestNotifier.value = share.guestIndex;
                    },
                  );
                }),
                ActionChip(
                  avatar: const Icon(Icons.person_add_alt_1, size: 16),
                  label: const Text('+'),
                  onPressed: () {
                    final nextCount = widget.session.guestCount + 1;
                    widget.onGuestCountChanged(nextCount);
                    _selectedGuestNotifier.value = nextCount - 1;
                  },
                ),
                if (widget.session.guestCount > 2 &&
                    !widget.session.shares.last.isPaid &&
                    widget.session.shares.last.assignedQuantities.isEmpty)
                  ActionChip(
                    avatar: const Icon(Icons.person_remove_outlined, size: 16),
                    label: const Text('-'),
                    onPressed: () {
                      final nextCount = widget.session.guestCount - 1;
                      if (safeGuestIndex >= nextCount) {
                        _selectedGuestNotifier.value = nextCount - 1;
                      }
                      widget.onGuestCountChanged(nextCount);
                    },
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // Unassigned Status & Quick Assign Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: unassignedUnits == 0
                    ? colorScheme.primaryContainer.withValues(alpha: 0.4)
                    : colorScheme.secondaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        unassignedUnits == 0
                            ? Icons.check_circle_outline
                            : Icons.pending_actions_outlined,
                        size: 18,
                        color: unassignedUnits == 0
                            ? colorScheme.primary
                            : colorScheme.secondary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          unassignedUnits == 0
                              ? (context.tr(
                                      shared
                                          .LocaleKeys
                                          .checkoutSplitAllItemsAssigned,
                                      track: shared
                                          .TrackConstants
                                          .checkoutPageTrack,
                                    ) ??
                                    'All items assigned')
                              : (context.tr(
                                      shared
                                          .LocaleKeys
                                          .checkoutSplitUnassignedItems,
                                      track: shared
                                          .TrackConstants
                                          .checkoutPageTrack,
                                      params: {'count': '$unassignedUnits'},
                                    ) ??
                                    '$unassignedUnits items unassigned'),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (unassignedUnits > 0 && !activeShare.isPaid)
                    TextButton(
                      onPressed: () =>
                          widget.onAssignRemainingToGuest(safeGuestIndex),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        context.tr(
                              shared.LocaleKeys.checkoutSplitAssignRemaining,
                              track: shared.TrackConstants.checkoutPageTrack,
                              params: {'guest': '${safeGuestIndex + 1}'},
                            ) ??
                            'Assign Remaining to Guest ${safeGuestIndex + 1}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Cart Items Assignment List
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: true,
              itemCount: widget.cartItems.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = widget.cartItems[index];
                final guestQty = activeShare.assignedQuantities[item.id] ?? 0;
                final unassignedQty = widget.calculator
                    .unassignedQuantityForItem(widget.session, item);
                final effectiveUnit = item.quantity > 0
                    ? item.lineTotal / item.quantity
                    : item.unitPrice;
                final isMobile = shared.ResponsiveLayout.isMobile(context);

                final metaWrap = Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${core.CurrencyFormatter.format(value: effectiveUnit)} x ${item.quantity}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (unassignedQty > 0)
                      Text(
                        context.tr(
                              shared.LocaleKeys.checkoutSplitItemLeft,
                              track: shared.TrackConstants.checkoutPageTrack,
                              params: {'count': '$unassignedQty'},
                            ) ??
                            '($unassignedQty left)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                );

                final stepper = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton.outlined(
                      onPressed: activeShare.isPaid || guestQty <= 0
                          ? null
                          : () => widget.onQuantityUpdated(
                              safeGuestIndex,
                              item.id,
                              guestQty - 1,
                            ),
                      icon: const Icon(Icons.remove, size: 18),
                      visualDensity: VisualDensity.compact,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '$guestQty',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: guestQty > 0
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      onPressed: activeShare.isPaid || unassignedQty <= 0
                          ? null
                          : () => widget.onQuantityUpdated(
                              safeGuestIndex,
                              item.id,
                              guestQty + 1,
                            ),
                      icon: const Icon(Icons.add, size: 18),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                );

                if (isMobile) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ).inExpandedRow(),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: metaWrap),
                            const SizedBox(width: 8),
                            stepper,
                          ],
                        ),
                      ],
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            metaWrap,
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      stepper,
                    ],
                  ),
                );
              },
            ),

            const Divider(height: 20),

            // Warning when last unpaid guest has unassigned items left
            if (unpaidGuestCount == 1 && unassignedUnits > 0) ...[
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  context.tr(
                        shared
                            .LocaleKeys
                            .checkoutSplitUnassignedRemainingWarning,
                        track: shared.TrackConstants.checkoutPageTrack,
                      ) ??
                      'Please assign all remaining items before finishing the final payment.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            // Guest Shares Payment Summary
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: true,
              itemCount: widget.session.shares.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final share = widget.session.shares[index];
                final guestNumber = '${share.guestIndex + 1}';
                final isFinalUnpaidWithUnassigned =
                    !share.isPaid &&
                    unpaidGuestCount == 1 &&
                    unassignedUnits > 0;
                final canPay =
                    !share.isPaid &&
                    share.allocatedTotal > 0.009 &&
                    !isFinalUnpaidWithUnassigned;

                final isMobile = shared.ResponsiveLayout.isMobile(context);

                final guestColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                            shared.LocaleKeys.checkoutSplitGuestLabel,
                            track: shared.TrackConstants.checkoutPageTrack,
                            params: {'index': guestNumber},
                          ) ??
                          'Guest $guestNumber',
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
                          : (share.allocatedTotal <= 0.009
                                ? (context.tr(
                                        shared
                                            .LocaleKeys
                                            .checkoutSplitNoItemsAssigned,
                                        track: shared
                                            .TrackConstants
                                            .checkoutPageTrack,
                                        params: {'guest': guestNumber},
                                      ) ??
                                      'Tap + on items above to assign to Guest $guestNumber')
                                : (context.tr(
                                        shared
                                            .LocaleKeys
                                            .checkoutSplitGuestUnpaidBadge,
                                        track: shared
                                            .TrackConstants
                                            .checkoutPageTrack,
                                      ) ??
                                      'Unpaid')),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: share.isPaid
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                );

                final amountText = Text(
                  core.CurrencyFormatter.format(value: share.allocatedTotal),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                );

                final payBtn = ElevatedButton(
                  onPressed: canPay
                      ? () => widget.onPayGuest(share.guestIndex)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    padding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: isMobile ? 12 : 8,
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
                );

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: share.isPaid
                        ? colorScheme.primaryContainer.withValues(alpha: 0.35)
                        : (share.guestIndex == safeGuestIndex
                              ? colorScheme.surfaceContainerHighest.withValues(
                                  alpha: 0.4,
                                )
                              : colorScheme.surface),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: share.isPaid
                          ? colorScheme.primary.withValues(alpha: 0.5)
                          : (share.guestIndex == safeGuestIndex
                                ? colorScheme.primary
                                : colorScheme.outlineVariant),
                    ),
                  ),
                  child: isMobile
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: guestColumn),
                                const SizedBox(width: 12),
                                amountText,
                              ],
                            ),
                            if (!share.isPaid) ...[
                              const SizedBox(height: 10),
                              payBtn,
                            ],
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(child: guestColumn),
                            const SizedBox(width: 12),
                            amountText,
                            if (!share.isPaid) ...[
                              const SizedBox(width: 12),
                              payBtn,
                            ],
                          ],
                        ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
