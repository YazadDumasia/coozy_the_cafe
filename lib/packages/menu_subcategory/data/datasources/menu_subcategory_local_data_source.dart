import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

import '../models/menu_subcategory_model.dart';

abstract class MenuSubcategoryLocalDataSource {
  Future<List<MenuSubcategoryModel>> getSubcategories();
  Future<List<MenuSubcategoryModel>> getSubcategoriesByCategoryId(
    int categoryId,
  );
  Future<int> insertSubcategory(MenuSubcategoryModel subcategory);
  Future<bool> updateSubcategory(MenuSubcategoryModel subcategory);
  Future<bool> deleteSubcategory(int id);
  Future<void> updatePositions(List<MenuSubcategoryModel> subcategories);
}

class MenuSubcategoryLocalDataSourceImpl
    implements MenuSubcategoryLocalDataSource {
  final CoozyDatabase database;

  MenuSubcategoryLocalDataSourceImpl({required this.database});

  CategoriesDao get _categoriesDao => database.categoriesDao;

  @override
  Future<List<MenuSubcategoryModel>> getSubcategories() async {
    final results = await _categoriesDao.getSubcategories();
    return (results ?? [])
        .map((data) => MenuSubcategoryModel.fromData(data))
        .toList();
  }

  @override
  Future<List<MenuSubcategoryModel>> getSubcategoriesByCategoryId(
    int categoryId,
  ) async {
    final results = await _categoriesDao.getSubcategoryBaseCategoryId(
      categoryId,
    );
    return (results ?? [])
        .map((data) => MenuSubcategoryModel.fromData(data))
        .toList();
  }

  @override
  Future<int> insertSubcategory(MenuSubcategoryModel subcategory) async {
    final id = await _categoriesDao.createSubcategory(
      subcategory.toCompanion(),
    );
    if (id > 0) {
      SyncDispatcher.dispatch(
        entityType: 'subcategories',
        operation: SyncOperationType.create,
        recordHashId: subcategory.hashId,
        payload: {
          'id': id,
          'hashId': subcategory.hashId,
          'categoryId': subcategory.categoryId,
          'name': subcategory.name,
          'isActive': subcategory.isActive,
          'position': subcategory.position,
        },
      );
    }
    return id;
  }

  @override
  Future<bool> updateSubcategory(MenuSubcategoryModel subcategory) async {
    if (subcategory.id != null) {
      final result = await _categoriesDao.updateSubcategory(
        subcategory.id!,
        subcategory.toCompanion(),
      );
      final success = result != null && result > 0;
      if (success) {
        SyncDispatcher.dispatch(
          entityType: 'subcategories',
          operation: SyncOperationType.update,
          recordHashId: subcategory.hashId,
          payload: {
            'id': subcategory.id,
            'hashId': subcategory.hashId,
            'categoryId': subcategory.categoryId,
            'name': subcategory.name,
            'isActive': subcategory.isActive,
            'position': subcategory.position,
          },
        );
      }
      return success;
    }
    return false;
  }

  @override
  Future<bool> deleteSubcategory(int id) async {
    final deleted = await _categoriesDao.deleteSubcategory(id);
    final success = deleted != null && deleted > 0;
    if (success) {
      SyncDispatcher.dispatch(
        entityType: 'subcategories',
        operation: SyncOperationType.delete,
        payload: {'id': id},
      );
    }
    return success;
  }

  @override
  Future<void> updatePositions(List<MenuSubcategoryModel> subcategories) async {
    await database.batch((batch) {
      for (final sub in subcategories) {
        batch.update(
          database.subcategoriesTable,
          sub.toCompanion(),
          where: (s) => s.id.equals(sub.id!),
        );
      }
    });

    SyncDispatcher.dispatch(
      entityType: 'subcategories',
      operation: SyncOperationType.reorder,
      payload: {
        'items': subcategories
            .map(
              (s) => {'id': s.id, 'hashId': s.hashId, 'position': s.position},
            )
            .toList(),
      },
    );
  }
}
