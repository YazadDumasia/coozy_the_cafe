import '../entities/waste_and_shelf_count_models.dart';
import '../repositories/inventory_repository.dart';

/// Logs spoiled, dropped, expired, or ruined ingredients as stock deductions.
class LogFoodWasteUseCase {
  final InventoryRepository repository;

  const LogFoodWasteUseCase(this.repository);

  Future<bool> call({
    required int inventoryId,
    required double wastedQty,
    required WasteReason reason,
    String? note,
  }) async {
    if (inventoryId <= 0 || wastedQty <= 0 || wastedQty.isNaN) {
      return false;
    }
    return await repository.adjustStock(
      inventoryId: inventoryId,
      adjustedQty: wastedQty,
      isIncrement: false,
      reason: formatWasteReason(reason, note: note),
    );
  }
}

/// Applies an end-of-day physical shelf count atomically across all counted items.
class SubmitShelfCountUseCase {
  final InventoryRepository repository;

  const SubmitShelfCountUseCase(this.repository);

  Future<ShelfCountBatchResult> call({
    required List<ShelfCountEntryInput> counts,
    String? note,
  }) async {
    final sanitized = counts
        .where(
          (e) =>
              e.inventoryId > 0 &&
              !e.countedStock.isNaN &&
              e.countedStock.isFinite,
        )
        .map(
          (e) => ShelfCountEntryInput(
            inventoryId: e.inventoryId,
            countedStock: e.countedStock < 0 ? 0.0 : e.countedStock,
          ),
        )
        .toList();

    if (sanitized.isEmpty) {
      return const ShelfCountBatchResult.empty();
    }

    return await repository.applyShelfCountBatch(
      counts: sanitized,
      reason: formatShelfCountReason(note: note),
    );
  }
}
