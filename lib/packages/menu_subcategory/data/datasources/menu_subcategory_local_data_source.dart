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
      final saved = await _categoriesDao.getSubcategoryById(id);
      final category = saved != null
          ? await _categoriesDao.getCategoryBasedOnCategoryId(
              categoryId: saved.categoryId,
            )
          : null;
      final hashId = saved?.hashId ?? subcategory.hashId;
      final position = saved?.position ?? subcategory.position;
      SyncDispatcher.dispatch(
        entityType: 'subcategories',
        operation: SyncOperationType.create,
        recordHashId: hashId,
        payload: {
          'id': id,
          'hashId': hashId,
          'categoryId': saved?.categoryId ?? subcategory.categoryId,
          'categoryHashId': category?.hashId,
          'name': subcategory.name,
          'isActive': subcategory.isActive,
          'position': position,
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
        final saved = await _categoriesDao.getSubcategoryById(subcategory.id!);
        final category = saved != null
            ? await _categoriesDao.getCategoryBasedOnCategoryId(
                categoryId: saved.categoryId,
              )
            : null;
        final hashId = saved?.hashId ?? subcategory.hashId;
        final position = saved?.position ?? subcategory.position;
        SyncDispatcher.dispatch(
          entityType: 'subcategories',
          operation: SyncOperationType.update,
          recordHashId: hashId,
          payload: {
            'id': subcategory.id,
            'hashId': hashId,
            'categoryId': saved?.categoryId ?? subcategory.categoryId,
            'categoryHashId': category?.hashId,
            'name': subcategory.name,
            'isActive': subcategory.isActive,
            'position': position,
          },
        );
      }
      return success;
    }
    return false;
  }

  @override
  Future<bool> deleteSubcategory(int id) async {
    final existing = await _categoriesDao.getSubcategoryById(id);
    final deleted = await _categoriesDao.deleteSubcategory(id);
    final success = deleted != null && deleted > 0;
    if (success) {
      SyncDispatcher.dispatch(
        entityType: 'subcategories',
        operation: SyncOperationType.delete,
        recordHashId: existing?.hashId,
        payload: {'id': id, 'hashId': existing?.hashId},
      );
    }
    return success;
  }

  @override
  Future<void> updatePositions(List<MenuSubcategoryModel> subcategories) async {
    final updates = <({int id, int position})>[];
    for (int i = 0; i < subcategories.length; i++) {
      final sub = subcategories[i];
      if (sub.id == null) continue;
      updates.add((id: sub.id!, position: sub.position ?? i));
    }
    if (updates.isEmpty) return;

    await _categoriesDao.updateSubcategoryPositions(updates);

    final allRows = await _categoriesDao.getSubcategories();
    final hashById = <int, String>{
      for (final row in allRows ?? const <Subcategory>[]) row.id: row.hashId,
    };

    SyncDispatcher.dispatch(
      entityType: 'subcategories',
      operation: SyncOperationType.reorder,
      payload: {
        'items': [
          for (int i = 0; i < subcategories.length; i++)
            if (subcategories[i].id != null)
              {
                'id': subcategories[i].id,
                'hashId':
                    subcategories[i].hashId ?? hashById[subcategories[i].id!],
                'position': subcategories[i].position ?? i,
              },
        ],
      },
    );
  }
}
