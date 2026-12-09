import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';
import 'package:coozy_the_cafe/packages/inventory/domain/entities/stock_adjustment.dart';

import '../entities/waste_and_shelf_count_models.dart';

abstract class WasteAndShelfRepository {
  Future<List<InventoryItem>> getInventoryItems();

  Future<List<StockAdjustment>> getStockAdjustments({
    int? inventoryId,
    String? fromDate,
    String? toDate,
  });

  Future<bool> logFoodWaste({
    required int inventoryId,
    required double wastedQty,
    required String reason,
  });

  Future<ShelfCountBatchResult> applyShelfCountBatch({
    required List<ShelfCountEntryInput> counts,
    required String reason,
  });
}
