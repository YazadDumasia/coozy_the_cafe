import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

import '../models/menu_category_model.dart';

abstract class MenuCategoryLocalDataSource {
  Future<List<MenuCategoryModel>> getCategories();
  Future<int> insertCategory(MenuCategoryModel category);
  Future<bool> updateCategory(MenuCategoryModel category);
  Future<bool> deleteCategory(int id);
  Future<void> updatePositions(List<MenuCategoryModel> categories);
}

class MenuCategoryLocalDataSourceImpl implements MenuCategoryLocalDataSource {
  final CoozyDatabase database;

  MenuCategoryLocalDataSourceImpl({required this.database});

  CategoriesDao get _categoriesDao => database.categoriesDao;

  @override
  Future<List<MenuCategoryModel>> getCategories() async {
    final results = await _categoriesDao.getCategories();
    return results.map((data) => MenuCategoryModel.fromData(data)).toList();
  }

  @override
  Future<int> insertCategory(MenuCategoryModel category) async {
    final result = await _categoriesDao.addCategory(category.toCompanion());
    final id = result ?? 0;
    if (id > 0) {
      final saved = await _categoriesDao.getCategoryBasedOnCategoryId(
        categoryId: id,
      );
      final hashId = saved?.hashId ?? category.hashId;
      final position = saved?.position ?? category.position;
      SyncDispatcher.dispatch(
        entityType: 'categories',
        operation: SyncOperationType.create,
        recordHashId: hashId,
        payload: {
          'id': id,
          'hashId': hashId,
          'name': category.name,
          'isActive': category.isActive,
          'position': position,
          'createdDate': saved?.createdDate ?? category.createdDate,
        },
      );
    }
    return id;
  }

  @override
  Future<bool> updateCategory(MenuCategoryModel category) async {
    if (category.id != null) {
      final result = await _categoriesDao.updateCategory(
        category.id!,
        category.toCompanion(),
      );
      final success = result != null && result > 0;
      if (success) {
        final saved = await _categoriesDao.getCategoryBasedOnCategoryId(
          categoryId: category.id,
        );
        final hashId = saved?.hashId ?? category.hashId;
        final position = saved?.position ?? category.position;
        SyncDispatcher.dispatch(
          entityType: 'categories',
          operation: SyncOperationType.update,
          recordHashId: hashId,
          payload: {
            'id': category.id,
            'hashId': hashId,
            'name': category.name,
            'isActive': category.isActive,
            'position': position,
            'createdDate': saved?.createdDate ?? category.createdDate,
          },
        );
      }
      return success;
    }
    return false;
  }

  @override
  Future<bool> deleteCategory(int id) async {
    final cat = await _categoriesDao.getCategoryBasedOnCategoryId(
      categoryId: id,
    );
    if (cat != null) {
      final result = await _categoriesDao.deleteCategory(cat);
      final success = result != null && result > 0;
      if (success) {
        SyncDispatcher.dispatch(
          entityType: 'categories',
          operation: SyncOperationType.delete,
          recordHashId: cat.hashId,
          payload: {'id': id, 'hashId': cat.hashId},
        );
      }
      return success;
    }
    return false;
  }

  @override
  Future<void> updatePositions(List<MenuCategoryModel> categories) async {
    final updates = <({int id, int position})>[];
    for (int i = 0; i < categories.length; i++) {
      final cat = categories[i];
      if (cat.id == null) continue;
      updates.add((id: cat.id!, position: cat.position ?? i));
    }
    if (updates.isEmpty) return;

    await _categoriesDao.updateCategoryPositions(updates);

    final allRows = await _categoriesDao.getCategories();
    final hashById = <int, String>{
      for (final row in allRows) row.id: row.hashId,
    };

    SyncDispatcher.dispatch(
      entityType: 'categories',
      operation: SyncOperationType.reorder,
      payload: {
        'items': [
          for (int i = 0; i < categories.length; i++)
            if (categories[i].id != null)
              {
                'id': categories[i].id,
                'hashId': categories[i].hashId ?? hashById[categories[i].id!],
                'position': categories[i].position ?? i,
              },
        ],
      },
    );
  }
}
