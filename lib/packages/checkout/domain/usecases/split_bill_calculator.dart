import '../entities/cart_item.dart';
import '../entities/checkout_summary.dart';
import '../entities/split_bill_models.dart';

class SplitBillCalculator {
  const SplitBillCalculator();

  SplitBillSession buildEqualSession({
    required double grandTotal,
    required int guestCount,
    List<SplitGuestShare>? existingShares,
  }) {
    final safeGuestCount = guestCount < 2 ? 2 : guestCount;
    final totalCents = (grandTotal * 100).round();
    final baseCents = totalCents ~/ safeGuestCount;
    final remainderCents = totalCents % safeGuestCount;

    final shares = List<SplitGuestShare>.generate(safeGuestCount, (index) {
      final shareCents = baseCents + (index < remainderCents ? 1 : 0);
      final existing = (existingShares != null && index < existingShares.length)
          ? existingShares[index]
          : null;

      if (existing != null && existing.isPaid) {
        return existing;
      }

      return SplitGuestShare(
        guestIndex: index,
        allocatedTotal: shareCents / 100.0,
      );
    });

    return SplitBillSession(
      mode: SplitMode.equal,
      guestCount: safeGuestCount,
      shares: shares,
    );
  }

  SplitBillSession recalculateByItemsSession({
    required List<CartItem> cartItems,
    required CheckoutSummary summary,
    required int guestCount,
    required List<SplitGuestShare> currentShares,
  }) {
    final safeGuestCount = guestCount < 2 ? 2 : guestCount;
    final itemById = <String, CartItem>{
      for (final item in cartItems) item.id: item,
    };

    // Sanitize quantities so no item exceeds cart quantity across guests.
    final usedQtyByItem = <String, int>{};
    final sanitizedShares = <SplitGuestShare>[];

    for (int i = 0; i < safeGuestCount; i++) {
      final existing = i < currentShares.length
          ? currentShares[i]
          : SplitGuestShare(guestIndex: i, allocatedTotal: 0.0);

      final cleanQty = <String, int>{};
      double subtotalShare = 0.0;

      for (final entry in existing.assignedQuantities.entries) {
        final item = itemById[entry.key];
        if (item == null || item.quantity <= 0) continue;
        final alreadyUsed = usedQtyByItem[item.id] ?? 0;
        final available = item.quantity - alreadyUsed;
        if (available <= 0) continue;

        final clamped = entry.value.clamp(0, available);
        if (clamped > 0) {
          cleanQty[item.id] = clamped;
          usedQtyByItem[item.id] = alreadyUsed + clamped;
          final effectiveUnit = item.lineTotal / item.quantity;
          subtotalShare += effectiveUnit * clamped;
        }
      }

      sanitizedShares.add(
        existing.copyWith(
          guestIndex: i,
          assignedQuantities: cleanQty,
          subtotalShare: subtotalShare,
        ),
      );
    }

    final totalSubtotal = summary.subtotal;
    final totalGrandCents = (summary.grandTotal * 100).round();
    int totalAssignedUnits = 0;
    int totalCartUnits = 0;
    for (final item in cartItems) {
      totalCartUnits += item.quantity;
      totalAssignedUnits += usedQtyByItem[item.id] ?? 0;
    }
    final allItemsAssigned =
        totalCartUnits > 0 && totalAssignedUnits == totalCartUnits;

    final ratio = totalSubtotal > 0
        ? (summary.grandTotal / totalSubtotal)
        : 0.0;

    final List<int> allocatedCentsList = sanitizedShares
        .map((s) => (s.subtotalShare * ratio * 100).round())
        .toList();

    // Ensure paid shares keep their exact paid total and distribute any penny rounding
    // across the last unpaid share when all items are assigned.
    for (int i = 0; i < sanitizedShares.length; i++) {
      if (sanitizedShares[i].isPaid) {
        allocatedCentsList[i] = (sanitizedShares[i].allocatedTotal * 100)
            .round();
      }
    }

    if (allItemsAssigned) {
      int lastUnpaidNonZero = -1;
      int sumCents = 0;
      for (int i = 0; i < sanitizedShares.length; i++) {
        sumCents += allocatedCentsList[i];
        if (!sanitizedShares[i].isPaid &&
            sanitizedShares[i].subtotalShare > 0) {
          lastUnpaidNonZero = i;
        }
      }
      final diff = totalGrandCents - sumCents;
      if (diff != 0 && lastUnpaidNonZero >= 0) {
        final adjusted = allocatedCentsList[lastUnpaidNonZero] + diff;
        if (adjusted >= 0) {
          allocatedCentsList[lastUnpaidNonZero] = adjusted;
        }
      }
    }

    final updatedShares = <SplitGuestShare>[];
    for (int i = 0; i < sanitizedShares.length; i++) {
      final share = sanitizedShares[i];
      if (share.isPaid) {
        updatedShares.add(share);
      } else {
        updatedShares.add(
          share.copyWith(allocatedTotal: allocatedCentsList[i] / 100.0),
        );
      }
    }

    return SplitBillSession(
      mode: SplitMode.byItems,
      guestCount: safeGuestCount,
      shares: updatedShares,
    );
  }

  int assignedQuantityForItem(SplitBillSession session, String cartItemId) {
    int total = 0;
    for (final share in session.shares) {
      total += share.assignedQuantities[cartItemId] ?? 0;
    }
    return total;
  }

  int unassignedQuantityForItem(SplitBillSession session, CartItem item) {
    final assigned = assignedQuantityForItem(session, item.id);
    final remaining = item.quantity - assigned;
    return remaining > 0 ? remaining : 0;
  }

  int totalUnassignedUnits(SplitBillSession session, List<CartItem> cartItems) {
    int total = 0;
    for (final item in cartItems) {
      total += unassignedQuantityForItem(session, item);
    }
    return total;
  }
}
