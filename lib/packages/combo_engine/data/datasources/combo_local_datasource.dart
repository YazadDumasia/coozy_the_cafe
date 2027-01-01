import 'package:drift/drift.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/src/database.dart'
    hide MenuItem, MenuItemVariation;
import 'package:coozy_the_cafe/packages/database/src/database_dao/combos_dao.dart';
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item.dart';
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item_variation.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

import '../../domain/entities/combo.dart';
import '../../domain/entities/combo_item.dart';

abstract class ComboLocalDataSource {
  Future<List<Combo>> getCombos({
    String? searchQuery,
    bool? onlyActive,
    int? limit,
    int? offset,
  });

  Stream<List<Combo>> watchCombos({
    String? searchQuery,
    bool? onlyActive,
    int? limit,
    int? offset,
  });

  Future<Combo?> getComboById(int id);

  Future<int> createCombo(Combo combo);

  Future<bool> updateCombo(Combo combo);

  Future<bool> deleteCombo(int id);

  Future<bool> toggleComboStatus(int id, bool isActive);

  Future<List<MenuItem>> searchMenuItems({
    String? searchQuery,
    int? limit,
    int? offset,
  });

  Future<int> getMenuItemsCount({String? searchQuery});

  Future<void> updateComboSortOrders(List<Combo> combos);
}

class ComboLocalDataSourceImpl implements ComboLocalDataSource {
  final CoozyDatabase database;

  ComboLocalDataSourceImpl({required this.database});

  @override
  Future<List<Combo>> getCombos({
    String? searchQuery,
    bool? onlyActive,
    int? limit,
    int? offset,
  }) async {
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'getCombos: query="$searchQuery", onlyActive=$onlyActive, limit=$limit, offset=$offset',
    );
    final list = await database.combosDao.getCombos(
      searchQuery: searchQuery,
      onlyActive: onlyActive,
      limit: limit,
      offset: offset,
    );
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'getCombos returned ${list.length} rows',
    );
    return list.map(_mapComboWithItemsToEntity).toList();
  }

  @override
  Stream<List<Combo>> watchCombos({
    String? searchQuery,
    bool? onlyActive,
    int? limit,
    int? offset,
  }) {
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'watchCombos stream initiated: query="$searchQuery", onlyActive=$onlyActive',
    );
    return database.combosDao
        .watchCombos(
          searchQuery: searchQuery,
          onlyActive: onlyActive,
          limit: limit,
          offset: offset,
        )
        .map((list) {
          PlatformUtils.debugLog(
            ComboLocalDataSourceImpl,
            'watchCombos stream emitted ${list.length} records',
          );
          return list.map(_mapComboWithItemsToEntity).toList();
        });
  }

  @override
  Future<Combo?> getComboById(int id) async {
    PlatformUtils.debugLog(ComboLocalDataSourceImpl, 'getComboById: id=$id');
    final comboWithItems = await database.combosDao.getComboById(id);
    if (comboWithItems == null) return null;
    return _mapComboWithItemsToEntity(comboWithItems);
  }

  @override
  Future<int> createCombo(Combo combo) async {
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'createCombo: name="${combo.name}", items=${combo.items.length}',
    );
    final comboCompanion = CombosTableCompanion(
      name: Value(combo.name),
      description: Value(combo.description),
      originalPrice: Value(combo.calculatedOriginalPrice),
      sellingPrice: Value(combo.sellingPrice),
      duration: Value(combo.duration),
      isActive: Value(combo.isActive),
      sortOrderIndex: Value(combo.sortOrderIndex),
      creationDate: Value(combo.creationDate),
      modificationDate: Value(combo.modificationDate),
    );

    final itemCompanions = combo.items.map((item) {
      return ComboItemsTableCompanion(
        menuItemId: Value(item.menuItemId),
        variationId: Value(item.variationId),
        quantity: Value(item.quantity),
      );
    }).toList();

    final id = await database.combosDao.createCombo(
      combo: comboCompanion,
      items: itemCompanions,
    );
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'createCombo finished with id=$id',
    );
    if (id > 0) {
      final saved = await database.combosDao.getComboById(id);
      final hashId = saved?.combo.hashId ?? combo.hashId;
      final sortOrderIndex =
          saved?.combo.sortOrderIndex ?? combo.sortOrderIndex;
      SyncDispatcher.dispatch(
        entityType: 'combos',
        operation: SyncOperationType.create,
        recordHashId: hashId,
        payload: {
          'id': id,
          'hashId': hashId,
          'name': combo.name,
          'description': combo.description,
          'sellingPrice': combo.sellingPrice,
          'sortOrderIndex': sortOrderIndex,
          'isActive': combo.isActive,
        },
      );
    }
    return id;
  }

  @override
  Future<bool> updateCombo(Combo combo) async {
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'updateCombo: id=${combo.id}, name="${combo.name}", items=${combo.items.length}',
    );
    if (combo.id == null) return false;

    final comboCompanion = CombosTableCompanion(
      name: Value(combo.name),
      description: Value(combo.description),
      originalPrice: Value(combo.calculatedOriginalPrice),
      sellingPrice: Value(combo.sellingPrice),
      duration: Value(combo.duration),
      isActive: Value(combo.isActive),
      sortOrderIndex: Value(combo.sortOrderIndex),
      modificationDate: Value(combo.modificationDate),
    );

    final itemCompanions = combo.items.map((item) {
      return ComboItemsTableCompanion(
        comboId: Value(combo.id!),
        menuItemId: Value(item.menuItemId),
        variationId: Value(item.variationId),
        quantity: Value(item.quantity),
      );
    }).toList();

    final result = await database.combosDao.updateCombo(
      id: combo.id!,
      combo: comboCompanion,
      items: itemCompanions,
    );
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'updateCombo result=$result',
    );
    if (result) {
      final saved = await database.combosDao.getComboById(combo.id!);
      final hashId = saved?.combo.hashId ?? combo.hashId;
      final sortOrderIndex =
          saved?.combo.sortOrderIndex ?? combo.sortOrderIndex;
      SyncDispatcher.dispatch(
        entityType: 'combos',
        operation: SyncOperationType.update,
        recordHashId: hashId,
        payload: {
          'id': combo.id,
          'hashId': hashId,
          'name': combo.name,
          'description': combo.description,
          'sellingPrice': combo.sellingPrice,
          'sortOrderIndex': sortOrderIndex,
          'isActive': combo.isActive,
        },
      );
    }
    return result;
  }

  @override
  Future<bool> deleteCombo(int id) async {
    PlatformUtils.debugLog(ComboLocalDataSourceImpl, 'deleteCombo: id=$id');
    final existing = await database.combosDao.getComboById(id);
    final deleted = await database.combosDao.deleteCombo(id);
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'deleteCombo deleted=$deleted',
    );
    final success = deleted > 0;
    if (success) {
      final hashId = existing?.combo.hashId;
      SyncDispatcher.dispatch(
        entityType: 'combos',
        operation: SyncOperationType.delete,
        recordHashId: hashId,
        payload: {'id': id, 'hashId': hashId},
      );
    }
    return success;
  }

  @override
  Future<bool> toggleComboStatus(int id, bool isActive) async {
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'toggleComboStatus: id=$id, isActive=$isActive',
    );
    final result = await database.combosDao.toggleComboStatus(id, isActive);
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'toggleComboStatus result=$result',
    );
    return result;
  }

  @override
  Future<List<MenuItem>> searchMenuItems({
    String? searchQuery,
    int? limit,
    int? offset,
  }) async {
    final query = database.select(database.menuItemsTable);

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final term = '%${searchQuery.trim().toLowerCase()}%';
      query.where((t) => t.name.lower().like(term));
    }

    query.orderBy([
      (t) => OrderingTerm(
        expression: t.sortOrderIndex.isNull(),
        mode: OrderingMode.asc,
      ),
      (t) => OrderingTerm(expression: t.sortOrderIndex, mode: OrderingMode.asc),
      (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
    ]);

    if (limit != null) {
      query.limit(limit, offset: offset);
    }

    final rows = await query.get();
    final result = <MenuItem>[];

    for (final row in rows) {
      final variations =
          await (database.select(database.menuItemVariationsTable)
                ..where((t) => t.menuItemId.equals(row.id))
                ..orderBy([
                  (t) => OrderingTerm(
                    expression: t.sortOrderIndex.isNull(),
                    mode: OrderingMode.asc,
                  ),
                  (t) => OrderingTerm(
                    expression: t.sortOrderIndex,
                    mode: OrderingMode.asc,
                  ),
                  (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
                ]))
              .get();

      result.add(
        MenuItem(
          id: row.id,
          hashId: row.hashId,
          name: row.name,
          description: row.description,
          foodType: row.foodType,
          creationDate: row.creationDate,
          modificationDate: row.modificationDate,
          duration: row.duration,
          durationSeconds: row.durationSeconds,
          categoryId: row.categoryId,
          subcategoryId: row.subcategoryId,
          isTodayAvailable: row.isTodayAvailable,
          isSimpleVariation: row.isSimpleVariation,
          costPrice: row.costPrice,
          sellingPrice: row.sellingPrice,
          stockQuantity: row.stockQuantity,
          quantity: row.quantity,
          purchaseUnit: row.purchaseUnit,
          sortOrderIndex: row.sortOrderIndex,
          variations: variations.map((v) {
            return MenuItemVariation(
              id: v.id,
              hashId: v.hashId,
              menuItemId: v.menuItemId,
              name: v.name,
              quantity: v.quantity,
              purchaseUnit: v.purchaseUnit,
              isTodayAvailable: v.isTodayAvailable,
              costPrice: v.costPrice,
              sellingPrice: v.sellingPrice,
              stockQuantity: v.stockQuantity,
              sortOrderIndex: v.sortOrderIndex,
              duration: v.duration,
              durationSeconds: v.durationSeconds,
            );
          }).toList(),
        ),
      );
    }

    return result;
  }

  @override
  Future<int> getMenuItemsCount({String? searchQuery}) async {
    final countExp = database.menuItemsTable.id.count();
    final query = database.selectOnly(database.menuItemsTable)
      ..addColumns([countExp]);

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final term = '%${searchQuery.trim().toLowerCase()}%';
      query.where(database.menuItemsTable.name.lower().like(term));
    }

    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  @override
  Future<void> updateComboSortOrders(List<Combo> combos) async {
    PlatformUtils.debugLog(
      ComboLocalDataSourceImpl,
      'updateComboSortOrders: reordering ${combos.length} combos',
    );
    final comboDataList = combos.map((c) {
      return ComboData(
        id: c.id ?? 0,
        hashId: c.hashId ?? '',
        name: c.name,
        description: c.description,
        originalPrice: c.originalPrice,
        sellingPrice: c.sellingPrice,
        duration: c.duration,
        isActive: c.isActive,
        sortOrderIndex: c.sortOrderIndex,
        creationDate:
            c.creationDate ?? DateTime.now().toUtc().toIso8601String(),
        modificationDate: DateTime.now().toUtc().toIso8601String(),
        isDirty: true,
      );
    }).toList();

    await database.combosDao.updateComboSortOrders(comboDataList);

    SyncDispatcher.dispatch(
      entityType: 'combos',
      operation: SyncOperationType.reorder,
      payload: {
        'items': combos
            .map(
              (c) => {
                'id': c.id,
                'hashId': c.hashId,
                'sortOrderIndex': c.sortOrderIndex,
              },
            )
            .toList(),
      },
    );
  }

  Combo _mapComboWithItemsToEntity(ComboWithItems cwi) {
    return Combo(
      id: cwi.combo.id,
      hashId: cwi.combo.hashId,
      name: cwi.combo.name,
      description: cwi.combo.description,
      originalPrice: cwi.combo.originalPrice,
      sellingPrice: cwi.combo.sellingPrice,
      duration: cwi.combo.duration,
      isActive: cwi.combo.isActive,
      sortOrderIndex: cwi.combo.sortOrderIndex,
      creationDate: cwi.combo.creationDate,
      modificationDate: cwi.combo.modificationDate,
      items: cwi.items.map((itemWithDetail) {
        final d = itemWithDetail.comboItem;
        final m = itemWithDetail.menuItem;
        final v = itemWithDetail.variation;

        return ComboItem(
          id: d.id,
          hashId: d.hashId,
          comboId: d.comboId,
          menuItemId: d.menuItemId,
          variationId: d.variationId,
          quantity: d.quantity,
          menuItem: MenuItem(
            id: m.id,
            hashId: m.hashId,
            name: m.name,
            description: m.description,
            foodType: m.foodType,
            duration: m.duration,
            durationSeconds: m.durationSeconds,
            costPrice: m.costPrice,
            sellingPrice: m.sellingPrice,
            isTodayAvailable: m.isTodayAvailable,
          ),
          variation: v != null
              ? MenuItemVariation(
                  id: v.id,
                  hashId: v.hashId,
                  menuItemId: v.menuItemId,
                  name: v.name,
                  quantity: v.quantity,
                  purchaseUnit: v.purchaseUnit,
                  isTodayAvailable: v.isTodayAvailable,
                  sellingPrice: v.sellingPrice,
                  costPrice: v.costPrice,
                  duration: v.duration,
                  durationSeconds: v.durationSeconds,
                )
              : null,
        );
      }).toList(),
    );
  }
}
