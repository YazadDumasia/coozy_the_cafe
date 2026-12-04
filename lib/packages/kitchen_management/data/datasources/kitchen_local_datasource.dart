import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

abstract class KitchenLocalDataSource {
  Future<List<Map<String, dynamic>>> getActiveKitchenOrders();
  Stream<List<Map<String, dynamic>>> watchActiveKitchenOrders();
  Future<bool> updateOrderItemStatus({
    required int orderItemId,
    required String status,
  });
  Future<int> updateAllOrderItemsStatus({
    required int orderId,
    required String status,
  });
  Future<List<Map<String, dynamic>>> getAggregatedPendingItems();
}

class KitchenLocalDataSourceImpl implements KitchenLocalDataSource {
  final CoozyDatabase database;

  KitchenLocalDataSourceImpl(this.database);

  @override
  Future<List<Map<String, dynamic>>> getActiveKitchenOrders() {
    return database.kitchenOrdersDao.getActiveKitchenOrders();
  }

  @override
  Stream<List<Map<String, dynamic>>> watchActiveKitchenOrders() {
    return database.kitchenOrdersDao.watchActiveKitchenOrders();
  }

  @override
  Future<bool> updateOrderItemStatus({
    required int orderItemId,
    required String status,
  }) async {
    final updated = await database.kitchenOrdersDao.updateOrderItemStatus(
      orderItemId,
      status,
    );
    if (updated) {
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.orderItems.key,
        operation: SyncOperationType.update,
        payload: {'id': orderItemId, 'status': status},
      );
    }
    return updated;
  }

  @override
  Future<int> updateAllOrderItemsStatus({
    required int orderId,
    required String status,
  }) async {
    final count = await database.kitchenOrdersDao.updateAllOrderItemsStatus(
      orderId,
      status,
    );
    if (count > 0) {
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.orders.key,
        operation: SyncOperationType.update,
        payload: {'id': orderId, 'status': status},
      );
    }
    return count;
  }

  @override
  Future<List<Map<String, dynamic>>> getAggregatedPendingItems() {
    return database.kitchenOrdersDao.getAggregatedPendingItems();
  }
}
