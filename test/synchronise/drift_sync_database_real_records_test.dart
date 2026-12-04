import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

void main() {
  late CoozyDatabase db;
  late SyncLocalDataSource localDataSource;

  setUp(() {
    // Spin up an isolated in-memory SQLite database instance with full foreign keys
    db = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
    localDataSource = SyncLocalDataSource(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('Real SQLite Database Test 1: Outbox Queueing of Real Cafe Orders', () {
    test('Inserts a real customer order and verifies outbox queue records in SQLite', () async {
      // 1. Initially outbox queue is empty
      final initialCount = await localDataSource.getPendingCount();
      expect(initialCount, equals(0));

      // 2. Waiter places a real order at Table 3
      final orderPayload = {
        'orderId': 501,
        'hashId': 'ord_uuid_501_real',
        'tableNo': 'T-03',
        'customerName': 'Michael Scott',
        'items': [
          {
            'menuItemId': 10,
            'name': 'Double Espresso',
            'quantity': 2,
            'unitPrice': 3.50,
            'totalCost': 7.00,
          },
          {
            'menuItemId': 24,
            'name': 'Avocado Toast',
            'quantity': 1,
            'unitPrice': 8.50,
            'totalCost': 8.50,
          },
        ],
        'subtotal': 15.50,
        'taxAmount': 1.24,
        'grandTotal': 16.74,
        'status': 'completed',
        'createdAt': '2026-11-20T08:30:00Z',
      };

      final queueId = await localDataSource.enqueueMutation(
        entityType: 'orders',
        operation: 'CREATE',
        recordHashId: 'ord_uuid_501_real',
        payload: orderPayload,
      );

      expect(queueId, isPositive);

      // 3. Query the real SQLite sync_queue table
      final pendingMutations = await localDataSource.getPendingMutations();
      expect(pendingMutations.length, equals(1));

      final queued = pendingMutations.first;
      expect(queued.id, equals(queueId));
      expect(queued.entityType, equals('orders'));
      expect(queued.operation, equals(SyncOperationType.create));
      expect(queued.recordHashId, equals('ord_uuid_501_real'));
      expect(queued.status, equals('PENDING'));
      expect(queued.payload['customerName'], equals('Michael Scott'));
      expect(queued.payload['grandTotal'], equals(16.74));

      // 4. Mark processing when sync starts
      await localDataSource.markMutationsProcessing([queueId]);
      final processingEntry = await (db.select(
        db.syncQueueTable,
      )..where((t) => t.id.equals(queueId))).getSingle();
      expect(processingEntry.status, equals('PROCESSING'));
      expect(processingEntry.lastAttemptAt, isNotNull);

      // 5. Server acknowledges HTTP 200 OK -> Mark completed
      await localDataSource.markMutationsCompleted([queueId]);
      final completedEntry = await (db.select(
        db.syncQueueTable,
      )..where((t) => t.id.equals(queueId))).getSingle();
      expect(completedEntry.status, equals('COMPLETED'));

      // Pending count should now be 0
      final finalPending = await localDataSource.getPendingCount();
      expect(finalPending, equals(0));
    });
  });

  group('Real SQLite Database Test 2: Drag-and-Drop Category Reorder in SQLite', () {
    test(
      'Enqueues atomic category reorder mutation with exact position sequence',
      () async {
        final reorderPayload = {
          'items': [
            {'id': 1, 'name': 'Seasonal Specials', 'position': 1},
            {'id': 2, 'name': 'Hot Drinks', 'position': 2},
            {'id': 3, 'name': 'Cold Brews', 'position': 3},
            {'id': 4, 'name': 'Pastries & Desserts', 'position': 4},
          ],
        };

        final queueId = await localDataSource.enqueueMutation(
          entityType: 'categories',
          operation: 'REORDER',
          payload: reorderPayload,
        );
        expect(queueId, isPositive);

        final mutations = await localDataSource.getPendingMutations();
        expect(mutations.length, equals(1));
        expect(mutations.first.operation, equals(SyncOperationType.reorder));
        final items = mutations.first.payload['items'] as List;
        expect(items.length, equals(4));
        expect(items[0]['name'], equals('Seasonal Specials'));
        expect(items[0]['position'], equals(1));
      },
    );
  });

  group('Real SQLite Database Test 3: Full Snapshot Ingestion of Real Cafe Master Data', () {
    test('Ingests global cafe snapshot into SQLite tables: Dining Tables, Categories, and Menu Items', () async {
      final realSnapshotData = {
        'version': 1,
        'snapshotVersion': '1.0.0',
        'exportedAt': '2026-11-20T00:00:00Z',
        'table_info': [
          {
            'id': 1,
            'hashId': 'tbl_uuid_001',
            'tableLabel': 'Table 1 - Patio',
            'tableNo': 'T-01',
            'colorValue': '#4CAF50',
            'sortOrderIndex': 1,
            'nosOfChairs': 4,
            'isActive': true,
          },
          {
            'id': 2,
            'hashId': 'tbl_uuid_002',
            'tableLabel': 'VIP Booth',
            'tableNo': 'VIP-1',
            'colorValue': '#FF9800',
            'sortOrderIndex': 2,
            'nosOfChairs': 6,
            'isActive': true,
          },
        ],
        'categories': [
          {
            'id': 1,
            'hashId': 'cat_uuid_001',
            'name': 'Espresso & Coffee',
            'isActive': true,
            'position': 1,
            'createdDate': '2026-11-15T08:00:00Z',
          },
          {
            'id': 2,
            'hashId': 'cat_uuid_002',
            'name': 'Artisan Bakery',
            'isActive': true,
            'position': 2,
            'createdDate': '2026-11-15T08:05:00Z',
          },
        ],
        'subcategories': [
          {
            'id': 1,
            'hashId': 'sub_uuid_001',
            'categoryId': 1,
            'name': 'Signature Lattes',
            'isActive': true,
            'position': 1,
            'createdDate': '2026-11-15T08:10:00Z',
          },
        ],
        'menu_items': [
          {
            'id': 10,
            'hashId': 'item_uuid_010',
            'name': 'Spanish Vanilla Latte',
            'description':
                'Espresso infused with condensed milk and Madagascar vanilla',
            'foodType': 'Veg',
            'duration': 5,
            'categoryId': 1,
            'subcategoryId': 1,
            'isTodayAvailable': true,
            'isSimpleVariation': true,
            'costPrice': 1.50,
            'sellingPrice': 5.25,
            'stockQuantity': 100.0,
            'quantity': '350ml',
            'purchaseUnit': 'Cup',
            'sortOrderIndex': 1,
            'creationDate': '2026-11-15T08:15:00Z',
            'modificationDate': '2026-11-19T10:00:00Z',
          },
        ],
      };

      // Ingest the real snapshot map into SQLite
      final importedCount = await localDataSource.ingestSnapshot(
        realSnapshotData,
      );
      expect(importedCount, greaterThanOrEqualTo(5));

      // Verify records are written into SQLite table_info table
      final tablesInDb = await db.select(db.tableInfoTable).get();
      expect(tablesInDb.length, equals(2));
      expect(tablesInDb.first.tableNo, equals('T-01'));
      expect(tablesInDb.last.tableLabel, equals('VIP Booth'));
      expect(tablesInDb.last.nosOfChairs, equals(6));

      // Verify records are written into SQLite categories table
      final catsInDb = await db.select(db.categoriesTable).get();
      expect(catsInDb.length, equals(2));
      expect(catsInDb.first.name, equals('Espresso & Coffee'));
      expect(catsInDb.last.name, equals('Artisan Bakery'));

      // Verify records are written into SQLite menu_items table
      final itemsInDb = await db.select(db.menuItemsTable).get();
      expect(itemsInDb.length, equals(1));
      expect(itemsInDb.first.name, equals('Spanish Vanilla Latte'));
      expect(itemsInDb.first.sellingPrice, equals(5.25));
    });
  });

  group('Real SQLite Database Test 4: Crash Recovery & Reset of Stale Processing Rows', () {
    test('Orphaned mutations in PROCESSING state automatically reset to PENDING on app restart', () async {
      final qId1 = await localDataSource.enqueueMutation(
        entityType: 'reservations',
        operation: 'CREATE',
        payload: {'customerName': 'Dwight Schrute', 'guests': 2},
      );
      final qId2 = await localDataSource.enqueueMutation(
        entityType: 'orders',
        operation: 'CREATE',
        payload: {'grandTotal': 45.0},
      );

      // Simulate app was sending these when power died
      await localDataSource.markMutationsProcessing([qId1, qId2]);

      final inFlight = await (db.select(
        db.syncQueueTable,
      )..where((t) => t.status.equals('PROCESSING'))).get();
      expect(inFlight.length, equals(2));

      // App restarts -> runs resetPendingMutations()
      final resetCount = await localDataSource.resetPendingMutations();
      expect(resetCount, equals(2));

      final pendingAfterReset = await localDataSource.getPendingMutations();
      expect(pendingAfterReset.length, equals(2));
      expect(pendingAfterReset.first.status, equals('PENDING'));
      expect(pendingAfterReset.last.status, equals('PENDING'));
    });
  });
}
