import 'dart:async';

import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';

import '../../domain/entities/sold_out_board_models.dart';

abstract class SoldOutBoardLocalDataSource {
  Future<SoldOutCatalogBundle> getCatalog();

  Future<bool> setMenuItemAvailability({
    required int menuItemId,
    required bool isAvailable,
  });

  Future<bool> setVariationAvailability({
    required int variationId,
    required bool isAvailable,
  });

  Future<int> markAllAvailableToday();
}

class SoldOutBoardLocalDataSourceImpl implements SoldOutBoardLocalDataSource {
  final CoozyDatabase database;

  const SoldOutBoardLocalDataSourceImpl({required this.database});

  @override
  Future<SoldOutCatalogBundle> getCatalog() async {
    final rawCategories = await database.categoriesDao.getCategories();
    final categoryNameMap = <int, String>{
      for (final c in rawCategories) c.id: c.name ?? '',
    };

    final rawItems = await database.menuItemsDao.getAllMenuItemsForCatalog();
    final items = rawItems.map((entry) {
      final item = entry.item;
      final variations = entry.variations
          .map(
            (v) => SoldOutVariationEntity(
              id: v.id,
              menuItemId: v.menuItemId ?? item.id,
              name: v.name ?? '',
              sellingPrice: v.sellingPrice ?? item.sellingPrice ?? 0.0,
              isTodayAvailable: v.isTodayAvailable ?? true,
            ),
          )
          .toList();

      return SoldOutMenuItemEntity(
        menuItemId: item.id,
        name: item.name,
        description: item.description ?? '',
        categoryId: item.categoryId,
        categoryName: item.categoryId != null
            ? (categoryNameMap[item.categoryId!] ?? '')
            : '',
        sellingPrice:
            item.sellingPrice ??
            (variations.isNotEmpty ? variations.first.sellingPrice : 0.0),
        isTodayAvailable: item.isTodayAvailable ?? true,
        isSimpleVariation: item.isSimpleVariation ?? true,
        variations: variations,
      );
    }).toList();

    final summaries = rawCategories
        .where((c) => items.any((i) => i.categoryId == c.id))
        .map((c) {
          final catItems = items.where((i) => i.categoryId == c.id).toList();
          return SoldOutCategorySummary(
            id: c.id,
            name: c.name ?? '',
            totalItems: catItems.length,
            soldOutItems: catItems.where((i) => i.isSoldOut).length,
          );
        })
        .toList();

    return SoldOutCatalogBundle(items: items, categories: summaries);
  }

  @override
  Future<bool> setMenuItemAvailability({
    required int menuItemId,
    required bool isAvailable,
  }) async {
    final updated = await database.menuItemsDao.setMenuItemTodayAvailability(
      menuItemId: menuItemId,
      isAvailable: isAvailable,
    );
    if (updated) {
      unawaited(
        ActivityTracker.recordBestEffort(
          operationType: ActivityOperationType.update,
          module: ActivityModule.menu.dbKey,
          entityType: 'menu_item_availability',
          entityId: '$menuItemId',
          title: isAvailable
              ? 'Marked menu item Available (#$menuItemId)'
              : 'Marked menu item Sold Out (#$menuItemId)',
          summary:
              'Menu item #$menuItemId today availability set to $isAvailable',
          diffItems: [
            ActivityDiffItem(
              field: 'isTodayAvailable',
              before: '${!isAvailable}',
              after: '$isAvailable',
            ),
          ],
        ),
      );
    }
    return updated;
  }

  @override
  Future<bool> setVariationAvailability({
    required int variationId,
    required bool isAvailable,
  }) async {
    final updated = await database.menuItemsDao.setVariationTodayAvailability(
      variationId: variationId,
      isAvailable: isAvailable,
    );
    if (updated) {
      unawaited(
        ActivityTracker.recordBestEffort(
          operationType: ActivityOperationType.update,
          module: ActivityModule.menu.dbKey,
          entityType: 'menu_variation_availability',
          entityId: '$variationId',
          title: isAvailable
              ? 'Marked variation Available (#$variationId)'
              : 'Marked variation Sold Out (#$variationId)',
          summary:
              'Variation #$variationId today availability set to $isAvailable',
          diffItems: [
            ActivityDiffItem(
              field: 'isTodayAvailable',
              before: '${!isAvailable}',
              after: '$isAvailable',
            ),
          ],
        ),
      );
    }
    return updated;
  }

  @override
  Future<int> markAllAvailableToday() async {
    final count = await database.menuItemsDao.markAllMenuItemsAvailableToday();
    if (count > 0) {
      unawaited(
        ActivityTracker.recordBestEffort(
          operationType: ActivityOperationType.update,
          module: ActivityModule.menu.dbKey,
          entityType: 'sold_out_board',
          title: 'Reset Sold Out Board ($count item(s) available)',
          summary: 'Marked all $count menu item(s) available for today.',
          diffItems: [
            ActivityDiffItem(field: 'restoredCount', after: '$count'),
          ],
        ),
      );
    }
    return count;
  }
}
