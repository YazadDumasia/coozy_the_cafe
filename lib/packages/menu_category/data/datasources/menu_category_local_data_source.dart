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
      SyncDispatcher.dispatch(
        entityType: 'categories',
        operation: SyncOperationType.create,
        recordHashId: category.hashId,
        payload: {
          'id': id,
          'hashId': category.hashId,
          'name': category.name,
          'isActive': category.isActive,
          'position': category.position,
          'createdDate': category.createdDate,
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
        SyncDispatcher.dispatch(
          entityType: 'categories',
          operation: SyncOperationType.update,
          recordHashId: category.hashId,
          payload: {
            'id': category.id,
            'hashId': category.hashId,
            'name': category.name,
            'isActive': category.isActive,
            'position': category.position,
            'createdDate': category.createdDate,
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
    await database.batch((batch) {
      for (final cat in categories) {
        batch.update(
          database.categoriesTable,
          cat.toCompanion(),
          where: (c) => c.id.equals(cat.id!),
        );
      }
    });

    SyncDispatcher.dispatch(
      entityType: 'categories',
      operation: SyncOperationType.reorder,
      payload: {
        'items': categories
            .map(
              (c) => {'id': c.id, 'hashId': c.hashId, 'position': c.position},
            )
            .toList(),
      },
    );
  }
}
