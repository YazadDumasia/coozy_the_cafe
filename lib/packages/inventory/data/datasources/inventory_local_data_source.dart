import 'package:coozy_the_cafe/packages/database/coozy_database.dart' as db;
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

import '../models/inventory_item_model.dart';
import '../models/stock_adjustment_model.dart';

abstract class InventoryLocalDataSource {
  Future<List<InventoryItemModel>> getInventoryItems();
  Future<List<InventoryItemModel>> getInventoryItemsPaged(
    int limit,
    int offset,
    String? search,
  );
  Future<InventoryItemModel?> getInventoryItemById(int id);
  Future<int> insertInventoryItem(InventoryItemModel item);
  Future<bool> updateInventoryItem(InventoryItemModel item);
  Future<bool> deleteInventoryItem(int id);
  Future<bool> adjustStock({
    required int inventoryId,
    required double adjustedQty,
    required bool isIncrement,
    String? reason,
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
  Future<List<StockAdjustmentModel>> getStockAdjustments({
    int? inventoryId,
    String? fromDate,
    String? toDate,
  });
}

class InventoryLocalDataSourceImpl implements InventoryLocalDataSource {
  final db.CoozyDatabase database;

  InventoryLocalDataSourceImpl({required this.database});

  db.InventoryDao get _inventoryDao => database.inventoryDao;

  @override
  Future<List<InventoryItemModel>> getInventoryItems() async {
    final results = await _inventoryDao.getAllInventory();
    return results.map((e) => InventoryItemModel.fromData(e)).toList();
  }

  @override
  Future<List<InventoryItemModel>> getInventoryItemsPaged(
    int limit,
    int offset,
    String? search,
  ) async {
    final page = limit > 0 ? offset ~/ limit : 0;
    final results = await _inventoryDao.getInventoryPage(
      page: page,
      pageSize: limit,
      searchQuery: search,
    );
    return results.map((e) => InventoryItemModel.fromData(e)).toList();
  }

  @override
  Future<InventoryItemModel?> getInventoryItemById(int id) async {
    final result = await _inventoryDao.getInventoryById(id);
    return result != null ? InventoryItemModel.fromData(result) : null;
  }

  @override
  Future<int> insertInventoryItem(InventoryItemModel item) async {
    final id = await _inventoryDao.insertInventory(item.toCompanion());
    if (id > 0) {
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.inventory.key,
        operation: SyncOperationType.create,
        payload: {
          'id': id,
          'name': item.name,
          'currentStock': item.currentStock,
        },
      );
    }
    return id;
  }

  @override
  Future<bool> updateInventoryItem(InventoryItemModel item) async {
    final result = await _inventoryDao.updateInventory(item.toCompanion());
    final updated = result > 0;
    if (updated) {
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.inventory.key,
        operation: SyncOperationType.update,
        payload: {
          'id': item.id,
          'name': item.name,
          'currentStock': item.currentStock,
        },
      );
    }
    return updated;
  }

  @override
  Future<bool> deleteInventoryItem(int id) async {
    final deletedRows = await _inventoryDao.deleteInventory(id);
    final deleted = deletedRows > 0;
    if (deleted) {
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.inventory.key,
        operation: SyncOperationType.delete,
        payload: {'id': id},
      );
    }
    return deleted;
  }

  @override
  Future<bool> adjustStock({
    required int inventoryId,
    required double adjustedQty,
    required bool isIncrement,
    String? reason,
  }) async {
    final adjusted = await _inventoryDao.adjustInventoryStock(
      inventoryId: inventoryId,
      adjustedQty: adjustedQty,
      isIncrement: isIncrement,
      reason: reason,
    );
    if (adjusted) {
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.inventoryStockAdjustments.key,
        operation: SyncOperationType.create,
        payload: {
          'inventoryId': inventoryId,
          'adjustedQty': adjustedQty,
          'isIncrement': isIncrement,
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
}
