import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import '../tables.dart';

part 'menu_items_dao.g.dart';

class MenuItemWithVariations {
  final MenuItem item;
  final List<MenuItemVariation> variations;

  MenuItemWithVariations({required this.item, required this.variations});
}

@DriftAccessor(
  tables: [MenuItemsTable, MenuItemVariationsTable, MenuItemReviewsTable],
)
class MenuItemsDao extends DatabaseAccessor<CoozyDatabase>
    with _$MenuItemsDaoMixin {
  MenuItemsDao(super.db);

  List<OrderingTerm Function($MenuItemsTableTable)> get _itemOrderings => [
    (t) => OrderingTerm(
      expression: t.sortOrderIndex.isNull(),
      mode: OrderingMode.asc,
    ),
    (t) => OrderingTerm(expression: t.sortOrderIndex, mode: OrderingMode.asc),
    (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
  ];

  List<OrderingTerm Function($MenuItemVariationsTableTable)>
  get _variationOrderings => [
    (t) => OrderingTerm(
      expression: t.sortOrderIndex.isNull(),
      mode: OrderingMode.asc,
    ),
    (t) => OrderingTerm(expression: t.sortOrderIndex, mode: OrderingMode.asc),
    (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
  ];

  Expression<bool> _scopeFilter(
    $MenuItemsTableTable t,
    int? categoryId,
    int? subcategoryId,
  ) {
    final catExpr = categoryId == null
        ? t.categoryId.isNull()
        : t.categoryId.equals(categoryId);
    final subExpr = subcategoryId == null
        ? t.subcategoryId.isNull()
        : t.subcategoryId.equals(subcategoryId);
    return catExpr & subExpr;
  }

  /// Normalizes any legacy null sort orders in the given scope and returns the
  /// next available sequential `sortOrderIndex` at the end of that scope.
  Future<int> _normalizeAndNextSortOrder(
    int? categoryId,
    int? subcategoryId,
  ) async {
    final scopedItems =
        await (select(menuItemsTable)
              ..where((t) => _scopeFilter(t, categoryId, subcategoryId))
              ..orderBy(_itemOrderings))
            .get();

    if (scopedItems.isEmpty) return 0;

    final hasLegacyNulls = scopedItems.any((i) => i.sortOrderIndex == null);
    if (hasLegacyNulls) {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      await batch((b) {
        for (int i = 0; i < scopedItems.length; i++) {
          final existing = scopedItems[i];
          if (existing.sortOrderIndex != i) {
            b.update(
              menuItemsTable,
              MenuItemsTableCompanion(
                sortOrderIndex: Value(i),
                modificationDate: Value(nowIso),
                isDirty: const Value(true),
              ),
              where: (t) => t.id.equals(existing.id),
            );
          }
        }
      });
      return scopedItems.length;
    }

    int maxIndex = -1;
    for (final existing in scopedItems) {
      final idx = existing.sortOrderIndex ?? -1;
      if (idx > maxIndex) maxIndex = idx;
    }
    return maxIndex + 1;
  }

  /// Shifts higher `sortOrderIndex` rows down by 1 when an item leaves a scope.
  Future<void> _compactScopeAfterRemoval({
    required int? categoryId,
    required int? subcategoryId,
    required int removedSortOrder,
  }) async {
    final colSort = menuItemsTable.sortOrderIndex.name;
    final colCat = menuItemsTable.categoryId.name;
    final colSub = menuItemsTable.subcategoryId.name;
    final colDirty = menuItemsTable.isDirty.name;
    final colMod = menuItemsTable.modificationDate.name;
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final catClause = categoryId == null ? '$colCat IS NULL' : '$colCat = ?';
    final subClause = subcategoryId == null ? '$colSub IS NULL' : '$colSub = ?';
    final variables = <Variable<Object>>[
      Variable.withString(nowIso),
      if (categoryId != null) Variable.withInt(categoryId),
      if (subcategoryId != null) Variable.withInt(subcategoryId),
      Variable.withInt(removedSortOrder),
    ];

    await customUpdate(
      'UPDATE ${menuItemsTable.actualTableName} '
      'SET $colSort = $colSort - 1, $colMod = ?, $colDirty = 1 '
      'WHERE $catClause AND $subClause AND $colSort > ?',
      variables: variables,
      updates: {menuItemsTable},
    );
  }

  Future<int> createMenuItem({
    required MenuItemsTableCompanion item,
    List<MenuItemVariationsTableCompanion>? variations,
  }) async {
    return transaction(() async {
      final categoryId = item.categoryId.present ? item.categoryId.value : null;
      final subcategoryId = item.subcategoryId.present
          ? item.subcategoryId.value
          : null;
      final resolvedSortOrder =
          (item.sortOrderIndex.present && item.sortOrderIndex.value != null)
          ? item.sortOrderIndex.value!
          : await _normalizeAndNextSortOrder(categoryId, subcategoryId);

      final itemToInsert = item.copyWith(
        hashId: item.hashId.present && item.hashId.value.isNotEmpty
            ? item.hashId
            : Value(const Uuid().v4()),
        sortOrderIndex: Value(resolvedSortOrder),
      );

      final itemId = await into(
        menuItemsTable,
      ).insert(itemToInsert, mode: InsertMode.replace);

      if (variations != null && variations.isNotEmpty) {
        for (int i = 0; i < variations.length; i++) {
          final varCompanion = variations[i];
          final v = varCompanion.copyWith(
            id: const Value.absent(),
            hashId:
                varCompanion.hashId.present &&
                    varCompanion.hashId.value.isNotEmpty
                ? varCompanion.hashId
                : Value(const Uuid().v4()),
            menuItemId: Value(itemId),
            sortOrderIndex: Value(i),
          );
          await into(
            menuItemVariationsTable,
          ).insert(v, mode: InsertMode.replace);
        }
      }
      return itemId;
    });
  }

  Future<bool> updateMenuItem({
    required int id,
    required MenuItemsTableCompanion item,
    List<MenuItemVariationsTableCompanion>? variations,
  }) async {
    return transaction(() async {
      final existingItem = await (select(
        menuItemsTable,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existingItem == null) return false;

      final newCategoryId = item.categoryId.present
          ? item.categoryId.value
          : existingItem.categoryId;
      final newSubcategoryId = item.subcategoryId.present
          ? item.subcategoryId.value
          : existingItem.subcategoryId;
      final scopeChanged =
          newCategoryId != existingItem.categoryId ||
          newSubcategoryId != existingItem.subcategoryId;

      MenuItemsTableCompanion itemToWrite = item;
      if (scopeChanged) {
        if (existingItem.sortOrderIndex != null) {
          await _compactScopeAfterRemoval(
            categoryId: existingItem.categoryId,
            subcategoryId: existingItem.subcategoryId,
            removedSortOrder: existingItem.sortOrderIndex!,
          );
        }
        final nextSortOrder = await _normalizeAndNextSortOrder(
          newCategoryId,
          newSubcategoryId,
        );
        itemToWrite = item.copyWith(sortOrderIndex: Value(nextSortOrder));
      } else if (!item.sortOrderIndex.present &&
          existingItem.sortOrderIndex != null) {
        itemToWrite = item.copyWith(
          sortOrderIndex: Value(existingItem.sortOrderIndex),
        );
      }

      final updated = await (update(
        menuItemsTable,
      )..where((t) => t.id.equals(id))).write(itemToWrite);

      if (variations != null) {
        final existingRows = await (select(
          menuItemVariationsTable,
        )..where((t) => t.menuItemId.equals(id))).get();

        final existingById = {for (final r in existingRows) r.id: r};
        final existingByHashId = {for (final r in existingRows) r.hashId: r};
        final retainedIds = <int>{};

        for (int i = 0; i < variations.length; i++) {
          final varCompanion = variations[i];
          final existingMatch =
              (varCompanion.id.present &&
                  existingById.containsKey(varCompanion.id.value))
              ? existingById[varCompanion.id.value]
              : (varCompanion.hashId.present &&
                        existingByHashId.containsKey(varCompanion.hashId.value)
                    ? existingByHashId[varCompanion.hashId.value]
                    : null);

          if (existingMatch != null) {
            retainedIds.add(existingMatch.id);
            final v = varCompanion.copyWith(
              id: const Value.absent(),
              hashId: Value(existingMatch.hashId),
              menuItemId: Value(id),
              sortOrderIndex: Value(i),
              isDirty: const Value(true),
            );
            await (update(
              menuItemVariationsTable,
            )..where((t) => t.id.equals(existingMatch.id))).write(v);
          } else {
            final v = varCompanion.copyWith(
              id: const Value.absent(),
              hashId: varCompanion.hashId.present
                  ? varCompanion.hashId
                  : Value(const Uuid().v4()),
              menuItemId: Value(id),
              sortOrderIndex: Value(i),
            );
            final insertedId = await into(menuItemVariationsTable)
                .insert(v, mode: InsertMode.replace);
            retainedIds.add(insertedId);
          }
        }

        final idsToDelete = existingRows
            .where((r) => !retainedIds.contains(r.id))
            .map((r) => r.id)
            .toList();
        if (idsToDelete.isNotEmpty) {
          await (delete(
            menuItemVariationsTable,
          )..where((t) => t.id.isIn(idsToDelete))).go();
        }
      }
      return updated > 0;
    });
  }

  Future<MenuItemWithVariations?> getMenuItemById(int id) async {
    final query = select(menuItemsTable)..where((t) => t.id.equals(id));
    final item = await query.getSingleOrNull();
    if (item == null) return null;

    final variations =
        await (select(menuItemVariationsTable)
              ..where((t) => t.menuItemId.equals(id))
              ..orderBy(_variationOrderings))
            .get();
    return MenuItemWithVariations(item: item, variations: variations);
  }

  Future<void> deleteMenuItem(int? menuItemId) async {
    if (menuItemId == null) return;
    await transaction(() async {
      final existing = await (select(
        menuItemsTable,
      )..where((t) => t.id.equals(menuItemId))).getSingleOrNull();
      await (delete(
        menuItemVariationsTable,
      )..where((t) => t.menuItemId.equals(menuItemId))).go();
      await (delete(
        menuItemsTable,
      )..where((t) => t.id.equals(menuItemId))).go();

      if (existing != null && existing.sortOrderIndex != null) {
        await _compactScopeAfterRemoval(
          categoryId: existing.categoryId,
          subcategoryId: existing.subcategoryId,
          removedSortOrder: existing.sortOrderIndex!,
        );
      }
    });
  }

  Future<void> updateMenuItemSortOrders(
    List<({int id, int sortOrderIndex})> items,
  ) async {
    if (items.isEmpty) return;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await transaction(() async {
      await batch((b) {
        for (final entry in items) {
          b.update(
            menuItemsTable,
            MenuItemsTableCompanion(
              sortOrderIndex: Value(entry.sortOrderIndex),
              modificationDate: Value(nowIso),
              isDirty: const Value(true),
            ),
            where: (t) => t.id.equals(entry.id),
          );
        }
      });
    });
  }

  Future<void> updateMenuItemVariationSortOrders(
    List<({int id, int sortOrderIndex})> variations,
  ) async {
    if (variations.isEmpty) return;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await transaction(() async {
      await batch((b) {
        for (final entry in variations) {
          b.update(
            menuItemVariationsTable,
            MenuItemVariationsTableCompanion(
              sortOrderIndex: Value(entry.sortOrderIndex),
              modificationDate: Value(nowIso),
              isDirty: const Value(true),
            ),
            where: (t) => t.id.equals(entry.id),
          );
        }
      });
    });
  }

  Future<List<MenuItemWithVariations>?> getAllMenuItems() async {
    return await transaction(() async {
      final query = select(menuItemsTable);
      query.orderBy(_itemOrderings);
      final items = await query.get();

      if (items.isEmpty) return null;

      final allVariations = await (select(
        menuItemVariationsTable,
      )..orderBy(_variationOrderings)).get();

      final variationsMap = <int, List<MenuItemVariation>>{};
      for (final v in allVariations) {
        variationsMap.putIfAbsent(v.menuItemId!, () => []).add(v);
      }

      return items.map((item) {
        return MenuItemWithVariations(
          item: item,
          variations: variationsMap[item.id] ?? [],
        );
      }).toList();
    });
  }

  Future<List<MenuItemWithVariations>> getAvailableMenuItems() async {
    return await transaction(() async {
      final query = select(menuItemsTable)
        ..where((t) => t.isTodayAvailable.equals(true));
      query.orderBy(_itemOrderings);
      final items = await query.get();

      if (items.isEmpty) return [];

      final allVariations = await (select(
        menuItemVariationsTable,
      )..orderBy(_variationOrderings)).get();

      final variationsMap = <int, List<MenuItemVariation>>{};
      for (final v in allVariations) {
        variationsMap.putIfAbsent(v.menuItemId!, () => []).add(v);
      }

      final result = <MenuItemWithVariations>[];
      for (final item in items) {
        final itemVariations = variationsMap[item.id] ?? [];
        if (item.isSimpleVariation != true &&
            itemVariations.isNotEmpty &&
            itemVariations.every((v) => v.isTodayAvailable == false)) {
          continue;
        }

        result.add(
          MenuItemWithVariations(item: item, variations: itemVariations),
        );
      }
      return result;
    });
  }

  Future<List<MenuItemWithVariations>> getAvailableMenuItemsPagination({
    required int pageNumber,
    required int limit,
    String? searchTerm,
  }) async {
    final offset = (pageNumber - 1) * limit;
    final query = select(menuItemsTable)
      ..where((t) => t.isTodayAvailable.equals(true));

    query.orderBy(_itemOrderings);

    if (searchTerm != null && searchTerm.trim().isNotEmpty) {
      query.where((t) => t.name.like('%${searchTerm.trim()}%'));
    }

    final items = await (query..limit(limit, offset: offset)).get();

    final allVariations = await (select(
      menuItemVariationsTable,
    )..orderBy(_variationOrderings)).get();

    final variationsMap = <int, List<MenuItemVariation>>{};
    for (final v in allVariations) {
      variationsMap.putIfAbsent(v.menuItemId!, () => []).add(v);
    }

    final result = <MenuItemWithVariations>[];
    for (final item in items) {
      final itemVariations = variationsMap[item.id] ?? [];
      if (item.isSimpleVariation != true &&
          itemVariations.isNotEmpty &&
          itemVariations.every((v) => v.isTodayAvailable == false)) {
        continue;
      }

      result.add(
        MenuItemWithVariations(item: item, variations: itemVariations),
      );
    }
    return result;
  }

  Future<List<MenuItemWithVariations>> fetchAllMenuItemsPaged({
    int pageNumber = 1,
    int limit = 20,
    String? search,
  }) async {
    final offset = (pageNumber - 1) * limit;
    final query = select(menuItemsTable);

    query.orderBy([
      (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
    ]);

    if (search != null && search.trim().isNotEmpty) {
      query.where((t) => t.name.like('%${search.trim()}%'));
    }

    final items = await (query..limit(limit, offset: offset)).get();

    if (items.isEmpty) return [];

    final itemIds = items.map((i) => i.id).toList();

    final allVariations =
        await (select(menuItemVariationsTable)
              ..where((t) => t.menuItemId.isIn(itemIds))
              ..orderBy([
                (t) => OrderingTerm(
                  expression: t.sortOrderIndex,
                  mode: OrderingMode.asc,
                ),
              ]))
            .get();

    final variationsMap = <int, List<MenuItemVariation>>{};
    for (final v in allVariations) {
      variationsMap.putIfAbsent(v.menuItemId!, () => []).add(v);
    }

    return items.map((item) {
      return MenuItemWithVariations(
        item: item,
        variations: variationsMap[item.id] ?? [],
      );
    }).toList();
  }

  Future<int> fetchMenuItemsCount({String? search}) async {
    final countExpr = menuItemsTable.id.count();
    final query = selectOnly(menuItemsTable)..addColumns([countExpr]);
    if (search != null && search.trim().isNotEmpty) {
      query.where(menuItemsTable.name.like('%${search.trim()}%'));
    }
    final row = await query.getSingle();
    return row.read(countExpr) ?? 0;
  }

  Future<List<MenuItemWithVariations>?> fetchAvailableMenuItemsPaged({
    int pageNumber = 1,
    int limit = 20,
    String? search,
  }) async {
    final offset = (pageNumber - 1) * limit;
    final query = select(menuItemsTable)
      ..where((t) => t.isTodayAvailable.equals(true));

    query.orderBy([
      (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
    ]);

    if (search != null && search.trim().isNotEmpty) {
      query.where((t) => t.name.like('%${search.trim()}%'));
    }

    final items = await (query..limit(limit, offset: offset)).get();
    if (items.isEmpty) return [];

    final itemIds = items.map((i) => i.id).toList();

    final allVariations =
        await (select(menuItemVariationsTable)
              ..where((t) => t.menuItemId.isIn(itemIds))
              ..orderBy([
                (t) => OrderingTerm(
                  expression: t.sortOrderIndex,
                  mode: OrderingMode.asc,
                ),
              ]))
            .get();

    final variationsMap = <int, List<MenuItemVariation>>{};
    for (final v in allVariations) {
      variationsMap.putIfAbsent(v.menuItemId!, () => []).add(v);
    }

    return items.map((item) {
      List<MenuItemVariation> itemVariations = variationsMap[item.id] ?? [];

      if (itemVariations.isNotEmpty &&
          itemVariations.every((v) => v.isTodayAvailable != true)) {
        itemVariations = [];
      }

      return MenuItemWithVariations(item: item, variations: itemVariations);
    }).toList();
  }

  Future<List<MenuItemReview>> getReviewsForMenuItem(int itemId) {
    final query = select(menuItemReviewsTable)
      ..where((t) => t.itemId.equals(itemId));
    query.orderBy([
      (t) => OrderingTerm(expression: t.reviewDate, mode: OrderingMode.desc),
    ]);
    return query.get();
  }

  Future<double> calculateAverageRating(int itemId) async {
    final avgExpr = menuItemReviewsTable.rating.avg();
    final query = selectOnly(menuItemReviewsTable)
      ..where(menuItemReviewsTable.itemId.equals(itemId))
      ..addColumns([avgExpr]);
    final row = await query.getSingleOrNull();
    return row?.read(avgExpr) ?? 0.0;
  }

  /// Fetches all menu items alongside all their variations for catalog & Sold Out displays.
  Future<List<MenuItemWithVariations>> getAllMenuItemsForCatalog() async {
    return (await getAllMenuItems()) ?? [];
  }

  /// Toggles `isTodayAvailable` on a menu item (and cascades to its variations).
  Future<bool> setMenuItemTodayAvailability({
    required int menuItemId,
    required bool isAvailable,
    bool cascadeVariations = true,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return transaction(() async {
      final updated =
          await (update(
            menuItemsTable,
          )..where((t) => t.id.equals(menuItemId))).write(
            MenuItemsTableCompanion(
              isTodayAvailable: Value(isAvailable),
              modificationDate: Value(nowIso),
              isDirty: const Value(true),
            ),
          );

      if (cascadeVariations) {
        await (update(
          menuItemVariationsTable,
        )..where((t) => t.menuItemId.equals(menuItemId))).write(
          MenuItemVariationsTableCompanion(
            isTodayAvailable: Value(isAvailable),
            modificationDate: Value(nowIso),
            isDirty: const Value(true),
          ),
        );
      }

      return updated > 0;
    });
  }

  /// Toggles `isTodayAvailable` for a specific variation and keeps parent availability synchronized.
  Future<bool> setVariationTodayAvailability({
    required int variationId,
    required bool isAvailable,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return transaction(() async {
      final variation =
          await (select(menuItemVariationsTable)
                ..where((t) => t.id.equals(variationId))
                ..limit(1))
              .getSingleOrNull();
      if (variation == null) return false;

      final updated =
          await (update(
            menuItemVariationsTable,
          )..where((t) => t.id.equals(variationId))).write(
            MenuItemVariationsTableCompanion(
              isTodayAvailable: Value(isAvailable),
              modificationDate: Value(nowIso),
              isDirty: const Value(true),
            ),
          );

      final parentId = variation.menuItemId;
      if (parentId != null) {
        final siblings = await (select(
          menuItemVariationsTable,
        )..where((t) => t.menuItemId.equals(parentId))).get();
        final anyAvailable = siblings.any(
          (v) => (v.isTodayAvailable ?? true) == true,
        );
        await (update(
          menuItemsTable,
        )..where((t) => t.id.equals(parentId))).write(
          MenuItemsTableCompanion(
            isTodayAvailable: Value(anyAvailable),
            modificationDate: Value(nowIso),
            isDirty: const Value(true),
          ),
        );
      }

      return updated > 0;
    });
  }

  /// Marks every menu item and variation as available today.
  Future<int> markAllMenuItemsAvailableToday() async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return transaction(() async {
      final itemsUpdated = await update(menuItemsTable).write(
        MenuItemsTableCompanion(
          isTodayAvailable: const Value(true),
          modificationDate: Value(nowIso),
          isDirty: const Value(true),
        ),
      );
      await update(menuItemVariationsTable).write(
        MenuItemVariationsTableCompanion(
          isTodayAvailable: const Value(true),
          modificationDate: Value(nowIso),
          isDirty: const Value(true),
        ),
      );
      return itemsUpdated;
    });
  }
}
