import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';
import 'package:coozy_the_cafe/packages/inventory/domain/entities/stock_adjustment.dart';

import '../entities/waste_and_shelf_count_models.dart';
import '../repositories/waste_and_shelf_repository.dart';

/// Fetches all ingredients available for food waste logging and shelf counts.
class GetWasteShelfIngredientsUseCase {
  final WasteAndShelfRepository repository;

  const GetWasteShelfIngredientsUseCase(this.repository);

  Future<List<InventoryItem>> call() async {
    return await repository.getInventoryItems();
  }
}

/// Fetches stock adjustment audit entries for waste logs and shelf counts.
class GetWasteShelfAdjustmentsUseCase {
  final WasteAndShelfRepository repository;

  const GetWasteShelfAdjustmentsUseCase(this.repository);

  Future<List<StockAdjustment>> call({
    int? inventoryId,
    String? fromDate,
    String? toDate,
  }) async {
    return await repository.getStockAdjustments(
      inventoryId: inventoryId,
      fromDate: fromDate,
      toDate: toDate,
    );
  }
}

/// Logs spoiled, dropped, expired, or ruined ingredients as stock deductions.
class LogFoodWasteUseCase {
  final WasteAndShelfRepository repository;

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
    return await repository.logFoodWaste(
      inventoryId: inventoryId,
      wastedQty: wastedQty,
      reason: formatWasteReason(reason, note: note),
    );
  }
}

/// Applies an end-of-day physical shelf count atomically across all counted items.
class SubmitShelfCountUseCase {
  final WasteAndShelfRepository repository;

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
