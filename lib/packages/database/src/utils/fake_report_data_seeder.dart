import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import 'invoice_date_keys.dart';

/// Separate bulk data seeder for high-volume reporting datasets
/// (100+ inventory items & thresholds, 1,200+ purchases & adjustments,
/// ~9,700+ orders, ~9,200+ invoices, and customer loyalty records).
class FakeReportDataSeeder {
  const FakeReportDataSeeder._();

  static const Uuid _uuid = Uuid();

  static String seedId(String token) {
    final rest = _uuid.v4().substring(8);
    return '$token$rest';
  }

  static Future<void> batchInsertInChunks<T extends Table, D>(
    CoozyDatabase db,
    TableInfo<T, D> table,
    List<Insertable<D>> rows, {
    int chunkSize = 400,
  }) async {
    for (int i = 0; i < rows.length; i += chunkSize) {
      final end = (i + chunkSize < rows.length) ? i + chunkSize : rows.length;
      final chunk = rows.sublist(i, end);
      await db.batch((b) {
        b.insertAll(table, chunk);
      });
      await Future.delayed(Duration.zero);
    }
  }

  static Future<int> seedInventory(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime startDate,
  ) async {
    final inventoryItems = <Map<String, dynamic>>[
      {'name': 'Espresso Beans', 'unit': 'kg', 'stock': 20.0, 'min': 5.0},
      {'name': 'Whole Milk', 'unit': 'ltr', 'stock': 50.0, 'min': 10.0},
      {
        'name': 'Refined Flour (Maida)',
        'unit': 'kg',
        'stock': 30.0,
        'min': 8.0,
      },
      {'name': 'White Sugar', 'unit': 'kg', 'stock': 25.0, 'min': 5.0},
      {'name': 'Cheddar Cheese', 'unit': 'kg', 'stock': 10.0, 'min': 3.0},
      {'name': 'Mozzarella Cheese', 'unit': 'kg', 'stock': 3.0, 'min': 6.0},
      {'name': 'Fresh Tomatoes', 'unit': 'kg', 'stock': 15.0, 'min': 4.0},
      {'name': 'Refined Cooking Oil', 'unit': 'ltr', 'stock': 20.0, 'min': 5.0},
      {'name': 'Butter (Amul)', 'unit': 'kg', 'stock': 2.0, 'min': 5.0},
      {'name': 'Mixed Spice Blend', 'unit': 'kg', 'stock': 1.0, 'min': 3.0},
      {'name': 'Pizza Base', 'unit': 'pcs', 'stock': 60.0, 'min': 15.0},
      {'name': 'Biscoff Spread', 'unit': 'kg', 'stock': 0.0, 'min': 3.0},
      {'name': 'Nutella', 'unit': 'kg', 'stock': 1.5, 'min': 4.0},
      {'name': 'Potato (Fresh)', 'unit': 'kg', 'stock': 40.0, 'min': 10.0},
      {'name': 'Paneer', 'unit': 'kg', 'stock': 12.0, 'min': 4.0},
      {'name': 'Caramel Syrup', 'unit': 'ltr', 'stock': 0.0, 'min': 3.0},
      {'name': 'Ramen Noodles', 'unit': 'pcs', 'stock': 80.0, 'min': 20.0},
      {'name': 'Maggi Noodles', 'unit': 'pcs', 'stock': 150.0, 'min': 25.0},
      {'name': 'Vanilla Ice Cream', 'unit': 'ltr', 'stock': 10.0, 'min': 4.0},
      {'name': 'Black Lentils (Urad)', 'unit': 'kg', 'stock': 20.0, 'min': 5.0},
    ];

    final extraInventorySpecs = [
      ('Arabica Medium Roast', 'kg'),
      ('Robusta Dark Blend', 'kg'),
      ('Decaf Espresso Beans', 'kg'),
      ('Oat Milk', 'ltr'),
      ('Almond Milk', 'ltr'),
      ('Soy Milk', 'ltr'),
      ('Whipping Cream', 'ltr'),
      ('Condensed Milk', 'ltr'),
      ('Cream Cheese', 'kg'),
      ('Parmesan Cheese', 'kg'),
      ('Gouda Cheese', 'kg'),
      ('Brown Sugar', 'kg'),
      ('Honey', 'ltr'),
      ('Maple Syrup', 'ltr'),
      ('Hazelnut Syrup', 'ltr'),
      ('Vanilla Syrup', 'ltr'),
      ('Irish Cream Syrup', 'ltr'),
      ('Strawberry Crush', 'ltr'),
      ('Blueberry Compote', 'kg'),
      ('Mango Puree', 'ltr'),
      ('Dark Chocolate Couverture', 'kg'),
      ('White Chocolate Chips', 'kg'),
      ('Cocoa Powder', 'kg'),
      ('Matcha Green Tea Powder', 'kg'),
      ('Chai Masala Blend', 'kg'),
      ('Assam CTC Tea', 'kg'),
      ('Earl Grey Loose Leaf', 'kg'),
      ('Chamomile Tea Bags', 'pcs'),
      ('Mint Leaves (Fresh)', 'kg'),
      ('Lemon (Fresh)', 'kg'),
      ('Onions (Red)', 'kg'),
      ('Capsicum (Bell Pepper)', 'kg'),
      ('Sweet Corn Kernels', 'kg'),
      ('Jalapeno Slices', 'kg'),
      ('Black Olives', 'kg'),
      ('Button Mushrooms', 'kg'),
      ('Baby Spinach', 'kg'),
      ('Avocado', 'pcs'),
      ('Garlic (Peeled)', 'kg'),
      ('Ginger', 'kg'),
      ('Burger Buns (Brioche)', 'pcs'),
      ('Multigrain Bread Loaves', 'pcs'),
      ('Focaccia Bread', 'pcs'),
      ('Croissant Dough', 'pcs'),
      ('Waffle Premix', 'kg'),
      ('Pancake Premix', 'kg'),
      ('Penne Pasta', 'kg'),
      ('Spaghetti Pasta', 'kg'),
      ('Fusilli Pasta', 'kg'),
      ('Basmati Rice', 'kg'),
      ('Arborio Rice', 'kg'),
      ('Pizza Sauce', 'ltr'),
      ('Arrabbiata Sauce', 'ltr'),
      ('Pesto Sauce', 'kg'),
      ('Mayonnaise', 'kg'),
      ('Chipotle Mayo', 'kg'),
      ('Sriracha Hot Sauce', 'ltr'),
      ('Tomato Ketchup', 'ltr'),
      ('Soy Sauce', 'ltr'),
      ('Olive Oil (Extra Virgin)', 'ltr'),
      ('Oregano Seasoning', 'kg'),
      ('Chilli Flakes', 'kg'),
      ('Black Peppercorns', 'kg'),
      ('Sea Salt', 'kg'),
      ('Baking Powder', 'kg'),
      ('Dry Yeast', 'kg'),
      ('Frozen French Fries', 'kg'),
      ('Potato Wedges', 'kg'),
      ('Chicken Breast (Boneless)', 'kg'),
      ('Chicken Nuggets', 'kg'),
      ('Veg Burger Patties', 'pcs'),
      ('Hot Paper Cups (250ml)', 'pcs'),
      ('Cold Clear Cups (350ml)', 'pcs'),
      ('Cup Lids & Straws', 'pcs'),
      ('Kraft Takeaway Bags', 'pcs'),
      ('Pizza Boxes (10 inch)', 'pcs'),
      ('Paper Napkins', 'pcs'),
      ('Wooden Stirrers', 'pcs'),
      ('Mineral Water (500ml)', 'pcs'),
      ('Tonic Water Cans', 'pcs'),
    ];

    for (int idx = 0; idx < extraInventorySpecs.length; idx++) {
      final spec = extraInventorySpecs[idx];
      final minVal = spec.$2 == 'pcs' ? 20.0 : 4.0;
      double stockVal;
      if (idx % 27 == 0) {
        stockVal = 0.0;
      } else if (idx % 9 == 0) {
        stockVal = double.parse((minVal * 0.4).toStringAsFixed(1));
      } else {
        stockVal = (minVal * 2.5) + random.nextInt(30);
      }
      inventoryItems.add({
        'name': spec.$1,
        'unit': spec.$2,
        'stock': stockVal,
        'min': minVal,
      });
    }

    final invCompanions = <InventoryTableCompanion>[];
    final invHashOrder = <String>[];
    final invMetaByHash = <String, ({double min, String name})>{};
    for (final inv in inventoryItems) {
      final h = seedId(token);
      final minThreshold = inv['min'] as double;
      invHashOrder.add(h);
      invMetaByHash[h] = (min: minThreshold, name: inv['name'] as String);
      invCompanions.add(
        InventoryTableCompanion.insert(
          hashId: Value(h),
          name: Value(inv['name'] as String),
          shortDescription: Value('${inv['name']} – standard café stock item.'),
          purchaseUnit: Value(inv['unit'] as String),
          currentStock: Value(inv['stock'] as double),
          isEnabled: const Value(true),
          createdDate: Value(startDate.toIso8601String()),
        ),
      );
    }

    await batchInsertInChunks(db, db.inventoryTable, invCompanions);
    final insertedInvRows = await (db.select(
      db.inventoryTable,
    )..where((t) => t.hashId.isIn(invHashOrder))).get();

    final thresholdCompanions = <StockThresholdsTableCompanion>[];
    for (final row in insertedInvRows) {
      final meta = invMetaByHash[row.hashId];
      final minT = meta?.min ?? 5.0;
      thresholdCompanions.add(
        StockThresholdsTableCompanion.insert(
          hashId: Value(seedId(token)),
          inventoryId: row.id,
          minThreshold: Value(minT),
          reorderQuantity: Value(minT * 4),
          isAutoReorderEnabled: const Value(false),
          createdDate: Value(startDate.toIso8601String()),
        ),
      );
    }
    await batchInsertInChunks(db, db.stockThresholdsTable, thresholdCompanions);
    final alertCount = await _syncSeededStockAlerts(
      db,
      token,
      startDate,
      items: insertedInvRows,
      thresholds: thresholdCompanions,
    );
    return insertedInvRows.length + thresholdCompanions.length + alertCount;
  }

  static Future<int> _syncSeededStockAlerts(
    CoozyDatabase db,
    String token,
    DateTime createdAt, {
    List<InventoryItem>? items,
    List<StockThresholdsTableCompanion>? thresholds,
  }) async {
    final invRows =
        items ??
        await (db.select(
          db.inventoryTable,
        )..where((t) => t.hashId.like('$token%'))).get();
    if (invRows.isEmpty) return 0;

    final thresholdMap = <int, double>{};
    if (thresholds != null) {
      for (final t in thresholds) {
        if (t.inventoryId.present && t.minThreshold.present) {
          thresholdMap[t.inventoryId.value] = t.minThreshold.value;
        }
      }
    } else {
      final dbThresholds = await db.select(db.stockThresholdsTable).get();
      for (final t in dbThresholds) {
        thresholdMap[t.inventoryId] = t.minThreshold;
      }
    }

    final existingAlerts = await (db.select(
      db.stockAlertsTable,
    )..where((a) => a.status.equals('active'))).get();
    final existingByInvId = <int, StockAlertData>{
      for (final a in existingAlerts) a.inventoryId: a,
    };

    final alertsToInsert = <StockAlertsTableCompanion>[];
    final alertsToUpdate = <({int id, StockAlertsTableCompanion companion})>[];
    final createdIso = createdAt.toIso8601String();

    for (final item in invRows) {
      if (!item.isEnabled) continue;
      final currentStock = item.currentStock ?? 0.0;
      final minThreshold = thresholdMap[item.id] ?? 5.0;
      if (currentStock > minThreshold) continue;

      final String severity;
      if (currentStock <= 0) {
        severity = 'out_of_stock';
      } else if (currentStock <= (minThreshold * 0.5)) {
        severity = 'critical';
      } else {
        severity = 'warning';
      }

      final existing = existingByInvId[item.id];
      if (existing != null) {
        alertsToUpdate.add((
          id: existing.id,
          companion: StockAlertsTableCompanion(
            currentStock: Value(currentStock),
            minThreshold: Value(minThreshold),
            severity: Value(severity),
          ),
        ));
      } else {
        alertsToInsert.add(
          StockAlertsTableCompanion.insert(
            hashId: Value(seedId(token)),
            inventoryId: item.id,
            inventoryName: item.name ?? 'Item #${item.id}',
            currentStock: currentStock,
            minThreshold: minThreshold,
            purchaseUnit: Value(item.purchaseUnit),
            severity: Value(severity),
            status: const Value('active'),
            createdDate: Value(createdIso),
            remarks: Value(
              currentStock <= 0
                  ? 'Out of stock — immediate reorder recommended'
                  : 'Stock below minimum threshold',
            ),
          ),
        );
      }
    }

    if (alertsToUpdate.isNotEmpty) {
      await db.batch((b) {
        for (final upd in alertsToUpdate) {
          b.update(
            db.stockAlertsTable,
            upd.companion,
            where: (a) => a.id.equals(upd.id),
          );
        }
      });
    }

    if (alertsToInsert.isNotEmpty) {
      await batchInsertInChunks(db, db.stockAlertsTable, alertsToInsert);
    }
    return alertsToInsert.length;
  }

  static Future<int> seedPurchases(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now,
    DateTime startDate,
  ) async {
    var inventory = await db.select(db.inventoryTable).get();
    if (inventory.isEmpty) {
      await seedInventory(db, random, token, startDate);
      inventory = await db.select(db.inventoryTable).get();
    }

    final invMap = {for (final i in inventory) i.name: i};

    final unitPrices = <String, double>{
      'Whole Milk': 62.0,
      'Fresh Tomatoes': 40.0,
      'Paneer': 320.0,
      'Potato (Fresh)': 25.0,
      'Pizza Base': 15.0,
      'Butter (Amul)': 480.0,
      'Espresso Beans': 850.0,
      'Refined Flour (Maida)': 45.0,
      'White Sugar': 42.0,
      'Cheddar Cheese': 520.0,
      'Mozzarella Cheese': 490.0,
      'Refined Cooking Oil': 140.0,
      'Mixed Spice Blend': 600.0,
      'Biscoff Spread': 750.0,
      'Nutella': 680.0,
      'Caramel Syrup': 380.0,
      'Ramen Noodles': 35.0,
      'Maggi Noodles': 14.0,
      'Vanilla Ice Cream': 220.0,
      'Black Lentils (Urad)': 130.0,
    };

    int inserted = 0;
    final today = DateTime(now.year, now.month, now.day);
    final purchaseRows = <PurchaseTableCompanion>[];

    void addPurchase(
      InventoryItem inv,
      double qty,
      double unitPrice,
      DateTime pDate,
    ) {
      final isoStr = pDate.toIso8601String();
      purchaseRows.add(
        PurchaseTableCompanion.insert(
          hashId: Value(seedId(token)),
          inventoryId: Value(inv.id),
          name: Value(inv.name ?? 'Raw Material'),
          purchaseUnit: Value(inv.purchaseUnit ?? 'kg'),
          purchaseQty: Value(qty),
          purchaseDateTime: Value(isoStr),
          purchasePrice: Value(unitPrice),
          createdDate: Value(isoStr),
        ),
      );
    }

    final todayPurchases = [
      ('Whole Milk', 30.0, 7, 30),
      ('Fresh Tomatoes', 15.0, 8, 15),
      ('Paneer', 8.0, 9, 0),
      ('Espresso Beans', 6.0, 9, 30),
      ('Burger Buns (Brioche)', 50.0, 10, 0),
      ('Hot Paper Cups (250ml)', 200.0, 10, 45),
    ];
    for (final item in todayPurchases) {
      final inv = invMap[item.$1] ?? inventory.first;
      final price = unitPrices[inv.name] ?? 60.0;
      final pDate = today.add(Duration(hours: item.$3, minutes: item.$4));
      addPurchase(inv, item.$2, price, pDate);
    }

    final yesterday = today.subtract(const Duration(days: 1));
    final yestPurchases = [
      ('Potato (Fresh)', 25.0, 8, 0),
      ('Pizza Base', 40.0, 10, 30),
      ('Butter (Amul)', 5.0, 14, 0),
      ('Oat Milk', 12.0, 11, 15),
      ('Frozen French Fries', 20.0, 15, 0),
    ];
    for (final item in yestPurchases) {
      final inv = invMap[item.$1] ?? inventory.first;
      final price = unitPrices[inv.name] ?? 50.0;
      final pDate = yesterday.add(Duration(hours: item.$3, minutes: item.$4));
      addPurchase(inv, item.$2, price, pDate);
    }

    for (int day = 2; day <= 7; day++) {
      final pDay = today.subtract(Duration(days: day));
      final count = 5 + random.nextInt(4);
      for (int i = 0; i < count; i++) {
        final inv = inventory[random.nextInt(inventory.length)];
        final qty = 5.0 + random.nextInt(25);
        final price = unitPrices[inv.name] ?? (45.0 + random.nextInt(180));
        final pDate = pDay.add(
          Duration(hours: 8 + random.nextInt(10), minutes: random.nextInt(60)),
        );
        addPurchase(inv, qty, price, pDate);
      }
    }

    for (int day = 8; day <= 30; day++) {
      final pDay = today.subtract(Duration(days: day));
      final count = 4 + random.nextInt(3);
      for (int i = 0; i < count; i++) {
        final inv = inventory[random.nextInt(inventory.length)];
        final qty = 10.0 + random.nextInt(30);
        final price = unitPrices[inv.name] ?? (45.0 + random.nextInt(180));
        final pDate = pDay.add(
          Duration(hours: 8 + random.nextInt(10), minutes: random.nextInt(60)),
        );
        addPurchase(inv, qty, price, pDate);
      }
    }

    for (int p = 0; p < 1100; p++) {
      final inv = inventory[random.nextInt(inventory.length)];
      final daysAgo = 31 + random.nextInt(334);
      final pDay = today.subtract(Duration(days: daysAgo));
      final qty = 10.0 + random.nextInt(40);
      final price = unitPrices[inv.name] ?? (45.0 + random.nextInt(180));
      final pDate = pDay.add(
        Duration(hours: 8 + random.nextInt(10), minutes: random.nextInt(60)),
      );
      addPurchase(inv, qty, price, pDate);
    }

    await batchInsertInChunks(db, db.purchaseTable, purchaseRows);
    inserted += purchaseRows.length;

    final outOfStockTargets = <String, double>{
      'Biscoff Spread': 0.0,
      'Caramel Syrup': 0.0,
    };
    final lowStockTargets = <String, double>{
      'Nutella': 1.5,
      'Butter (Amul)': 2.0,
      'Mixed Spice Blend': 1.0,
      'Mozzarella Cheese': 3.0,
    };
    final healthyStockTargets = <String, double>{
      'Whole Milk': 55.0,
      'Refined Flour (Maida)': 42.0,
      'White Sugar': 38.0,
      'Cheddar Cheese': 22.0,
      'Fresh Tomatoes': 28.0,
      'Refined Cooking Oil': 35.0,
      'Pizza Base': 75.0,
      'Potato (Fresh)': 60.0,
      'Paneer': 26.0,
      'Ramen Noodles': 85.0,
      'Maggi Noodles': 140.0,
      'Vanilla Ice Cream': 18.0,
      'Black Lentils (Urad)': 32.0,
      'Espresso Beans': 30.0,
    };

    await db.batch((b) {
      for (final inv in inventory) {
        final targetStock =
            outOfStockTargets[inv.name] ??
            lowStockTargets[inv.name] ??
            healthyStockTargets[inv.name];
        if (targetStock == null) continue;
        b.update(
          db.inventoryTable,
          InventoryTableCompanion(
            currentStock: Value(targetStock),
            modifiedDate: Value(now.toIso8601String()),
          ),
          where: (t) => t.id.equals(inv.id),
        );
      }
    });

    final adjustmentReasonsAdd = [
      'Physical audit recount',
      'Vendor promotional bonus',
      'Emergency stock transfer',
    ];
    final adjustmentReasonsRemove = [
      'Wastage during prep',
      'Spoilage / Expiry',
      'Damaged in transit',
    ];
    final adjustmentRows = <InventoryStockAdjustmentsTableCompanion>[];

    void addAdjustment(
      InventoryItem inv,
      bool isAdd,
      double adjQty,
      String reason,
      DateTime adjDate,
    ) {
      final prevStock = inv.currentStock ?? 15.0;
      final newStock = isAdd
          ? prevStock + adjQty
          : (prevStock > adjQty ? prevStock - adjQty : 0.0);
      adjustmentRows.add(
        InventoryStockAdjustmentsTableCompanion.insert(
          hashId: Value(seedId(token)),
          inventoryId: Value(inv.id),
          inventoryName: Value(inv.name ?? 'Item'),
          adjustmentType: Value(isAdd ? 'add' : 'remove'),
          adjustedQty: Value(adjQty),
          previousStock: Value(prevStock),
          newStock: Value(newStock),
          reason: Value(reason),
          createdDate: Value(adjDate.toIso8601String()),
        ),
      );
    }

    final milk = invMap['Whole Milk'] ?? inventory.first;
    final sugar = invMap['White Sugar'] ?? inventory.first;
    addAdjustment(
      milk,
      false,
      2.0,
      'Wastage during prep',
      today.add(const Duration(hours: 11)),
    );
    addAdjustment(
      sugar,
      true,
      3.0,
      'Physical audit recount',
      today.add(const Duration(hours: 15, minutes: 30)),
    );

    final tomatoes = invMap['Fresh Tomatoes'] ?? inventory.first;
    final syrup = invMap['Caramel Syrup'] ?? inventory.first;
    addAdjustment(
      tomatoes,
      false,
      1.5,
      'Spoilage / Expiry',
      yesterday.add(const Duration(hours: 10)),
    );
    addAdjustment(
      syrup,
      true,
      2.0,
      'Vendor promotional bonus',
      yesterday.add(const Duration(hours: 16)),
    );

    for (int day = 2; day <= 7; day++) {
      final aDay = today.subtract(Duration(days: day));
      for (int k = 0; k < 4; k++) {
        final inv = inventory[random.nextInt(inventory.length)];
        final isAdd = random.nextBool();
        final reasons = isAdd ? adjustmentReasonsAdd : adjustmentReasonsRemove;
        final reason = reasons[random.nextInt(reasons.length)];
        final qty = 1.0 + random.nextInt(4);
        final aDate = aDay.add(
          Duration(hours: 9 + random.nextInt(9), minutes: random.nextInt(60)),
        );
        addAdjustment(inv, isAdd, qty, reason, aDate);
      }
    }

    for (int a = 0; a < 90; a++) {
      final daysAgo = 8 + random.nextInt(22);
      final aDay = today.subtract(Duration(days: daysAgo));
      final inv = inventory[random.nextInt(inventory.length)];
      final isAdd = random.nextBool();
      final reasons = isAdd ? adjustmentReasonsAdd : adjustmentReasonsRemove;
      final reason = reasons[random.nextInt(reasons.length)];
      final qty = 1.0 + random.nextInt(5);
      final aDate = aDay.add(
        Duration(hours: 9 + random.nextInt(9), minutes: random.nextInt(60)),
      );
      addAdjustment(inv, isAdd, qty, reason, aDate);
    }

    for (int a = 0; a < 240; a++) {
      final daysAgo = 31 + random.nextInt(330);
      final aDay = today.subtract(Duration(days: daysAgo));
      final inv = inventory[random.nextInt(inventory.length)];
      final isAdd = random.nextBool();
      final reasons = isAdd ? adjustmentReasonsAdd : adjustmentReasonsRemove;
      final reason = reasons[random.nextInt(reasons.length)];
      final qty = 1.0 + random.nextInt(5);
      final aDate = aDay.add(
        Duration(hours: 9 + random.nextInt(9), minutes: random.nextInt(60)),
      );
      addAdjustment(inv, isAdd, qty, reason, aDate);
    }

    await batchInsertInChunks(
      db,
      db.inventoryStockAdjustmentsTable,
      adjustmentRows,
    );
    inserted += adjustmentRows.length;

    final updatedInv = await (db.select(
      db.inventoryTable,
    )..where((t) => t.hashId.like('$token%'))).get();
    inserted += await _syncSeededStockAlerts(db, token, now, items: updatedInv);

    return inserted;
  }

  static Future<int> seedOrders(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now, {
    Future<void> Function()? ensureCustomers,
    Future<void> Function()? ensureTables,
    Future<void> Function()? ensureMenuItems,
  }) async {
    var customers = await db.select(db.customersTable).get();
    if (customers.isEmpty && ensureCustomers != null) {
      await ensureCustomers();
      customers = await db.select(db.customersTable).get();
    }

    var tables = await db.select(db.tableInfoTable).get();
    if (tables.isEmpty && ensureTables != null) {
      await ensureTables();
      tables = await db.select(db.tableInfoTable).get();
    }

    var menuItems = await db.select(db.menuItemsTable).get();
    if (menuItems.isEmpty && ensureMenuItems != null) {
      await ensureMenuItems();
      menuItems = await db.select(db.menuItemsTable).get();
    }

    if (customers.isEmpty || tables.isEmpty || menuItems.isEmpty) {
      return 0;
    }

    int inserted = 0;

    final activeRemarks = [
      'Less sugar, extra hot',
      'Make it spicy',
      'No onions in burger',
      'Extra cheese requested',
      'Serve beverages first',
      'Separate sauce on side',
      'Jain preparation',
      'No garlic and onion',
      'Extra crispy fries',
      'Less oil, please',
    ];

    final activeItemStatuses = ['preparing', 'pending', 'ready', 'served'];

    final allVariations = await db.select(db.menuItemVariationsTable).get();
    final variationsByItemId = <int, List<MenuItemVariation>>{};
    for (final v in allVariations) {
      if (v.menuItemId != null) {
        variationsByItemId.putIfAbsent(v.menuItemId!, () => []).add(v);
      }
    }
    for (final list in variationsByItemId.values) {
      list.sort(
        (a, b) => (a.sortOrderIndex ?? 0).compareTo(b.sortOrderIndex ?? 0),
      );
    }

    ({int itemId, int? variationId, int qty, double sPrice, double cPrice})
    buildOrderLine(MenuItem item, {required int qty}) {
      final vars = variationsByItemId[item.id] ?? const <MenuItemVariation>[];
      final MenuItemVariation? chosenVar = vars.isNotEmpty
          ? vars[random.nextInt(vars.length)]
          : null;
      final sPrice = chosenVar?.sellingPrice ?? item.sellingPrice ?? 120.0;
      final cPrice = chosenVar?.costPrice ?? item.costPrice ?? (sPrice * 0.52);
      return (
        itemId: item.id,
        variationId: chosenVar?.id,
        qty: qty,
        sPrice: sPrice,
        cPrice: cPrice,
      );
    }

    // 1. Live active Dine-In Orders (batched in one transaction)
    final activeTablesCount = min(3, tables.length);
    if (activeTablesCount > 0) {
      final activeOrderCompanions = <OrdersTableCompanion>[];
      final activeHashIds = <String>[];
      final activeMetaByHash =
          <
            String,
            ({
              String nowIso,
              List<
                ({
                  int itemId,
                  int? variationId,
                  int qty,
                  double sPrice,
                  double cPrice,
                })
              >
              lines,
            })
          >{};
      final activeNowIso = DateTime.now().toIso8601String();

      for (int tIndex = 0; tIndex < activeTablesCount; tIndex++) {
        final cust = customers[random.nextInt(customers.length)];
        final table = tables[tIndex];
        final itemBatchCount = 2 + random.nextInt(3);
        final chosenItems = (List.of(
          menuItems,
        )..shuffle(random)).take(itemBatchCount).toList();

        final activeLines = [
          for (final item in chosenItems)
            buildOrderLine(item, qty: 1 + random.nextInt(2)),
        ];
        double activeSubtotal = 0.0;
        for (final line in activeLines) {
          activeSubtotal += (line.sPrice * line.qty);
        }
        activeSubtotal = double.parse(activeSubtotal.toStringAsFixed(2));
        final activeTax = double.parse(
          (activeSubtotal * 0.05).toStringAsFixed(2),
        );
        final activeGrandTotal = double.parse(
          (activeSubtotal + activeTax).toStringAsFixed(2),
        );

        final orderHash = seedId(token);
        activeHashIds.add(orderHash);
        activeMetaByHash[orderHash] = (
          nowIso: activeNowIso,
          lines: activeLines,
        );
        activeOrderCompanions.add(
          OrdersTableCompanion.insert(
            hashId: Value(orderHash),
            tableInfoId: Value(table.id),
            tableNameText: Value(table.tableLabel ?? 'Table ${table.tableNo}'),
            creationDate: Value(activeNowIso),
            isCanceled: const Value(false),
            isDeleted: const Value(false),
            status: const Value('inProgress'),
            orderType: const Value('Dine-In'),
            paymentMethodName: const Value('Cash'),
            customerId: Value(cust.id),
            customerName: Value(cust.name ?? 'Customer'),
            phoneNumber: Value(cust.phoneNumber ?? '+91 0000000000'),
            isoCode: const Value('IN'),
            subtotalAmount: Value(activeSubtotal),
            discountAmount: const Value(0.0),
            taxAmount: Value(activeTax),
            grandTotal: Value(activeGrandTotal),
            placedAt: Value(activeNowIso),
          ),
        );
      }

      await db.transaction(() async {
        await db.batch((b) {
          b.insertAll(db.ordersTable, activeOrderCompanions);
        });
        final insertedActiveOrders = await (db.select(
          db.ordersTable,
        )..where((t) => t.hashId.isIn(activeHashIds))).get();
        final activeOrderItems = <OrderItemsTableCompanion>[];
        for (final ord in insertedActiveOrders) {
          final meta = activeMetaByHash[ord.hashId];
          if (meta == null) continue;
          for (final line in meta.lines) {
            final itemStatus =
                activeItemStatuses[random.nextInt(activeItemStatuses.length)];
            final remark = random.nextBool()
                ? activeRemarks[random.nextInt(activeRemarks.length)]
                : null;
            activeOrderItems.add(
              OrderItemsTableCompanion.insert(
                orderId: Value(ord.id),
                itemId: Value(line.itemId),
                menuItemId: Value(line.itemId),
                selectedVariationId: Value(line.variationId),
                quantity: Value(line.qty),
                sellingPrice: Value(line.sPrice),
                costPrice: Value(line.cPrice),
                status: Value(itemStatus),
                isMenuItem: const Value(true),
                remarks: Value(remark),
                creationDate: Value(meta.nowIso),
                placedAt: Value(meta.nowIso),
              ),
            );
          }
        }
        await db.batch((b) {
          b.insertAll(db.orderItemsTable, activeOrderItems);
        });
        inserted += insertedActiveOrders.length + activeOrderItems.length;
      });
    }

    // 2. High-Volume Multi-Horizon Historical Orders (~9,700+ orders)
    final bestsellerKeywords = [
      'cappuccino',
      'latte',
      'cold brew',
      'espresso',
      'burger',
      'fries',
      'sandwich',
      'pizza',
      'cheesecake',
      'chocolate',
      'garlic bread',
      'frappe',
      'shake',
      'noodles',
    ];
    final bestsellerItems = menuItems.where((m) {
      final name = m.name.toLowerCase();
      return bestsellerKeywords.any((k) => name.contains(k));
    }).toList();

    final today = DateTime(now.year, now.month, now.day);
    final List<DateTime> orderTimestamps = [];

    for (int i = 0; i < 35; i++) {
      final hour = 8 + (i * 14 ~/ 35);
      final minute = (i * 19 + random.nextInt(15)) % 60;
      orderTimestamps.add(today.add(Duration(hours: hour, minutes: minute)));
    }

    final yesterday = today.subtract(const Duration(days: 1));
    for (int i = 0; i < 32; i++) {
      final hour = 8 + (i * 14 ~/ 32);
      final minute = (i * 17 + random.nextInt(15)) % 60;
      orderTimestamps.add(
        yesterday.add(Duration(hours: hour, minutes: minute)),
      );
    }

    for (int day = 2; day <= 7; day++) {
      final baseDate = today.subtract(Duration(days: day));
      final isWeekend =
          baseDate.weekday == DateTime.saturday ||
          baseDate.weekday == DateTime.sunday;
      final dayCount = isWeekend ? 42 : 30;
      for (int i = 0; i < dayCount; i++) {
        final hour = 8 + (i * 14 ~/ dayCount);
        final minute = (i * 23 + random.nextInt(15)) % 60;
        orderTimestamps.add(
          baseDate.add(Duration(hours: hour, minutes: minute)),
        );
      }
    }

    for (int day = 8; day <= 30; day++) {
      final baseDate = today.subtract(Duration(days: day));
      final isWeekend =
          baseDate.weekday == DateTime.saturday ||
          baseDate.weekday == DateTime.sunday;
      final dayCount = isWeekend ? 36 : 26;
      for (int i = 0; i < dayCount; i++) {
        final hour = 8 + (i * 14 ~/ dayCount);
        final minute = (i * 17 + random.nextInt(20)) % 60;
        orderTimestamps.add(
          baseDate.add(Duration(hours: hour, minutes: minute)),
        );
      }
    }

    for (int day = 31; day <= 365; day++) {
      final baseDate = today.subtract(Duration(days: day));
      final isWeekend =
          baseDate.weekday == DateTime.saturday ||
          baseDate.weekday == DateTime.sunday;
      final dayCount = isWeekend ? 30 : 22 + random.nextInt(5);
      for (int i = 0; i < dayCount; i++) {
        final hour = 8 + random.nextInt(14);
        final minute = random.nextInt(60);
        orderTimestamps.add(
          baseDate.add(Duration(hours: hour, minutes: minute)),
        );
      }
    }

    const chunkSize = 250;
    for (int start = 0; start < orderTimestamps.length; start += chunkSize) {
      final end = min(start + chunkSize, orderTimestamps.length);
      final orderChunk = <OrdersTableCompanion>[];
      final chunkHashIds = <String>[];
      final pendingItemsByHash =
          <
            String,
            ({
              DateTime oDate,
              String oIso,
              String servedIso,
              bool isCanceled,
              List<
                ({
                  int itemId,
                  int? variationId,
                  int qty,
                  double sPrice,
                  double cPrice,
                })
              >
              items,
            })
          >{};

      for (int idx = start; idx < end; idx++) {
        final oDate = orderTimestamps[idx];
        final cust = customers[random.nextInt(customers.length)];
        final table = tables[random.nextInt(tables.length)];
        final oIso = oDate.toIso8601String();
        final servedIso = oDate
            .add(const Duration(minutes: 25))
            .toIso8601String();

        final pRoll = random.nextDouble();
        final chosenPayment = pRoll < 0.48
            ? 'UPI'
            : (pRoll < 0.74
                  ? 'Cash'
                  : (pRoll < 0.90 ? 'Credit Card' : 'Debit Card'));

        final tRoll = random.nextDouble();
        final chosenType = tRoll < 0.60
            ? 'Dine-In'
            : (tRoll < 0.90 ? 'Takeaway' : 'Delivery');

        final itemBatchCount = 1 + random.nextInt(3);
        final chosenItems = <MenuItem>[];
        for (int b = 0; b < itemBatchCount; b++) {
          if (bestsellerItems.isNotEmpty && random.nextDouble() < 0.65) {
            chosenItems.add(
              bestsellerItems[random.nextInt(bestsellerItems.length)],
            );
          } else {
            chosenItems.add(menuItems[random.nextInt(menuItems.length)]);
          }
        }

        final itemRecords =
            <
              ({
                int itemId,
                int? variationId,
                int qty,
                double sPrice,
                double cPrice,
              })
            >[];
        double subtotal = 0.0;

        for (final item in chosenItems) {
          final qty = 1 + (random.nextDouble() > 0.75 ? 1 : 0);
          final line = buildOrderLine(item, qty: qty);
          subtotal += (line.sPrice * line.qty);
          itemRecords.add(line);
        }

        subtotal = double.parse(subtotal.toStringAsFixed(2));

        double discount = 0.0;
        if (random.nextDouble() < 0.30) {
          final discountPct = 0.12 + (random.nextDouble() * 0.08);
          discount = double.parse((subtotal * discountPct).toStringAsFixed(2));
        }

        final taxable = double.parse((subtotal - discount).toStringAsFixed(2));
        final tax = double.parse((taxable * 0.05).toStringAsFixed(2));
        final isDineIn = chosenType == 'Dine-In';
        final isOrderCanceled = random.nextDouble() < 0.05;

        // Extra packaging charge on delivery orders
        final double otherCharges =
            (!isOrderCanceled && chosenType == 'Delivery') ? 20.0 : 0.0;

        // Tips on ~18% of non-canceled orders (including today's showcase indices)
        final bool hasTip =
            !isOrderCanceled &&
            (idx == 0 ||
                idx == 2 ||
                idx == 5 ||
                idx == 8 ||
                random.nextDouble() < 0.18);
        final double? tipPercentage = hasTip ? (idx.isEven ? 10.0 : 5.0) : null;
        final double tipAmount = hasTip
            ? double.parse(
                ((taxable + tax + otherCharges) * (tipPercentage! / 100.0))
                    .toStringAsFixed(2),
              )
            : 0.0;

        final grandTotal = double.parse(
          (taxable + tax + otherCharges + tipAmount).toStringAsFixed(2),
        );

        // Multi-tender (~15%) & Split Bill (~8% dine-in) metadata + payment splits
        final bool isSplitBill =
            !isOrderCanceled &&
            isDineIn &&
            (idx == 3 || idx == 7 || (idx > 34 && idx % 17 == 0));
        final bool isMultiTender =
            !isOrderCanceled &&
            !isSplitBill &&
            (idx == 1 ||
                idx == 4 ||
                idx == 9 ||
                (idx > 34 && random.nextDouble() < 0.15));

        String effectivePaymentMethod = chosenPayment;
        double cashRec = grandTotal;
        double changeAmt = 0.0;
        String? paymentMethodDetailsJson;

        if (!isOrderCanceled &&
            (hasTip || otherCharges > 0 || isMultiTender || isSplitBill)) {
          final List<Map<String, dynamic>> paymentSplits = [];
          Map<String, dynamic>? splitBillSessionJson;

          if (isSplitBill) {
            final bool useByItems =
                idx == 7 ||
                (idx > 34 && idx % 34 == 0 && itemRecords.length >= 2);
            final totalCents = (grandTotal * 100).round();

            if (useByItems && itemRecords.length >= 2) {
              const guestCount = 2;
              final g0Cents = (totalCents * 0.55).round();
              final g1Cents = totalCents - g0Cents;
              final g0Amt = g0Cents / 100.0;
              final g1Amt = g1Cents / 100.0;
              final g0CashRec = (g0Amt / 10).ceil() * 10.0;
              final g0Change = double.parse(
                (g0CashRec - g0Amt).toStringAsFixed(2),
              );

              final g0Entry = {
                'id': 'split_${idx}_0',
                'methodId': 'cash',
                'methodName': 'Cash',
                'appliedAmount': g0Amt,
                'cashReceived': g0CashRec,
                'changeAmount': g0Change,
                'note': 'Split Guest 1/2',
              };
              final g1Entry = {
                'id': 'split_${idx}_1',
                'methodId': 'upi',
                'methodName': 'UPI',
                'appliedAmount': g1Amt,
                'cashReceived': 0.0,
                'changeAmount': 0.0,
                'note': 'Split Guest 2/2',
              };
              paymentSplits.addAll([g0Entry, g1Entry]);

              final g0Qty = <String, int>{
                'item_${itemRecords.first.itemId}': itemRecords.first.qty,
              };
              final g1Qty = <String, int>{
                for (final r in itemRecords.skip(1)) 'item_${r.itemId}': r.qty,
              };
              splitBillSessionJson = {
                'mode': 'byItems',
                'guestCount': guestCount,
                'shares': [
                  {
                    'guestIndex': 0,
                    'assignedQuantities': g0Qty,
                    'subtotalShare': g0Amt,
                    'allocatedTotal': g0Amt,
                    'isPaid': true,
                    'paymentEntries': [g0Entry],
                  },
                  {
                    'guestIndex': 1,
                    'assignedQuantities': g1Qty,
                    'subtotalShare': g1Amt,
                    'allocatedTotal': g1Amt,
                    'isPaid': true,
                    'paymentEntries': [g1Entry],
                  },
                ],
              };
              effectivePaymentMethod = 'Cash + UPI';
              cashRec = g0CashRec;
              changeAmt = g0Change;
            } else {
              final guestCount = idx % 3 == 0 ? 3 : 2;
              final baseCents = totalCents ~/ guestCount;
              final remainder = totalCents % guestCount;
              const guestMethods = ['UPI', 'Cash', 'Credit Card'];
              final shares = <Map<String, dynamic>>[];
              final methodSet = <String>{};
              double totalCashRec = 0.0;
              double totalCashChange = 0.0;

              for (int g = 0; g < guestCount; g++) {
                final gCents = baseCents + (g < remainder ? 1 : 0);
                final gAmt = gCents / 100.0;
                final mName = guestMethods[g % guestMethods.length];
                methodSet.add(mName);
                final isCash = mName == 'Cash';
                final gCashRec = isCash ? (gAmt / 10).ceil() * 10.0 : 0.0;
                final gChange = isCash
                    ? double.parse((gCashRec - gAmt).toStringAsFixed(2))
                    : 0.0;
                if (isCash) {
                  totalCashRec += gCashRec;
                  totalCashChange += gChange;
                }
                final entry = {
                  'id': 'split_${idx}_$g',
                  'methodId': mName.toLowerCase().replaceAll(' ', '_'),
                  'methodName': mName,
                  'appliedAmount': gAmt,
                  'cashReceived': gCashRec,
                  'changeAmount': gChange,
                  'note': 'Split Guest ${g + 1}/$guestCount',
                };
                paymentSplits.add(entry);
                shares.add({
                  'guestIndex': g,
                  'assignedQuantities': <String, int>{},
                  'subtotalShare': gAmt,
                  'allocatedTotal': gAmt,
                  'isPaid': true,
                  'paymentEntries': [entry],
                });
              }

              splitBillSessionJson = {
                'mode': 'equal',
                'guestCount': guestCount,
                'shares': shares,
              };
              effectivePaymentMethod = methodSet.join(' + ');
              cashRec = totalCashRec > 0 ? totalCashRec : grandTotal;
              changeAmt = double.parse(totalCashChange.toStringAsFixed(2));
            }
          } else if (isMultiTender) {
            final totalCents = (grandTotal * 100).round();
            final firstCents = (totalCents * 0.6).round();
            final secondCents = totalCents - firstCents;
            final firstAmt = firstCents / 100.0;
            final secondAmt = secondCents / 100.0;

            final pair = switch (idx % 3) {
              0 => ('UPI', 'Cash'),
              1 => ('Cash', 'Credit Card'),
              _ => ('UPI', 'Debit Card'),
            };
            effectivePaymentMethod = '${pair.$1} + ${pair.$2}';

            double totalCashRec = 0.0;
            double totalCashChange = 0.0;
            for (int p = 0; p < 2; p++) {
              final mName = p == 0 ? pair.$1 : pair.$2;
              final amt = p == 0 ? firstAmt : secondAmt;
              final isCash = mName == 'Cash';
              final cRec = isCash ? (amt / 10).ceil() * 10.0 : 0.0;
              final cChange = isCash
                  ? double.parse((cRec - amt).toStringAsFixed(2))
                  : 0.0;
              if (isCash) {
                totalCashRec += cRec;
                totalCashChange += cChange;
              }
              paymentSplits.add({
                'id': 'tender_${idx}_$p',
                'methodId': mName.toLowerCase().replaceAll(' ', '_'),
                'methodName': mName,
                'appliedAmount': amt,
                'cashReceived': cRec,
                'changeAmount': cChange,
                'note': 'Multi-tender ${p + 1}/2',
              });
            }
            cashRec = totalCashRec > 0 ? totalCashRec : grandTotal;
            changeAmt = double.parse(totalCashChange.toStringAsFixed(2));
          } else {
            if (chosenPayment == 'Cash') {
              cashRec = (grandTotal / 10).ceil() * 10.0;
              changeAmt = double.parse(
                (cashRec - grandTotal).toStringAsFixed(2),
              );
            }
            paymentSplits.add({
              'id': 'tender_${idx}_0',
              'methodId': chosenPayment.toLowerCase().replaceAll(' ', '_'),
              'methodName': chosenPayment,
              'appliedAmount': grandTotal,
              'cashReceived': chosenPayment == 'Cash' ? cashRec : 0.0,
              'changeAmount': chosenPayment == 'Cash' ? changeAmt : 0.0,
            });
          }

          paymentMethodDetailsJson = jsonEncode({
            'taxDetails': [
              {'name': 'GST (5%)', 'ratePercent': 5.0, 'amount': tax},
            ],
            if (discount > 0)
              'discountDetails': [
                {'name': 'Promo Discount', 'amount': discount},
              ],
            if (otherCharges > 0)
              'chargeDetails': [
                {'name': 'Packaging Charge', 'amount': otherCharges},
              ],
            'tipAmount': tipAmount,
            'tipPercentage': ?tipPercentage,
            'roundingAmount': 0.0,
            'cashReceived': cashRec,
            'changeAmount': changeAmt,
            'paymentSplits': paymentSplits,
            'splitBillSession': ?splitBillSessionJson,
          });
        } else if (chosenPayment == 'Cash') {
          cashRec = (grandTotal / 10).ceil() * 10.0;
          changeAmt = double.parse((cashRec - grandTotal).toStringAsFixed(2));
        }

        final orderHash = seedId(token);

        chunkHashIds.add(orderHash);
        pendingItemsByHash[orderHash] = (
          oDate: oDate,
          oIso: oIso,
          servedIso: servedIso,
          isCanceled: isOrderCanceled,
          items: itemRecords,
        );

        orderChunk.add(
          OrdersTableCompanion.insert(
            hashId: Value(orderHash),
            tableInfoId: isDineIn ? Value(table.id) : const Value.absent(),
            tableNameText: isDineIn
                ? Value(table.tableLabel ?? 'Table ${table.tableNo}')
                : const Value.absent(),
            creationDate: Value(oIso),
            isCanceled: Value(isOrderCanceled),
            isDeleted: const Value(false),
            status: Value(isOrderCanceled ? 'cancelled' : 'completed'),
            orderType: Value(chosenType),
            paymentMethodName: Value(effectivePaymentMethod),
            paymentMethodDetails: paymentMethodDetailsJson != null
                ? Value(paymentMethodDetailsJson)
                : const Value.absent(),
            customerId: Value(cust.id),
            customerName: Value(cust.name ?? 'Customer'),
            phoneNumber: Value(cust.phoneNumber ?? '+91 9876543210'),
            isoCode: const Value('IN'),
            subtotalAmount: Value(subtotal),
            discountAmount: Value(discount),
            taxAmount: Value(tax),
            otherChargesAmount: Value(otherCharges),
            grandTotal: Value(grandTotal),
            cashReceived: Value(cashRec),
            changeAmount: Value(changeAmt),
            placedAt: Value(oIso),
            preparationStartedAt: Value(
              oDate.add(const Duration(minutes: 5)).toIso8601String(),
            ),
            readyAt: Value(
              oDate.add(const Duration(minutes: 18)).toIso8601String(),
            ),
            servedAt: Value(servedIso),
          ),
        );
      }

      await db.transaction(() async {
        await db.batch((b) {
          b.insertAll(db.ordersTable, orderChunk);
        });
        inserted += orderChunk.length;

        final insertedOrders = await (db.select(
          db.ordersTable,
        )..where((t) => t.hashId.isIn(chunkHashIds))).get();

        final orderItemChunk = <OrderItemsTableCompanion>[];
        for (final ord in insertedOrders) {
          final meta = pendingItemsByHash[ord.hashId];
          if (meta == null) continue;
          for (final rec in meta.items) {
            orderItemChunk.add(
              OrderItemsTableCompanion.insert(
                orderId: Value(ord.id),
                itemId: Value(rec.itemId),
                menuItemId: Value(rec.itemId),
                selectedVariationId: Value(rec.variationId),
                quantity: Value(rec.qty),
                sellingPrice: Value(rec.sPrice),
                costPrice: Value(rec.cPrice),
                status: Value(meta.isCanceled ? 'cancelled' : 'served'),
                isMenuItem: const Value(true),
                creationDate: Value(meta.oIso),
                placedAt: Value(meta.oIso),
                readyAt: meta.isCanceled
                    ? const Value.absent()
                    : Value(
                        meta.oDate
                            .add(const Duration(minutes: 18))
                            .toIso8601String(),
                      ),
                servedAt: meta.isCanceled
                    ? const Value.absent()
                    : Value(meta.servedIso),
              ),
            );
          }
        }

        await db.batch((b) {
          b.insertAll(db.orderItemsTable, orderItemChunk);
        });
        inserted += orderItemChunk.length;
      });
      await Future.delayed(Duration.zero);
    }
    return inserted;
  }

  static Future<int> seedInvoices(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now, {
    Future<void> Function()? ensureOrders,
  }) async {
    var orders = await (db.select(
      db.ordersTable,
    )..where((t) => t.status.equals('completed'))).get();

    if (orders.isEmpty && ensureOrders != null) {
      await ensureOrders();
      orders = await (db.select(
        db.ordersTable,
      )..where((t) => t.status.equals('completed'))).get();
    }

    if (orders.isEmpty) return 0;

    final paymentMethods = ['UPI', 'Cash', 'Credit Card', 'Debit Card'];

    var existingPaymentModes = await db.select(db.paymentModesTable).get();
    if (existingPaymentModes.isEmpty) {
      await db.batch((batch) {
        for (final m in paymentMethods) {
          batch.insert(
            db.paymentModesTable,
            PaymentModesTableCompanion.insert(paymentMethodName: m),
          );
        }
      });
      existingPaymentModes = await db.select(db.paymentModesTable).get();
    }
    final paymentModeMap = {
      for (final pm in existingPaymentModes)
        pm.paymentMethodName.toLowerCase(): pm.id,
    };

    final allMenuItems = await db.select(db.menuItemsTable).get();
    final menuItemMap = {for (final m in allMenuItems) m.id: m};
    final allVariations = await db.select(db.menuItemVariationsTable).get();
    final variationMap = {for (final v in allVariations) v.id: v};

    final customerSpendMap = <int, double>{};
    final customerVisitsMap = <int, int>{};
    final customerLastVisitMap = <int, String>{};
    final customerRecentInvoices =
        <
          int,
          List<({int orderId, int invoiceId, double total, String dateStr})>
        >{};

    final allOrderItems = await db.select(db.orderItemsTable).get();
    final orderItemsByOrderId = <int, List<OrderItem>>{};
    for (final oi in allOrderItems) {
      final oid = oi.orderId;
      if (oid != null) {
        (orderItemsByOrderId[oid] ??= []).add(oi);
      }
    }

    int inserted = 0;
    const chunkSize = 250;

    for (int start = 0; start < orders.length; start += chunkSize) {
      final end = min(start + chunkSize, orders.length);
      final invoiceChunk = <InvoicesTableCompanion>[];
      final chunkHashIds = <String>[];
      final pendingByInvoiceHash =
          <
            String,
            ({
              double total,
              int? paymentModeId,
              String payMethod,
              String orderDateStr,
              String? paymentMethodDetails,
              List<InvoiceItemsTableCompanion> items,
            })
          >{};

      for (int idx = start; idx < end; idx++) {
        final order = orders[idx];
        final orderItems = orderItemsByOrderId[order.id] ?? const <OrderItem>[];

        double subtotal = order.subtotalAmount ?? 0.0;
        final discount = order.discountAmount ?? 0.0;
        final tax = order.taxAmount ?? 0.0;
        final total = order.grandTotal ?? ((subtotal - discount) + tax);

        final orderDateStr = order.creationDate ?? now.toIso8601String();
        final invoiceItemCompanions = <InvoiceItemsTableCompanion>[];

        if (orderItems.isNotEmpty) {
          for (final item in orderItems) {
            final itemTotal =
                (item.sellingPrice ?? 100.0) * (item.quantity ?? 1);
            final resolvedItemId = item.menuItemId ?? item.itemId;
            final menuItem = resolvedItemId != null
                ? menuItemMap[resolvedItemId]
                : null;
            final variation = item.selectedVariationId != null
                ? variationMap[item.selectedVariationId!]
                : null;
            final baseName = menuItem?.name ?? item.remarks ?? 'Menu Item';
            final varSuffix = (variation?.name ?? '').trim();
            final itemName = varSuffix.isNotEmpty
                ? '$baseName ($varSuffix)'
                : baseName;

            invoiceItemCompanions.add(
              InvoiceItemsTableCompanion.insert(
                orderItemId: Value(item.id),
                itemId: Value(resolvedItemId),
                itemName: Value(itemName),
                quantity: Value(item.quantity ?? 1),
                sellingPrice: Value(item.sellingPrice ?? 100.0),
                totalPrice: Value(itemTotal),
                taxPercentage: const Value(5.0),
                taxAmount: Value(
                  double.parse((itemTotal * 0.05).toStringAsFixed(2)),
                ),
                createdDate: Value(orderDateStr),
              ),
            );
          }
        } else {
          subtotal = 250.0 + random.nextInt(500);
          invoiceItemCompanions.add(
            InvoiceItemsTableCompanion.insert(
              itemName: const Value('Coozy Special'),
              quantity: const Value(2),
              sellingPrice: Value(subtotal / 2),
              totalPrice: Value(subtotal),
              taxPercentage: const Value(5.0),
              taxAmount: Value(
                double.parse((subtotal * 0.05).toStringAsFixed(2)),
              ),
              createdDate: Value(orderDateStr),
            ),
          );
        }

        final payMethod =
            order.paymentMethodName ??
            paymentMethods[random.nextInt(paymentMethods.length)];

        final primaryMethodKey = payMethod
            .split('+')
            .first
            .trim()
            .toLowerCase();
        final paymentModeId =
            paymentModeMap[payMethod.toLowerCase()] ??
            paymentModeMap[primaryMethodKey];

        final cashReceived = order.cashReceived ?? total;
        final changeAmount = order.changeAmount ?? 0.0;
        final invHash = seedId(token);

        chunkHashIds.add(invHash);
        pendingByInvoiceHash[invHash] = (
          total: total,
          paymentModeId: paymentModeId,
          payMethod: payMethod,
          orderDateStr: orderDateStr,
          paymentMethodDetails: order.paymentMethodDetails,
          items: invoiceItemCompanions,
        );

        invoiceChunk.add(
          InvoicesTableCompanion.insert(
            orderId: Value(order.id),
            hashId: Value(invHash),
            taxPercentage: const Value(5.0),
            discountAmount: Value(discount),
            discountType: Value(discount > 0 ? 1 : 0),
            totalCost: Value(subtotal),
            taxCost: Value(tax),
            taxableAmount: Value(subtotal - discount),
            netPaymentAmount: Value(total),
            recordAmountPaid: Value(total),
            cashReceived: Value(cashReceived),
            changeAmount: Value(changeAmount),
            paymentModeId: Value(paymentModeId),
            createdDate: Value(orderDateStr),
            dayKey: Value(InvoiceDateKeys.dayKeyFromIso(orderDateStr)),
            createdAtMs: Value(InvoiceDateKeys.epochMsFromIso(orderDateStr)),
            customerId: Value(order.customerId),
            customerName: Value(order.customerName ?? 'Customer'),
            phoneNumber: Value(order.phoneNumber ?? '+91 9876543210'),
            paymentMethodName: Value(payMethod),
            paymentMethodDetails: order.paymentMethodDetails != null
                ? Value(order.paymentMethodDetails)
                : const Value.absent(),
            isDeleted: const Value(false),
          ),
        );

        if (order.customerId != null) {
          final cid = order.customerId!;
          customerSpendMap[cid] = (customerSpendMap[cid] ?? 0.0) + total;
          customerVisitsMap[cid] = (customerVisitsMap[cid] ?? 0) + 1;
          final prevDate = customerLastVisitMap[cid];
          if (prevDate == null || orderDateStr.compareTo(prevDate) > 0) {
            customerLastVisitMap[cid] = orderDateStr;
          }
        }
      }

      await db.transaction(() async {
        await db.batch((b) {
          b.insertAll(db.invoicesTable, invoiceChunk);
        });
        inserted += invoiceChunk.length;

        final insertedInvoices = await (db.select(
          db.invoicesTable,
        )..where((t) => t.hashId.isIn(chunkHashIds))).get();

        final invoiceItemsChunk = <InvoiceItemsTableCompanion>[];
        final paymentTxChunk = <PaymentTransactionsTableCompanion>[];

        for (final inv in insertedInvoices) {
          final meta = pendingByInvoiceHash[inv.hashId];
          if (meta == null) continue;
          for (final itemComp in meta.items) {
            invoiceItemsChunk.add(itemComp.copyWith(invoiceId: Value(inv.id)));
          }

          if (inv.customerId != null && inv.orderId != null) {
            final list = (customerRecentInvoices[inv.customerId!] ??= []);
            if (list.length < 4) {
              list.add((
                orderId: inv.orderId!,
                invoiceId: inv.id,
                total: inv.netPaymentAmount,
                dateStr: meta.orderDateStr,
              ));
            }
          }

          bool insertedSplits = false;
          if (meta.paymentMethodDetails != null &&
              meta.paymentMethodDetails!.isNotEmpty) {
            try {
              final decoded = jsonDecode(
                meta.paymentMethodDetails!,
              ) as Map<String, dynamic>;
              final rawSplits = decoded['paymentSplits'];
              if (rawSplits is List && rawSplits.isNotEmpty) {
                for (final s in rawSplits) {
                  if (s is! Map) continue;
                  final mName = s['methodName']?.toString() ?? 'Cash';
                  final amt = (s['appliedAmount'] as num?)?.toDouble() ?? 0.0;
                  if (amt <= 0) continue;
                  final cRec = (s['cashReceived'] as num?)?.toDouble() ?? 0.0;
                  final cChg = (s['changeAmount'] as num?)?.toDouble() ?? 0.0;
                  final note = s['note']?.toString();
                  final refText =
                      (mName.toLowerCase().contains('cash') && cRec > 0)
                      ? '${note != null && note.isNotEmpty ? '$note | ' : ''}Tendered: $cRec, Change: $cChg'
                      : (note != null && note.isNotEmpty
                            ? note
                            : 'TXN${_uuid.v4().substring(0, 8).toUpperCase()}');

                  paymentTxChunk.add(
                    PaymentTransactionsTableCompanion.insert(
                      invoiceId: Value(inv.id),
                      paymentModeId: Value(paymentModeMap[mName.toLowerCase()]),
                      amount: Value(amt),
                      paymentMethodName: Value(mName),
                      transactionReference: Value(refText),
                      paymentStatus: const Value('completed'),
                      createdDate: Value(meta.orderDateStr),
                    ),
                  );
                  insertedSplits = true;
                }
              }
            } catch (_) {}
          }

          if (!insertedSplits) {
            paymentTxChunk.add(
              PaymentTransactionsTableCompanion.insert(
                invoiceId: Value(inv.id),
                paymentModeId: Value(meta.paymentModeId),
                amount: Value(meta.total),
                paymentMethodName: Value(meta.payMethod),
                transactionReference: Value(
                  'TXN${_uuid.v4().substring(0, 8).toUpperCase()}',
                ),
                paymentStatus: const Value('completed'),
                createdDate: Value(meta.orderDateStr),
              ),
            );
          }
        }

        await db.batch((b) {
          b.insertAll(db.invoiceItemsTable, invoiceItemsChunk);
        });
        inserted += invoiceItemsChunk.length;
        await db.batch((b) {
          b.insertAll(db.paymentTransactionsTable, paymentTxChunk);
        });
        inserted += paymentTxChunk.length;
      });
      await Future.delayed(Duration.zero);
    }

    // Seed 10 direct express-counter checkout invoices (orderItemId == null)
    // across the last 7 days so ReportsDao's menu-item fallback cost/category
    // resolution path is covered alongside order-backed invoices.
    if (allMenuItems.isNotEmpty) {
      final directInvoices = <InvoicesTableCompanion>[];
      final directHashes = <String>[];
      final directMeta =
          <
            String,
            ({
              MenuItem item,
              int qty,
              double subtotal,
              double tax,
              double total,
              String payMethod,
              int? paymentModeId,
              String iso,
            })
          >{};
      final today = DateTime(now.year, now.month, now.day);

      for (int d = 0; d < 10; d++) {
        final item = allMenuItems[d % allMenuItems.length];
        final qty = 1 + (d % 2);
        final unitPrice = item.sellingPrice ?? 120.0;
        final sub = double.parse((unitPrice * qty).toStringAsFixed(2));
        final tax = double.parse((sub * 0.05).toStringAsFixed(2));
        final total = double.parse((sub + tax).toStringAsFixed(2));
        final payMethod = paymentMethods[d % paymentMethods.length];
        final paymentModeId = paymentModeMap[payMethod.toLowerCase()];
        final iso = today
            .subtract(Duration(days: d % 7))
            .add(Duration(hours: 10 + (d % 8), minutes: 15))
            .toIso8601String();
        final h = seedId(token);
        directHashes.add(h);
        directMeta[h] = (
          item: item,
          qty: qty,
          subtotal: sub,
          tax: tax,
          total: total,
          payMethod: payMethod,
          paymentModeId: paymentModeId,
          iso: iso,
        );
        directInvoices.add(
          InvoicesTableCompanion.insert(
            orderId: const Value.absent(),
            hashId: Value(h),
            taxPercentage: const Value(5.0),
            discountAmount: const Value(0.0),
            discountType: const Value(0),
            totalCost: Value(sub),
            taxCost: Value(tax),
            taxableAmount: Value(sub),
            netPaymentAmount: Value(total),
            recordAmountPaid: Value(total),
            cashReceived: Value(total),
            changeAmount: const Value(0.0),
            paymentModeId: Value(paymentModeId),
            createdDate: Value(iso),
            dayKey: Value(InvoiceDateKeys.dayKeyFromIso(iso)),
            createdAtMs: Value(InvoiceDateKeys.epochMsFromIso(iso)),
            customerName: const Value('Walk-in Customer'),
            paymentMethodName: Value(payMethod),
            isDeleted: const Value(false),
          ),
        );
      }

      await db.transaction(() async {
        await db.batch((b) {
          b.insertAll(db.invoicesTable, directInvoices);
        });
        final insertedDirect = await (db.select(
          db.invoicesTable,
        )..where((t) => t.hashId.isIn(directHashes))).get();
        final directItems = <InvoiceItemsTableCompanion>[];
        final directTx = <PaymentTransactionsTableCompanion>[];
        for (final inv in insertedDirect) {
          final m = directMeta[inv.hashId];
          if (m == null) continue;
          directItems.add(
            InvoiceItemsTableCompanion.insert(
              invoiceId: Value(inv.id),
              orderItemId: const Value.absent(),
              itemId: Value(m.item.id),
              itemName: Value(m.item.name),
              quantity: Value(m.qty),
              sellingPrice: Value(m.item.sellingPrice ?? 120.0),
              totalPrice: Value(m.subtotal),
              taxPercentage: const Value(5.0),
              taxAmount: Value(m.tax),
              createdDate: Value(m.iso),
            ),
          );
          directTx.add(
            PaymentTransactionsTableCompanion.insert(
              invoiceId: Value(inv.id),
              paymentModeId: Value(m.paymentModeId),
              amount: Value(m.total),
              paymentMethodName: Value(m.payMethod),
              transactionReference: Value(
                'POS${_uuid.v4().substring(0, 8).toUpperCase()}',
              ),
              paymentStatus: const Value('completed'),
              createdDate: Value(m.iso),
            ),
          );
        }
        await db.batch((b) {
          b.insertAll(db.invoiceItemsTable, directItems);
          b.insertAll(db.paymentTransactionsTable, directTx);
        });
        inserted +=
            insertedDirect.length + directItems.length + directTx.length;
      });
    }

    final existingLoyaltySet = (await db.select(db.customerLoyaltyTable).get())
        .map((l) => l.customerId)
        .toSet();
    final loyaltyRows = <CustomerLoyaltyTableCompanion>[];
    final loyaltyTxRows = <LoyaltyTransactionsTableCompanion>[];

    int custIndex = 0;
    for (final entry in customerSpendMap.entries) {
      final cid = entry.key;
      custIndex++;
      if (existingLoyaltySet.contains(cid)) continue;
      final spent = double.parse(entry.value.toStringAsFixed(2));
      final visits = customerVisitsMap[cid] ?? 1;
      final earnedPoints = (spent / 10).round();
      final redeemPoints = (earnedPoints >= 300 && custIndex % 4 == 0)
          ? 100
          : 0;
      final balance = max(0, earnedPoints - redeemPoints);
      final tier = spent >= 10000
          ? 'VIP'
          : (spent >= 5000 ? 'Gold' : (spent >= 2000 ? 'Silver' : 'Bronze'));

      loyaltyRows.add(
        CustomerLoyaltyTableCompanion.insert(
          hashId: Value(seedId(token)),
          customerId: cid,
          pointsBalance: Value(balance),
          lifetimePointsEarned: Value(earnedPoints),
          lifetimePointsRedeemed: Value(redeemPoints),
          tier: Value(tier),
          totalSpent: Value(spent),
          totalVisits: Value(visits),
          lastVisitDate: Value(customerLastVisitMap[cid]),
        ),
      );

      final recentList = customerRecentInvoices[cid] ?? const [];
      for (int rIdx = 0; rIdx < recentList.length; rIdx++) {
        final rec = recentList[rIdx];
        final pts = max(1, (rec.total / 10).round());
        loyaltyTxRows.add(
          LoyaltyTransactionsTableCompanion.insert(
            hashId: Value(seedId(token)),
            customerId: cid,
            orderId: Value(rec.orderId),
            invoiceId: Value(rec.invoiceId),
            transactionType: 'EARNED',
            points: pts,
            billAmount: Value(rec.total),
            notes: const Value('Order reward'),
            createdDate: Value(rec.dateStr),
          ),
        );
        if (redeemPoints > 0 && rIdx == 0) {
          loyaltyTxRows.add(
            LoyaltyTransactionsTableCompanion.insert(
              hashId: Value(seedId(token)),
              customerId: cid,
              orderId: Value(rec.orderId),
              invoiceId: Value(rec.invoiceId),
              transactionType: 'REDEEMED',
              points: redeemPoints,
              billAmount: Value(rec.total),
              notes: const Value('Points redemption discount'),
              createdDate: Value(rec.dateStr),
            ),
          );
        }
      }
    }

    await batchInsertInChunks(db, db.customerLoyaltyTable, loyaltyRows);
    inserted += loyaltyRows.length;
    await batchInsertInChunks(db, db.loyaltyTransactionsTable, loyaltyTxRows);
    inserted += loyaltyTxRows.length;
    return inserted;
  }
}
