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
      final saved = await _customersDao.getTableInfo(id);
      SyncDispatcher.dispatch(
        entityType: 'table_info',
        operation: SyncOperationType.create,
        recordHashId: saved?.hashId,
        payload: {
          'id': id,
          'hashId': saved?.hashId,
          'tableLabel': table.tableLabel,
          'tableNo': table.tableNo,
          'colorValue': table.colorValue,
          'sortOrderIndex': saved?.sortOrderIndex ?? table.sortOrderIndex,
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
      final saved = table.id != null
          ? await _customersDao.getTableInfo(table.id!)
          : null;
      SyncDispatcher.dispatch(
        entityType: 'table_info',
        operation: SyncOperationType.update,
        recordHashId: saved?.hashId,
        payload: {
          'id': table.id,
          'hashId': saved?.hashId,
          'tableLabel': table.tableLabel,
          'tableNo': table.tableNo,
          'colorValue': table.colorValue,
          'sortOrderIndex': saved?.sortOrderIndex ?? table.sortOrderIndex,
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
    final updates = <({int id, int sortOrderIndex})>[];
    for (int i = 0; i < tables.length; i++) {
      final table = tables[i];
      if (table.id == null) continue;
      updates.add((id: table.id!, sortOrderIndex: table.sortOrderIndex ?? i));
    }
    if (updates.isEmpty) return;

    await _customersDao.updateTableSortOrders(updates);
    final existingTables = await _customersDao.getTableInfos();
    final hashById = <int, String>{
      for (final row in existingTables ?? const <TableInfoData>[])
        row.id: row.hashId,
    };

    SyncDispatcher.dispatch(
      entityType: 'table_info',
      operation: SyncOperationType.reorder,
      payload: {
        'items': updates
            .map(
              (u) => {
                'id': u.id,
                'hashId': hashById[u.id],
                'sortOrderIndex': u.sortOrderIndex,
              },
            )
            .toList(),
      },
    );
  }
}
