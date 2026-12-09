import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart'
    hide InventoryItem;
import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/waste_and_shelf/coozy_waste_and_shelf.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CoozyDatabase db;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await shared.LocalManager.preferencesInit();
  });

  setUp(() async {
    await sl.reset();
    db = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
    sl.registerSingleton<CoozyDatabase>(db);
    // Registers the standalone WasteAndShelf package without requiring Inventory DI
    registerWasteAndShelfDependencies(sl);
  });

  tearDown(() async {
    await db.close();
    await sl.reset();
  });

  Future<int> insertIngredient({
    required String name,
    required String unit,
    required double stock,
    bool isEnabled = true,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return db
        .into(db.inventoryTable)
        .insert(
          InventoryTableCompanion.insert(
            name: Value(name),
            purchaseUnit: Value(unit),
            currentStock: Value(stock),
            isEnabled: Value(isEnabled),
            createdDate: Value(nowIso),
            modifiedDate: Value(nowIso),
          ),
        );
  }

  group('WasteAndShelfCountCalculator & Formatters', () {
    test('formats waste and shelf count reasons canonically', () {
      expect(formatWasteReason(WasteReason.spoiled), 'Waste: Spoiled');
      expect(
        formatWasteReason(WasteReason.droppedSpilled, note: 'Dropped by bar'),
        'Waste: Dropped / Spilled - Dropped by bar',
      );
      expect(formatShelfCountReason(), 'Shelf Count');
      expect(
        formatShelfCountReason(note: 'Closing shift'),
        'Shelf Count: Closing shift',
      );
    });

    test('classifies adjustment logs into waste, shelfCount, or manual', () {
      expect(
        WasteAndShelfCountCalculator.classifyReason('Waste: Expired'),
        StockAdjustmentLogKind.waste,
      );
      expect(
        WasteAndShelfCountCalculator.classifyReason('Dropped - spoiled'),
        StockAdjustmentLogKind.waste,
      );
      expect(
        WasteAndShelfCountCalculator.classifyReason('Shelf Count: EOD'),
        StockAdjustmentLogKind.shelfCount,
      );
      expect(
        WasteAndShelfCountCalculator.classifyReason('Nightly recount'),
        StockAdjustmentLogKind.shelfCount,
      );
      expect(
        WasteAndShelfCountCalculator.classifyReason('Manual correction'),
        StockAdjustmentLogKind.manual,
      );
      expect(
        WasteAndShelfCountCalculator.classifyReason(null),
        StockAdjustmentLogKind.manual,
      );
    });

    test('calculates variance with clamping and epsilon precision', () {
      expect(
        WasteAndShelfCountCalculator.calculateVariance(
          expectedStock: 10.0,
          countedStock: 10.00001,
        ),
        0.0,
      );
      expect(
        WasteAndShelfCountCalculator.calculateVariance(
          expectedStock: 5.0,
          countedStock: -3.0,
        ),
        -5.0,
      );
      expect(
        WasteAndShelfCountCalculator.calculateVariance(
          expectedStock: 8.0,
          countedStock: 10.5,
        ),
        2.5,
      );
    });

    test(
      'summarizes shelf count drafts across matching, overage, and shortage',
      () {
        final items = [
          InventoryItem(
            id: 1,
            name: 'Milk',
            purchaseUnit: 'L',
            currentStock: 10,
          ),
          InventoryItem(
            id: 2,
            name: 'Sugar',
            purchaseUnit: 'kg',
            currentStock: 5,
          ),
          InventoryItem(
            id: 3,
            name: 'Beans',
            purchaseUnit: 'kg',
            currentStock: 8,
          ),
          InventoryItem(
            id: 4,
            name: 'Syrup',
            purchaseUnit: 'L',
            currentStock: 4,
          ),
        ];
        final summary = WasteAndShelfCountCalculator.summarizeDraft(
          items: items,
          countedByItemId: {1: 10.0, 2: 6.5, 3: 6.0},
        );
        expect(summary.totalItems, 4);
        expect(summary.countedItems, 3);
        expect(summary.matchingItems, 1);
        expect(summary.discrepancyItems, 2);
        expect(summary.totalOverage, 1.5);
        expect(summary.totalShortage, 2.0);
      },
    );
  });

  group('Waste & Shelf Count Use Cases + SQLite Persistence', () {
    test(
      'LogFoodWasteUseCase rejects invalid inputs and clamps deduction at 0',
      () async {
        final useCase = sl<LogFoodWasteUseCase>();
        final id = await insertIngredient(
          name: 'Whole Milk',
          unit: 'L',
          stock: 5.0,
        );

        expect(
          await useCase(
            inventoryId: 0,
            wastedQty: 2.0,
            reason: WasteReason.spoiled,
          ),
          isFalse,
        );
        expect(
          await useCase(
            inventoryId: id,
            wastedQty: 0.0,
            reason: WasteReason.spoiled,
          ),
          isFalse,
        );

        final firstOk = await useCase(
          inventoryId: id,
          wastedQty: 2.0,
          reason: WasteReason.spoiled,
          note: 'Sour smell',
        );
        expect(firstOk, isTrue);

        var item = await db.inventoryDao.getInventoryById(id);
        expect(item?.currentStock, 3.0);

        // Over-deduction clamps safely at 0.0
        final secondOk = await useCase(
          inventoryId: id,
          wastedQty: 10.0,
          reason: WasteReason.expired,
        );
        expect(secondOk, isTrue);

        item = await db.inventoryDao.getInventoryById(id);
        expect(item?.currentStock, 0.0);

        final logs = await sl<GetWasteShelfAdjustmentsUseCase>().call(
          inventoryId: id,
        );
        expect(logs.length, 2);
        expect(logs.first.adjustmentType, 'remove');
      },
    );

    test('SubmitShelfCountUseCase applies atomic batch updates and skips unchanged', () async {
      final submitUseCase = sl<SubmitShelfCountUseCase>();
      final milkId = await insertIngredient(name: 'Milk', unit: 'L', stock: 10);
      final beansId = await insertIngredient(
        name: 'Espresso Beans',
        unit: 'kg',
        stock: 5,
      );
      final sugarId = await insertIngredient(
        name: 'Sugar',
        unit: 'kg',
        stock: 3,
      );

      expect(
        await submitUseCase(counts: const []),
        const ShelfCountBatchResult.empty(),
      );

      final result = await submitUseCase(
        counts: [
          ShelfCountEntryInput(inventoryId: milkId, countedStock: 8.5),
          ShelfCountEntryInput(inventoryId: beansId, countedStock: 6.0),
          ShelfCountEntryInput(inventoryId: sugarId, countedStock: 3.0),
        ],
        note: 'Evening close',
      );

      expect(result.adjustedCount, 2);
      expect(result.unchangedCount, 1);
      expect(result.totalRemoved, closeTo(1.5, 0.001));
      expect(result.totalAdded, closeTo(1.0, 0.001));

      expect(
        (await db.inventoryDao.getInventoryById(milkId))?.currentStock,
        8.5,
      );
      expect(
        (await db.inventoryDao.getInventoryById(beansId))?.currentStock,
        6.0,
      );
      expect(
        (await db.inventoryDao.getInventoryById(sugarId))?.currentStock,
        3.0,
      );

      final adjustments = await sl<GetWasteShelfAdjustmentsUseCase>().call();
      expect(adjustments.length, 2);
      expect(
        adjustments.every((a) => a.reason == 'Shelf Count: Evening close'),
        isTrue,
      );
    });
  });

  group('WasteShelfCountCubit Business Logic', () {
    test('loads active sorted ingredients, filters search/variance, logs waste, and commits shelf count', () async {
      final milkId = await insertIngredient(
        name: 'Almond Milk',
        unit: 'L',
        stock: 12.0,
      );
      final cocoaId = await insertIngredient(
        name: 'Cocoa Powder',
        unit: 'kg',
        stock: 4.0,
      );
      await insertIngredient(
        name: 'Archived Syrup',
        unit: 'bottles',
        stock: 2.0,
        isEnabled: false,
      );

      final cubit = sl<WasteShelfCountCubit>();
      addTearDown(cubit.close);

      await cubit.loadData(initialSelectedInventoryId: cocoaId);
      expect(cubit.state, isA<WasteShelfCountLoaded>());
      var loaded = cubit.state as WasteShelfCountLoaded;
      expect(loaded.items.map((e) => e.name).toList(), [
        'Almond Milk',
        'Cocoa Powder',
      ]);
      expect(loaded.selectedWasteItem?.id, cocoaId);

      // Search filtering (by unit & name)
      cubit.setSearchQuery('kg');
      loaded = cubit.state as WasteShelfCountLoaded;
      expect(loaded.filteredShelfItems.map((e) => e.id).toList(), [cocoaId]);
      cubit.setSearchQuery('almond');
      loaded = cubit.state as WasteShelfCountLoaded;
      expect(loaded.filteredShelfItems.map((e) => e.id).toList(), [milkId]);
      cubit.setSearchQuery('');

      // Draft matching & discrepancy filtering
      cubit.matchExpectedForItem(loaded.items.first);
      cubit.setCountForItem(cocoaId, 3.25);
      cubit.toggleOnlyDiscrepancies();
      loaded = cubit.state as WasteShelfCountLoaded;
      expect(loaded.filteredShelfItems.map((e) => e.id).toList(), [cocoaId]);

      // Submit shelf count
      final batch = await cubit.submitShelfCount(note: 'Shift close');
      expect(batch, isNotNull);
      expect(batch!.adjustedCount, 1);
      expect(batch.unchangedCount, 1);

      loaded = cubit.state as WasteShelfCountLoaded;
      expect(loaded.countedByItemId, isEmpty);
      expect(loaded.onlyDiscrepancies, isFalse);
      expect(loaded.recentShelfCountLogs.length, 1);
      expect(loaded.recentWasteLogs, isEmpty);

      // Log food waste on Cocoa Powder
      final wasted = await cubit.logWaste(
        inventoryId: cocoaId,
        wastedQty: 0.25,
        reason: WasteReason.droppedSpilled,
        note: 'Torn pouch',
      );
      expect(wasted, isTrue);

      loaded = cubit.state as WasteShelfCountLoaded;
      expect(loaded.recentWasteLogs.length, 1);
      final updatedCocoa = loaded.items.firstWhere((e) => e.id == cocoaId);
      expect(updatedCocoa.currentStock, closeTo(3.0, 0.001));
    });
  });

  group('Large Dataset Scalability Stress Test', () {
    test(
      'handles batch shelf counting across 500 inventory items accurately',
      () async {
        final ids = <int>[];
        await db.batch((b) {
          final now = DateTime.now().toUtc().toIso8601String();
          for (int i = 0; i < 500; i++) {
            b.insert(
              db.inventoryTable,
              InventoryTableCompanion.insert(
                name: Value('Ingredient ${i.toString().padLeft(3, '0')}'),
                purchaseUnit: Value(i.isEven ? 'kg' : 'L'),
                currentStock: Value(10.0),
                isEnabled: const Value(true),
                createdDate: Value(now),
                modifiedDate: Value(now),
              ),
            );
          }
        });

        final all = await db.inventoryDao.getAllInventory();
        expect(all.length, 500);
        ids.addAll(all.map((e) => e.id));

        final cubit = sl<WasteShelfCountCubit>();
        addTearDown(cubit.close);

        await cubit.loadData();
        cubit.prefillAllExpected();

        for (int i = 0; i < 150; i++) {
          cubit.setCountForItem(ids[i], i.isEven ? 12.0 : 8.5);
        }

        final loaded = cubit.state as WasteShelfCountLoaded;
        expect(loaded.draftSummary.totalItems, 500);
        expect(loaded.draftSummary.countedItems, 500);
        expect(loaded.draftSummary.discrepancyItems, 150);

        final result = await cubit.submitShelfCount(note: 'Full 500 audit');
        expect(result, isNotNull);
        expect(result!.adjustedCount, 150);
        expect(result.unchangedCount, 350);
      },
    );
  });
}
