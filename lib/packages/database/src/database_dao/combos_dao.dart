import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import '../tables.dart';

part 'combos_dao.g.dart';

class ComboItemWithDetails {
  final ComboItemData comboItem;
  final MenuItem menuItem;
  final MenuItemVariation? variation;

  ComboItemWithDetails({
    required this.comboItem,
    required this.menuItem,
    this.variation,
  });
}

class ComboWithItems {
  final ComboData combo;
  final List<ComboItemWithDetails> items;

  ComboWithItems({required this.combo, required this.items});
}

@DriftAccessor(
  tables: [
    CombosTable,
    ComboItemsTable,
    MenuItemsTable,
    MenuItemVariationsTable,
  ],
)
class CombosDao extends DatabaseAccessor<CoozyDatabase> with _$CombosDaoMixin {
  CombosDao(super.db);

  List<OrderingTerm Function($CombosTableTable)> get _comboOrderings => [
    (t) => OrderingTerm(
      expression: t.sortOrderIndex.isNull(),
      mode: OrderingMode.asc,
    ),
    (t) => OrderingTerm(expression: t.sortOrderIndex, mode: OrderingMode.asc),
    (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
  ];

  /// Normalizes any legacy null, negative, or duplicate `sortOrderIndex` rows
  /// and returns the next available sequential index at the end of `combos`.
  Future<int> _normalizeAndNextSortOrder() async {
    final rows = await (select(combosTable)..orderBy(_comboOrderings)).get();
    if (rows.isEmpty) return 0;

    final seen = <int>{};
    bool needsNormalization = false;
    int maxIndex = -1;

    for (final row in rows) {
      final idx = row.sortOrderIndex;
      if (idx == null || idx < 0 || !seen.add(idx)) {
        needsNormalization = true;
      } else if (idx > maxIndex) {
        maxIndex = idx;
      }
    }

    if (needsNormalization) {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      await batch((b) {
        for (int i = 0; i < rows.length; i++) {
          final existing = rows[i];
          if (existing.sortOrderIndex != i) {
            b.update(
              combosTable,
              CombosTableCompanion(
                sortOrderIndex: Value(i),
                modificationDate: Value(nowIso),
                isDirty: const Value(true),
              ),
              where: (t) => t.id.equals(existing.id),
            );
          }
        }
      });
      return rows.length;
    }

    return maxIndex + 1;
  }

  /// Shifts higher `sortOrderIndex` combos down by 1 after a deletion.
  Future<void> _compactAfterRemoval(int removedSortOrder) async {
    final colSort = combosTable.sortOrderIndex.name;
    final colMod = combosTable.modificationDate.name;
    final colDirty = combosTable.isDirty.name;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await customUpdate(
      'UPDATE ${combosTable.actualTableName} '
      'SET $colSort = $colSort - 1, $colMod = ?, $colDirty = 1 '
      'WHERE $colSort > ?',
      variables: [
        Variable.withString(nowIso),
        Variable.withInt(removedSortOrder),
      ],
      updates: {combosTable},
    );
  }

  Future<int> createCombo({
    required CombosTableCompanion combo,
    required List<ComboItemsTableCompanion> items,
  }) async {
    return transaction(() async {
      final resolvedSortOrder =
          (combo.sortOrderIndex.present && combo.sortOrderIndex.value != null)
          ? combo.sortOrderIndex.value!
          : await _normalizeAndNextSortOrder();

      final comboToInsert = combo.copyWith(
        hashId: combo.hashId.present && combo.hashId.value.isNotEmpty
            ? combo.hashId
            : Value(const Uuid().v4()),
        sortOrderIndex: Value(resolvedSortOrder),
      );

      final comboId = await into(combosTable).insert(comboToInsert);

      for (final itemCompanion in items) {
        final item = itemCompanion.copyWith(
          id: const Value.absent(),
          hashId: itemCompanion.hashId.present
              ? itemCompanion.hashId
              : Value(const Uuid().v4()),
          comboId: Value(comboId),
        );
        await into(comboItemsTable).insert(item);
      }
      return comboId;
    });
  }

  Future<bool> updateCombo({
    required int id,
    required CombosTableCompanion combo,
    List<ComboItemsTableCompanion>? items,
  }) async {
    return transaction(() async {
      final sanitized =
          (combo.sortOrderIndex.present && combo.sortOrderIndex.value == null)
          ? combo.copyWith(
              sortOrderIndex: const Value.absent(),
              isDirty: const Value(true),
            )
          : combo.copyWith(isDirty: const Value(true));

      final updated = await (update(
        combosTable,
      )..where((t) => t.id.equals(id))).write(sanitized);

      if (items != null) {
        await (delete(
          comboItemsTable,
        )..where((t) => t.comboId.equals(id))).go();
        for (final itemCompanion in items) {
          final item = itemCompanion.copyWith(
            id: const Value.absent(),
            hashId: itemCompanion.hashId.present
                ? itemCompanion.hashId
                : Value(const Uuid().v4()),
            comboId: Value(id),
          );
          await into(comboItemsTable).insert(item);
        }
      }

      return updated > 0;
    });
  }

  Future<int> deleteCombo(int id) async {
    return transaction(() async {
      final existing = await (select(
        combosTable,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      await (delete(comboItemsTable)..where((t) => t.comboId.equals(id))).go();
      final deleted = await (delete(
        combosTable,
      )..where((t) => t.id.equals(id))).go();
      if (deleted > 0 && existing?.sortOrderIndex != null) {
        await _compactAfterRemoval(existing!.sortOrderIndex!);
      }
      return deleted;
    });
  }

  Future<bool> toggleComboStatus(int id, bool isActive) async {
    final updated = await (update(combosTable)..where((t) => t.id.equals(id)))
        .write(CombosTableCompanion(isActive: Value(isActive)));
    return updated > 0;
  }

  Future<ComboWithItems?> getComboById(int id) async {
    final combo = await (select(
      combosTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (combo == null) return null;

    final items = await _getItemsForCombo(combo.id);
    return ComboWithItems(combo: combo, items: items);
  }

  Future<List<ComboWithItems>> getCombos({
    String? searchQuery,
    bool? onlyActive,
    int? limit,
    int? offset,
  }) async {
    final query = select(combosTable);

    if (onlyActive != null) {
      query.where((t) => t.isActive.equals(onlyActive));
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final term = '%${searchQuery.trim().toLowerCase()}%';
      query.where(
        (t) =>
            t.name.lower().like(term) |
            (t.description.isNotNull() & t.description.lower().like(term)),
      );
    }

    query.orderBy(_comboOrderings);

    if (limit != null) {
      query.limit(limit, offset: offset);
    }

    final combos = await query.get();
    final result = <ComboWithItems>[];

    for (final c in combos) {
      final items = await _getItemsForCombo(c.id);
      result.add(ComboWithItems(combo: c, items: items));
    }

    return result;
  }

  Stream<List<ComboWithItems>> watchCombos({
    String? searchQuery,
    bool? onlyActive,
    int? limit,
    int? offset,
  }) {
    final query = select(combosTable);

    if (onlyActive != null) {
      query.where((t) => t.isActive.equals(onlyActive));
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final term = '%${searchQuery.trim().toLowerCase()}%';
      query.where(
        (t) =>
            t.name.lower().like(term) |
            (t.description.isNotNull() & t.description.lower().like(term)),
      );
    }

    query.orderBy(_comboOrderings);

    if (limit != null) {
      query.limit(limit, offset: offset);
    }

    return query.watch().asyncMap((combos) async {
      final result = <ComboWithItems>[];
      for (final c in combos) {
        final items = await _getItemsForCombo(c.id);
        result.add(ComboWithItems(combo: c, items: items));
      }
      return result;
    });
  }

  Future<int> getCombosCount({String? searchQuery, bool? onlyActive}) async {
    final countExp = combosTable.id.count();
    final query = selectOnly(combosTable)..addColumns([countExp]);

    if (onlyActive != null) {
      query.where(combosTable.isActive.equals(onlyActive));
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final term = '%${searchQuery.trim().toLowerCase()}%';
      query.where(
        combosTable.name.lower().like(term) |
            (combosTable.description.isNotNull() &
                combosTable.description.lower().like(term)),
      );
    }

    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  Future<List<ComboItemWithDetails>> _getItemsForCombo(int comboId) async {
    final query = select(comboItemsTable).join([
      innerJoin(
        menuItemsTable,
        menuItemsTable.id.equalsExp(comboItemsTable.menuItemId),
      ),
      leftOuterJoin(
        menuItemVariationsTable,
        menuItemVariationsTable.id.equalsExp(comboItemsTable.variationId),
      ),
    ])..where(comboItemsTable.comboId.equals(comboId));

    final rows = await query.get();

    return rows.map((row) {
      final comboItem = row.readTable(comboItemsTable);
      final menuItem = row.readTable(menuItemsTable);
      final variation = row.readTableOrNull(menuItemVariationsTable);

      return ComboItemWithDetails(
        comboItem: comboItem,
        menuItem: menuItem,
        variation: variation,
      );
    }).toList();
  }

  Future<void> updateComboSortOrders(List<ComboData> combos) async {
    if (combos.isEmpty) return;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    await batch((b) {
      for (int i = 0; i < combos.length; i++) {
        final c = combos[i];
        b.update(
          combosTable,
          CombosTableCompanion(
            sortOrderIndex: Value(i),
            modificationDate: Value(nowIso),
            isDirty: const Value(true),
          ),
          where: (t) => t.id.equals(c.id),
        );
      }
    });
  }
}
