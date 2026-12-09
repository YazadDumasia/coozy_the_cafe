import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';
import 'package:coozy_the_cafe/packages/inventory/domain/entities/stock_adjustment.dart';

import '../../domain/entities/waste_and_shelf_count_models.dart';
import '../../domain/repositories/waste_and_shelf_repository.dart';
import '../datasources/waste_and_shelf_local_data_source.dart';

class WasteAndShelfRepositoryImpl implements WasteAndShelfRepository {
  final WasteAndShelfLocalDataSource localDataSource;

  WasteAndShelfRepositoryImpl({required this.localDataSource});

  @override
  Future<List<InventoryItem>> getInventoryItems() async {
    return await localDataSource.getInventoryItems();
  }

  @override
  Future<List<StockAdjustment>> getStockAdjustments({
    int? inventoryId,
    String? fromDate,
    String? toDate,
  }) async {
    return await localDataSource.getStockAdjustments(
      inventoryId: inventoryId,
      fromDate: fromDate,
      toDate: toDate,
    );
  }

  @override
  Future<bool> logFoodWaste({
    required int inventoryId,
    required double wastedQty,
    required String reason,
  }) async {
    return await localDataSource.logFoodWaste(
      inventoryId: inventoryId,
      wastedQty: wastedQty,
      reason: reason,
    );
  }

  @override
  Future<ShelfCountBatchResult> applyShelfCountBatch({
    required List<ShelfCountEntryInput> counts,
    required String reason,
  }) async {
    final result = await localDataSource.applyShelfCountBatch(
      counts: counts
          .map(
            (e) => (inventoryId: e.inventoryId, countedStock: e.countedStock),
          )
          .toList(),
      reason: reason,
    );
    return ShelfCountBatchResult(
      adjustedCount: result.adjustedCount,
      unchangedCount: result.unchangedCount,
      totalAdded: result.totalAdded,
      totalRemoved: result.totalRemoved,
    );
  }
}
