import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import '../tables.dart';

part 'categories_dao.g.dart';

@DriftAccessor(tables: [CategoriesTable, SubcategoriesTable])
class CategoriesDao extends DatabaseAccessor<CoozyDatabase>
    with _$CategoriesDaoMixin {
  CategoriesDao(super.db);

  List<OrderingTerm Function($CategoriesTableTable)> get _categoryOrderings => [
    (t) =>
        OrderingTerm(expression: t.position.isNull(), mode: OrderingMode.asc),
    (t) => OrderingTerm(expression: t.position, mode: OrderingMode.asc),
    (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
  ];

  List<OrderingTerm Function($SubcategoriesTableTable)>
  get _subcategoryOrderings => [
    (t) =>
        OrderingTerm(expression: t.position.isNull(), mode: OrderingMode.asc),
    (t) => OrderingTerm(expression: t.position, mode: OrderingMode.asc),
    (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
  ];

  Future<int> _normalizeAndNextCategoryPosition() async {
    final rows = await (select(
      categoriesTable,
    )..orderBy(_categoryOrderings)).get();
    if (rows.isEmpty) return 0;

    final seen = <int>{};
    bool needsNormalization = false;
    int maxPos = -1;

    for (final row in rows) {
      final pos = row.position;
      if (pos == null || pos < 0 || !seen.add(pos)) {
        needsNormalization = true;
      } else if (pos > maxPos) {
        maxPos = pos;
      }
    }

    if (needsNormalization) {
      await batch((b) {
        for (int i = 0; i < rows.length; i++) {
          final existing = rows[i];
          if (existing.position != i) {
            b.update(
              categoriesTable,
              CategoriesTableCompanion(
                position: Value(i),
                isDirty: const Value(true),
              ),
              where: (t) => t.id.equals(existing.id),
            );
          }
        }
      });
      return rows.length;
    }

    return maxPos + 1;
  }

  Future<int> _normalizeAndNextSubcategoryPosition(int categoryId) async {
    final rows =
        await (select(subcategoriesTable)
              ..where((t) => t.categoryId.equals(categoryId))
              ..orderBy(_subcategoryOrderings))
            .get();
    if (rows.isEmpty) return 0;

    final seen = <int>{};
    bool needsNormalization = false;
    int maxPos = -1;

    for (final row in rows) {
      final pos = row.position;
      if (pos == null || pos < 0 || !seen.add(pos)) {
        needsNormalization = true;
      } else if (pos > maxPos) {
        maxPos = pos;
      }
    }

    if (needsNormalization) {
      await batch((b) {
        for (int i = 0; i < rows.length; i++) {
          final existing = rows[i];
          if (existing.position != i) {
            b.update(
              subcategoriesTable,
              SubcategoriesTableCompanion(
                position: Value(i),
                isDirty: const Value(true),
              ),
              where: (t) => t.id.equals(existing.id),
            );
          }
        }
      });
      return rows.length;
    }

    return maxPos + 1;
  }

  Future<void> _compactSubcategoryScopeAfterRemoval({
    required int categoryId,
    required int removedPosition,
  }) async {
    final colPos = subcategoriesTable.position.name;
    final colCat = subcategoriesTable.categoryId.name;
    final colDirty = subcategoriesTable.isDirty.name;
    await customUpdate(
      'UPDATE ${subcategoriesTable.actualTableName} '
      'SET $colPos = $colPos - 1, $colDirty = 1 '
      'WHERE $colCat = ? AND $colPos > ?',
      variables: [
        Variable.withInt(categoryId),
        Variable.withInt(removedPosition),
      ],
      updates: {subcategoriesTable},
    );
  }

  /// Add a category
  Future<int?> addCategory(CategoriesTableCompanion category) async {
    return transaction(() async {
      // Check if category exists
      final model = await getCategoryBasedOnName(name: category.name.value);
      if (model != null) return null;

      final nextPosition = await _normalizeAndNextCategoryPosition();
      final newCategory = category.copyWith(
        hashId: category.hashId.present && category.hashId.value.isNotEmpty
            ? category.hashId
            : Value(const Uuid().v4()),
        position: Value(nextPosition),
      );

      return await into(categoriesTable)
          .insert(newCategory, mode: InsertMode.replace);
    });
  }

  /// Get all categories
  Future<List<Category>> getCategories() {
    final query = select(categoriesTable)..orderBy(_categoryOrderings);
    return query.get();
  }

  /// Update a category
  Future<int?> updateCategory(int id, CategoriesTableCompanion category) async {
    final sanitized =
        (category.position.present && category.position.value == null)
        ? category.copyWith(
            position: const Value.absent(),
            isDirty: const Value(true),
          )
        : category.copyWith(isDirty: const Value(true));
    final rows = await (update(
      categoriesTable,
    )..where((t) => t.id.equals(id))).write(sanitized);
    return rows > 0 ? rows : null;
  }

  /// Batch updates category `position` indices across all reordered categories.
  Future<void> updateCategoryPositions(
    List<({int id, int position})> updates,
  ) async {
    if (updates.isEmpty) return;
    await batch((b) {
      for (final item in updates) {
        b.update(
          categoriesTable,
          CategoriesTableCompanion(
            position: Value(item.position),
            isDirty: const Value(true),
          ),
          where: (t) => t.id.equals(item.id),
        );
      }
    });
  }

  /// Get a category based on its name.
  Future<Category?> getCategoryBasedOnName({String? name}) async {
    if (name != null && name.isNotEmpty) {
      final query = select(categoriesTable)..where((t) => t.name.equals(name));
      query.orderBy([
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);
      query.limit(1);
      return query.getSingleOrNull();
    } else {
      return null;
    }
  }

  /// Get a category based on its ID.
  Future<Category?> getCategoryBasedOnCategoryId({
    required int? categoryId,
  }) async {
    if (categoryId == null) {
      return null;
    } else {
      final query = select(categoriesTable)
        ..where((t) => t.id.equals(categoryId));
      query.limit(1);
      return query.getSingleOrNull();
    }
  }

  /// Delete a category
  Future<int?> deleteCategory(Category? model) async {
    if (model == null) return null;

    return transaction(() async {
      final int? sortRecordIndexToDelete = model.position;

      // Remove category row
      final int rowsAffected = await (delete(
        categoriesTable,
      )..where((t) => t.id.equals(model.id))).go();

      if (rowsAffected > 0 && sortRecordIndexToDelete != null) {
        final colPos = categoriesTable.position.name;
        final colDirty = categoriesTable.isDirty.name;
        // Shift higher positions down by one to close gap
        await customUpdate(
          'UPDATE ${categoriesTable.actualTableName} SET $colPos = $colPos - 1, $colDirty = 1 WHERE $colPos > ?',
          variables: [Variable.withInt(sortRecordIndexToDelete)],
          updates: {categoriesTable},
        );
      }

      return rowsAffected;
    });
  }

  // Subcategory CRUD operations

  ///Create a new subcategory with automatic position calculation at the end of the category
  Future<int> createSubcategory(SubcategoriesTableCompanion subcategory) async {
    return transaction(() async {
      final categoryId = subcategory.categoryId.present
          ? subcategory.categoryId.value
          : null;
      final resolvedPosition =
          (subcategory.position.present && subcategory.position.value != null)
          ? subcategory.position.value!
          : (categoryId != null
                ? await _normalizeAndNextSubcategoryPosition(categoryId)
                : 0);

      final newSubcategory = subcategory.copyWith(
        hashId:
            subcategory.hashId.present && subcategory.hashId.value.isNotEmpty
            ? subcategory.hashId
            : Value(const Uuid().v4()),
        position: Value(resolvedPosition),
      );

      return into(subcategoriesTable)
          .insert(newSubcategory, mode: InsertMode.replace);
    });
  }

  /// Get all subcategories
  Future<List<Subcategory>?> getSubcategories() async {
    final query = select(subcategoriesTable)..orderBy(_subcategoryOrderings);
    final results = await query.get();
    return results.isNotEmpty ? results : null;
  }

  /// Get a subcategory based on its Category ID.
  Future<List<Subcategory>?> getSubcategoryBaseCategoryId(
    int categoryId,
  ) async {
    final query = select(subcategoriesTable)
      ..where((t) => t.categoryId.equals(categoryId))
      ..orderBy(_subcategoryOrderings);
    final results = await query.get();
    return results.isNotEmpty ? results : null;
  }

  /// Update a subcategory
  Future<int?> updateSubcategory(
    int id,
    SubcategoriesTableCompanion subcategory,
  ) async {
    return transaction(() async {
      final existing = await (select(
        subcategoriesTable,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existing == null) return null;

      final oldCategoryId = existing.categoryId;
      final newCategoryId = subcategory.categoryId.present
          ? subcategory.categoryId.value
          : oldCategoryId;
      final categoryChanged = newCategoryId != oldCategoryId;

      final SubcategoriesTableCompanion companionToWrite;
      if (categoryChanged) {
        final nextPos =
            (subcategory.position.present && subcategory.position.value != null)
            ? subcategory.position.value!
            : (newCategoryId != null
                  ? await _normalizeAndNextSubcategoryPosition(newCategoryId)
                  : null);
        companionToWrite = subcategory.copyWith(
          position: Value(nextPos),
          isDirty: const Value(true),
        );
      } else {
        companionToWrite =
            (subcategory.position.present && subcategory.position.value == null)
            ? subcategory.copyWith(
                position: const Value.absent(),
                isDirty: const Value(true),
              )
            : subcategory.copyWith(isDirty: const Value(true));
      }

      final rows = await (update(
        subcategoriesTable,
      )..where((t) => t.id.equals(id))).write(companionToWrite);

      if (rows > 0 &&
          categoryChanged &&
          oldCategoryId != null &&
          existing.position != null) {
        await _compactSubcategoryScopeAfterRemoval(
          categoryId: oldCategoryId,
          removedPosition: existing.position!,
        );
      }

      return rows > 0 ? rows : null;
    });
  }

  /// Batch updates subcategory `position` indices across reordered items.
  Future<void> updateSubcategoryPositions(
    List<({int id, int position})> updates,
  ) async {
    if (updates.isEmpty) return;
    await batch((b) {
      for (final item in updates) {
        b.update(
          subcategoriesTable,
          SubcategoriesTableCompanion(
            position: Value(item.position),
            isDirty: const Value(true),
          ),
          where: (t) => t.id.equals(item.id),
        );
      }
    });
  }

  /// Get a single subcategory by ID.
  Future<Subcategory?> getSubcategoryById(int id) async {
    return (select(
      subcategoriesTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Delete a subcategory
  Future<int?> deleteSubcategory(int id) async {
    return transaction(() async {
      final existing = await (select(
        subcategoriesTable,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existing == null) return null;

      final rows = await (delete(
        subcategoriesTable,
      )..where((t) => t.id.equals(id))).go();

      if (rows > 0 &&
          existing.categoryId != null &&
          existing.position != null) {
        await _compactSubcategoryScopeAfterRemoval(
          categoryId: existing.categoryId!,
          removedPosition: existing.position!,
        );
      }
      return rows > 0 ? rows : null;
    });
  }

  /// Delete all subcategories base on categoryId in batches
  Future<int?> deleteAllSubcategoryBasedOnCategoryId({int? categoryId}) async {
    if (categoryId == null) return null;

    try {
      return await transaction(() async {
        final rows = await (delete(
          subcategoriesTable,
        )..where((t) => t.categoryId.equals(categoryId))).go();
        return rows > 0 ? rows : 0;
      });
    } catch (e) {
      return null;
    }
  }

  ///Insert a subcategories in batch with the specified ID from the database.
  Future<void> insertSubCategoriesForCategoryId({
    required int? categoryId,
    required List<SubcategoriesTableCompanion> subCategories,
  }) async {
    if (categoryId == null || subCategories.isEmpty) return;

    await batch((batch) {
      for (final subCategory in subCategories) {
        batch.insert(
          subcategoriesTable,
          subCategory.copyWith(categoryId: Value(categoryId)),
          mode: InsertMode.replace,
        );
      }
    });
  }
}
