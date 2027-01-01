import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

import '../models/menu_item_model.dart';
import '../models/menu_item_variation_model.dart';

abstract class MenuItemLocalDataSource {
  Future<List<MenuItemModel>> getMenuItems();
  Future<List<MenuItemModel>> getMenuItemsByCategory(int categoryId);
  Future<List<MenuItemModel>> getMenuItemsBySubcategory(int subcategoryId);
  Future<MenuItemModel?> getMenuItemById(int id);
  Future<int> insertMenuItem(MenuItemModel item);
  Future<bool> updateMenuItem(MenuItemModel item);
  Future<bool> deleteMenuItem(int id);
  Future<void> updateMenuItemSortOrders(List<MenuItemModel> items);
  Future<void> updateMenuItemVariationSortOrders({
    required int menuItemId,
    required List<MenuItemVariationModel> variations,
  });
}

class MenuItemLocalDataSourceImpl implements MenuItemLocalDataSource {
  final CoozyDatabase database;

  MenuItemLocalDataSourceImpl({required this.database});

  MenuItemsDao get _menuItemsDao => database.menuItemsDao;

  @override
  Future<List<MenuItemModel>> getMenuItems() async {
    final results = await _menuItemsDao.getAllMenuItems();
    if (results == null) return [];
    return results.map((m) {
      final variations = m.variations
          .map((v) => MenuItemVariationModel.fromData(v))
          .toList();
      return MenuItemModel.fromData(m.item, variations);
    }).toList();
  }

  @override
  Future<List<MenuItemModel>> getMenuItemsByCategory(int categoryId) async {
    final all = await getMenuItems();
    return all.where((item) => item.categoryId == categoryId).toList();
  }

  @override
  Future<List<MenuItemModel>> getMenuItemsBySubcategory(
    int subcategoryId,
  ) async {
    final all = await getMenuItems();
    return all.where((item) => item.subcategoryId == subcategoryId).toList();
  }

  @override
  Future<MenuItemModel?> getMenuItemById(int id) async {
    final m = await _menuItemsDao.getMenuItemById(id);
    if (m == null) return null;
    final variations = m.variations
        .map((v) => MenuItemVariationModel.fromData(v))
        .toList();
    return MenuItemModel.fromData(m.item, variations);
  }

  @override
  Future<int> insertMenuItem(MenuItemModel item) async {
    final variationsCompanions = item.variations
        .map((v) => MenuItemVariationModel.fromEntity(v).toCompanion())
        .toList();
    final id = await _menuItemsDao.createMenuItem(
      item: item.toCompanion(),
      variations: variationsCompanions,
    );
    if (id > 0) {
      final created = await _menuItemsDao.getMenuItemById(id);
      if (created != null) {
        final categoryHashId = await _resolveCategoryHashId(
          created.item.categoryId,
        );
        final subcategoryHashId = await _resolveSubcategoryHashId(
          created.item.subcategoryId,
        );
        await SyncDispatcher.dispatch(
          entityType: SyncEntityType.menuItems.key,
          operation: SyncOperationType.create,
          recordHashId: created.item.hashId,
          payload: _menuItemPayload(
            created.item,
            categoryHashId: categoryHashId,
            subcategoryHashId: subcategoryHashId,
          ),
        );
        for (final variation in created.variations) {
          await SyncDispatcher.dispatch(
            entityType: SyncEntityType.menuItemVariations.key,
            operation: SyncOperationType.create,
            recordHashId: variation.hashId,
            payload: _variationPayload(
              variation,
              menuItemHashId: created.item.hashId,
            ),
          );
        }
      }
    }
    return id;
  }

  @override
  Future<bool> updateMenuItem(MenuItemModel item) async {
    if (item.id == null) return false;
    final previous = await _menuItemsDao.getMenuItemById(item.id!);
    final variationsCompanions = item.variations
        .map((v) => MenuItemVariationModel.fromEntity(v).toCompanion())
        .toList();
    final success = await _menuItemsDao.updateMenuItem(
      id: item.id!,
      item: item.toCompanion(),
      variations: variationsCompanions,
    );
    if (success) {
      final updated = await _menuItemsDao.getMenuItemById(item.id!);
      if (updated != null) {
        final categoryHashId = await _resolveCategoryHashId(
          updated.item.categoryId,
        );
        final subcategoryHashId = await _resolveSubcategoryHashId(
          updated.item.subcategoryId,
        );
        await SyncDispatcher.dispatch(
          entityType: SyncEntityType.menuItems.key,
          operation: SyncOperationType.update,
          recordHashId: updated.item.hashId,
          payload: _menuItemPayload(
            updated.item,
            categoryHashId: categoryHashId,
            subcategoryHashId: subcategoryHashId,
          ),
        );

        final prevHashIds =
            previous?.variations.map((v) => v.hashId).toSet() ?? const {};
        final currHashIds = updated.variations.map((v) => v.hashId).toSet();

        for (final variation in updated.variations) {
          final isNew = !prevHashIds.contains(variation.hashId);
          await SyncDispatcher.dispatch(
            entityType: SyncEntityType.menuItemVariations.key,
            operation: isNew
                ? SyncOperationType.create
                : SyncOperationType.update,
            recordHashId: variation.hashId,
            payload: _variationPayload(
              variation,
              menuItemHashId: updated.item.hashId,
            ),
          );
        }

        if (previous != null) {
          for (final removed in previous.variations) {
            if (!currHashIds.contains(removed.hashId)) {
              await SyncDispatcher.dispatch(
                entityType: SyncEntityType.menuItemVariations.key,
                operation: SyncOperationType.delete,
                recordHashId: removed.hashId,
                payload: {'id': removed.id, 'hashId': removed.hashId},
              );
            }
          }
        }
      }
    }
    return success;
  }

  @override
  Future<bool> deleteMenuItem(int id) async {
    final existing = await _menuItemsDao.getMenuItemById(id);
    await _menuItemsDao.deleteMenuItem(id);
    await SyncDispatcher.dispatch(
      entityType: SyncEntityType.menuItems.key,
      operation: SyncOperationType.delete,
      recordHashId: existing?.item.hashId,
      payload: {'id': id, 'hashId': existing?.item.hashId},
    );
    return true;
  }

  @override
  Future<void> updateMenuItemSortOrders(List<MenuItemModel> items) async {
    final entries = items
        .where((i) => i.id != null && i.sortOrderIndex != null)
        .map((i) => (id: i.id!, sortOrderIndex: i.sortOrderIndex!))
        .toList();
    if (entries.isEmpty) return;

    await _menuItemsDao.updateMenuItemSortOrders(entries);

    await SyncDispatcher.dispatch(
      entityType: SyncEntityType.menuItems.key,
      operation: SyncOperationType.reorder,
      payload: {
        'items': items
            .where((i) => i.id != null && i.sortOrderIndex != null)
            .map(
              (i) => {
                'id': i.id,
                'hashId': i.hashId,
                'sortOrderIndex': i.sortOrderIndex,
              },
            )
            .toList(),
      },
    );
  }

  @override
  Future<void> updateMenuItemVariationSortOrders({
    required int menuItemId,
    required List<MenuItemVariationModel> variations,
  }) async {
    final entries = variations
        .where((v) => v.id != null && v.sortOrderIndex != null)
        .map((v) => (id: v.id!, sortOrderIndex: v.sortOrderIndex!))
        .toList();
    if (entries.isEmpty) return;

    await _menuItemsDao.updateMenuItemVariationSortOrders(entries);

    await SyncDispatcher.dispatch(
      entityType: SyncEntityType.menuItemVariations.key,
      operation: SyncOperationType.reorder,
      payload: {
        'menuItemId': menuItemId,
        'items': variations
            .where((v) => v.id != null && v.sortOrderIndex != null)
            .map(
              (v) => {
                'id': v.id,
                'hashId': v.hashId,
                'sortOrderIndex': v.sortOrderIndex,
              },
            )
            .toList(),
      },
    );
  }

  Future<String?> _resolveCategoryHashId(int? categoryId) async {
    if (categoryId == null) return null;
    final cat = await database.categoriesDao.getCategoryBasedOnCategoryId(
      categoryId: categoryId,
    );
    return cat?.hashId;
  }

  Future<String?> _resolveSubcategoryHashId(int? subcategoryId) async {
    if (subcategoryId == null) return null;
    final sub =
        await (database.select(database.subcategoriesTable)
              ..where((t) => t.id.equals(subcategoryId))
              ..limit(1))
            .getSingleOrNull();
    return sub?.hashId;
  }

  Map<String, dynamic> _menuItemPayload(
    MenuItem item, {
    String? categoryHashId,
    String? subcategoryHashId,
  }) {
    return {
      'id': item.id,
      'hashId': item.hashId,
      'name': item.name,
      'description': item.description,
      'foodType': item.foodType,
      'duration': item.duration,
      'durationSeconds': item.durationSeconds,
      'categoryId': item.categoryId,
      'categoryHashId': categoryHashId,
      'subcategoryId': item.subcategoryId,
      'subcategoryHashId': subcategoryHashId,
      'clearSubcategory': item.subcategoryId == null,
      'isTodayAvailable': item.isTodayAvailable,
      'isSimpleVariation': item.isSimpleVariation,
      'quantity': item.quantity,
      'purchaseUnit': item.purchaseUnit,
      'costPrice': item.costPrice,
      'sellingPrice': item.sellingPrice,
      'stockQuantity': item.stockQuantity,
      'sortOrderIndex': item.sortOrderIndex,
    };
  }

  Map<String, dynamic> _variationPayload(
    MenuItemVariation variation, {
    required String menuItemHashId,
  }) {
    return {
      'id': variation.id,
      'hashId': variation.hashId,
      'menuItemId': variation.menuItemId,
      'menuItemHashId': menuItemHashId,
      'name': variation.name,
      'quantity': variation.quantity,
      'purchaseUnit': variation.purchaseUnit,
      'isTodayAvailable': variation.isTodayAvailable,
      'costPrice': variation.costPrice,
      'sellingPrice': variation.sellingPrice,
      'stockQuantity': variation.stockQuantity,
      'sortOrderIndex': variation.sortOrderIndex,
      'duration': variation.duration,
      'durationSeconds': variation.durationSeconds,
    };
  }
}
