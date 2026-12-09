import 'package:coozy_the_cafe/packages/database/coozy_database.dart' as db;
import 'package:coozy_the_cafe/packages/inventory/data/models/inventory_item_model.dart';
import 'package:coozy_the_cafe/packages/inventory/data/models/stock_adjustment_model.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

abstract class WasteAndShelfLocalDataSource {
  Future<List<InventoryItemModel>> getInventoryItems();

  Future<List<StockAdjustmentModel>> getStockAdjustments({
    int? inventoryId,
    String? fromDate,
    String? toDate,
  });

  Future<bool> logFoodWaste({
    required int inventoryId,
    required double wastedQty,
    required String reason,
  });

  Future<
    ({
      int adjustedCount,
      int unchangedCount,
      double totalAdded,
      double totalRemoved,
    })
  >
  applyShelfCountBatch({
    required List<({int inventoryId, double countedStock})> counts,
    required String reason,
  });
}

class WasteAndShelfLocalDataSourceImpl implements WasteAndShelfLocalDataSource {
  final db.CoozyDatabase database;

  WasteAndShelfLocalDataSourceImpl({required this.database});

  db.InventoryDao get _inventoryDao => database.inventoryDao;

  @override
  Future<List<InventoryItemModel>> getInventoryItems() async {
    final results = await _inventoryDao.getAllInventory();
    return results.map((e) => InventoryItemModel.fromData(e)).toList();
  }

  @override
  Future<List<StockAdjustmentModel>> getStockAdjustments({
    int? inventoryId,
    String? fromDate,
    String? toDate,
  }) async {
    List<db.InventoryStockAdjustment> results;
    if (inventoryId != null) {
      results = await _inventoryDao.getStockAdjustmentsByInventoryId(
        inventoryId,
      );
    } else if (fromDate != null && toDate != null) {
      results = await _inventoryDao.getStockAdjustmentsBetweenDates(
        fromDateTime: fromDate,
        toDateTime: toDate,
      );
    } else {
      results = await _inventoryDao.getAllStockAdjustments();
    }
    return results.map((e) => StockAdjustmentModel.fromData(e)).toList();
  }

  @override
  Future<bool> logFoodWaste({
    required int inventoryId,
    required double wastedQty,
    required String reason,
  }) async {
    final adjusted = await _inventoryDao.adjustInventoryStock(
      inventoryId: inventoryId,
      adjustedQty: wastedQty,
      isIncrement: false,
      reason: reason,
    );
    if (adjusted) {
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.inventoryStockAdjustments.key,
        operation: SyncOperationType.create,
        payload: {
          'inventoryId': inventoryId,
          'adjustedQty': wastedQty,
          'isIncrement': false,
          'reason': reason,
        },
      );
    }
    return adjusted;
  }

  @override
  Future<
    ({
      int adjustedCount,
      int unchangedCount,
      double totalAdded,
      double totalRemoved,
    })
  >
  applyShelfCountBatch({
    required List<({int inventoryId, double countedStock})> counts,
    required String reason,
  }) async {
    final result = await _inventoryDao.applyShelfCountBatch(
      counts: counts,
      reason: reason,
    );
    if (result.adjustedCount > 0) {
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.inventoryStockAdjustments.key,
        operation: SyncOperationType.create,
        payload: {
          'adjustedCount': result.adjustedCount,
          'reason': reason,
          'counts': counts
              .map(
                (c) => {
                  'inventoryId': c.inventoryId,
                  'countedStock': c.countedStock,
                },
              )
              .toList(),
        },
      );
    }
    return result;
  }
}
