import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';
import 'package:equatable/equatable.dart';

/// Standard categories for logging spoiled, damaged, or wasted ingredients.
enum WasteReason {
  spoiled,
  expired,
  droppedSpilled,
  overcookedBurned,
  qualityReject,
  other;

  String get canonicalLabel => switch (this) {
    WasteReason.spoiled => 'Spoiled',
    WasteReason.expired => 'Expired',
    WasteReason.droppedSpilled => 'Dropped / Spilled',
    WasteReason.overcookedBurned => 'Overcooked / Burned',
    WasteReason.qualityReject => 'Quality Reject',
    WasteReason.other => 'Other',
  };
}

/// Formats a canonical audit reason stored in `inventory_stock_adjustments`.
String formatWasteReason(WasteReason reason, {String? note}) {
  final trimmedNote = note?.trim() ?? '';
  if (trimmedNote.isEmpty) {
    return 'Waste: ${reason.canonicalLabel}';
  }
  return 'Waste: ${reason.canonicalLabel} - $trimmedNote';
}

/// Formats a canonical shelf-count reason stored in `inventory_stock_adjustments`.
String formatShelfCountReason({String? note}) {
  final trimmedNote = note?.trim() ?? '';
  if (trimmedNote.isEmpty) {
    return 'Shelf Count';
  }
  return 'Shelf Count: $trimmedNote';
}

/// Logical category derived from a `StockAdjustment.reason` string.
enum StockAdjustmentLogKind { waste, shelfCount, manual }

/// Single item submission for a batch end-of-day shelf count.
class ShelfCountEntryInput extends Equatable {
  final int inventoryId;
  final double countedStock;

  const ShelfCountEntryInput({
    required this.inventoryId,
    required this.countedStock,
  });

  @override
  List<Object?> get props => [inventoryId, countedStock];
}

/// Atomic database result returned after committing a shelf count batch.
class ShelfCountBatchResult extends Equatable {
  final int adjustedCount;
  final int unchangedCount;
  final double totalAdded;
  final double totalRemoved;

  const ShelfCountBatchResult({
    required this.adjustedCount,
    required this.unchangedCount,
    required this.totalAdded,
    required this.totalRemoved,
  });

  const ShelfCountBatchResult.empty()
    : adjustedCount = 0,
      unchangedCount = 0,
      totalAdded = 0.0,
      totalRemoved = 0.0;

  @override
  List<Object?> get props => [
    adjustedCount,
    unchangedCount,
    totalAdded,
    totalRemoved,
  ];
}

/// Summary statistics for an active in-progress shelf count draft.
class ShelfCountDraftSummary extends Equatable {
  final int totalItems;
  final int countedItems;
  final int matchingItems;
  final int discrepancyItems;
  final double totalOverage;
  final double totalShortage;

  const ShelfCountDraftSummary({
    required this.totalItems,
    required this.countedItems,
    required this.matchingItems,
    required this.discrepancyItems,
    required this.totalOverage,
    required this.totalShortage,
  });

  @override
  List<Object?> get props => [
    totalItems,
    countedItems,
    matchingItems,
    discrepancyItems,
    totalOverage,
    totalShortage,
  ];
}

/// Pure-Dart helper for shelf-count variance and adjustment classification.
class WasteAndShelfCountCalculator {
  static const double epsilon = 0.0001;

  static StockAdjustmentLogKind classifyReason(String? reason) {
    final normalized = (reason ?? '').trim().toLowerCase();
    if (normalized.startsWith('waste:') ||
        normalized.contains('spoil') ||
        normalized.contains('waste')) {
      return StockAdjustmentLogKind.waste;
    }
    if (normalized.startsWith('shelf count') ||
        normalized.contains('recount')) {
      return StockAdjustmentLogKind.shelfCount;
    }
    return StockAdjustmentLogKind.manual;
  }

  static double calculateVariance({
    required double expectedStock,
    required double countedStock,
  }) {
    final clamped = countedStock < 0 ? 0.0 : countedStock;
    final diff = clamped - expectedStock;
    return diff.abs() < epsilon ? 0.0 : diff;
  }

  static ShelfCountDraftSummary summarizeDraft({
    required List<InventoryItem> items,
    required Map<int, double> countedByItemId,
  }) {
    int counted = 0;
    int matching = 0;
    int discrepancies = 0;
    double overage = 0.0;
    double shortage = 0.0;

    for (final item in items) {
      final id = item.id;
      if (id == null) continue;
      final entered = countedByItemId[id];
      if (entered == null) continue;

      counted++;
      final variance = calculateVariance(
        expectedStock: item.currentStock ?? 0.0,
        countedStock: entered,
      );
      if (variance == 0.0) {
        matching++;
      } else if (variance > 0) {
        discrepancies++;
        overage += variance;
      } else {
        discrepancies++;
        shortage += variance.abs();
      }
    }

    return ShelfCountDraftSummary(
      totalItems: items.length,
      countedItems: counted,
      matchingItems: matching,
      discrepancyItems: discrepancies,
      totalOverage: overage,
      totalShortage: shortage,
    );
  }
}
