import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

import '../models/table_info_model.dart';

abstract class TableLocalDataSource {
  Future<List<TableInfoModel>> getTables();
  Future<int> insertTable(TableInfoModel table);
  Future<bool> updateTable(TableInfoModel table);
  Future<bool> deleteTable(int id);
  Future<void> updateSortOrders(List<TableInfoModel> tables);
}

class TableLocalDataSourceImpl implements TableLocalDataSource {
  final CoozyDatabase database;

  TableLocalDataSourceImpl({required this.database});

  CustomersDao get _customersDao => database.customersDao;

  @override
  Future<List<TableInfoModel>> getTables() async {
    final results = await _customersDao.getTableInfos();
    return (results ?? [])
        .map((data) => TableInfoModel.fromTableInfoData(data))
        .toList();
  }

  @override
  Future<int> insertTable(TableInfoModel table) async {
    final result = await _customersDao.addTableInfo(table.toCompanion());
    final id = result ?? 0;
    if (id > 0) {
      SyncDispatcher.dispatch(
        entityType: 'table_info',
        operation: SyncOperationType.create,
        payload: {
          'id': id,
          'tableLabel': table.tableLabel,
          'tableNo': table.tableNo,
          'colorValue': table.colorValue,
          'sortOrderIndex': table.sortOrderIndex,
          'nosOfChairs': table.nosOfChairs,
          'isActive': table.isActive,
        },
      );
    }
    return id;
  }

  @override
  Future<bool> updateTable(TableInfoModel table) async {
    final result = await _customersDao.updateTableInfo(table.toCompanion());
    final success = result != null && result > 0;
    if (success) {
      SyncDispatcher.dispatch(
        entityType: 'table_info',
        operation: SyncOperationType.update,
        payload: {
          'id': table.id,
          'tableLabel': table.tableLabel,
          'tableNo': table.tableNo,
          'colorValue': table.colorValue,
          'sortOrderIndex': table.sortOrderIndex,
          'nosOfChairs': table.nosOfChairs,
          'isActive': table.isActive,
        },
      );
    }
    return success;
  }

  @override
  Future<bool> deleteTable(int id) async {
    final model = await _customersDao.getTableInfo(id);
    if (model != null) {
      final result = await _customersDao.deleteTableInfo(model);
      final success = result != null && result > 0;
      if (success) {
        SyncDispatcher.dispatch(
          entityType: 'table_info',
          operation: SyncOperationType.delete,
          recordHashId: model.hashId,
          payload: {'id': id, 'hashId': model.hashId},
        );
      }
      return success;
    }
    return false;
  }

  @override
  Future<void> updateSortOrders(List<TableInfoModel> tables) async {
    await database.batch((batch) {
      for (final table in tables) {
        batch.update(
          database.tableInfoTable,
          table.toCompanion(),
          where: (t) => t.id.equals(table.id!),
        );
      }
    });

    SyncDispatcher.dispatch(
      entityType: 'table_info',
      operation: SyncOperationType.reorder,
      payload: {
        'items': tables
            .map((t) => {'id': t.id, 'sortOrderIndex': t.sortOrderIndex})
            .toList(),
      },
    );
  }
}
