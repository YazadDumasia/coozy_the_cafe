import 'dart:math';

import 'package:drift/drift.dart';

import '../database.dart';
import 'fake_report_data_seeder.dart';

/// Generates realistic seed data for newly added operational features:
/// - Daily Sold-Out Board (86'd items and individual variations)
/// - Food Waste Logs & Physical Shelf Count History
/// - Walk-In Guest Waitlist Queue (waiting, seated, cancelled, no-show)
/// - Void, Cancellation, Bill Edit & Refund Audit Logs
class FakeFeatureDataSeeder {
  const FakeFeatureDataSeeder._();

  static String seedId(String token) => FakeReportDataSeeder.seedId(token);

  /// Marks curated menu items and individual variations as sold out today so the
  /// Sold-Out Board immediately showcases both full-item and partial-variation
  /// 86'd states (aligned with out-of-stock ingredients like Biscoff & Caramel).
  static Future<int> seedSoldOutBoard(
    CoozyDatabase db,
    String token, {
    Future<void> Function()? ensureMenuItems,
  }) async {
    var menuItems = await db.select(db.menuItemsTable).get();
    if (menuItems.isEmpty && ensureMenuItems != null) {
      await ensureMenuItems();
      menuItems = await db.select(db.menuItemsTable).get();
    }
    if (menuItems.isEmpty) return 0;

    final tokenPattern = '$token%';
    final nowUtcIso = DateTime.now().toUtc().toIso8601String();

    // Reset seeded availability first so toggling/re-running stays idempotent.
    await db.transaction(() async {
      await (db.update(
        db.menuItemsTable,
      )..where((t) => t.hashId.like(tokenPattern))).write(
        MenuItemsTableCompanion(
          isTodayAvailable: const Value(true),
          modificationDate: Value(nowUtcIso),
        ),
      );
      await (db.update(
        db.menuItemVariationsTable,
      )..where((t) => t.hashId.like(tokenPattern))).write(
        MenuItemVariationsTableCompanion(
          isTodayAvailable: const Value(true),
          modificationDate: Value(nowUtcIso),
        ),
      );
    });

    final itemByName = <String, MenuItem>{
      for (final item in menuItems) item.name.toLowerCase(): item,
    };

    final allVariations = await db.select(db.menuItemVariationsTable).get();
    final variationsByItemId = <int, List<MenuItemVariation>>{};
    for (final v in allVariations) {
      if (v.menuItemId != null) {
        (variationsByItemId[v.menuItemId!] ??= []).add(v);
      }
    }

    int updatedCount = 0;

    // 1 & 2. Wrap sold-out board mutations in a single atomic transaction
    await db.transaction(() async {
      // 1. Fully sold-out items (matching 0-stock Biscoff / Caramel + bakery prep).
      const fullSoldOutNames = [
        'caramel biscoff frappe',
        'chunky biscoff hot chocolate',
        'croissant sandwich',
        'sabudana vada',
      ];

      final markedFullIds = <int>{};
      for (final targetName in fullSoldOutNames) {
        final item = itemByName[targetName];
        if (item == null) continue;
        final success = await db.menuItemsDao.setMenuItemTodayAvailability(
          menuItemId: item.id,
          isAvailable: false,
          cascadeVariations: true,
        );
        if (success) {
          markedFullIds.add(item.id);
          updatedCount += 1 + (variationsByItemId[item.id]?.length ?? 0);
        }
      }

      // Fallback if user has custom menu names and none of the defaults matched.
      if (markedFullIds.isEmpty) {
        for (final item in menuItems.take(3)) {
          final success = await db.menuItemsDao.setMenuItemTodayAvailability(
            menuItemId: item.id,
            isAvailable: false,
            cascadeVariations: true,
          );
          if (success) {
            markedFullIds.add(item.id);
            updatedCount += 1 + (variationsByItemId[item.id]?.length ?? 0);
          }
        }
      }

      // 2. Partial variation sold-out items (some sizes/flavours out, others live).
      const partialSoldOutTargets = <String, String>{
        'cold drink': 'sprite',
        'special shake': 'caramel',
        'peri-peri fries': 'large',
      };

      for (final entry in partialSoldOutTargets.entries) {
        final item = itemByName[entry.key];
        if (item == null || markedFullIds.contains(item.id)) continue;
        final vars = variationsByItemId[item.id] ?? const [];
        for (final v in vars) {
          if ((v.name ?? '').trim().toLowerCase() == entry.value) {
            final ok = await db.menuItemsDao.setVariationTodayAvailability(
              variationId: v.id,
              isAvailable: false,
            );
            if (ok) {
              updatedCount++;
            }
            break;
          }
        }
      }
    });

    return updatedCount;
  }

  /// Generates recent canonical Food Waste logs (`Waste: <Reason> - <Note>`) and
  /// Physical Shelf Count session logs (`Shelf Count: <Shift Note>`) inside
  /// `inventory_stock_adjustments` so both tabs and Recent Shelf Counts populate.
  static Future<int> seedWasteAndShelfLogs(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now, {
    Future<void> Function()? ensureInventory,
  }) async {
    var inventory = await db.select(db.inventoryTable).get();
    if (inventory.isEmpty && ensureInventory != null) {
      await ensureInventory();
      inventory = await db.select(db.inventoryTable).get();
    }
    if (inventory.isEmpty) return 0;

    final enabledItems = inventory.where((i) => i.isEnabled).toList();
    final pool = enabledItems.isNotEmpty ? enabledItems : inventory;
    final invByName = <String, InventoryItem>{
      for (final item in pool)
        if ((item.name ?? '').isNotEmpty) item.name!: item,
    };

    InventoryItem pickItem(String preferredName, int fallbackIndex) {
      return invByName[preferredName] ?? pool[fallbackIndex % pool.length];
    }

    final rows = <InventoryStockAdjustmentsTableCompanion>[];

    void addLog({
      required InventoryItem item,
      required bool isAdd,
      required double qty,
      required String reason,
      required DateTime when,
    }) {
      final anchor = (item.currentStock ?? 0.0) > 0
          ? item.currentStock!
          : (qty + 5.0);
      final double prevStock;
      final double nextStock;
      if (isAdd) {
        nextStock = double.parse(anchor.toStringAsFixed(2));
        prevStock = double.parse(max(0.0, anchor - qty).toStringAsFixed(2));
      } else {
        nextStock = double.parse(anchor.toStringAsFixed(2));
        prevStock = double.parse((anchor + qty).toStringAsFixed(2));
      }

      rows.add(
        InventoryStockAdjustmentsTableCompanion.insert(
          hashId: Value(seedId(token)),
          inventoryId: Value(item.id),
          inventoryName: Value(item.name ?? 'Ingredient'),
          adjustmentType: Value(isAdd ? 'add' : 'remove'),
          adjustedQty: Value(double.parse(qty.toStringAsFixed(2))),
          previousStock: Value(prevStock),
          newStock: Value(nextStock),
          reason: Value(reason),
          createdDate: Value(when.toIso8601String()),
        ),
      );
    }

    // 1. Today's End-of-Day Shelf Count Session (batch of 6 items)
    final todayShelfTime = now.subtract(const Duration(minutes: 45));
    final todayShelfSpecs = [
      ('Whole Milk', false, 1.5),
      ('Espresso Beans', false, 0.4),
      ('Mozzarella Cheese', true, 0.5),
      ('Pizza Base', false, 3.0),
      ('Paneer', true, 0.6),
      ('Hot Paper Cups (250ml)', false, 12.0),
    ];
    for (int i = 0; i < todayShelfSpecs.length; i++) {
      final spec = todayShelfSpecs[i];
      addLog(
        item: pickItem(spec.$1, i),
        isAdd: spec.$2,
        qty: spec.$3,
        reason: 'Shelf Count: End-of-day bar & kitchen count',
        when: todayShelfTime.subtract(Duration(seconds: i * 12)),
      );
    }

    // 2. Today's Food Waste Logs across canonical WasteReason formats
    final todayWasteSpecs = [
      (
        'Whole Milk',
        1.5,
        'Waste: Spoiled - Soured batch after chiller door left open',
        Duration(hours: 2, minutes: 20),
      ),
      (
        'Pizza Base',
        2.0,
        'Waste: Overcooked / Burned - Burned crust during lunch rush',
        Duration(hours: 4, minutes: 10),
      ),
      (
        'Fresh Tomatoes',
        1.2,
        'Waste: Quality Reject - Bruised produce separated at prep',
        Duration(hours: 5, minutes: 35),
      ),
      (
        'Espresso Beans',
        0.3,
        'Waste: Other - Dial-in calibration & barista tasting',
        Duration(hours: 7, minutes: 5),
      ),
    ];
    for (int i = 0; i < todayWasteSpecs.length; i++) {
      final spec = todayWasteSpecs[i];
      addLog(
        item: pickItem(spec.$1, i + 2),
        isAdd: false,
        qty: spec.$2,
        reason: spec.$3,
        when: now.subtract(spec.$4),
      );
    }

    // 3. Yesterday's Morning Audit Shelf Count + Waste
    final yesterdayBase = now.subtract(const Duration(days: 1));
    final yesterdayShelfSpecs = [
      ('Oat Milk', false, 1.0),
      ('Cheddar Cheese', true, 0.5),
      ('Burger Buns (Brioche)', false, 4.0),
      ('White Sugar', true, 1.0),
      ('Refined Flour (Maida)', false, 0.8),
    ];
    for (int i = 0; i < yesterdayShelfSpecs.length; i++) {
      final spec = yesterdayShelfSpecs[i];
      addLog(
        item: pickItem(spec.$1, i + 4),
        isAdd: spec.$2,
        qty: spec.$3,
        reason: 'Shelf Count: Morning opening audit',
        when: yesterdayBase.subtract(Duration(hours: 2, minutes: i * 2)),
      );
    }

    final yesterdayWasteSpecs = [
      (
        'Cream Cheese',
        0.5,
        'Waste: Expired - Past best-before date on cold shelf check',
        Duration(days: 1, hours: 3),
      ),
      (
        'Olive Oil (Extra Virgin)',
        0.4,
        'Waste: Dropped / Spilled - Bottle slipped at prep station',
        Duration(days: 1, hours: 6),
      ),
    ];
    for (int i = 0; i < yesterdayWasteSpecs.length; i++) {
      final spec = yesterdayWasteSpecs[i];
      addLog(
        item: pickItem(spec.$1, i + 6),
        isAdd: false,
        qty: spec.$2,
        reason: spec.$3,
        when: now.subtract(spec.$4),
      );
    }

    // 4. Historical Shelf Counts & Food Waste over past 28 days
    const historicalWasteTemplates = [
      'Waste: Spoiled - Dairy temperature fluctuation overnight',
      'Waste: Expired - Weekly cold storage expiry sweep',
      'Waste: Dropped / Spilled - Spilled during beverage rush',
      'Waste: Overcooked / Burned - Over-toasted snack batch',
      'Waste: Quality Reject - Damaged supplier packaging',
      'Waste: Other - Recipe trial & staff training batch',
    ];
    const historicalShelfNotes = [
      'Shelf Count: Weekly storeroom reconciliation',
      'Shelf Count: Weekend prep check',
      'Shelf Count',
    ];

    for (int day = 2; day <= 28; day += 2) {
      final base = now.subtract(Duration(days: day));

      // Waste entry
      final wasteItem = pool[random.nextInt(pool.length)];
      final wasteQty = (wasteItem.purchaseUnit == 'pcs')
          ? (1 + random.nextInt(4)).toDouble()
          : double.parse((0.3 + random.nextDouble() * 1.8).toStringAsFixed(1));
      addLog(
        item: wasteItem,
        isAdd: false,
        qty: wasteQty,
        reason: historicalWasteTemplates[day % historicalWasteTemplates.length],
        when: base.subtract(Duration(hours: 1 + random.nextInt(6))),
      );

      // Periodic shelf count every 4 days (2–3 items per session)
      if (day % 4 == 0) {
        final sessionNote =
            historicalShelfNotes[(day ~/ 4) % historicalShelfNotes.length];
        for (int s = 0; s < 3; s++) {
          final shelfItem = pool[(day + s * 3) % pool.length];
          final isAdd = (day + s).isEven;
          final delta = (shelfItem.purchaseUnit == 'pcs')
              ? (2 + random.nextInt(6)).toDouble()
              : double.parse(
                  (0.4 + random.nextDouble() * 1.4).toStringAsFixed(1),
                );
          addLog(
            item: shelfItem,
            isAdd: isAdd,
            qty: delta,
            reason: sessionNote,
            when: base.subtract(Duration(hours: 2, minutes: s * 3)),
          );
        }
      }
    }

    await db.batch((b) {
      b.insertAll(db.inventoryStockAdjustmentsTable, rows);
    });
    return rows.length;
  }

  /// Generates 24 realistic Walk-In Waitlist entries across active waiting
  /// guests (including >=20m long-wait alerts), seated guests linked to real
  /// dining tables, and cancelled/no-show history records.
  static Future<int> seedWalkInWaitlist(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now, {
    Future<void> Function()? ensureTables,
  }) async {
    var tables = await db.select(db.tableInfoTable).get();
    if (tables.isEmpty && ensureTables != null) {
      await ensureTables();
      tables = await db.select(db.tableInfoTable).get();
    }

    final rows = <WalkInWaitlistTableCompanion>[];

    const waitingSpecs = [
      (
        name: 'Kabir Malhotra',
        size: 4,
        phone: '+91 9820145112',
        pref: 'window',
        notes: 'Window table if possible, birthday dessert later',
        waitMins: 28,
      ),
      (
        name: 'Neha Kulkarni',
        size: 2,
        phone: '+91 9876501234',
        pref: 'outdoor',
        notes: 'Prefers patio seating',
        waitMins: 22,
      ),
      (
        name: 'Siddharth Joshi',
        size: 6,
        phone: '+91 9765432109',
        pref: 'indoor',
        notes: 'High chair needed for toddler',
        waitMins: 17,
      ),
      (
        name: 'Megha Patel',
        size: 3,
        phone: '+91 9890123456',
        pref: 'quiet',
        notes: 'Work catch-up, prefers quiet corner',
        waitMins: 13,
      ),
      (
        name: 'Devansh Verma',
        size: 2,
        phone: null,
        pref: 'any',
        notes: 'Waiting near espresso bar',
        waitMins: 9,
      ),
      (
        name: 'Riya Deshmukh',
        size: 5,
        phone: '+91 9922334455',
        pref: 'indoor',
        notes: null,
        waitMins: 6,
      ),
      (
        name: 'Anirudh Nair',
        size: 2,
        phone: '+91 9811223344',
        pref: 'window',
        notes: 'First available 2-top',
        waitMins: 4,
      ),
      (
        name: 'Tanya Kapoor',
        size: 1,
        phone: null,
        pref: 'quiet',
        notes: 'Needs power outlet for laptop',
        waitMins: 2,
      ),
    ];

    for (final spec in waitingSpecs) {
      final joined = now.subtract(Duration(minutes: spec.waitMins)).toUtc();
      rows.add(
        WalkInWaitlistTableCompanion.insert(
          hashId: Value(seedId(token)),
          guestName: spec.name,
          partySize: Value(spec.size),
          phoneNumber: spec.phone != null
              ? Value(spec.phone)
              : const Value.absent(),
          seatingPreference: Value(spec.pref),
          notes: spec.notes != null ? Value(spec.notes) : const Value.absent(),
          status: const Value('waiting'),
          joinedAt: Value(joined.toIso8601String()),
          modificationDate: Value(joined.toIso8601String()),
          isDirty: const Value(true),
        ),
      );
    }

    const seatedGuests = [
      (
        name: 'Arjun Deshpande',
        size: 4,
        phone: '+91 9823445566',
        pref: 'window',
        notes: 'Seated promptly on arrival',
        joinedAgoMins: 55,
        waitMins: 11,
      ),
      (
        name: 'Simran Kaur',
        size: 2,
        phone: '+91 9834556677',
        pref: 'outdoor',
        notes: null,
        joinedAgoMins: 90,
        waitMins: 8,
      ),
      (
        name: 'Pranav Gokhale',
        size: 6,
        phone: '+91 9845667788',
        pref: 'indoor',
        notes: 'Family lunch meetup',
        joinedAgoMins: 135,
        waitMins: 18,
      ),
      (
        name: 'Ishita Banerjee',
        size: 3,
        phone: '+91 9856778899',
        pref: 'any',
        notes: null,
        joinedAgoMins: 185,
        waitMins: 10,
      ),
      (
        name: 'Vivek Shetty',
        size: 2,
        phone: '+91 9867889900',
        pref: 'quiet',
        notes: 'Quiet booth requested',
        joinedAgoMins: 240,
        waitMins: 14,
      ),
      (
        name: 'Aarti Chawla',
        size: 4,
        phone: '+91 9878990011',
        pref: 'window',
        notes: null,
        joinedAgoMins: 320,
        waitMins: 9,
      ),
      (
        name: 'Rohan Salvi',
        size: 5,
        phone: null,
        pref: 'indoor',
        notes: 'Weekend brunch group',
        joinedAgoMins: 1440 + 60,
        waitMins: 16,
      ),
      (
        name: 'Pallavi Menon',
        size: 2,
        phone: '+91 9890112233',
        pref: 'outdoor',
        notes: null,
        joinedAgoMins: 1440 + 150,
        waitMins: 7,
      ),
      (
        name: 'Nikhil Rao',
        size: 4,
        phone: '+91 9911223344',
        pref: 'any',
        notes: 'Coffee & snacks',
        joinedAgoMins: 1440 + 240,
        waitMins: 12,
      ),
      (
        name: 'Shruti Tiwari',
        size: 3,
        phone: '+91 9922334466',
        pref: 'window',
        notes: null,
        joinedAgoMins: 1440 + 360,
        waitMins: 15,
      ),
    ];

    for (int i = 0; i < seatedGuests.length; i++) {
      final spec = seatedGuests[i];
      final table = tables.isNotEmpty ? tables[i % tables.length] : null;
      final joined = now
          .subtract(Duration(minutes: spec.joinedAgoMins))
          .toUtc();
      final seated = joined.add(Duration(minutes: spec.waitMins));

      final isActiveSeated = i < min(2, tables.length);
      rows.add(
        WalkInWaitlistTableCompanion.insert(
          hashId: Value(seedId(token)),
          guestName: spec.name,
          partySize: Value(spec.size),
          phoneNumber: spec.phone != null
              ? Value(spec.phone)
              : const Value.absent(),
          seatingPreference: Value(spec.pref),
          notes: spec.notes != null ? Value(spec.notes) : const Value.absent(),
          status: Value(isActiveSeated ? 'seated' : 'completed'),
          assignedTableId: table != null
              ? Value(table.id)
              : const Value.absent(),
          assignedTableName: table != null
              ? Value(table.tableLabel ?? 'Table ${table.tableNo ?? table.id}')
              : const Value.absent(),
          joinedAt: Value(joined.toIso8601String()),
          seatedAt: Value(seated.toIso8601String()),
          modificationDate: Value(seated.toIso8601String()),
          isDirty: const Value(true),
        ),
      );
    }

    const pastGuests = [
      (
        name: 'Harshvardhan Kale',
        size: 4,
        phone: '+91 9812340099',
        pref: 'outdoor',
        status: 'cancelled',
        notes: 'Left early due to parking delay',
        joinedAgoMins: 110,
        endedAfterMins: 12,
      ),
      (
        name: 'Divya Subramaniam',
        size: 2,
        phone: '+91 9823450088',
        pref: 'window',
        status: 'no_show',
        notes: 'Called twice at counter, no answer',
        joinedAgoMins: 170,
        endedAfterMins: 22,
      ),
      (
        name: 'Saurabh Agrawal',
        size: 5,
        phone: '+91 9834560077',
        pref: 'any',
        status: 'cancelled',
        notes: 'Party merged with another table',
        joinedAgoMins: 260,
        endedAfterMins: 8,
      ),
      (
        name: 'Komal Bhat',
        size: 2,
        phone: null,
        pref: 'quiet',
        status: 'cancelled',
        notes: 'Switched to takeaway order',
        joinedAgoMins: 1440 + 120,
        endedAfterMins: 10,
      ),
      (
        name: 'Manav Chopra',
        size: 3,
        phone: '+91 9845670066',
        pref: 'indoor',
        status: 'no_show',
        notes: 'Table held for 15 mins before release',
        joinedAgoMins: 1440 + 210,
        endedAfterMins: 19,
      ),
      (
        name: 'Pooja Nambiar',
        size: 6,
        phone: '+91 9856780055',
        pref: 'outdoor',
        status: 'cancelled',
        notes: 'Group decided to return tomorrow',
        joinedAgoMins: 2880 + 90,
        endedAfterMins: 14,
      ),
    ];

    for (final spec in pastGuests) {
      final joined = now
          .subtract(Duration(minutes: spec.joinedAgoMins))
          .toUtc();
      final mod = joined.add(Duration(minutes: spec.endedAfterMins));
      rows.add(
        WalkInWaitlistTableCompanion.insert(
          hashId: Value(seedId(token)),
          guestName: spec.name,
          partySize: Value(spec.size),
          phoneNumber: spec.phone != null
              ? Value(spec.phone)
              : const Value.absent(),
          seatingPreference: Value(spec.pref),
          notes: Value(spec.notes),
          status: Value(spec.status),
          joinedAt: Value(joined.toIso8601String()),
          modificationDate: Value(mod.toIso8601String()),
          isDirty: const Value(true),
        ),
      );
    }

    await db.batch((b) {
      b.insertAll(db.walkInWaitlistTable, rows);
    });
    return rows.length;
  }

  /// Generates 32 realistic Void, Cancel, Bill Edit & Refund audit records in
  /// `void_refund_logs` covering all 5 `VoidRefundEventType`s across Today,
  /// Yesterday, Last 7 Days, and Last 30 Days.
  static Future<int> seedVoidRefundLogs(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now,
  ) async {
    final ordersFuture =
        (db.select(db.ordersTable)
              ..orderBy([(t) => OrderingTerm.desc(t.id)])
              ..limit(60))
            .get();
    final invoicesFuture =
        (db.select(db.invoicesTable)
              ..orderBy([(t) => OrderingTerm.desc(t.id)])
              ..limit(50))
            .get();
    final tablesFuture = db.select(db.tableInfoTable).get();
    final employeesFuture = db.select(db.employeesTable).get();
    final menuItemsFuture = db.select(db.menuItemsTable).get();

    final orders = await ordersFuture;
    final canceledOrders = orders
        .where((o) => o.isCanceled == true || o.status == 'cancelled')
        .toList();
    final invoices = await invoicesFuture;
    final tables = await tablesFuture;
    final employees = await employeesFuture;
    final menuItems = await menuItemsFuture;

    const fallbackItems = [
      ('Caramel Biscoff Frappe', 170.0),
      ('Tandoori Paneer Pizza', 200.0),
      ('Cappuccino', 150.0),
      ('Veg Burger', 80.0),
      ('Peri-Peri Fries', 135.0),
      ('4 Cheese Pasta', 200.0),
      ('Spicy Ramen with Cheese', 170.0),
      ('Nutella Brownie Shake', 200.0),
      ('Croissant Sandwich', 200.0),
      ('Margherita Pizza', 150.0),
    ];
    const fallbackTables = [
      'Window View - T1',
      'Cozy Corner - T3',
      'Garden View - T5',
      'Main Hall - T7',
      'Patio - T9',
      'Family Booth - T11',
    ];
    const fallbackStaff = [
      'Rajesh Pawar (Manager)',
      'Priya Lokhande (Cashier)',
      'Nitin More (Senior Waiter)',
      'Sunita Kulkarni (Assistant Manager)',
      'Mahesh Shinde (Head Chef)',
    ];

    String pickTable(int idx) {
      if (tables.isNotEmpty) {
        final t = tables[idx % tables.length];
        return t.tableLabel ?? 'Table ${t.tableNo ?? t.id}';
      }
      return fallbackTables[idx % fallbackTables.length];
    }

    String pickStaff(int idx) {
      if (employees.isNotEmpty) {
        final e = employees[idx % employees.length];
        final pos = e.position != null && e.position!.isNotEmpty
            ? ' (${e.position})'
            : '';
        return '${e.name ?? 'Staff'}$pos';
      }
      return fallbackStaff[idx % fallbackStaff.length];
    }

    ({String name, double price}) pickMenuItem(int idx) {
      if (menuItems.isNotEmpty) {
        final m = menuItems[idx % menuItems.length];
        return (name: m.name, price: m.sellingPrice ?? 150.0);
      }
      final f = fallbackItems[idx % fallbackItems.length];
      return (name: f.$1, price: f.$2);
    }

    final specs =
        <
          ({
            String eventType,
            String refType,
            String reasonCode,
            String reasonLabel,
            String? notes,
            Duration age,
            int qty,
          })
        >[
          // Today (8 events across all 5 types)
          (
            eventType: 'item_void',
            refType: 'order_item',
            reasonCode: 'wrong_item_tapped',
            reasonLabel: 'Wrong item tapped',
            notes: 'Waiter tapped Caramel Coffee instead of Cappuccino',
            age: const Duration(minutes: 25),
            qty: 1,
          ),
          (
            eventType: 'item_void',
            refType: 'order_item',
            reasonCode: 'out_of_stock',
            reasonLabel: 'Item out of stock',
            notes: 'Biscoff spread finished before prep',
            age: const Duration(hours: 1, minutes: 20),
            qty: 2,
          ),
          (
            eventType: 'order_cancel',
            refType: 'order',
            reasonCode: 'too_long_wait',
            reasonLabel: 'Too long wait',
            notes: 'Guest had a train to catch, cancelled dine-in KOT',
            age: const Duration(hours: 2, minutes: 10),
            qty: 3,
          ),
          (
            eventType: 'refund',
            refType: 'invoice',
            reasonCode: 'quality_issue',
            reasonLabel: 'Quality issue',
            notes: 'Cold pasta served, refunded item share via UPI',
            age: const Duration(hours: 3, minutes: 40),
            qty: 1,
          ),
          (
            eventType: 'invoice_edit',
            refType: 'invoice',
            reasonCode: 'pricing_correction',
            reasonLabel: 'Price / billing correction',
            notes: 'Applied missed 15% combo bundle discount',
            age: const Duration(hours: 4, minutes: 50),
            qty: 2,
          ),
          (
            eventType: 'invoice_void',
            refType: 'invoice',
            reasonCode: 'wrong_item_tapped',
            reasonLabel: 'Wrong item tapped',
            notes: 'Duplicate invoice generated at POS counter',
            age: const Duration(hours: 6, minutes: 15),
            qty: 4,
          ),
          (
            eventType: 'item_void',
            refType: 'order_item',
            reasonCode: 'customer_changed_mind',
            reasonLabel: 'Customer changed mind',
            notes: 'Guest switched fries to nachos before frying',
            age: const Duration(hours: 7, minutes: 30),
            qty: 1,
          ),
          (
            eventType: 'refund',
            refType: 'invoice',
            reasonCode: 'customer_changed_mind',
            reasonLabel: 'Customer changed mind',
            notes: 'Partial cash refund for unopened bottled water',
            age: const Duration(hours: 8, minutes: 45),
            qty: 2,
          ),
          // Yesterday (6 events)
          (
            eventType: 'item_void',
            refType: 'order_item',
            reasonCode: 'kitchen_mistake',
            reasonLabel: 'Kitchen / prep mistake',
            notes: 'Prepared with garlic despite Jain instruction',
            age: const Duration(days: 1, hours: 1),
            qty: 1,
          ),
          (
            eventType: 'order_cancel',
            refType: 'order',
            reasonCode: 'customer_changed_mind',
            reasonLabel: 'Customer changed mind',
            notes: 'Takeaway guest cancelled before kitchen started',
            age: const Duration(days: 1, hours: 2),
            qty: 2,
          ),
          (
            eventType: 'refund',
            refType: 'invoice',
            reasonCode: 'too_long_wait',
            reasonLabel: 'Too long wait',
            notes: '25-min peak hour delay — refunded beverage portion',
            age: const Duration(days: 1, hours: 4),
            qty: 1,
          ),
          (
            eventType: 'invoice_edit',
            refType: 'invoice',
            reasonCode: 'customer_changed_mind',
            reasonLabel: 'Customer changed mind',
            notes: 'Removed extra cheese add-on after bill review',
            age: const Duration(days: 1, hours: 5),
            qty: 1,
          ),
          (
            eventType: 'item_void',
            refType: 'order_item',
            reasonCode: 'wrong_item_tapped',
            reasonLabel: 'Wrong item tapped',
            notes: null,
            age: const Duration(days: 1, hours: 7),
            qty: 1,
          ),
          (
            eventType: 'invoice_void',
            refType: 'invoice',
            reasonCode: 'pricing_correction',
            reasonLabel: 'Price / billing correction',
            notes: 'Re-billed with GST corporate invoice details',
            age: const Duration(days: 1, hours: 8),
            qty: 3,
          ),
        ];

    // Add 18 more historical records across Days 2–28
    const historicalSpecs = [
      (
        'item_void',
        'order_item',
        'kitchen_mistake',
        'Kitchen / prep mistake',
        'Spice level too high for kids meal',
        1,
      ),
      (
        'item_void',
        'order_item',
        'out_of_stock',
        'Item out of stock',
        'Croissants sold out for afternoon slot',
        1,
      ),
      (
        'item_void',
        'order_item',
        'wrong_item_tapped',
        'Wrong item tapped',
        'Duplicate shake punched on tablet',
        1,
      ),
      (
        'item_void',
        'order_item',
        'customer_changed_mind',
        'Customer changed mind',
        null,
        2,
      ),
      (
        'item_void',
        'order_item',
        'quality_issue',
        'Quality issue',
        'Milk foam collapsed; remade and voided first cup',
        1,
      ),
      (
        'order_cancel',
        'order',
        'too_long_wait',
        'Too long wait',
        'Weekend rush cancellation',
        3,
      ),
      (
        'order_cancel',
        'order',
        'customer_changed_mind',
        'Customer changed mind',
        'Group relocated to patio and placed combined order',
        2,
      ),
      (
        'order_cancel',
        'order',
        'out_of_stock',
        'Item out of stock',
        'Main pizza base batch exhausted',
        2,
      ),
      (
        'order_cancel',
        'order',
        'other',
        'Other',
        'Test order cleared by floor manager',
        2,
      ),
      (
        'order_cancel',
        'order',
        'wrong_item_tapped',
        'Wrong item tapped',
        'Order opened on wrong table number',
        3,
      ),
      (
        'refund',
        'invoice',
        'quality_issue',
        'Quality issue',
        'Spilled delivery packaging — full item refund',
        1,
      ),
      (
        'refund',
        'invoice',
        'pricing_correction',
        'Price / billing correction',
        'Double UPI charge reversed at counter',
        2,
      ),
      (
        'refund',
        'invoice',
        'too_long_wait',
        'Too long wait',
        'Delivery delayed past 45 mins',
        2,
      ),
      (
        'invoice_void',
        'invoice',
        'customer_changed_mind',
        'Customer changed mind',
        'Split bill requested after single receipt printed',
        3,
      ),
      (
        'invoice_void',
        'invoice',
        'pricing_correction',
        'Price / billing correction',
        'Wrong customer loyalty discount applied',
        4,
      ),
      (
        'invoice_edit',
        'invoice',
        'pricing_correction',
        'Price / billing correction',
        'Adjusted takeaway packaging charge',
        2,
      ),
      (
        'invoice_edit',
        'invoice',
        'wrong_item_tapped',
        'Wrong item tapped',
        'Corrected variation size from Large to Regular',
        1,
      ),
      (
        'invoice_edit',
        'invoice',
        'other',
        'Other',
        'Updated payment tender note & tip correction',
        2,
      ),
    ];

    for (int i = 0; i < historicalSpecs.length; i++) {
      final h = historicalSpecs[i];
      specs.add((
        eventType: h.$1,
        refType: h.$2,
        reasonCode: h.$3,
        reasonLabel: h.$4,
        notes: h.$5,
        age: Duration(days: 2 + (i * 26 ~/ historicalSpecs.length), hours: 2),
        qty: h.$6,
      ));
    }

    final rows = <VoidRefundLogsTableCompanion>[];

    for (int i = 0; i < specs.length; i++) {
      final spec = specs[i];
      final createdUtc = now.subtract(spec.age).toUtc();

      int? orderId;
      int? invoiceId;
      int? referenceId;
      String? tableLabel;
      String? itemName;
      double amountAffected = 0.0;

      if (spec.eventType == 'item_void') {
        final order = orders.isNotEmpty ? orders[i % orders.length] : null;
        final menu = pickMenuItem(i);
        orderId = order?.id;
        referenceId = order?.id;
        tableLabel = order?.tableNameText ?? pickTable(i);
        itemName = menu.name;
        amountAffected = double.parse(
          (menu.price * spec.qty).toStringAsFixed(2),
        );
      } else if (spec.eventType == 'order_cancel') {
        final order = canceledOrders.isNotEmpty
            ? canceledOrders[i % canceledOrders.length]
            : (orders.isNotEmpty ? orders[(i + 5) % orders.length] : null);
        orderId = order?.id;
        referenceId = order?.id;
        tableLabel = order?.tableNameText ?? pickTable(i);
        itemName = null;
        amountAffected =
            order?.grandTotal ?? (280.0 + random.nextInt(420)).toDouble();
      } else {
        final invoice = invoices.isNotEmpty
            ? invoices[(i * 3) % invoices.length]
            : null;
        invoiceId = invoice?.id;
        orderId = invoice?.orderId;
        referenceId = invoice?.id;
        tableLabel = spec.eventType == 'invoice_edit' ? pickTable(i) : null;
        itemName = invoice != null
            ? 'Receipt #${invoice.id}'
            : 'Receipt #${1001 + i}';
        if (spec.eventType == 'invoice_edit') {
          amountAffected = double.parse(
            (40.0 + random.nextInt(140)).toStringAsFixed(2),
          );
        } else if (spec.eventType == 'refund') {
          final base =
              invoice?.netPaymentAmount ?? (160.0 + random.nextInt(320));
          amountAffected = double.parse(
            (spec.qty == 1 ? min(base, 220.0) : base * 0.5).toStringAsFixed(2),
          );
        } else {
          amountAffected =
              invoice?.netPaymentAmount ?? (380.0 + random.nextInt(480));
        }
      }

      rows.add(
        VoidRefundLogsTableCompanion.insert(
          hashId: Value(seedId(token)),
          eventType: spec.eventType,
          referenceType: spec.refType,
          referenceId: referenceId != null
              ? Value(referenceId)
              : const Value.absent(),
          orderId: orderId != null ? Value(orderId) : const Value.absent(),
          invoiceId: invoiceId != null
              ? Value(invoiceId)
              : const Value.absent(),
          tableLabel: tableLabel != null
              ? Value(tableLabel)
              : const Value.absent(),
          itemName: itemName != null ? Value(itemName) : const Value.absent(),
          quantity: Value(spec.qty),
          amountAffected: Value(amountAffected),
          reasonCode: spec.reasonCode,
          reasonLabel: spec.reasonLabel,
          customNotes: spec.notes != null
              ? Value(spec.notes)
              : const Value.absent(),
          performedBy: Value(pickStaff(i)),
          createdAt: Value(createdUtc.toIso8601String()),
          isDirty: const Value(true),
        ),
      );
    }

    await db.batch((b) {
      b.insertAll(db.voidRefundLogsTable, rows);
    });
    return rows.length;
  }
}
