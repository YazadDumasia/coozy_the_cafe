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
        description: item.description,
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
  }) {
    return database.menuItemsDao.setMenuItemTodayAvailability(
      menuItemId: menuItemId,
      isAvailable: isAvailable,
    );
  }

  @override
  Future<bool> setVariationAvailability({
    required int variationId,
    required bool isAvailable,
  }) {
    return database.menuItemsDao.setVariationTodayAvailability(
      variationId: variationId,
      isAvailable: isAvailable,
    );
  }

  @override
  Future<int> markAllAvailableToday() {
    return database.menuItemsDao.markAllMenuItemsAvailableToday();
  }
}
