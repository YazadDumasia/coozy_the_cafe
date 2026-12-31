import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart' hide Table;
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../database.dart';
import 'fake_feature_data_seeder.dart';
import 'fake_report_data_seeder.dart';

typedef FakeDataProgressCallback = void Function(
  String stageKey,
  String stageDescription,
  int currentStep,
  int totalSteps,
);

/// Key used to persist the seed-data session token in SharedPreferences.
const _kSeedTokenKey = 'coozy_seed_data_token';

class FakeDataHelper {
  /// Returns the stored seed token, or generates and stores a new one.
  /// The token is an 8-char lowercase hex string embedded as the first
  /// segment of every seed-record hashId (e.g. "a1b2c3d4-xxxx-…").
  /// This keeps hashIds looking like normal UUIDs while still allowing
  /// targeted bulk-delete without any visible "FAKE_" label.
  static Future<String> _getSeedToken() async {
    final prefs = await SharedPreferences.getInstance();
    var token = prefs.getString(_kSeedTokenKey);
    if (token == null || token.isEmpty) {
      token = _randomHex8();
      await prefs.setString(_kSeedTokenKey, token);
    }
    return token;
  }

  static String _randomHex8() {
    final rng = Random.secure();
    return List.generate(8, (_) => rng.nextInt(16).toRadixString(16)).join();
  }

  /// Generates a hashId that looks like a real UUID but has the seed token
  /// embedded as the first 8 hex chars so we can query it later.
  static String _seedId(String token) => FakeReportDataSeeder.seedId(token);

  /// Recipe names created by [_generateRecipes] (shared with count & cleanup).
  static const List<String> _seededRecipeNames = [
    'Espresso Cappuccino Blend',
    'Caramel Biscoff Frappe',
    'Tandoori Paneer Pizza',
    'Nutella Brownie Shake',
    'Spicy Ramen with Cheese',
    'Cheese Overload Loaded Fries',
    'Dal Makhani',
    'Coozy 4 Cheese Grill Sandwich',
  ];

  /// List of all supported individual dataset keys.
  static const List<String> allDatasetKeys = [
    'customers',
    'employees',
    'attendance',
    'leaves',
    'table_info',
    'categories',
    'subcategories',
    'menu_items',
    'sold_out_board',
    'combos',
    'recipes',
    'inventory',
    'purchases',
    'waste_and_shelf',
    'reservations',
    'walk_in_waitlist',
    'orders',
    'invoices',
    'void_refund_logs',
    'expenditures',
  ];

  /// Generates seed records across all modules with stage progress updates.
  static Future<int> generateFakeData(
    CoozyDatabase db, {
    FakeDataProgressCallback? onProgress,
  }) async {
    return await generateDatasetData(
      db,
      allDatasetKeys,
      onProgress: onProgress,
    );
  }

  /// Generates seed records for specific stage keys only.
  static Future<int> generateDatasetData(
    CoozyDatabase db,
    List<String> rawStageKeys, {
    FakeDataProgressCallback? onProgress,
  }) async {
    final token = await _getSeedToken();

    // Expand composite keys to individual keys if passed
    final Set<String> stageKeys = {};
    for (final k in rawStageKeys) {
      if (k == 'tables_menu') {
        stageKeys.addAll([
          'table_info',
          'categories',
          'subcategories',
          'menu_items',
          'combos',
        ]);
      } else if (k == 'attendance_leaves') {
        stageKeys.addAll(['employees', 'attendance', 'leaves']);
      } else if (k == 'inventory_purchases') {
        stageKeys.addAll(['inventory', 'purchases']);
      } else if (k == 'orders_invoices') {
        stageKeys.addAll([
          'customers',
          'table_info',
          'categories',
          'subcategories',
          'menu_items',
          'orders',
          'invoices',
        ]);
      } else {
        stageKeys.add(k);
      }
    }

    final random = Random();
    final now = DateTime.now();
    final startDate = now.subtract(const Duration(days: 547));

    int totalInserted = 0;
    int stepIndex = 0;
    final totalSteps = stageKeys.length;

    DateTime getRandomDate() {
      final diffDays = now.difference(startDate).inDays;
      final randomDays = random.nextInt(diffDays > 0 ? diffDays : 1);
      final randomMinutes = random.nextInt(1440);
      return startDate.add(Duration(days: randomDays, minutes: randomMinutes));
    }

    // 1. Customers
    if (stageKeys.contains('customers')) {
      stepIndex++;
      onProgress?.call(
        'customers',
        'Generating Customers & Contact Info...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateCustomers(
        db,
        random,
        token,
        now,
        startDate,
      );
      await Future.delayed(Duration.zero);
    }

    // 2. Employees
    if (stageKeys.contains('employees')) {
      stepIndex++;
      onProgress?.call(
        'employees',
        'Generating Staff & Employee Profiles...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateEmployees(
        db,
        random,
        token,
        now,
        startDate,
      );
      await Future.delayed(Duration.zero);
    }

    // 3. Attendance
    if (stageKeys.contains('attendance')) {
      stepIndex++;
      onProgress?.call(
        'attendance',
        'Generating Staff Attendance Logs...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateAttendance(db, random, now, startDate);
      await Future.delayed(Duration.zero);
    }

    // 4. Leaves
    if (stageKeys.contains('leaves')) {
      stepIndex++;
      onProgress?.call(
        'leaves',
        'Generating Staff Leave Applications...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateLeaves(db, random, now, startDate);
      await Future.delayed(Duration.zero);
    }

    // 5. Dining Tables
    if (stageKeys.contains('table_info')) {
      stepIndex++;
      onProgress?.call(
        'table_info',
        'Generating Dining Tables...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateDiningTables(db, token);
      await Future.delayed(Duration.zero);
    }

    // 6. Categories
    if (stageKeys.contains('categories')) {
      stepIndex++;
      onProgress?.call(
        'categories',
        'Generating Menu Categories...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateCategories(db, token, startDate);
      await Future.delayed(Duration.zero);
    }

    // 7. Subcategories
    if (stageKeys.contains('subcategories')) {
      stepIndex++;
      onProgress?.call(
        'subcategories',
        'Generating Menu Subcategories...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateSubcategories(db, token, startDate);
      await Future.delayed(Duration.zero);
    }

    // 8. Menu Items & Variations
    if (stageKeys.contains('menu_items')) {
      stepIndex++;
      onProgress?.call(
        'menu_items',
        'Generating Menu Items, Variations & Reviews...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateMenuItems(
        db,
        random,
        token,
        startDate,
        getRandomDate,
      );
      await Future.delayed(Duration.zero);
    }

    // 8b. Daily Sold-Out Board (86'd items & variations)
    if (stageKeys.contains('sold_out_board')) {
      stepIndex++;
      onProgress?.call(
        'sold_out_board',
        'Generating Sold-Out Board (86\'d Items)...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await FakeFeatureDataSeeder.seedSoldOutBoard(
        db,
        token,
        ensureMenuItems: () =>
            _generateMenuItems(db, random, token, startDate, getRandomDate),
      );
      await Future.delayed(Duration.zero);
    }

    // 9. Combos & Promotions
    if (stageKeys.contains('combos')) {
      stepIndex++;
      onProgress?.call(
        'combos',
        'Generating Combos & Promotions...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateCombos(db, random, token, startDate);
      await Future.delayed(Duration.zero);
    }

    // 10. Recipes
    if (stageKeys.contains('recipes')) {
      stepIndex++;
      onProgress?.call(
        'recipes',
        'Generating Cafe Recipes...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateRecipes(db);
      await Future.delayed(Duration.zero);
    }

    // 10. Inventory Raw Stock
    if (stageKeys.contains('inventory')) {
      stepIndex++;
      onProgress?.call(
        'inventory',
        'Generating Inventory Raw Items...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateInventory(db, random, token, startDate);
      await Future.delayed(Duration.zero);
    }

    // 11. Stock Purchases
    if (stageKeys.contains('purchases')) {
      stepIndex++;
      onProgress?.call(
        'purchases',
        'Generating Stock Purchase Records...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generatePurchases(
        db,
        random,
        token,
        now,
        startDate,
        getRandomDate,
      );
      await Future.delayed(Duration.zero);
    }

    // 11b. Food Waste Logs & Physical Shelf Counts
    if (stageKeys.contains('waste_and_shelf')) {
      stepIndex++;
      onProgress?.call(
        'waste_and_shelf',
        'Generating Food Waste & Shelf Count Logs...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await FakeFeatureDataSeeder.seedWasteAndShelfLogs(
        db,
        random,
        token,
        now,
        ensureInventory: () => _generateInventory(db, random, token, startDate),
      );
      await Future.delayed(Duration.zero);
    }

    // 12. Reservations
    if (stageKeys.contains('reservations')) {
      stepIndex++;
      onProgress?.call(
        'reservations',
        'Generating Table Reservations...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateReservations(db, random, token, now);
      await Future.delayed(Duration.zero);
    }

    // 12b. Walk-In Waitlist Queue
    if (stageKeys.contains('walk_in_waitlist')) {
      stepIndex++;
      onProgress?.call(
        'walk_in_waitlist',
        'Generating Walk-In Guest Waitlist...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await FakeFeatureDataSeeder.seedWalkInWaitlist(
        db,
        random,
        token,
        now,
        ensureTables: () => _generateDiningTables(db, token),
      );
      await Future.delayed(Duration.zero);
    }

    // 13. Orders
    if (stageKeys.contains('orders')) {
      stepIndex++;
      onProgress?.call(
        'orders',
        'Generating Customer Orders...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateOrders(
        db,
        random,
        token,
        now,
        getRandomDate,
      );
      await Future.delayed(Duration.zero);
    }

    // 14. Invoices & Payments
    if (stageKeys.contains('invoices')) {
      stepIndex++;
      onProgress?.call(
        'invoices',
        'Generating Invoices & Payment Transactions...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateInvoices(
        db,
        random,
        token,
        now,
        getRandomDate,
      );
      await Future.delayed(Duration.zero);
    }

    // 14b. Void, Cancel & Refund Audit Logs
    if (stageKeys.contains('void_refund_logs')) {
      stepIndex++;
      onProgress?.call(
        'void_refund_logs',
        'Generating Void & Refund Audit Logs...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await FakeFeatureDataSeeder.seedVoidRefundLogs(
        db,
        random,
        token,
        now,
      );
      await Future.delayed(Duration.zero);
    }

    // 15. Expenditures & Cash Flow
    if (stageKeys.contains('expenditures')) {
      stepIndex++;
      onProgress?.call(
        'expenditures',
        'Generating Expenditures & Cash Flow Records...',
        stepIndex,
        totalSteps,
      );
      totalInserted += await _generateExpenditures(
        db,
        random,
        token,
        now,
        startDate,
        getRandomDate,
      );
      await Future.delayed(Duration.zero);
    }

    return totalInserted;
  }

  // --- INDIVIDUAL GENERATOR HELPERS ---

  // Real Indian customer names for the Coozy The Cafe demo dataset
  static const List<String> _customerNames = [
    'Aarav Mehta',
    'Priya Sharma',
    'Rohan Desai',
    'Sneha Iyer',
    'Karan Patel',
    'Ananya Nair',
    'Vikram Singh',
    'Pooja Joshi',
    'Arjun Kapoor',
    'Divya Rao',
    'Rahul Bose',
    'Nisha Kulkarni',
    'Aditya Verma',
    'Kavya Reddy',
    'Suresh Pillai',
    'Meera Agarwal',
    'Manish Gupta',
    'Swati Bhatt',
    'Deepak Jain',
    'Ritika Mishra',
    'Siddharth Shah',
    'Anjali Tripathi',
    'Harish Nambiar',
    'Sonali Patil',
    'Akash Tiwari',
    'Preeti Chawla',
    'Nikhil Pandey',
    'Rukmini Das',
    'Tarun Banerjee',
    'Shweta Malhotra',
    'Gaurav Saxena',
    'Lakshmi Venkatesh',
    'Vishal Arora',
    'Pallavi Dubey',
    'Abhishek Rathi',
    'Geeta Krishnan',
    'Kunal Chopra',
    'Namrata Shetty',
    'Omkar Salvi',
    'Tanvi Ghosh',
    'Sachin Kulkarni',
    'Isha Choudhary',
    'Rohit Naik',
    'Poonam Goswami',
    'Jay Patel',
    'Ritu Menon',
    'Varun Hegde',
    'Shilpa Mukherjee',
    'Yash Deshpande',
    'Chandni Bhat',
    'Neeraj Wadhwa',
    'Amrita Pillai',
    'Devang Patel',
    'Komal Sinha',
    'Parth Shah',
    'Sarita Rana',
    'Vivek Mahajan',
    'Lata Subramaniam',
    'Tushar Acharya',
    'Mrunal Desai',
    'Chirag Thakkar',
    'Sunita Pawar',
    'Prashant Dixit',
    'Bhavna Trivedi',
    'Nilesh Rane',
    'Apoorva Kadam',
    'Girish Nair',
    'Shefali Rawat',
    'Arun Srivastava',
    'Nandini Pandey',
    'Hemant Biswas',
    'Shraddha Gaikwad',
    'Ranjeet Joshi',
    'Disha Sharma',
    'Milind Karpe',
    'Madhuri Patil',
    'Sandeep Agrawal',
    'Rashmi Sood',
    'Yogesh Kaur',
    'Supriya Wagh',
    'Ashok Tomar',
    'Vandana Bajpai',
    'Hardik Pandya',
    'Kajal Rathod',
    'Sumit Bhosale',
    'Tejal Mehta',
    'Pranav Limaye',
    'Amruta Shirke',
    'Kishore Mane',
    'Smita Londhe',
    'Shubham Khot',
    'Vrushali Godse',
    'Kapil Lokhande',
    'Ujjwala Salunkhe',
    'Santosh More',
    'Pratibha Bhosale',
    'Mangesh Chavan',
    'Radha Kale',
    'Ramesh Jadhav',
    'Sanjay Nalawade',
  ];

  static Future<int> _generateCustomers(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now,
    DateTime startDate,
  ) async {
    final list = <CustomersTableCompanion>[];
    const phonePrefixes = [
      '98',
      '99',
      '96',
      '97',
      '87',
      '88',
      '89',
      '90',
      '91',
      '70',
    ];
    final diffDays = now.difference(startDate).inDays;
    final daySpan = diffDays > 0 ? diffDays : 1;
    for (int i = 0; i < 250; i++) {
      final custName = _customerNames[i % _customerNames.length];
      final prefix = phonePrefixes[random.nextInt(phonePrefixes.length)];
      final phone = '$prefix${10000000 + random.nextInt(89999999)}';
      final created = startDate.add(
        Duration(days: random.nextInt(daySpan), minutes: random.nextInt(1440)),
      );
      list.add(
        CustomersTableCompanion.insert(
          hashId: Value(_seedId(token)),
          name: Value(custName),
          phoneNumber: Value(phone),
          isoCode: const Value('IN'),
          createdDate: Value(created.toIso8601String()),
        ),
      );
    }
    await FakeReportDataSeeder.batchInsertInChunks(db, db.customersTable, list);
    return list.length;
  }

  // Real employee names for a cafe setting
  static const List<String> _employeeNames = [
    'Rajesh Pawar',
    'Sunita Kulkarni',
    'Mahesh Shinde',
    'Rekha Bhosale',
    'Sunil Patil',
    'Geeta Jadhav',
    'Prakash Salvi',
    'Kavita Mane',
    'Santosh Kadam',
    'Priya Lokhande',
    'Nitin More',
    'Pooja Shirke',
    'Ramesh Nalawade',
    'Sujata Londhe',
    'Vijay Godse',
    'Aarti Khot',
    'Dinesh Gaikwad',
    'Rohini Limaye',
    'Umesh Bhosale',
    'Sunanda Wagh',
  ];

  static Future<int> _generateEmployees(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now,
    DateTime startDate,
  ) async {
    const positions = [
      'Manager',
      'Assistant Manager',
      'Head Chef',
      'Sous Chef',
      'Pastry Chef',
      'Senior Barista',
      'Barista',
      'Senior Waiter',
      'Junior Waiter',
      'Cashier',
      'Kitchen Helper',
      'Cleaner',
    ];

    final existingEmployees = await db.select(db.employeesTable).get();
    final usedPhones = <String>{
      for (final e in existingEmployees)
        if (e.phoneNumber != null && e.phoneNumber!.isNotEmpty) e.phoneNumber!,
    };

    final diffDays = now.difference(startDate).inDays;
    final daySpan = diffDays > 0 ? diffDays : 1;
    final list = <EmployeesTableCompanion>[];
    for (int i = 0; i < 100; i++) {
      final empName = _employeeNames[i % _employeeNames.length];
      late String phone;
      do {
        final prefix = '9${8 + random.nextInt(2)}';
        phone = '$prefix${10000000 + random.nextInt(89999999)}';
      } while (!usedPhones.add(phone));

      final pos = positions[i % positions.length];
      final joining = startDate.add(
        Duration(days: random.nextInt(daySpan), minutes: random.nextInt(1440)),
      );
      final firstPart = empName.split(' ').first.toLowerCase();
      final email = '$firstPart.${i + 1}@coozycafe.in';
      final salary = 18000.0 + random.nextInt(40000);

      list.add(
        EmployeesTableCompanion.insert(
          hashId: Value(_seedId(token)),
          name: Value(empName),
          phoneNumber: Value(phone),
          isoCode: const Value('IN'),
          position: Value(pos),
          joiningDate: Value(joining.toIso8601String()),
          startWorkingTime: const Value('09:00 AM'),
          endWorkingTime: const Value('06:00 PM'),
          workingHours: const Value('9 hours'),
          email: Value(email),
          salary: Value(salary),
          addressLine1: Value('${10 + i}, Cafe Lane'),
          addressLine2: const Value('Sector 12, Pune'),
          idProof: const Value('Aadhaar Card'),
          idProofNumber: Value('${200000000000 + i}'),
          totalLeaves: const Value(12),
          isDeleted: const Value(false),
          creationDate: Value(joining.toIso8601String()),
        ),
      );
    }
    await FakeReportDataSeeder.batchInsertInChunks(db, db.employeesTable, list);
    return list.length;
  }

  static Future<int> _generateAttendance(
    CoozyDatabase db,
    Random random,
    DateTime now,
    DateTime startDate,
  ) async {
    // Fetch employees (create sample if none exist)
    var employees = await db.select(db.employeesTable).get();
    if (employees.isEmpty) {
      await _generateEmployees(
        db,
        random,
        await _getSeedToken(),
        now,
        startDate,
      );
      employees = await db.select(db.employeesTable).get();
    }

    final attendanceCompanions = <AttendanceTableCompanion>[];
    const checkInTimes = [
      '08:45 AM',
      '09:00 AM',
      '09:15 AM',
      '09:30 AM',
      '10:00 AM',
    ];
    const checkOutTimes = [
      '05:30 PM',
      '06:00 PM',
      '06:15 PM',
      '06:30 PM',
      '07:00 PM',
    ];

    // Cover a rolling 35-day window so Today, Last 7 Days & Last 30 Days always
    // have rich attendance even on the 1st of the month.
    final todayBase = DateTime(now.year, now.month, now.day, 9, 0);
    for (int daysAgo = 0; daysAgo < 35; daysAgo++) {
      final dayIso = todayBase
          .subtract(Duration(days: daysAgo))
          .toIso8601String();
      for (final emp in employees) {
        final randType = random.nextDouble();
        final int status = randType < 0.80 ? 1 : (randType < 0.92 ? 2 : 3);
        final String checkInStr = status == 1
            ? checkInTimes[random.nextInt(checkInTimes.length)]
            : (status == 2 ? '09:00 AM' : 'N/A');
        final String checkOutStr = status == 1
            ? checkOutTimes[random.nextInt(checkOutTimes.length)]
            : (status == 2 ? '01:00 PM' : 'N/A');
        final String durationStr = status == 1
            ? '8 hours 30 mins'
            : (status == 2 ? '4 hours (Half Day)' : 'Absent / On Leave');

        attendanceCompanions.add(
          AttendanceTableCompanion.insert(
            employeeId: Value(emp.id),
            employeeName: Value(emp.name ?? 'Staff'),
            employeePosition: Value(emp.position ?? 'Staff'),
            currentStatus: Value(status),
            checkIn: Value(checkInStr),
            checkOut: Value(checkOutStr),
            employeeWorkingDurations: Value(durationStr),
            creationDate: Value(dayIso),
            isDeleted: const Value(false),
          ),
        );
      }
    }

    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.attendanceTable,
      attendanceCompanions,
    );
    return attendanceCompanions.length;
  }

  static Future<int> _generateLeaves(
    CoozyDatabase db,
    Random random,
    DateTime now,
    DateTime startDate,
  ) async {
    var employees = await db.select(db.employeesTable).get();
    if (employees.isEmpty) {
      await _generateEmployees(
        db,
        random,
        await _getSeedToken(),
        now,
        startDate,
      );
      employees = await db.select(db.employeesTable).get();
    }

    const fullDayLeaveReasons = [
      'Full Day Leave - Medical Emergency & Doctor Advice',
      'Full Day Leave - Family Function & Relative Wedding',
      'Full Day Leave - Annual Paid Vacation',
      'Full Day Leave - Personal Work & Bank Visit',
      'Full Day Leave - Sick Leave (Fever & Rest)',
    ];
    const halfDayLeaveReasons = [
      'Half Day Leave - Morning Shift (Doctor Visit)',
      'Half Day Leave - Afternoon Shift (Urgent Family Errand)',
      'Half Day Leave - Morning Shift (Personal Work)',
    ];

    final diffDays = now.difference(startDate).inDays;
    final daySpan = diffDays > 0 ? diffDays : 1;
    final leaveCompanions = <LeavesTableCompanion>[];
    for (int i = 0; i < 200; i++) {
      final emp = employees[random.nextInt(employees.length)];
      final leaveDate = startDate.add(Duration(days: random.nextInt(daySpan)));

      final isHalfDay = random.nextBool();
      final reason = isHalfDay
          ? halfDayLeaveReasons[random.nextInt(halfDayLeaveReasons.length)]
          : fullDayLeaveReasons[random.nextInt(fullDayLeaveReasons.length)];
      final endDate = isHalfDay
          ? leaveDate
          : leaveDate.add(Duration(days: 1 + random.nextInt(2)));
      final status = random.nextDouble() < 0.75 ? 1 : 2;
      final leaveIso = leaveDate.toIso8601String();

      leaveCompanions.add(
        LeavesTableCompanion.insert(
          employeeId: Value(emp.id),
          employeeName: Value(emp.name ?? 'Staff'),
          employeePosition: Value(emp.position ?? 'Staff'),
          currentStatus: Value(status),
          startDate: Value(leaveIso),
          endDate: Value(endDate.toIso8601String()),
          reason: Value(reason),
          creationDate: Value(leaveIso),
          isDeleted: const Value(false),
        ),
      );
    }

    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.leavesTable,
      leaveCompanions,
    );
    return leaveCompanions.length;
  }

  // 20 real-world cafe table names matching Coozy The Cafe floor layout
  static const List<Map<String, Object>> _diningTables = [
    {
      'label': 'Window View - T1',
      'no': 'T-01',
      'chairs': 2,
      'color': '4280391411',
    },
    {
      'label': 'Window View - T2',
      'no': 'T-02',
      'chairs': 2,
      'color': '4280391411',
    },
    {
      'label': 'Cozy Corner - T3',
      'no': 'T-03',
      'chairs': 4,
      'color': '4294198070',
    },
    {
      'label': 'Cozy Corner - T4',
      'no': 'T-04',
      'chairs': 4,
      'color': '4294198070',
    },
    {
      'label': 'Garden View - T5',
      'no': 'T-05',
      'chairs': 2,
      'color': '4282623326',
    },
    {
      'label': 'Garden View - T6',
      'no': 'T-06',
      'chairs': 2,
      'color': '4282623326',
    },
    {
      'label': 'Main Hall - T7',
      'no': 'T-07',
      'chairs': 6,
      'color': '4283215696',
    },
    {
      'label': 'Main Hall - T8',
      'no': 'T-08',
      'chairs': 6,
      'color': '4283215696',
    },
    {'label': 'Patio - T9', 'no': 'T-09', 'chairs': 4, 'color': '4291559540'},
    {'label': 'Patio - T10', 'no': 'T-10', 'chairs': 4, 'color': '4291559540'},
    {
      'label': 'Family Booth - T11',
      'no': 'T-11',
      'chairs': 8,
      'color': '4285952026',
    },
    {
      'label': 'Family Booth - T12',
      'no': 'T-12',
      'chairs': 8,
      'color': '4285952026',
    },
    {
      'label': 'High Top - T13',
      'no': 'T-13',
      'chairs': 2,
      'color': '4278217175',
    },
    {
      'label': 'High Top - T14',
      'no': 'T-14',
      'chairs': 2,
      'color': '4278217175',
    },
    {
      'label': 'Lounge Area - T15',
      'no': 'T-15',
      'chairs': 4,
      'color': '4294940672',
    },
    {
      'label': 'Lounge Area - T16',
      'no': 'T-16',
      'chairs': 4,
      'color': '4294940672',
    },
    {
      'label': 'Terrace - T17',
      'no': 'T-17',
      'chairs': 6,
      'color': '4278228616',
    },
    {
      'label': 'Terrace - T18',
      'no': 'T-18',
      'chairs': 6,
      'color': '4278228616',
    },
    {
      'label': 'VIP Suite - T19',
      'no': 'T-19',
      'chairs': 10,
      'color': '4292030255',
    },
    {
      'label': 'Outdoor - T20',
      'no': 'T-20',
      'chairs': 4,
      'color': '4281728810',
    },
  ];

  static Future<int> _generateDiningTables(
    CoozyDatabase db,
    String token,
  ) async {
    final companions = [
      for (int i = 0; i < _diningTables.length; i++)
        TableInfoTableCompanion.insert(
          hashId: Value(_seedId(token)),
          tableLabel: Value(_diningTables[i]['label'] as String),
          tableNo: Value(_diningTables[i]['no'] as String),
          colorValue: Value(_diningTables[i]['color'] as String),
          sortOrderIndex: Value(i + 1),
          nosOfChairs: Value(_diningTables[i]['chairs'] as int),
          isActive: const Value(true),
        ),
    ];
    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.tableInfoTable,
      companions,
    );
    return companions.length;
  }

  // Real Coozy The Cafe menu categories
  static const List<Map<String, Object>> _menuCategories = [
    {'name': 'Coffee', 'pos': 1},
    {'name': 'Tea & Cold Beverages', 'pos': 2},
    {'name': 'Shakes & Hot Chocolate', 'pos': 3},
    {'name': 'Burgers & Sandwiches', 'pos': 4},
    {'name': 'Fries & Sides', 'pos': 5},
    {'name': 'Pizza & Pasta', 'pos': 6},
    {'name': 'Noodles & Maggi', 'pos': 7},
    {'name': 'Rice Bowls & Mains', 'pos': 8},
  ];

  static Future<int> _generateCategories(
    CoozyDatabase db,
    String token,
    DateTime startDate,
  ) async {
    final createdIso = startDate.toIso8601String();
    final companions = [
      for (final cat in _menuCategories)
        CategoriesTableCompanion.insert(
          hashId: Value(_seedId(token)),
          name: Value(cat['name'] as String),
          isActive: const Value(true),
          position: Value(cat['pos'] as int),
          createdDate: Value(createdIso),
        ),
    ];
    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.categoriesTable,
      companions,
    );
    return companions.length;
  }

  // Real Coozy subcategories mapped to parent category names
  static const Map<String, List<String>> _subcategoryMap = {
    'Coffee': ['Hot Coffee', 'Cold Coffee & Frappes'],
    'Tea & Cold Beverages': ['Ice Teas', 'Canned & Bottled'],
    'Shakes & Hot Chocolate': ['Shakes', 'Hot Chocolate'],
    'Burgers & Sandwiches': ['Burgers', 'Sandwiches & Croissant'],
    'Fries & Sides': ['Fries', 'Nachos & Sides'],
    'Pizza & Pasta': ['Pizza', 'Pasta'],
    'Noodles & Maggi': ['Maggi', 'Ramen'],
    'Rice Bowls & Mains': ['Rice Bowls', 'Punjabi & Oats'],
  };

  static Future<int> _generateSubcategories(
    CoozyDatabase db,
    String token,
    DateTime startDate,
  ) async {
    var categories = await db.select(db.categoriesTable).get();
    if (categories.isEmpty) {
      await _generateCategories(db, token, startDate);
      categories = await db.select(db.categoriesTable).get();
    }

    final createdIso = startDate.toIso8601String();
    final companions = <SubcategoriesTableCompanion>[];
    for (final cat in categories) {
      final subs = _subcategoryMap[cat.name] ?? ['General'];
      for (int s = 0; s < subs.length; s++) {
        companions.add(
          SubcategoriesTableCompanion.insert(
            hashId: Value(_seedId(token)),
            name: Value(subs[s]),
            categoryId: Value(cat.id),
            isActive: const Value(true),
            position: Value(s + 1),
            createdDate: Value(createdIso),
          ),
        );
      }
    }
    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.subcategoriesTable,
      companions,
    );
    return companions.length;
  }

  // Real Coozy The Cafe menu items: {name, cat, sub, type, simple, sell, cost,
  // dur, durSec, qty, unit, variations:[{name, sell, cost, qty, unit, dur, durSec}]}
  static List<Map<String, dynamic>> get _menuItems => [
    // --- Coffee ---
    {
      'cat': 'Coffee',
      'sub': 'Hot Coffee',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Espresso',
      'sell': 70.0,
      'cost': 30.0,
      'dur': 2,
      'durSec': 30,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'A bold single-shot espresso brewed to perfection.',
    },
    {
      'cat': 'Coffee',
      'sub': 'Hot Coffee',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Americano',
      'sell': 80.0,
      'cost': 34.0,
      'dur': 3,
      'durSec': 30,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'Espresso diluted with hot water for a smooth, robust cup.',
    },
    {
      'cat': 'Coffee',
      'sub': 'Hot Coffee',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Flat White',
      'sell': 130.0,
      'cost': 56.0,
      'dur': 7,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'Velvety microfoam milk poured over a double ristretto.',
    },
    {
      'cat': 'Coffee',
      'sub': 'Hot Coffee',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Latte',
      'sell': 130.0,
      'cost': 56.0,
      'dur': 7,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'Smooth espresso blended with steamed milk and a light foam.',
    },
    {
      'cat': 'Coffee',
      'sub': 'Hot Coffee',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Cappuccino',
      'sell': 150.0,
      'cost': 65.0,
      'dur': 7,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'Equal parts espresso, steamed milk, and thick milk foam.',
    },
    {
      'cat': 'Coffee',
      'sub': 'Hot Coffee',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Caramel Coffee',
      'sell': 150.0,
      'cost': 65.0,
      'dur': 8,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'Rich espresso topped with steamed milk and caramel drizzle.',
    },
    {
      'cat': 'Coffee',
      'sub': 'Hot Coffee',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Vietnamese Coffee',
      'sell': 150.0,
      'cost': 65.0,
      'dur': 10,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'Drip-brewed dark roast over sweetened condensed milk.',
    },
    {
      'cat': 'Coffee',
      'sub': 'Cold Coffee & Frappes',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Cold Coffee',
      'sell': 100.0,
      'cost': 43.0,
      'dur': 7,
      'qty': '1',
      'unit': 'Glass',
      'desc': 'Blended chilled coffee with milk served over ice.',
    },
    {
      'cat': 'Coffee',
      'sub': 'Cold Coffee & Frappes',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Caramel Biscoff Frappe',
      'sell': 170.0,
      'cost': 74.0,
      'dur': 8,
      'qty': '1',
      'unit': 'Glass',
      'desc':
          'Blended iced coffee with caramel syrup and biscoff cookie crumble.',
    },
    {
      'cat': 'Coffee',
      'sub': 'Cold Coffee & Frappes',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Redbull Espresso',
      'sell': 220.0,
      'cost': 95.0,
      'dur': 2,
      'durSec': 30,
      'qty': '1',
      'unit': 'Glass',
      'desc': 'Double espresso poured over a chilled can of Redbull – the ultimate energy boost.',
    },

    // --- Tea & Cold Beverages ---
    {
      'cat': 'Tea & Cold Beverages',
      'sub': 'Ice Teas',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Lemon Ice Tea',
      'sell': 100.0,
      'cost': 42.0,
      'dur': 5,
      'qty': '1',
      'unit': 'Glass',
      'desc': 'Refreshing chilled tea with a zesty lemon twist.',
    },
    {
      'cat': 'Tea & Cold Beverages',
      'sub': 'Ice Teas',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Peach Ice Tea',
      'sell': 120.0,
      'cost': 52.0,
      'dur': 5,
      'qty': '1',
      'unit': 'Glass',
      'desc': 'Sweet iced tea infused with real peach flavour.',
    },
    {
      'cat': 'Tea & Cold Beverages',
      'sub': 'Ice Teas',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Watermelon Ice Tea',
      'sell': 120.0,
      'cost': 52.0,
      'dur': 5,
      'qty': '1',
      'unit': 'Glass',
      'desc': 'Summer-special iced tea blended with fresh watermelon.',
    },
    {
      'cat': 'Tea & Cold Beverages',
      'sub': 'Ice Teas',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Fresh Tea',
      'sell': 30.0,
      'cost': 10.0,
      'dur': 5,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'Freshly brewed hot tea made with quality tea leaves.',
    },
    {
      'cat': 'Tea & Cold Beverages',
      'sub': 'Canned & Bottled',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Cold Drink',
      'sell': 50.0,
      'cost': 30.0,
      'dur': 1,
      'durSec': 30,
      'qty': '300',
      'unit': 'Milliliter',
      'desc': 'Chilled carbonated soft drink.',
      'variations': [
        {
          'name': 'Pepsi',
          'sell': 50.0,
          'cost': 30.0,
          'qty': '300',
          'unit': 'Milliliter',
          'dur': 1,
          'durSec': 30,
        },
        {
          'name': 'Coke',
          'sell': 50.0,
          'cost': 30.0,
          'qty': '300',
          'unit': 'Milliliter',
          'dur': 1,
          'durSec': 30,
        },
        {
          'name': 'Sprite',
          'sell': 50.0,
          'cost': 30.0,
          'qty': '300',
          'unit': 'Milliliter',
          'dur': 1,
          'durSec': 30,
        },
      ],
    },
    {
      'cat': 'Tea & Cold Beverages',
      'sub': 'Canned & Bottled',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Redbull',
      'sell': 135.0,
      'cost': 90.0,
      'dur': 1,
      'durSec': 30,
      'qty': '1',
      'unit': 'Can',
    },
    {
      'cat': 'Tea & Cold Beverages',
      'sub': 'Canned & Bottled',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Tonic Water',
      'sell': 70.0,
      'cost': 45.0,
      'dur': 1,
      'durSec': 30,
      'qty': '1',
      'unit': 'Can',
    },
    {
      'cat': 'Tea & Cold Beverages',
      'sub': 'Canned & Bottled',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Bottled Water',
      'sell': 20.0,
      'cost': 10.0,
      'dur': 0,
      'durSec': 30,
      'qty': '1',
      'unit': 'Bottle',
    },

    // --- Shakes & Hot Chocolate ---
    {
      'cat': 'Shakes & Hot Chocolate',
      'sub': 'Shakes',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Chocolate Shake',
      'sell': 100.0,
      'cost': 43.0,
      'dur': 7,
      'qty': '1',
      'unit': 'Glass',
      'desc': 'Thick and creamy chocolate milkshake.',
    },
    {
      'cat': 'Shakes & Hot Chocolate',
      'sub': 'Shakes',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Special Shake',
      'sell': 120.0,
      'cost': 52.0,
      'dur': 7,
      'qty': '1',
      'unit': 'Glass',
      'desc': 'Pick your favourite: Kitkat, Oreo or Caramel shake.',
      'variations': [
        {
          'name': 'Kitkat',
          'sell': 120.0,
          'cost': 52.0,
          'qty': '1',
          'unit': 'Glass',
        },
        {
          'name': 'Oreo',
          'sell': 120.0,
          'cost': 52.0,
          'qty': '1',
          'unit': 'Glass',
        },
        {
          'name': 'Caramel',
          'sell': 120.0,
          'cost': 52.0,
          'qty': '1',
          'unit': 'Glass',
        },
      ],
    },
    {
      'cat': 'Shakes & Hot Chocolate',
      'sub': 'Shakes',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Nutella Brownie Shake',
      'sell': 200.0,
      'cost': 87.0,
      'dur': 10,
      'qty': '1',
      'unit': 'Glass',
      'desc':
          'Indulgent shake blended with Nutella and chunks of fudgy brownie.',
    },
    {
      'cat': 'Shakes & Hot Chocolate',
      'sub': 'Shakes',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Biscoff Shake',
      'sell': 200.0,
      'cost': 87.0,
      'dur': 10,
      'qty': '1',
      'unit': 'Glass',
      'desc': 'Smooth shake made with creamy Biscoff spread and milk.',
    },
    {
      'cat': 'Shakes & Hot Chocolate',
      'sub': 'Hot Chocolate',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Hot Chocolate',
      'sell': 80.0,
      'cost': 35.0,
      'dur': 8,
      'qty': '150',
      'unit': 'Milliliter',
      'desc': 'Comforting rich hot chocolate made with premium cocoa.',
      'variations': [
        {
          'name': '150 ml',
          'sell': 60.0,
          'cost': 26.0,
          'qty': '150',
          'unit': 'Milliliter',
          'dur': 6,
          'durSec': 30,
        },
        {
          'name': '300 ml',
          'sell': 100.0,
          'cost': 43.0,
          'qty': '300',
          'unit': 'Milliliter',
          'dur': 8,
        },
      ],
    },
    {
      'cat': 'Shakes & Hot Chocolate',
      'sub': 'Hot Chocolate',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Belgian Dark Chocolate',
      'sell': 120.0,
      'cost': 52.0,
      'dur': 8,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'Intense dark hot chocolate made with authentic Belgian cacao.',
    },
    {
      'cat': 'Shakes & Hot Chocolate',
      'sub': 'Hot Chocolate',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Chunky Biscoff Hot Chocolate',
      'sell': 120.0,
      'cost': 52.0,
      'dur': 8,
      'qty': '1',
      'unit': 'Cup',
      'desc': 'Hot chocolate swirled with Biscoff spread and crunchy cookie pieces.',
    },

    // --- Burgers & Sandwiches ---
    {
      'cat': 'Burgers & Sandwiches',
      'sub': 'Burgers',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Veg Burger',
      'sell': 70.0,
      'cost': 30.0,
      'dur': 12,
      'qty': '1',
      'unit': 'Piece',
      'desc': 'Classic veg patty burger available plain or with extra cheese.',
      'variations': [
        {
          'name': 'Regular',
          'sell': 60.0,
          'cost': 26.0,
          'qty': '1',
          'unit': 'Piece',
          'dur': 10,
          'durSec': 30,
        },
        {
          'name': 'With Cheese',
          'sell': 80.0,
          'cost': 35.0,
          'qty': '1',
          'unit': 'Piece',
          'dur': 12,
        },
      ],
    },
    {
      'cat': 'Burgers & Sandwiches',
      'sub': 'Burgers',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Chili Garlic Burger',
      'sell': 80.0,
      'cost': 35.0,
      'dur': 12,
      'qty': '1',
      'unit': 'Piece',
      'desc': 'Spiced burger with chili garlic sauce – a fiery favourite.',
      'variations': [
        {
          'name': 'Regular',
          'sell': 70.0,
          'cost': 30.0,
          'qty': '1',
          'unit': 'Piece',
          'dur': 10,
          'durSec': 30,
        },
        {
          'name': 'With Cheese',
          'sell': 90.0,
          'cost': 39.0,
          'qty': '1',
          'unit': 'Piece',
          'dur': 12,
        },
      ],
    },
    {
      'cat': 'Burgers & Sandwiches',
      'sub': 'Burgers',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Double Patty Burger',
      'sell': 100.0,
      'cost': 43.0,
      'dur': 15,
      'qty': '1',
      'unit': 'Piece',
      'desc': 'Double the patty, double the joy – our heartiest burger.',
      'variations': [
        {
          'name': 'Regular',
          'sell': 90.0,
          'cost': 39.0,
          'qty': '1',
          'unit': 'Piece',
          'dur': 13,
          'durSec': 30,
        },
        {
          'name': 'With Cheese',
          'sell': 110.0,
          'cost': 48.0,
          'qty': '1',
          'unit': 'Piece',
          'dur': 15,
        },
      ],
    },
    {
      'cat': 'Burgers & Sandwiches',
      'sub': 'Sandwiches & Croissant',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Bread Butter Chutney',
      'sell': 40.0,
      'cost': 15.0,
      'dur': 5,
      'qty': '1',
      'unit': 'Plate',
      'desc': 'Simple toasted bread served with butter and chutney.',
    },
    {
      'cat': 'Burgers & Sandwiches',
      'sub': 'Sandwiches & Croissant',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Coozy Veg Sandwich',
      'sell': 50.0,
      'cost': 22.0,
      'dur': 8,
      'qty': '1',
      'unit': 'Plate',
      'desc': 'Fresh garden veggie sandwich toasted to golden perfection.',
    },
    {
      'cat': 'Burgers & Sandwiches',
      'sub': 'Sandwiches & Croissant',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Cozy 4 Cheese Grill',
      'sell': 120.0,
      'cost': 52.0,
      'dur': 10,
      'qty': '1',
      'unit': 'Plate',
      'desc': 'Four-cheese grilled sandwich – oozy and irresistible.',
    },
    {
      'cat': 'Burgers & Sandwiches',
      'sub': 'Sandwiches & Croissant',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Tandoori Paneer Sandwich',
      'sell': 150.0,
      'cost': 65.0,
      'dur': 12,
      'qty': '1',
      'unit': 'Plate',
      'desc': 'Marinated paneer with tandoori spices, grilled in a sandwich.',
    },
    {
      'cat': 'Burgers & Sandwiches',
      'sub': 'Sandwiches & Croissant',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Croissant Sandwich',
      'sell': 200.0,
      'cost': 87.0,
      'dur': 10,
      'qty': '1',
      'unit': 'Piece',
      'desc': 'Buttery, flaky croissant stuffed with creamy veggie filling.',
    },

    // --- Fries & Sides ---
    {
      'cat': 'Fries & Sides',
      'sub': 'Fries',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Simply Salted Fries',
      'sell': 110.0,
      'cost': 47.0,
      'dur': 10,
      'qty': '1',
      'unit': 'Portion',
      'desc': 'Golden crispy fries seasoned with sea salt.',
      'variations': [
        {
          'name': 'Regular',
          'sell': 80.0,
          'cost': 34.0,
          'qty': '1',
          'unit': 'Portion',
          'dur': 8,
          'durSec': 30,
        },
        {
          'name': 'Large',
          'sell': 140.0,
          'cost': 60.0,
          'qty': '1',
          'unit': 'Pack',
          'dur': 11,
        },
      ],
    },
    {
      'cat': 'Fries & Sides',
      'sub': 'Fries',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Peri-Peri Fries',
      'sell': 135.0,
      'cost': 58.0,
      'dur': 10,
      'qty': '1',
      'unit': 'Portion',
      'desc': 'Hot and spicy peri-peri seasoned fries.',
      'variations': [
        {
          'name': 'Regular',
          'sell': 100.0,
          'cost': 43.0,
          'qty': '1',
          'unit': 'Portion',
          'dur': 8,
          'durSec': 30,
        },
        {
          'name': 'Large',
          'sell': 170.0,
          'cost': 73.0,
          'qty': '1',
          'unit': 'Pack',
          'dur': 11,
        },
      ],
    },
    {
      'cat': 'Fries & Sides',
      'sub': 'Fries',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Cheese Overload Loaded Fries',
      'sell': 170.0,
      'cost': 73.0,
      'dur': 12,
      'qty': '1',
      'unit': 'Portion',
      'desc': 'Fries smothered in a rich cheese sauce with jalapeno.',
    },
    {
      'cat': 'Fries & Sides',
      'sub': 'Fries',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Mexican Mess Fries',
      'sell': 170.0,
      'cost': 73.0,
      'dur': 12,
      'qty': '1',
      'unit': 'Portion',
      'desc': 'Loaded fries with salsa, sour cream and Mexican spices.',
    },
    {
      'cat': 'Fries & Sides',
      'sub': 'Nachos & Sides',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Nachos',
      'sell': 130.0,
      'cost': 56.0,
      'dur': 10,
      'qty': '1',
      'unit': 'Plate',
      'desc': 'Crispy nachos served with dips.',
      'variations': [
        {
          'name': 'Mexican Nachos',
          'sell': 130.0,
          'cost': 56.0,
          'qty': '1',
          'unit': 'Plate',
        },
        {
          'name': 'Cheese Nachos',
          'sell': 130.0,
          'cost': 56.0,
          'qty': '1',
          'unit': 'Plate',
        },
      ],
    },
    {
      'cat': 'Fries & Sides',
      'sub': 'Nachos & Sides',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Sabudana Vada',
      'sell': 80.0,
      'cost': 34.0,
      'dur': 12,
      'qty': '4',
      'unit': 'Piece',
      'desc': 'Crispy sago fritters served with green chutney.',
    },

    // --- Pizza & Pasta ---
    {
      'cat': 'Pizza & Pasta',
      'sub': 'Pizza',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Margherita Pizza',
      'sell': 150.0,
      'cost': 65.0,
      'dur': 20,
      'qty': '1',
      'unit': 'Plate',
      'desc':
          'Classic Margherita with tomato base, mozzarella and fresh basil.',
    },
    {
      'cat': 'Pizza & Pasta',
      'sub': 'Pizza',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Sweet Corn Pizza',
      'sell': 160.0,
      'cost': 70.0,
      'dur': 20,
      'qty': '1',
      'unit': 'Plate',
      'desc': 'Crispy pizza loaded with sweet corn and gooey cheese.',
    },
    {
      'cat': 'Pizza & Pasta',
      'sub': 'Pizza',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Farmhouse Pizza',
      'sell': 180.0,
      'cost': 78.0,
      'dur': 20,
      'qty': '1',
      'unit': 'Plate',
      'desc': 'Veggie-loaded pizza with capsicum, onion, tomato and olives.',
    },
    {
      'cat': 'Pizza & Pasta',
      'sub': 'Pizza',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Tandoori Paneer Pizza',
      'sell': 200.0,
      'cost': 87.0,
      'dur': 22,
      'qty': '1',
      'unit': 'Plate',
      'desc': 'Pizza topped with tandoori spiced paneer tikka and mint chutney drizzle.',
    },
    {
      'cat': 'Pizza & Pasta',
      'sub': 'Pasta',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Alfredo White Sauce Pasta',
      'sell': 180.0,
      'cost': 78.0,
      'dur': 18,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Creamy white sauce pasta with herbs and parmesan.',
      'variations': [
        {
          'name': 'Regular',
          'sell': 170.0,
          'cost': 73.0,
          'qty': '1',
          'unit': 'Bowl',
          'dur': 16,
          'durSec': 30,
        },
        {
          'name': 'With Cheese',
          'sell': 190.0,
          'cost': 82.0,
          'qty': '1',
          'unit': 'Bowl',
          'dur': 18,
        },
      ],
    },
    {
      'cat': 'Pizza & Pasta',
      'sub': 'Pasta',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Arrabbiata Red Sauce Pasta',
      'sell': 180.0,
      'cost': 78.0,
      'dur': 18,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Spicy tomato arrabbiata pasta with fresh herbs.',
      'variations': [
        {
          'name': 'Regular',
          'sell': 170.0,
          'cost': 73.0,
          'qty': '1',
          'unit': 'Bowl',
          'dur': 16,
          'durSec': 30,
        },
        {
          'name': 'With Cheese',
          'sell': 190.0,
          'cost': 82.0,
          'qty': '1',
          'unit': 'Bowl',
          'dur': 18,
        },
      ],
    },
    {
      'cat': 'Pizza & Pasta',
      'sub': 'Pasta',
      'type': 'Vegetarian',
      'simple': true,
      'name': '4 Cheese Pasta',
      'sell': 200.0,
      'cost': 87.0,
      'dur': 20,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Indulgent four-cheese pasta sauce on al dente penne.',
    },

    // --- Noodles & Maggi ---
    {
      'cat': 'Noodles & Maggi',
      'sub': 'Maggi',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Maggi Original',
      'sell': 40.0,
      'cost': 15.0,
      'dur': 8,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Nostalgic original Maggi noodles cooked with our secret masala.',
    },
    {
      'cat': 'Noodles & Maggi',
      'sub': 'Maggi',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Double Masala Maggi',
      'sell': 50.0,
      'cost': 20.0,
      'dur': 8,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Double the masala goodness in your Maggi.',
    },
    {
      'cat': 'Noodles & Maggi',
      'sub': 'Maggi',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Vegie Cheese Maggi',
      'sell': 90.0,
      'cost': 38.0,
      'dur': 10,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Veggie-loaded Maggi topped with melted cheese.',
    },
    {
      'cat': 'Noodles & Maggi',
      'sub': 'Ramen',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Spicy Ramen with Cheese',
      'sell': 170.0,
      'cost': 73.0,
      'dur': 15,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Korean-style spicy ramen broth topped with a cheesy cloud.',
    },
    {
      'cat': 'Noodles & Maggi',
      'sub': 'Ramen',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Veg Kimchi Ramen',
      'sell': 170.0,
      'cost': 73.0,
      'dur': 15,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Tangy kimchi-infused ramen with tofu and spring onions.',
    },

    // --- Rice Bowls & Mains ---
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Rice Bowls',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Steam Rice',
      'sell': 120.0,
      'cost': 52.0,
      'dur': 15,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Perfectly cooked long-grain basmati steamed rice.',
    },
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Rice Bowls',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'American Corn Fry Rice',
      'sell': 150.0,
      'cost': 65.0,
      'dur': 18,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Stir-fried rice tossed with sweet corn, peppers and soy sauce.',
    },
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Rice Bowls',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Burnt Garlic Rice',
      'sell': 200.0,
      'cost': 87.0,
      'dur': 18,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Fragrant rice wok-tossed with crispy burnt garlic and veggies.',
    },
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Rice Bowls',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Schezwan Rice',
      'sell': 200.0,
      'cost': 87.0,
      'dur': 18,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Spicy Indo-Chinese fried rice with schezwan sauce.',
    },
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Rice Bowls',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Tawa Biryani',
      'sell': 200.0,
      'cost': 87.0,
      'dur': 20,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Aromatic spiced rice layered with vegetables, cooked on a tawa.',
    },
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Punjabi & Oats',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Dal Makhani',
      'sell': 200.0,
      'cost': 87.0,
      'dur': 20,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Slow-cooked black lentils in a rich tomato-butter gravy.',
    },
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Punjabi & Oats',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Aloo Paratha',
      'sell': 90.0,
      'cost': 38.0,
      'dur': 15,
      'qty': '2',
      'unit': 'Piece',
      'desc': 'Stuffed spiced potato flatbread served with pickle and yogurt.',
      'variations': [
        {
          'name': 'With Oil',
          'sell': 80.0,
          'cost': 34.0,
          'qty': '2',
          'unit': 'Piece',
          'dur': 13,
          'durSec': 30,
        },
        {
          'name': 'With Butter',
          'sell': 100.0,
          'cost': 43.0,
          'qty': '2',
          'unit': 'Piece',
          'dur': 15,
        },
      ],
    },
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Punjabi & Oats',
      'type': 'Vegetarian',
      'simple': false,
      'name': 'Paneer Paratha',
      'sell': 110.0,
      'cost': 47.0,
      'dur': 15,
      'qty': '2',
      'unit': 'Piece',
      'desc': 'Paneer-stuffed flatbread cooked on tawa, served with chutney.',
      'variations': [
        {
          'name': 'With Oil',
          'sell': 100.0,
          'cost': 43.0,
          'qty': '2',
          'unit': 'Piece',
          'dur': 13,
          'durSec': 30,
        },
        {
          'name': 'With Butter',
          'sell': 120.0,
          'cost': 52.0,
          'qty': '2',
          'unit': 'Piece',
          'dur': 15,
        },
      ],
    },
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Punjabi & Oats',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Exotic Veggie Bowl',
      'sell': 180.0,
      'cost': 78.0,
      'dur': 20,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'A nutritious bowl of seasonal vegetables, grains and dressings.',
    },
    {
      'cat': 'Rice Bowls & Mains',
      'sub': 'Punjabi & Oats',
      'type': 'Vegetarian',
      'simple': true,
      'name': 'Coozy Special Cheese Masala Oats',
      'sell': 100.0,
      'cost': 43.0,
      'dur': 12,
      'qty': '1',
      'unit': 'Bowl',
      'desc': 'Savoury oats cooked with masala spices and topped with melted cheese.',
    },
  ];

  static Future<int> _generateMenuItems(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime startDate,
    DateTime Function() getRandomDate,
  ) async {
    var categories = await db.select(db.categoriesTable).get();
    if (categories.isEmpty) {
      await _generateCategories(db, token, startDate);
      categories = await db.select(db.categoriesTable).get();
    }

    var subcategories = await db.select(db.subcategoriesTable).get();
    if (subcategories.isEmpty) {
      await _generateSubcategories(db, token, startDate);
      subcategories = await db.select(db.subcategoriesTable).get();
    }

    final catMap = {for (final c in categories) c.name: c.id};
    final subMap = {
      for (final s in subcategories) '${s.categoryId}__${s.name}': s.id,
    };

    final createdIso = startDate.toIso8601String();
    final itemCompanions = <MenuItemsTableCompanion>[];
    final itemHashOrder = <String>[];
    final itemSpecByHash = <String, Map<String, dynamic>>{};

    for (int sortIdx = 1; sortIdx <= _menuItems.length; sortIdx++) {
      final item = _menuItems[sortIdx - 1];
      final catName = item['cat'] as String;
      final subName = item['sub'] as String;
      final catId = catMap[catName];
      final subId = subMap['${catId}__$subName'];

      final isSimple = item['simple'] as bool;
      final sell = (item['sell'] as num).toDouble();
      final cost = (item['cost'] as num).toDouble();
      final itemDur = item['dur'] as int?;
      final itemDurSec = item['durSec'] as int?;
      final itemQty = (item['qty'] as String?) ?? '1';
      final itemUnit = (item['unit'] as String?) ?? 'Portion';
      final rawDesc = (item['desc'] as String?)?.trim();
      final itemDesc = (rawDesc == null || rawDesc.isEmpty) ? null : rawDesc;
      final itemHash = _seedId(token);

      itemHashOrder.add(itemHash);
      itemSpecByHash[itemHash] = item;

      itemCompanions.add(
        MenuItemsTableCompanion.insert(
          hashId: Value(itemHash),
          name: item['name'] as String,
          description: Value(itemDesc),
          foodType: Value(item['type'] as String),
          creationDate: Value(createdIso),
          duration: Value(itemDur),
          durationSeconds: Value(itemDurSec),
          categoryId: Value(catId),
          subcategoryId: Value(subId),
          isTodayAvailable: const Value(true),
          isSimpleVariation: Value(isSimple),
          costPrice: Value(cost),
          sellingPrice: Value(sell),
          stockQuantity: const Value(150),
          quantity: Value(itemQty),
          purchaseUnit: Value(itemUnit),
          sortOrderIndex: Value(sortIdx),
        ),
      );
    }

    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.menuItemsTable,
      itemCompanions,
    );
    final seededMenuItems = await (db.select(
      db.menuItemsTable,
    )..where((t) => t.hashId.isIn(itemHashOrder))).get();

    final variationCompanions = <MenuItemVariationsTableCompanion>[];
    for (final menuItem in seededMenuItems) {
      final item = itemSpecByHash[menuItem.hashId];
      if (item == null) continue;
      final isSimple = item['simple'] as bool;
      final sell = (item['sell'] as num).toDouble();
      final cost = (item['cost'] as num).toDouble();
      final dur = item['dur'] as int?;
      final durSec = item['durSec'] as int?;
      final itemQty = (item['qty'] as String?) ?? '1';
      final itemUnit = (item['unit'] as String?) ?? 'Portion';

      if (isSimple) {
        variationCompanions.add(
          MenuItemVariationsTableCompanion.insert(
            hashId: Value(_seedId(token)),
            name: const Value(null),
            menuItemId: Value(menuItem.id),
            quantity: Value(itemQty),
            purchaseUnit: Value(itemUnit),
            isTodayAvailable: const Value(true),
            costPrice: Value(cost),
            sellingPrice: Value(sell),
            stockQuantity: const Value(150),
            sortOrderIndex: const Value(1),
            duration: Value(dur),
            durationSeconds: Value(durSec),
            creationDate: Value(createdIso),
          ),
        );
      } else {
        final variations =
            (item['variations'] as List<Map<String, dynamic>>?) ?? const [];
        for (int v = 0; v < variations.length; v++) {
          final vari = variations[v];
          variationCompanions.add(
            MenuItemVariationsTableCompanion.insert(
              hashId: Value(_seedId(token)),
              name: Value(vari['name'] as String),
              menuItemId: Value(menuItem.id),
              quantity: Value((vari['qty'] as String?) ?? itemQty),
              purchaseUnit: Value((vari['unit'] as String?) ?? itemUnit),
              isTodayAvailable: const Value(true),
              costPrice: Value((vari['cost'] as num).toDouble()),
              sellingPrice: Value((vari['sell'] as num).toDouble()),
              stockQuantity: const Value(100),
              sortOrderIndex: Value(v + 1),
              duration: Value((vari['dur'] as int?) ?? dur),
              durationSeconds: Value((vari['durSec'] as int?) ?? durSec),
              creationDate: Value(createdIso),
            ),
          );
        }
      }
    }

    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.menuItemVariationsTable,
      variationCompanions,
    );

    // Seed sample customer reviews for menu items
    final maxReviewRes = await db
        .customSelect(
          'SELECT COALESCE(MAX(id), 0) AS max_id FROM menu_item_reviews',
        )
        .getSingle();
    int nextReviewId = (maxReviewRes.read<int>('max_id')) + 1;

    final customers = await db.select(db.customersTable).get();

    const reviewSnippets = [
      (4.8, 'Rich aroma and balanced flavour, always fresh!'),
      (4.5, 'Great portion size and super quick service.'),
      (5.0, 'Absolute cafe favourite — we order this every visit.'),
      (4.2, 'Tasty and well-presented, hits the spot.'),
      (4.7, 'Consistent quality and worth every rupee.'),
    ];

    final reviewCompanions = <MenuItemReviewsTableCompanion>[];
    for (int i = 0; i < seededMenuItems.length; i++) {
      final menuItem = seededMenuItems[i];
      for (int r = 0; r < 2; r++) {
        final snippet = reviewSnippets[(i + r) % reviewSnippets.length];
        final customerId = customers.isNotEmpty
            ? customers[(i * 2 + r) % customers.length].id
            : null;
        reviewCompanions.add(
          MenuItemReviewsTableCompanion.insert(
            id: Value(nextReviewId++),
            itemId: Value(menuItem.id),
            customerId: customerId != null
                ? Value(customerId)
                : const Value.absent(),
            rating: Value(snippet.$1),
            reviewText: Value(snippet.$2),
            reviewDate: Value(getRandomDate()),
          ),
        );
      }
    }
    if (reviewCompanions.isNotEmpty) {
      await FakeReportDataSeeder.batchInsertInChunks(
        db,
        db.menuItemReviewsTable,
        reviewCompanions,
      );
    }

    return seededMenuItems.length +
        variationCompanions.length +
        reviewCompanions.length;
  }

  static Future<int> _generateCombos(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime startDate,
  ) async {
    final menuItems = await db.select(db.menuItemsTable).get();
    if (menuItems.isEmpty) return 0;

    final variations = await db.select(db.menuItemVariationsTable).get();

    // Map itemId to sorted list of variations
    final variationsByItemId = <int, List<MenuItemVariation>>{};
    for (final v in variations) {
      if (v.menuItemId != null) {
        variationsByItemId.putIfAbsent(v.menuItemId!, () => []).add(v);
      }
    }
    for (final list in variationsByItemId.values) {
      list.sort(
        (a, b) => (a.sortOrderIndex ?? 0).compareTo(b.sortOrderIndex ?? 0),
      );
    }

    final indexedMenuItems = [
      for (final m in menuItems) (item: m, lowerName: m.name.toLowerCase()),
    ];

    MenuItem? findItem(List<String> keywords) {
      for (final kw in keywords) {
        final lowerKw = kw.toLowerCase();
        for (final entry in indexedMenuItems) {
          if (entry.lowerName.contains(lowerKw)) {
            return entry.item;
          }
        }
      }
      return null;
    }

    // Curated combo definitions with realistic item bundles and 12-20% discounts
    final comboDefs = [
      {
        'name': 'Veg Burger + Salted Fries',
        'desc': 'Classic veg burger paired with crispy salted fries – our most loved value combo.',
        'items': [
          ['veg burger', 'burger'],
          ['salted fries', 'fries'],
        ],
        'discountPct': 0.16,
        'duration': 15,
      },
      {
        'name': '2 Veg Cheese Burger',
        'desc':
            'Two cheesy veg burgers – perfect for sharing or a hearty snack.',
        'items': [
          ['veg burger', 'burger'],
          ['chili garlic burger', 'burger'],
        ],
        'discountPct': 0.15,
        'duration': 15,
      },
      {
        'name': 'Any Sandwich + Any Burger Deal',
        'desc': 'Mix & match your favourite sandwich with any burger from our menu.',
        'items': [
          ['sandwich', 'croissant'],
          ['burger', 'veg burger'],
        ],
        'discountPct': 0.16,
        'duration': 15,
      },
      {
        'name': 'Rice Bowl (Dal Makhani + Steam Rice)',
        'desc': 'Creamy Dal Makhani served alongside fluffy steamed rice.',
        'items': [
          ['dal makhani'],
          ['steam rice', 'rice'],
        ],
        'discountPct': 0.15,
        'duration': 20,
      },
      {
        'name': 'Burnt Garlic Rice + Fries Delight',
        'desc':
            'Aromatic burnt garlic rice bundled with seasoned crispy fries.',
        'items': [
          ['burnt garlic rice', 'rice'],
          ['peri-peri fries', 'fries'],
        ],
        'discountPct': 0.17,
        'duration': 20,
      },
      {
        'name': 'Margherita Pizza + Strawberry Shake Feast',
        'desc': 'A crowd-pleasing combo: classic margherita pizza paired with sweet shake and savory sandwich.',
        'items': [
          ['margherita pizza', 'pizza'],
          ['shake', 'frappe'],
          ['sandwich'],
        ],
        'discountPct': 0.18,
        'duration': 25,
      },
      {
        'name': 'Schezwan Fry Rice + Tandoori Paneer Pizza',
        'desc': 'Indo-Chinese schezwan rice paired with our signature tandoori paneer pizza.',
        'items': [
          ['schezwan rice', 'rice'],
          ['tandoori paneer pizza', 'pizza'],
        ],
        'discountPct': 0.18,
        'duration': 25,
      },
      {
        'name': 'Italian Rice + Farmhouse Pizza',
        'desc': 'Herb-infused rice served alongside a loaded farmhouse pizza.',
        'items': [
          ['rice'],
          ['farmhouse pizza', 'pizza'],
        ],
        'discountPct': 0.18,
        'duration': 25,
      },
      {
        'name': 'Breakfast Express Combo',
        'desc': 'Freshly brewed Hot Coffee paired with a warm crispy Veg Sandwich to kickstart your day.',
        'items': [
          ['cappuccino', 'latte', 'coffee', 'espresso'],
          ['sandwich', 'croissant', 'burger'],
        ],
        'discountPct': 0.15, // 15% discount
        'duration': 15,
      },
      {
        'name': 'Cafe Chill Out Bundle',
        'desc': 'Chilled Cold Coffee served with crispy cheesy Nachos for afternoon snacking.',
        'items': [
          ['cold coffee', 'coffee'],
          ['nachos', 'fries'],
        ],
        'discountPct': 0.14, // 14% discount
        'duration': 15,
      },
      {
        'name': 'Spicy Ramen & Iced Tea Combo',
        'desc': 'Steaming hot savory Ramen noodles complemented by a chilled refreshing Ice Tea.',
        'items': [
          ['ramen', 'maggi', 'noodles'],
          ['ice tea', 'tea', 'drink'],
        ],
        'discountPct': 0.15, // 15% discount
        'duration': 20,
      },
      {
        'name': 'Paneer Delight Meal',
        'desc': 'Flavour-packed Tandoori Paneer Sandwich served with spicy Peri-Peri Fries.',
        'items': [
          ['tandoori paneer', 'paneer', 'sandwich'],
          ['peri-peri', 'fries'],
        ],
        'discountPct': 0.17, // 17% discount
        'duration': 20,
      },
    ];

    final createdIso = startDate.toIso8601String();
    final comboCompanions = <CombosTableCompanion>[];
    final comboHashOrder = <String>[];
    final bundlesByComboHash =
        <String, List<({MenuItem item, MenuItemVariation? variation})>>{};

    for (int sortIdx = 1; sortIdx <= comboDefs.length; sortIdx++) {
      final def = comboDefs[sortIdx - 1];
      final name = def['name'] as String;
      final desc = def['desc'] as String;
      final itemSlotKeywords = def['items'] as List<List<String>>;
      final discountPct = def['discountPct'] as double;
      final dur = def['duration'] as int;

      final bundledItems = <({MenuItem item, MenuItemVariation? variation})>[];
      double origTotal = 0.0;

      for (final kwList in itemSlotKeywords) {
        final item =
            findItem(kwList) ?? menuItems[random.nextInt(menuItems.length)];
        final vars = variationsByItemId[item.id] ?? [];
        final MenuItemVariation? variation = vars.isNotEmpty
            ? vars[(sortIdx - 1) % vars.length]
            : null;
        final price = variation?.sellingPrice ?? item.sellingPrice ?? 0.0;
        origTotal += price;
        bundledItems.add((item: item, variation: variation));
      }

      if (origTotal <= 0) origTotal = 150.0;
      origTotal = double.parse(origTotal.toStringAsFixed(2));

      // Calculate selling price with discount strictly between 12% and 20%
      final effectiveDiscountPct = discountPct.clamp(0.12, 0.20);
      final rawSelling = origTotal * (1.0 - effectiveDiscountPct);
      final sellingPrice = double.parse(rawSelling.toStringAsFixed(2));
      final comboHash = _seedId(token);

      comboHashOrder.add(comboHash);
      bundlesByComboHash[comboHash] = bundledItems;

      comboCompanions.add(
        CombosTableCompanion.insert(
          hashId: Value(comboHash),
          name: name,
          description: Value(desc),
          originalPrice: Value(origTotal),
          sellingPrice: Value(sellingPrice),
          duration: Value(dur),
          isActive: const Value(true),
          sortOrderIndex: Value(sortIdx),
          creationDate: Value(createdIso),
          modificationDate: Value(createdIso),
        ),
      );
    }

    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.combosTable,
      comboCompanions,
    );
    final insertedCombos = await (db.select(
      db.combosTable,
    )..where((t) => t.hashId.isIn(comboHashOrder))).get();

    final comboItemCompanions = <ComboItemsTableCompanion>[];
    for (final combo in insertedCombos) {
      final bundles = bundlesByComboHash[combo.hashId] ?? const [];
      for (final bundle in bundles) {
        comboItemCompanions.add(
          ComboItemsTableCompanion.insert(
            hashId: Value(_seedId(token)),
            comboId: combo.id,
            menuItemId: bundle.item.id,
            variationId: Value(bundle.variation?.id),
            quantity: const Value(1),
          ),
        );
      }
    }
    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.comboItemsTable,
      comboItemCompanions,
    );

    return insertedCombos.length + comboItemCompanions.length;
  }

  static Future<int> _generateRecipes(CoozyDatabase db) async {
    // Real Coozy The Cafe recipes – no prefix in the name
    final recipes = [
      {
        'original': 'Espresso Cappuccino Blend',
        'translated': 'Espresso Cappuccino Blend',
        'ingredients': 'Espresso beans, whole milk, sugar',
        'translated_ingredients': 'Espresso, Steamed Milk, Sugar',
        'cuisine': 'Italian',
        'diet': 'Vegetarian',
        'course': 'Beverage',
        'prepMins': 2,
        'cookMins': 5,
        'servings': 1,
      },
      {
        'original': 'Caramel Biscoff Frappe',
        'translated': 'Caramel Biscoff Frappe',
        'ingredients': 'Espresso, milk, ice, caramel syrup, Biscoff cookies',
        'translated_ingredients': 'Espresso, Milk, Ice, Caramel Syrup, Biscoff',
        'cuisine': 'Continental',
        'diet': 'Vegetarian',
        'course': 'Beverage',
        'prepMins': 5,
        'cookMins': 3,
        'servings': 1,
      },
      {
        'original': 'Tandoori Paneer Pizza',
        'translated': 'Tandoori Paneer Pizza',
        'ingredients': 'Pizza dough, paneer, tandoori marinade, mozzarella, capsicum, onion',
        'translated_ingredients':
            'Pizza Dough, Paneer, Tandoori Spices, Mozzarella',
        'cuisine': 'Fusion',
        'diet': 'Vegetarian',
        'course': 'Main Course',
        'prepMins': 15,
        'cookMins': 12,
        'servings': 2,
      },
      {
        'original': 'Nutella Brownie Shake',
        'translated': 'Nutella Brownie Shake',
        'ingredients': 'Milk, Nutella, brownie pieces, vanilla ice cream',
        'translated_ingredients': 'Milk, Nutella, Brownie, Ice Cream',
        'cuisine': 'Continental',
        'diet': 'Vegetarian',
        'course': 'Dessert',
        'prepMins': 5,
        'cookMins': 2,
        'servings': 1,
      },
      {
        'original': 'Spicy Ramen with Cheese',
        'translated': 'Spicy Ramen with Cheese',
        'ingredients': 'Ramen noodles, gochujang paste, vegetable broth, cheese, spring onion',
        'translated_ingredients': 'Ramen, Gochujang, Vegetable Broth, Cheese',
        'cuisine': 'Korean-Fusion',
        'diet': 'Vegetarian',
        'course': 'Main Course',
        'prepMins': 10,
        'cookMins': 15,
        'servings': 1,
      },
      {
        'original': 'Cheese Overload Loaded Fries',
        'translated': 'Cheese Overload Loaded Fries',
        'ingredients': 'Potato fries, cheddar sauce, jalapenos, herbs',
        'translated_ingredients': 'Fries, Cheddar Sauce, Jalapenos, Herbs',
        'cuisine': 'American',
        'diet': 'Vegetarian',
        'course': 'Starter',
        'prepMins': 5,
        'cookMins': 10,
        'servings': 1,
      },
      {
        'original': 'Dal Makhani',
        'translated': 'Dal Makhani',
        'ingredients': 'Black lentils, rajma, butter, cream, tomato, spices',
        'translated_ingredients':
            'Black Lentils, Rajma, Butter, Cream, Tomatoes',
        'cuisine': 'Punjabi',
        'diet': 'Vegetarian',
        'course': 'Main Course',
        'prepMins': 15,
        'cookMins': 45,
        'servings': 2,
      },
      {
        'original': 'Coozy 4 Cheese Grill Sandwich',
        'translated': 'Coozy 4 Cheese Grill Sandwich',
        'ingredients':
            'Bread, cheddar, mozzarella, gouda, cream cheese, butter',
        'translated_ingredients':
            'Bread, Cheddar, Mozzarella, Gouda, Cream Cheese',
        'cuisine': 'Continental',
        'diet': 'Vegetarian',
        'course': 'Snack',
        'prepMins': 5,
        'cookMins': 8,
        'servings': 1,
      },
    ];

    final companions = [
      for (final r in recipes)
        RecipesTableCompanion.insert(
          recipeOriginalName: Value(r['original'] as String),
          translatedRecipeName: Value(r['translated'] as String),
          recipeOriginalIngredients: Value(r['ingredients'] as String),
          recipeTranslatedIngredientList: Value(
            r['translated_ingredients'] as String,
          ),
          recipePreparationTimeInMins: Value(r['prepMins'] as int),
          recipeCookingTimeInMins: Value(r['cookMins'] as int),
          recipeTotalTimeInMins: Value(
            (r['prepMins'] as int) + (r['cookMins'] as int),
          ),
          recipeServings: Value(r['servings'] as int),
          recipeCuisine: Value(r['cuisine'] as String),
          recipeCourse: Value(r['course'] as String),
          recipeDiet: Value(r['diet'] as String),
          isBookmark: const Value(false),
        ),
    ];
    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.recipesTable,
      companions,
    );
    return companions.length;
  }

  static Future<int> _generateInventory(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime startDate,
  ) => FakeReportDataSeeder.seedInventory(db, random, token, startDate);

  static Future<int> _generatePurchases(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now,
    DateTime startDate,
    DateTime Function() getRandomDate,
  ) => FakeReportDataSeeder.seedPurchases(db, random, token, now, startDate);

  static Future<int> _generateReservations(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now,
  ) async {
    var customers = await db.select(db.customersTable).get();
    if (customers.isEmpty) {
      await _generateCustomers(
        db,
        random,
        token,
        now,
        now.subtract(const Duration(days: 100)),
      );
      customers = await db.select(db.customersTable).get();
    }

    var tables = await db.select(db.tableInfoTable).get();
    if (tables.isEmpty) {
      await _generateDiningTables(db, token);
      tables = await db.select(db.tableInfoTable).get();
    }

    var menuItems = await db.select(db.menuItemsTable).get();
    if (menuItems.isEmpty) {
      await _generateMenuItems(
        db,
        random,
        token,
        now.subtract(const Duration(days: 100)),
        () => now,
      );
      menuItems = await db.select(db.menuItemsTable).get();
    }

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

    final todayStart = DateTime(now.year, now.month, now.day);
    final createdIso = now.toIso8601String();
    final companions = <ReservationsTableCompanion>[];

    String generateRandomPreOrders() {
      if (menuItems.isEmpty || random.nextDouble() > 0.6) return '';
      final count = 1 + random.nextInt(3);
      final selected = <Map<String, dynamic>>[];
      for (int i = 0; i < count; i++) {
        final item = menuItems[random.nextInt(menuItems.length)];
        final vars = variationsByItemId[item.id] ?? const <MenuItemVariation>[];
        final MenuItemVariation? variation = vars.isNotEmpty
            ? vars[random.nextInt(vars.length)]
            : null;
        final unitLabel = [
          (variation?.quantity ?? item.quantity)?.trim() ?? '',
          (variation?.purchaseUnit ?? item.purchaseUnit)?.trim() ?? '',
        ].where((s) => s.isNotEmpty).join(' ');
        selected.add({
          'id': item.id,
          'item_name': item.name,
          if (variation != null) 'variation_id': variation.id,
          if (variation?.name != null) 'variation_name': variation!.name,
          if (unitLabel.isNotEmpty) 'unit_label': unitLabel,
          'quantity': 1 + random.nextInt(3),
          'price': variation?.sellingPrice ?? item.sellingPrice ?? 5.0,
        });
      }
      return 'PRE_ORDERED_ITEMS:${jsonEncode(selected)}';
    }

    const reservationNotes = [
      'Birthday celebration, please arrange decoration.',
      'Anniversary dinner – couple seating preferred.',
      'Business meeting, need a quiet corner table.',
      'Family outing with 2 kids – high chair required.',
      'Allergic to nuts, please inform the kitchen.',
      'Vegetarian guests only – no non-veg items.',
      'Pre-ordered items as listed below.',
      'Guest of honour is Dr. Sharma – VIP treatment.',
      'Regular customer – prefers window seat.',
      'Coming after office, might be 15 minutes late.',
    ];

    void enqueueReservation(DateTime rDate) {
      final cust = customers[random.nextInt(customers.length)];
      final table = tables[random.nextInt(tables.length)];
      final preOrdersStr = generateRandomPreOrders();
      final baseNotes =
          reservationNotes[random.nextInt(reservationNotes.length)];
      final finalNotes = preOrdersStr.isNotEmpty
          ? '$baseNotes\n$preOrdersStr'
          : baseNotes;

      companions.add(
        ReservationsTableCompanion.insert(
          hashId: Value(_seedId(token)),
          customerName: Value(cust.name ?? 'Customer'),
          phoneNumber: Value(cust.phoneNumber ?? '+91 9876543210'),
          isoCode: const Value('IN'),
          customerId: Value(cust.id),
          tableId: Value(table.id),
          tableReservedName: Value(table.tableLabel ?? 'Table 1'),
          reservationDateTime: Value(rDate.toIso8601String()),
          numberOfPeople: Value(1 + random.nextInt(8)),
          status: Value(random.nextInt(2)),
          notes: Value(finalNotes),
          creationDate: Value(createdIso),
        ),
      );
    }

    // 1. Current Reservations: 15 records for Today
    for (int r = 0; r < 15; r++) {
      enqueueReservation(
        todayStart.add(
          Duration(
            hours: 9 + random.nextInt(13),
            minutes: random.nextInt(4) * 15,
          ),
        ),
      );
    }

    // 2. Upcoming Reservations: 200 records spanning next day to 2 weeks
    for (int r = 0; r < 200; r++) {
      enqueueReservation(
        todayStart.add(
          Duration(
            days: 1 + random.nextInt(14),
            hours: 9 + random.nextInt(13),
            minutes: random.nextInt(4) * 15,
          ),
        ),
      );
    }

    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.reservationsTable,
      companions,
    );
    return companions.length;
  }

  static Future<int> _generateOrders(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now,
    DateTime Function() getRandomDate,
  ) => FakeReportDataSeeder.seedOrders(
    db,
    random,
    token,
    now,
    ensureCustomers: () => _generateCustomers(
      db,
      random,
      token,
      now,
      now.subtract(const Duration(days: 100)),
    ),
    ensureTables: () => _generateDiningTables(db, token),
    ensureMenuItems: () => _generateMenuItems(
      db,
      random,
      token,
      now.subtract(const Duration(days: 100)),
      getRandomDate,
    ),
  );

  static Future<int> _generateInvoices(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now,
    DateTime Function() getRandomDate,
  ) => FakeReportDataSeeder.seedInvoices(
    db,
    random,
    token,
    now,
    ensureOrders: () => _generateOrders(db, random, token, now, getRandomDate),
  );

  static Future<int> _generateExpenditures(
    CoozyDatabase db,
    Random random,
    String token,
    DateTime now,
    DateTime startDate,
    DateTime Function() getRandomDate,
  ) async {
    // 1. Ensure categories are available
    var categories = await db.select(db.expenditureCategoriesTable).get();
    if (categories.isEmpty) {
      // Seed categories if needed
      final defaultExpenses = [
        'Tax',
        'Fuel',
        'Food',
        'Bill',
        'Transportation',
        'Insurance',
        'Salary',
        'Rent',
        'Repairs',
        'Commissions',
        'Advertising',
        'Fee',
        'Interest',
        'Loan',
        'Supplies',
        'Transfer',
        'Contract',
        'Miscellaneous',
        'Disposable',
        'Bread',
        'Vegetables',
        'Milk',
        'Cold Drinks',
        'Sauce',
      ];
      final defaultIncomes = [
        'Profit',
        'Salary',
        'Awards',
        'Rental',
        'Sale',
        'Refund',
        'Lottery',
        'Dividend',
        'Investment',
        'Interest',
        'Commission',
        'Fee',
        'Loan',
        'Miscellaneous',
      ];
      await db.batch((batch) {
        for (final exp in defaultExpenses) {
          batch.insert(
            db.expenditureCategoriesTable,
            ExpenditureCategoriesTableCompanion.insert(
              name: exp,
              type: 'EXPENSE',
              isCustom: const Value(false),
              isEnabled: const Value(true),
            ),
          );
        }
        for (final inc in defaultIncomes) {
          batch.insert(
            db.expenditureCategoriesTable,
            ExpenditureCategoriesTableCompanion.insert(
              name: inc,
              type: 'INCOME',
              isCustom: const Value(false),
              isEnabled: const Value(true),
            ),
          );
        }
      });
      categories = await db.select(db.expenditureCategoriesTable).get();
    }

    final expenseCategories = categories
        .where((c) => c.type == 'EXPENSE')
        .toList();
    final incomeCategories = categories
        .where((c) => c.type == 'INCOME')
        .toList();
    final expCategoryByName = <String, ExpenditureCategoryTableData>{
      for (final c in expenseCategories) c.name.toLowerCase(): c,
    };
    final incCategoryByName = <String, ExpenditureCategoryTableData>{
      for (final c in incomeCategories) c.name.toLowerCase(): c,
    };
    final defaultExpCat = expenseCategories.isNotEmpty
        ? expenseCategories.first
        : null;
    final defaultIncCat = incomeCategories.isNotEmpty
        ? incomeCategories.first
        : null;

    // Fetch employee names if available for salary expenses
    final employees = await db.select(db.employeesTable).get();
    final staffNames = employees.map((e) => e.name ?? 'Staff Member').toList();

    final paymentMethods = [
      'Cash',
      'UPI',
      'Bank Transfer',
      'Credit Card',
      'Debit Card',
      'Cheque',
    ];

    final expenseParties = [
      'Fresh Farms Market',
      'Daily Dairy Supplies',
      'City Electricity Board',
      'Metro Gas Agency',
      'Green Valley Veggies',
      'Baker’s Pride Bakery',
      'CleanPro Housekeeping',
      'Commercial Property Landlord',
      'Coozy Equipment Repair',
      'Prime Packaging Solutions',
      'Quick Transport Courier',
      'Social Pulse Marketing',
      'Wholesale Spice Market',
      'CoolAir Tech Refrigeration',
      'Roasted Bean Co.',
      'Gourmet Flavors Hub',
      'City Cold Storage',
    ];

    final incomeParties = [
      'Walk-in Cafe Customers',
      'Morning Coffee Walk-ins',
      'Breakfast Rush POS',
      'Dining Hall Register',
      'Corporate Event Booking',
      'Weekend Birthday Catering',
      'Outdoor Festival Pop-up',
      'Private Terrace Rental',
      'Coffee Bean Retail Sale',
      'Special Occasion Booking',
      'Merchandise Commission',
      'Beverage Counter Sales',
      'Pastry & Dessert Shelf',
      'Private Lounge Party',
      'Creative Media Labs',
      'Horizon Tech Corp',
    ];

    final companions = <ExpendituresTableCompanion>[];

    void addRecord({
      required String type,
      required String catName,
      required double amount,
      required String party,
      required DateTime date,
      required String payMethod,
      required String note,
      String refType = 'MANUAL',
    }) {
      final isExp = type == 'EXPENSE';
      final cat = isExp
          ? (expCategoryByName[catName.toLowerCase()] ?? defaultExpCat)
          : (incCategoryByName[catName.toLowerCase()] ?? defaultIncCat);

      final isoDate = date.toIso8601String();
      companions.add(
        ExpendituresTableCompanion.insert(
          hashId: Value(_seedId(token)),
          type: type,
          categoryId: Value(cat?.id),
          categoryName: cat?.name ?? catName,
          amount: double.parse(amount.toStringAsFixed(2)),
          partyName: Value(party),
          date: isoDate,
          paymentMethod: Value(payMethod),
          notes: Value(note),
          referenceType: Value(refType),
          createdAt: Value(isoDate),
          modifiedAt: Value(isoDate),
        ),
      );
    }

    final today = DateTime(now.year, now.month, now.day);

    // =========================================================================
    // 1. BIG DATA FOR SINGLE DAY: TODAY (26 diverse transactions throughout day)
    // =========================================================================
    final todayTransactions = [
      (
        type: 'EXPENSE',
        cat: 'Milk',
        amt: 1200.0,
        party: 'Daily Dairy Supplies',
        pay: 'Cash',
        hour: 7,
        min: 0,
        note: '25 Liters Full Cream Milk & Malai',
      ),
      (
        type: 'EXPENSE',
        cat: 'Bread',
        amt: 850.0,
        party: 'Baker’s Pride Bakery',
        pay: 'UPI',
        hour: 7,
        min: 30,
        note: 'Fresh burger buns, multi-grain loaves & croissants',
      ),
      (
        type: 'EXPENSE',
        cat: 'Vegetables',
        amt: 1450.0,
        party: 'Green Valley Veggies',
        pay: 'UPI',
        hour: 8,
        min: 0,
        note: 'Fresh salad leaves, bell peppers, tomatoes & mint',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2350.0,
        party: 'Morning Coffee Walk-ins',
        pay: 'Cash',
        hour: 8,
        min: 30,
        note: 'Morning walker espresso & cappuccino counter',
      ),
      (
        type: 'EXPENSE',
        cat: 'Supplies',
        amt: 3500.0,
        party: 'Roasted Bean Co.',
        pay: 'Bank Transfer',
        hour: 9,
        min: 0,
        note: '5kg Colombian Arabica whole coffee beans',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 4100.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 9,
        min: 30,
        note: 'Omelette & breakfast sandwich combos',
      ),
      (
        type: 'EXPENSE',
        cat: 'Sauce',
        amt: 1200.0,
        party: 'Gourmet Flavors Hub',
        pay: 'UPI',
        hour: 10,
        min: 0,
        note: 'Caramel, chocolate and hazelnut syrup bottles',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 5500.0,
        party: 'Horizon Tech Corp',
        pay: 'Bank Transfer',
        hour: 10,
        min: 30,
        note: 'Private conference booth morning workspace booking',
      ),
      (
        type: 'EXPENSE',
        cat: 'Disposable',
        amt: 2450.0,
        party: 'Prime Packaging Solutions',
        pay: 'Credit Card',
        hour: 11,
        min: 0,
        note: 'Kraft paper bags, cups, wooden stirrers & boxes',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3600.0,
        party: 'Beverage Counter Sales',
        pay: 'UPI',
        hour: 11,
        min: 30,
        note: 'Iced teas, cold brews & smoothies',
      ),
      (
        type: 'EXPENSE',
        cat: 'Fuel',
        amt: 2150.0,
        party: 'Metro Gas Agency',
        pay: 'UPI',
        hour: 12,
        min: 0,
        note: 'Commercial kitchen LPG cylinder refill',
      ),
      (
        type: 'EXPENSE',
        cat: 'Repairs',
        amt: 1800.0,
        party: 'Coozy Equipment Repair',
        pay: 'Cash',
        hour: 12,
        min: 30,
        note: 'Blender motor repair & grinder calibration',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 8200.0,
        party: 'Dining Hall Register',
        pay: 'Cash',
        hour: 13,
        min: 0,
        note: 'Peak lunch pasta, pizza & rice bowls collection',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 9500.0,
        party: 'Corporate Office Lunch Catering',
        pay: 'Bank Transfer',
        hour: 13,
        min: 30,
        note: '30 Packed executive meal boxes dispatched',
      ),
      (
        type: 'EXPENSE',
        cat: 'Cold Drinks',
        amt: 1750.0,
        party: 'City Cold Storage',
        pay: 'Cash',
        hour: 14,
        min: 0,
        note: 'Canned sodas, tonic water & artisan ginger ale',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2900.0,
        party: 'Pastry & Dessert Shelf',
        pay: 'UPI',
        hour: 14,
        min: 45,
        note: 'Cheesecakes, brownies & tea cakes counter',
      ),
      (
        type: 'EXPENSE',
        cat: 'Bill',
        amt: 950.0,
        party: 'City Electricity Board',
        pay: 'UPI',
        hour: 15,
        min: 30,
        note: 'Commercial water purification filter servicing',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 4200.0,
        party: 'Creative Media Labs',
        pay: 'Bank Transfer',
        hour: 16,
        min: 15,
        note: 'Afternoon terrace video shoot reservation',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3150.0,
        party: 'Coffee Bean Retail Sale',
        pay: 'UPI',
        hour: 17,
        min: 0,
        note: 'Specialty pour-over kits & roasted bean packets',
      ),
      (
        type: 'EXPENSE',
        cat: 'Advertising',
        amt: 1500.0,
        party: 'Social Pulse Marketing',
        pay: 'Credit Card',
        hour: 17,
        min: 45,
        note: 'Targeted weekend event promo boost campaign',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6800.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 18,
        min: 30,
        note: 'Evening shakes, waffles & finger foods',
      ),
      (
        type: 'EXPENSE',
        cat: 'Salary',
        amt: 3000.0,
        party: staffNames.isNotEmpty ? staffNames.first : 'Head Barista',
        pay: 'Bank Transfer',
        hour: 19,
        min: 15,
        note: 'Weekly performance incentive payout',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 8500.0,
        party: 'Private Lounge Party',
        pay: 'UPI',
        hour: 20,
        min: 0,
        note: 'Family anniversary celebration dinner',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6400.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 20,
        min: 45,
        note: 'Late evening dinner service register',
      ),
      (
        type: 'EXPENSE',
        cat: 'Miscellaneous',
        amt: 1200.0,
        party: 'Night Shift Crew',
        pay: 'Cash',
        hour: 21,
        min: 30,
        note: 'Night staff meal & taxi transport allowance',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3950.0,
        party: 'Walk-in Cafe Customers',
        pay: 'Cash',
        hour: 22,
        min: 15,
        note: 'End of day counter balance settlement',
      ),
    ];

    for (final item in todayTransactions) {
      addRecord(
        type: item.type,
        catName: item.cat,
        amount: item.amt,
        party: item.party,
        date: today.add(Duration(hours: item.hour, minutes: item.min)),
        payMethod: item.pay,
        note: item.note,
        refType: item.cat == 'Salary' ? 'SALARY' : 'MANUAL',
      );
    }

    // =========================================================================
    // 2. MULTI-RECORD CLUSTERS FOR DIFFERENT DATES (Yesterday, Days 2..7, etc.)
    // =========================================================================
    void generateCluster(
      int dayOffset,
      List<
        ({
          String type,
          String cat,
          double amt,
          String party,
          String pay,
          int hour,
          int min,
          String note,
        })
      >
      items,
    ) {
      final baseDate = today.subtract(Duration(days: dayOffset));
      for (final item in items) {
        addRecord(
          type: item.type,
          catName: item.cat,
          amount: item.amt,
          party: item.party,
          date: baseDate.add(Duration(hours: item.hour, minutes: item.min)),
          payMethod: item.pay,
          note: item.note,
          refType: item.cat == 'Salary' ? 'SALARY' : 'MANUAL',
        );
      }
    }

    // Yesterday (dayOffset: 1) - 16 records
    generateCluster(1, [
      (
        type: 'EXPENSE',
        cat: 'Milk',
        amt: 1100.0,
        party: 'Daily Dairy Supplies',
        pay: 'Cash',
        hour: 7,
        min: 0,
        note: '22L Dairy milk & whipping cream',
      ),
      (
        type: 'EXPENSE',
        cat: 'Bread',
        amt: 780.0,
        party: 'Baker’s Pride Bakery',
        pay: 'UPI',
        hour: 7,
        min: 30,
        note: 'Sandwich bread loaves & burger buns',
      ),
      (
        type: 'EXPENSE',
        cat: 'Vegetables',
        amt: 1350.0,
        party: 'Green Valley Veggies',
        pay: 'UPI',
        hour: 8,
        min: 0,
        note: 'Tomatoes, cucumbers, bell peppers & lettuce',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2100.0,
        party: 'Walk-in Cafe Customers',
        pay: 'Cash',
        hour: 8,
        min: 45,
        note: 'Morning tea & coffee sales',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3850.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 9,
        min: 30,
        note: 'Morning breakfast orders',
      ),
      (
        type: 'EXPENSE',
        cat: 'Supplies',
        amt: 1400.0,
        party: 'CleanPro Housekeeping',
        pay: 'UPI',
        hour: 10,
        min: 15,
        note: 'Kitchen sanitizers & floor cleaning supplies',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3200.0,
        party: 'Beverage Counter Sales',
        pay: 'UPI',
        hour: 11,
        min: 0,
        note: 'Midday smoothies & iced coffees',
      ),
      (
        type: 'EXPENSE',
        cat: 'Disposable',
        amt: 1850.0,
        party: 'Prime Packaging Solutions',
        pay: 'Debit Card',
        hour: 12,
        min: 0,
        note: 'Paper containers & bag delivery',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7400.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 15,
        note: 'Lunch service dining revenue',
      ),
      (
        type: 'EXPENSE',
        cat: 'Food',
        amt: 2600.0,
        party: 'Fresh Farms Market',
        pay: 'UPI',
        hour: 14,
        min: 0,
        note: 'Chicken fillets, paneer & gourmet cheese',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 3500.0,
        party: 'Creative Media Labs',
        pay: 'Bank Transfer',
        hour: 15,
        min: 30,
        note: 'Reading lounge private session',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2650.0,
        party: 'Pastry & Dessert Shelf',
        pay: 'Cash',
        hour: 16,
        min: 30,
        note: 'Cupcakes & brownies counter',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5900.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 18,
        min: 0,
        note: 'Evening rush billing collection',
      ),
      (
        type: 'EXPENSE',
        cat: 'Salary',
        amt: 2500.0,
        party: staffNames.length > 1 ? staffNames[1] : 'Kitchen Assistant',
        pay: 'Cash',
        hour: 19,
        min: 30,
        note: 'Overtime allowance settlement',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6100.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 20,
        min: 30,
        note: 'Dinner main course bills',
      ),
      (
        type: 'EXPENSE',
        cat: 'Miscellaneous',
        amt: 850.0,
        party: 'Night Shift Crew',
        pay: 'Cash',
        hour: 22,
        min: 0,
        note: 'Night cleaning crew transport reimbursement',
      ),
    ]);

    // 2 Days Ago (dayOffset: 2) - 12 records
    generateCluster(2, [
      (
        type: 'EXPENSE',
        cat: 'Milk',
        amt: 950.0,
        party: 'Daily Dairy Supplies',
        pay: 'Cash',
        hour: 7,
        min: 15,
        note: 'Daily dairy supply batch',
      ),
      (
        type: 'EXPENSE',
        cat: 'Vegetables',
        amt: 1200.0,
        party: 'Green Valley Veggies',
        pay: 'UPI',
        hour: 8,
        min: 0,
        note: 'Daily fresh produce herbs & veggies',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 1950.0,
        party: 'Morning Coffee Walk-ins',
        pay: 'Cash',
        hour: 8,
        min: 45,
        note: 'Early morning coffee register',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3400.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 10,
        min: 0,
        note: 'Breakfast combos & pancakes',
      ),
      (
        type: 'EXPENSE',
        cat: 'Fuel',
        amt: 2100.0,
        party: 'Metro Gas Agency',
        pay: 'UPI',
        hour: 11,
        min: 30,
        note: 'Commercial kitchen LPG cylinder refill',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6800.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 0,
        note: 'Lunch time dine-in collection',
      ),
      (
        type: 'EXPENSE',
        cat: 'Repairs',
        amt: 1250.0,
        party: 'Coozy Equipment Repair',
        pay: 'Cash',
        hour: 14,
        min: 30,
        note: 'Coffee grinder burr replacement',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2800.0,
        party: 'Beverage Counter Sales',
        pay: 'UPI',
        hour: 16,
        min: 0,
        note: 'Afternoon coffee & dessert sales',
      ),
      (
        type: 'EXPENSE',
        cat: 'Advertising',
        amt: 1000.0,
        party: 'Social Pulse Marketing',
        pay: 'Credit Card',
        hour: 17,
        min: 30,
        note: 'Social media story promotions',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5200.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 18,
        min: 45,
        note: 'Evening cafe drinks & burgers',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7500.0,
        party: 'Weekend Birthday Catering',
        pay: 'Bank Transfer',
        hour: 20,
        min: 15,
        note: 'Private birthday celebration banquet',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 4800.0,
        party: 'Walk-in Cafe Customers',
        pay: 'Cash',
        hour: 21,
        min: 45,
        note: 'Dinner register closing cash',
      ),
    ]);

    // 3 Days Ago (dayOffset: 3) - 10 records
    generateCluster(3, [
      (
        type: 'EXPENSE',
        cat: 'Bread',
        amt: 820.0,
        party: 'Baker’s Pride Bakery',
        pay: 'UPI',
        hour: 7,
        min: 30,
        note: 'Sandwich loaves and baguettes',
      ),
      (
        type: 'EXPENSE',
        cat: 'Food',
        amt: 2400.0,
        party: 'Fresh Farms Market',
        pay: 'UPI',
        hour: 8,
        min: 15,
        note: 'Specialty pasta ingredients and herbs',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2200.0,
        party: 'Walk-in Cafe Customers',
        pay: 'Cash',
        hour: 9,
        min: 0,
        note: 'Morning walk-in beverage counter',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3600.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 10,
        min: 30,
        note: 'Brunch waffle & eggs platters',
      ),
      (
        type: 'EXPENSE',
        cat: 'Supplies',
        amt: 1800.0,
        party: 'Wholesale Spice Market',
        pay: 'UPI',
        hour: 12,
        min: 30,
        note: 'Cardamom, cinnamon & artisan spices',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7100.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 30,
        note: 'Lunch peak customer billing',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2400.0,
        party: 'Pastry & Dessert Shelf',
        pay: 'Cash',
        hour: 15,
        min: 45,
        note: 'Afternoon tea time pastries',
      ),
      (
        type: 'EXPENSE',
        cat: 'Salary',
        amt: 2000.0,
        party: staffNames.length > 2 ? staffNames[2] : 'Floor Waiter',
        pay: 'Cash',
        hour: 17,
        min: 30,
        note: 'Weekly stipend advance',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5800.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 0,
        note: 'Evening rush snacks & shakes',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5300.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 20,
        min: 45,
        note: 'Dinner service counter collection',
      ),
    ]);

    // 4 Days Ago (dayOffset: 4) - 8 records
    generateCluster(4, [
      (
        type: 'EXPENSE',
        cat: 'Milk',
        amt: 1050.0,
        party: 'Daily Dairy Supplies',
        pay: 'Cash',
        hour: 7,
        min: 0,
        note: 'Milk and fresh cream crate',
      ),
      (
        type: 'EXPENSE',
        cat: 'Vegetables',
        amt: 1100.0,
        party: 'Green Valley Veggies',
        pay: 'UPI',
        hour: 8,
        min: 0,
        note: 'Salad greens & root veggies',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2700.0,
        party: 'Morning Coffee Walk-ins',
        pay: 'Cash',
        hour: 9,
        min: 15,
        note: 'Morning espresso rush',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6200.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 0,
        note: 'Midday dining revenue',
      ),
      (
        type: 'EXPENSE',
        cat: 'Repairs',
        amt: 1500.0,
        party: 'CoolAir Tech Refrigeration',
        pay: 'Cash',
        hour: 14,
        min: 45,
        note: 'Under-counter chiller gas check',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 3000.0,
        party: 'Creative Media Labs',
        pay: 'Bank Transfer',
        hour: 16,
        min: 0,
        note: 'Private studio reservation',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5500.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 18,
        min: 30,
        note: 'Evening cafe footfall',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 4600.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 21,
        min: 0,
        note: 'Dinner bills settlement',
      ),
    ]);

    // 5 Days Ago (dayOffset: 5) - 8 records
    generateCluster(5, [
      (
        type: 'EXPENSE',
        cat: 'Bread',
        amt: 750.0,
        party: 'Baker’s Pride Bakery',
        pay: 'UPI',
        hour: 7,
        min: 30,
        note: 'Loaves and croissant batches',
      ),
      (
        type: 'EXPENSE',
        cat: 'Supplies',
        amt: 2100.0,
        party: 'Roasted Bean Co.',
        pay: 'Bank Transfer',
        hour: 9,
        min: 0,
        note: 'Espresso blend replenishment',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3100.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 10,
        min: 15,
        note: 'Breakfast and brunch orders',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6900.0,
        party: 'Dining Hall Register',
        pay: 'Cash',
        hour: 13,
        min: 30,
        note: 'Lunch time register sales',
      ),
      (
        type: 'EXPENSE',
        cat: 'Disposable',
        amt: 1600.0,
        party: 'Prime Packaging Solutions',
        pay: 'Debit Card',
        hour: 15,
        min: 0,
        note: 'Takeaway cup lids & carry bags',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2900.0,
        party: 'Beverage Counter Sales',
        pay: 'UPI',
        hour: 16,
        min: 45,
        note: 'Cold brew and iced tea sales',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6100.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 15,
        note: 'Evening rush customer collection',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5100.0,
        party: 'Walk-in Cafe Customers',
        pay: 'UPI',
        hour: 21,
        min: 15,
        note: 'Dinner table register',
      ),
    ]);

    // 6 Days Ago (dayOffset: 6) - 8 records
    generateCluster(6, [
      (
        type: 'EXPENSE',
        cat: 'Milk',
        amt: 980.0,
        party: 'Daily Dairy Supplies',
        pay: 'Cash',
        hour: 7,
        min: 15,
        note: '20L Milk batch',
      ),
      (
        type: 'EXPENSE',
        cat: 'Vegetables',
        amt: 1250.0,
        party: 'Green Valley Veggies',
        pay: 'UPI',
        hour: 8,
        min: 15,
        note: 'Fresh greens and mushrooms',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2500.0,
        party: 'Walk-in Cafe Customers',
        pay: 'Cash',
        hour: 9,
        min: 30,
        note: 'Coffee bar collection',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7200.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 0,
        note: 'Lunch dining orders',
      ),
      (
        type: 'EXPENSE',
        cat: 'Fuel',
        amt: 2150.0,
        party: 'Metro Gas Agency',
        pay: 'UPI',
        hour: 14,
        min: 30,
        note: 'LPG cylinder delivery',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3200.0,
        party: 'Pastry & Dessert Shelf',
        pay: 'UPI',
        hour: 17,
        min: 0,
        note: 'Afternoon treats and cakes',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6400.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 0,
        note: 'Evening burgers and fries',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 4900.0,
        party: 'Dining Hall Register',
        pay: 'Cash',
        hour: 21,
        min: 30,
        note: 'Dinner bills cash closing',
      ),
    ]);

    // 7 Days Ago (1 Week Ago, dayOffset: 7) - 10 records
    generateCluster(7, [
      (
        type: 'EXPENSE',
        cat: 'Bread',
        amt: 890.0,
        party: 'Baker’s Pride Bakery',
        pay: 'UPI',
        hour: 7,
        min: 30,
        note: 'Bakery fresh morning delivery',
      ),
      (
        type: 'EXPENSE',
        cat: 'Food',
        amt: 3100.0,
        party: 'Fresh Farms Market',
        pay: 'UPI',
        hour: 8,
        min: 30,
        note: 'Meats, eggs & artisanal cheeses',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3400.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 10,
        min: 0,
        note: 'Weekend brunch crowd',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 6000.0,
        party: 'Horizon Tech Corp',
        pay: 'Bank Transfer',
        hour: 11,
        min: 30,
        note: 'Terrace co-working event booking',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 8900.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 15,
        note: 'Weekend peak lunch rush',
      ),
      (
        type: 'EXPENSE',
        cat: 'Supplies',
        amt: 1750.0,
        party: 'CleanPro Housekeeping',
        pay: 'Debit Card',
        hour: 15,
        min: 0,
        note: 'Restroom and dining sanitizers',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3800.0,
        party: 'Coffee Bean Retail Sale',
        pay: 'UPI',
        hour: 16,
        min: 30,
        note: 'Retail packaged coffee bags',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7800.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 0,
        note: 'Weekend evening full house crowd',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 9200.0,
        party: 'Weekend Birthday Catering',
        pay: 'Bank Transfer',
        hour: 20,
        min: 30,
        note: 'Lounge birthday party package',
      ),
      (
        type: 'EXPENSE',
        cat: 'Salary',
        amt: 3500.0,
        party: staffNames.isNotEmpty ? staffNames.first : 'Head Chef',
        pay: 'Bank Transfer',
        hour: 22,
        min: 0,
        note: 'Weekend rush incentives',
      ),
    ]);

    // 10 Days Ago (dayOffset: 10) - 8 records
    generateCluster(10, [
      (
        type: 'EXPENSE',
        cat: 'Milk',
        amt: 1000.0,
        party: 'Daily Dairy Supplies',
        pay: 'Cash',
        hour: 7,
        min: 15,
        note: 'Dairy milk crate',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2600.0,
        party: 'Walk-in Cafe Customers',
        pay: 'Cash',
        hour: 9,
        min: 0,
        note: 'Morning hot beverages',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6500.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 0,
        note: 'Lunch time customers',
      ),
      (
        type: 'EXPENSE',
        cat: 'Supplies',
        amt: 2800.0,
        party: 'Roasted Bean Co.',
        pay: 'Bank Transfer',
        hour: 14,
        min: 30,
        note: 'Specialty coffee supply',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2950.0,
        party: 'Pastry & Dessert Shelf',
        pay: 'UPI',
        hour: 16,
        min: 30,
        note: 'Tea & pastry orders',
      ),
      (
        type: 'EXPENSE',
        cat: 'Advertising',
        amt: 1200.0,
        party: 'Social Pulse Marketing',
        pay: 'Credit Card',
        hour: 18,
        min: 0,
        note: 'Online promotional banners',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5600.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 30,
        note: 'Evening cafe orders',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 4700.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 21,
        min: 0,
        note: 'Dinner bills register',
      ),
    ]);

    // 14 Days Ago (2 Weeks Ago, dayOffset: 14) - 8 records
    generateCluster(14, [
      (
        type: 'EXPENSE',
        cat: 'Bread',
        amt: 840.0,
        party: 'Baker’s Pride Bakery',
        pay: 'UPI',
        hour: 7,
        min: 30,
        note: 'Loaves and burger buns',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3200.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 9,
        min: 45,
        note: 'Breakfast platters',
      ),
      (
        type: 'EXPENSE',
        cat: 'Vegetables',
        amt: 1400.0,
        party: 'Green Valley Veggies',
        pay: 'UPI',
        hour: 11,
        min: 0,
        note: 'Fresh veggies restock',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7100.0,
        party: 'Dining Hall Register',
        pay: 'Cash',
        hour: 13,
        min: 15,
        note: 'Lunch dining orders',
      ),
      (
        type: 'EXPENSE',
        cat: 'Fuel',
        amt: 2150.0,
        party: 'Metro Gas Agency',
        pay: 'UPI',
        hour: 14,
        min: 45,
        note: 'Kitchen gas refill',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 4000.0,
        party: 'Creative Media Labs',
        pay: 'Bank Transfer',
        hour: 16,
        min: 30,
        note: 'Creative photoshoot reservation',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6200.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 0,
        note: 'Evening rush billing',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5400.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 21,
        min: 15,
        note: 'Dinner counter collection',
      ),
    ]);

    // 21 Days Ago (3 Weeks Ago, dayOffset: 21) - 8 records
    generateCluster(21, [
      (
        type: 'EXPENSE',
        cat: 'Milk',
        amt: 1100.0,
        party: 'Daily Dairy Supplies',
        pay: 'Cash',
        hour: 7,
        min: 0,
        note: 'Daily dairy supply',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2800.0,
        party: 'Morning Coffee Walk-ins',
        pay: 'Cash',
        hour: 9,
        min: 15,
        note: 'Morning cafe walk-ins',
      ),
      (
        type: 'EXPENSE',
        cat: 'Food',
        amt: 2500.0,
        party: 'Fresh Farms Market',
        pay: 'UPI',
        hour: 10,
        min: 45,
        note: 'Gourmet cheese and butter',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6800.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 30,
        note: 'Lunch hour crowd',
      ),
      (
        type: 'EXPENSE',
        cat: 'Disposable',
        amt: 1900.0,
        party: 'Prime Packaging Solutions',
        pay: 'Debit Card',
        hour: 15,
        min: 15,
        note: 'Disposable supplies batch',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3100.0,
        party: 'Beverage Counter Sales',
        pay: 'UPI',
        hour: 17,
        min: 0,
        note: 'Cold drinks and shakes',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5900.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 30,
        note: 'Evening counter sales',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5200.0,
        party: 'Walk-in Cafe Customers',
        pay: 'Cash',
        hour: 21,
        min: 30,
        note: 'Dinner closing reconciliation',
      ),
    ]);

    // 30 Days Ago (1 Month Ago, dayOffset: 30) - 12 records (Major monthly disbursements + daily revenue)
    generateCluster(30, [
      (
        type: 'EXPENSE',
        cat: 'Rent',
        amt: 28000.0,
        party: 'Commercial Property Landlord',
        pay: 'Bank Transfer',
        hour: 8,
        min: 0,
        note: 'Monthly premises lease payment',
      ),
      (
        type: 'EXPENSE',
        cat: 'Bill',
        amt: 4800.0,
        party: 'City Electricity Board',
        pay: 'UPI',
        hour: 8,
        min: 30,
        note: 'Monthly electricity commercial utility bill',
      ),
      (
        type: 'EXPENSE',
        cat: 'Salary',
        amt: 22000.0,
        party: staffNames.isNotEmpty ? staffNames.first : 'Head Chef',
        pay: 'Bank Transfer',
        hour: 9,
        min: 0,
        note: 'Monthly staff salary disbursement',
      ),
      (
        type: 'EXPENSE',
        cat: 'Salary',
        amt: 16000.0,
        party: staffNames.length > 1 ? staffNames[1] : 'Senior Barista',
        pay: 'Bank Transfer',
        hour: 9,
        min: 30,
        note: 'Monthly staff salary disbursement',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3500.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 10,
        min: 30,
        note: 'Monthly opening breakfast day rush',
      ),
      (
        type: 'EXPENSE',
        cat: 'Supplies',
        amt: 4200.0,
        party: 'Roasted Bean Co.',
        pay: 'Bank Transfer',
        hour: 11,
        min: 30,
        note: 'Monthly bulk coffee bean stock shipment',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7800.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 15,
        note: 'Lunch time dining sales',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 12000.0,
        party: 'Corporate Event Booking',
        pay: 'Bank Transfer',
        hour: 15,
        min: 0,
        note: 'Corporate quarterly team celebration catering',
      ),
      (
        type: 'EXPENSE',
        cat: 'Repairs',
        amt: 2200.0,
        party: 'Coozy Equipment Repair',
        pay: 'Cash',
        hour: 16,
        min: 30,
        note: 'Monthly preventive maintenance of espresso machine',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6500.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 0,
        note: 'Evening rush beverages & snacks',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 8800.0,
        party: 'Private Lounge Party',
        pay: 'UPI',
        hour: 20,
        min: 30,
        note: 'Private dinner party hall booking',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5600.0,
        party: 'Dining Hall Register',
        pay: 'Cash',
        hour: 21,
        min: 45,
        note: 'End of month dinner POS collection',
      ),
    ]);

    // 60 Days Ago (2 Months Ago, dayOffset: 60) - 10 records (Monthly Rent + Bills + Active Trading)
    generateCluster(60, [
      (
        type: 'EXPENSE',
        cat: 'Rent',
        amt: 28000.0,
        party: 'Commercial Property Landlord',
        pay: 'Bank Transfer',
        hour: 8,
        min: 0,
        note: 'Premises monthly lease settlement',
      ),
      (
        type: 'EXPENSE',
        cat: 'Bill',
        amt: 4500.0,
        party: 'City Electricity Board',
        pay: 'UPI',
        hour: 8,
        min: 30,
        note: 'Power utility invoice',
      ),
      (
        type: 'EXPENSE',
        cat: 'Salary',
        amt: 20000.0,
        party: staffNames.isNotEmpty ? staffNames.first : 'Head Chef',
        pay: 'Bank Transfer',
        hour: 9,
        min: 0,
        note: 'Monthly staff remuneration',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3200.0,
        party: 'Morning Coffee Walk-ins',
        pay: 'Cash',
        hour: 9,
        min: 45,
        note: 'Morning beverages and breakfast',
      ),
      (
        type: 'EXPENSE',
        cat: 'Food',
        amt: 3400.0,
        party: 'Fresh Farms Market',
        pay: 'UPI',
        hour: 11,
        min: 0,
        note: 'Monthly specialty inventory herbs & cheeses',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7200.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 30,
        note: 'Lunch dining orders',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 5000.0,
        party: 'Outdoor Festival Pop-up',
        pay: 'Bank Transfer',
        hour: 15,
        min: 30,
        note: 'Weekend outdoor pop-up kiosk stall setup',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6400.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 0,
        note: 'Evening rush sales',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 8200.0,
        party: 'Weekend Birthday Catering',
        pay: 'Bank Transfer',
        hour: 20,
        min: 30,
        note: 'Celebration dinner package',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 4900.0,
        party: 'Dining Hall Register',
        pay: 'Cash',
        hour: 21,
        min: 45,
        note: 'Closing counter settlement',
      ),
    ]);

    // 90 Days Ago (3 Months Ago, dayOffset: 90) - 8 records
    generateCluster(90, [
      (
        type: 'EXPENSE',
        cat: 'Rent',
        amt: 28000.0,
        party: 'Commercial Property Landlord',
        pay: 'Bank Transfer',
        hour: 8,
        min: 0,
        note: 'Monthly premises lease payment',
      ),
      (
        type: 'EXPENSE',
        cat: 'Salary',
        amt: 22000.0,
        party: staffNames.isNotEmpty ? staffNames.first : 'Head Barista',
        pay: 'Bank Transfer',
        hour: 9,
        min: 0,
        note: 'Staff salary disbursement',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3100.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 10,
        min: 15,
        note: 'Breakfast counter orders',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7500.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 0,
        note: 'Lunch time collection',
      ),
      (
        type: 'EXPENSE',
        cat: 'Supplies',
        amt: 3800.0,
        party: 'Roasted Bean Co.',
        pay: 'Bank Transfer',
        hour: 14,
        min: 30,
        note: 'Coffee bean bulk order',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 4500.0,
        party: 'Creative Media Labs',
        pay: 'Bank Transfer',
        hour: 16,
        min: 30,
        note: 'Commercial shoot terrace booking',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6700.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 0,
        note: 'Evening shakes and snacks',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5300.0,
        party: 'Dining Hall Register',
        pay: 'Cash',
        hour: 21,
        min: 30,
        note: 'Dinner closing register',
      ),
    ]);

    // 120 Days Ago (4 Months Ago, dayOffset: 120) - 8 records
    generateCluster(120, [
      (
        type: 'EXPENSE',
        cat: 'Rent',
        amt: 28000.0,
        party: 'Commercial Property Landlord',
        pay: 'Bank Transfer',
        hour: 8,
        min: 0,
        note: 'Premises lease monthly rent',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 2900.0,
        party: 'Walk-in Cafe Customers',
        pay: 'Cash',
        hour: 9,
        min: 30,
        note: 'Morning tea & coffee sales',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6900.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 0,
        note: 'Lunch service orders',
      ),
      (
        type: 'EXPENSE',
        cat: 'Repairs',
        amt: 2800.0,
        party: 'Coozy Equipment Repair',
        pay: 'Cash',
        hour: 15,
        min: 0,
        note: 'Oven heating element replacement',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3400.0,
        party: 'Beverage Counter Sales',
        pay: 'UPI',
        hour: 17,
        min: 0,
        note: 'Beverages & iced drinks',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6100.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 15,
        note: 'Evening snacks collection',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7900.0,
        party: 'Private Lounge Party',
        pay: 'UPI',
        hour: 20,
        min: 45,
        note: 'Celebration dinner party',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 4800.0,
        party: 'Dining Hall Register',
        pay: 'Cash',
        hour: 22,
        min: 0,
        note: 'Closing reconciliation',
      ),
    ]);

    // 180 Days Ago (6 Months Ago, dayOffset: 180) - 8 records
    generateCluster(180, [
      (
        type: 'EXPENSE',
        cat: 'Rent',
        amt: 28000.0,
        party: 'Commercial Property Landlord',
        pay: 'Bank Transfer',
        hour: 8,
        min: 0,
        note: 'Premises monthly rent',
      ),
      (
        type: 'EXPENSE',
        cat: 'Bill',
        amt: 4200.0,
        party: 'City Electricity Board',
        pay: 'UPI',
        hour: 8,
        min: 45,
        note: 'Commercial electricity bill',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3000.0,
        party: 'Breakfast Rush POS',
        pay: 'UPI',
        hour: 10,
        min: 0,
        note: 'Breakfast orders',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7400.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 15,
        note: 'Lunch time dining',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 4800.0,
        party: 'Horizon Tech Corp',
        pay: 'Bank Transfer',
        hour: 16,
        min: 0,
        note: 'Terrace conference meeting setup',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6300.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 0,
        note: 'Evening customer billing',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 8500.0,
        party: 'Corporate Event Booking',
        pay: 'Bank Transfer',
        hour: 20,
        min: 30,
        note: 'Corporate annual meet dinner',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 5100.0,
        party: 'Dining Hall Register',
        pay: 'Cash',
        hour: 21,
        min: 45,
        note: 'Dinner register closing',
      ),
    ]);

    // 365 Days Ago (1 Year Ago, dayOffset: 365) - 8 records
    generateCluster(365, [
      (
        type: 'EXPENSE',
        cat: 'Rent',
        amt: 26000.0,
        party: 'Commercial Property Landlord',
        pay: 'Bank Transfer',
        hour: 8,
        min: 0,
        note: 'Premises annual lease milestone payment',
      ),
      (
        type: 'EXPENSE',
        cat: 'Salary',
        amt: 18000.0,
        party: staffNames.isNotEmpty ? staffNames.first : 'Head Barista',
        pay: 'Bank Transfer',
        hour: 9,
        min: 0,
        note: 'Monthly staff remuneration',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 3200.0,
        party: 'Morning Coffee Walk-ins',
        pay: 'Cash',
        hour: 9,
        min: 45,
        note: 'Morning walk-in collection',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 7100.0,
        party: 'Dining Hall Register',
        pay: 'UPI',
        hour: 13,
        min: 0,
        note: 'Lunch time service',
      ),
      (
        type: 'EXPENSE',
        cat: 'Supplies',
        amt: 3200.0,
        party: 'Prime Packaging Solutions',
        pay: 'Debit Card',
        hour: 15,
        min: 0,
        note: 'Annual packaging bulk stock purchase',
      ),
      (
        type: 'INCOME',
        cat: 'Rental',
        amt: 5000.0,
        party: 'Creative Media Labs',
        pay: 'Bank Transfer',
        hour: 16,
        min: 30,
        note: 'Terrace photo studio booking',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 6400.0,
        party: 'Evening Cafe Rush',
        pay: 'UPI',
        hour: 19,
        min: 15,
        note: 'Evening rush crowd billing',
      ),
      (
        type: 'INCOME',
        cat: 'Sale',
        amt: 8600.0,
        party: 'Weekend Birthday Catering',
        pay: 'Bank Transfer',
        hour: 20,
        min: 45,
        note: 'Lounge birthday party catering',
      ),
    ]);

    // =========================================================================
    // 3. DISTRIBUTED HISTORICAL RECORDS (Past 547 days - 250+ records)
    // =========================================================================
    for (int i = 0; i < 180; i++) {
      final cat = expenseCategories.isNotEmpty
          ? expenseCategories[random.nextInt(expenseCategories.length)]
          : null;
      final catName = cat?.name ?? 'Supplies';
      final pDate = getRandomDate();
      final payMethod = paymentMethods[random.nextInt(paymentMethods.length)];

      String partyName;
      double amount;
      String? notes;
      String? refType = 'MANUAL';

      if (catName == 'Salary') {
        partyName = staffNames.isNotEmpty
            ? staffNames[random.nextInt(staffNames.length)]
            : 'Staff Member';
        amount = 12000.0 + random.nextInt(25000);
        notes = 'Monthly staff salary disbursement';
        refType = 'SALARY';
      } else if (catName == 'Rent') {
        partyName = 'Commercial Property Landlord';
        amount = 25000.0 + random.nextInt(15000);
        notes = 'Premises monthly lease payment';
      } else if (catName == 'Electricity' || catName == 'Bill') {
        partyName = 'City Electricity Board';
        amount = 3500.0 + random.nextInt(6000);
        notes = 'Monthly utility power bill';
      } else if (catName == 'Vegetables' || catName == 'Food') {
        partyName = 'Green Valley Veggies';
        amount = 500.0 + random.nextInt(3500);
        notes = 'Daily fresh produce & veggies';
      } else if (catName == 'Milk' || catName == 'Dairy') {
        partyName = 'Daily Dairy Supplies';
        amount = 400.0 + random.nextInt(2000);
        notes = 'Daily cow milk & fresh cream batch';
      } else if (catName == 'Bread' || catName == 'Bakery') {
        partyName = 'Baker’s Pride Bakery';
        amount = 300.0 + random.nextInt(1500);
        notes = 'Burger buns, sandwich loaves & croissants';
      } else if (catName == 'Fuel') {
        partyName = 'Metro Gas Agency';
        amount = 1200.0 + random.nextInt(2800);
        notes = 'Commercial LPG kitchen cylinder refill';
      } else {
        partyName = expenseParties[random.nextInt(expenseParties.length)];
        amount = 200.0 + random.nextInt(4000);
        notes = 'Regular cafe operations & maintenance';
      }

      addRecord(
        type: 'EXPENSE',
        catName: catName,
        amount: amount,
        party: partyName,
        date: pDate,
        payMethod: payMethod,
        note: notes,
        refType: refType,
      );
    }

    for (int i = 0; i < 70; i++) {
      final cat = incomeCategories.isNotEmpty
          ? incomeCategories[random.nextInt(incomeCategories.length)]
          : null;
      final catName = cat?.name ?? 'Sale';
      final pDate = getRandomDate();
      final payMethod = paymentMethods[random.nextInt(paymentMethods.length)];
      final partyName = incomeParties[random.nextInt(incomeParties.length)];
      final amount = 1500.0 + random.nextInt(15000);

      addRecord(
        type: 'INCOME',
        catName: catName,
        amount: amount,
        party: partyName,
        date: pDate,
        payMethod: payMethod,
        note: 'Event booking & miscellaneous cafe income',
        refType: 'MANUAL',
      );
    }

    // Insert all records in chunked batches
    await FakeReportDataSeeder.batchInsertInChunks(
      db,
      db.expendituresTable,
      companions,
    );

    return companions.length;
  }

  /// Removes all seed records.
  static Future<void> removeFakeData(
    CoozyDatabase db, {
    FakeDataProgressCallback? onProgress,
  }) async {
    await removeDatasetData(db, allDatasetKeys, onProgress: onProgress);
  }

  static const List<String> deletionOrder = [
    'expenditures',
    'void_refund_logs',
    'invoices',
    'orders',
    'walk_in_waitlist',
    'reservations',
    'waste_and_shelf',
    'purchases',
    'combos',
    'recipes',
    'inventory',
    'sold_out_board',
    'menu_items',
    'subcategories',
    'categories',
    'attendance',
    'leaves',
    'employees',
    'customers',
    'table_info',
  ];

  /// Removes specific seed records associated with stage keys.
  static Future<void> removeDatasetData(
    CoozyDatabase db,
    List<String> rawStageKeys, {
    FakeDataProgressCallback? onProgress,
  }) async {
    final token = await _getSeedToken();
    final tokenPattern = '$token%';

    final expandedKeys = <String>{};
    for (final key in rawStageKeys) {
      if (key == 'tables_menu') {
        expandedKeys.addAll([
          'table_info',
          'categories',
          'subcategories',
          'menu_items',
          'combos',
        ]);
      } else if (key == 'attendance_leaves') {
        expandedKeys.addAll(['employees', 'attendance', 'leaves']);
      } else if (key == 'inventory_purchases') {
        expandedKeys.addAll(['inventory', 'purchases']);
      } else if (key == 'orders_invoices') {
        expandedKeys.addAll(['orders', 'invoices']);
      } else {
        expandedKeys.add(key);
      }
    }

    final sortedKeys = expandedKeys.toList()
      ..sort((a, b) {
        final indexA = deletionOrder.indexOf(a);
        final indexB = deletionOrder.indexOf(b);
        return (indexA == -1 ? 99 : indexA).compareTo(
          indexB == -1 ? 99 : indexB,
        );
      });

    int stepIndex = 0;
    final totalSteps = sortedKeys.length;

    final recipePlaceholders = List.filled(
      _seededRecipeNames.length,
      '?',
    ).join(',');
    final tokenVars = [Variable.withString(tokenPattern)];

    for (final key in sortedKeys) {
      stepIndex++;
      onProgress?.call(
        key,
        'Cleaning up $key records...',
        stepIndex,
        totalSteps,
      );
      await db.transaction(() async {
        switch (key) {
          case 'expenditures':
            await db.customUpdate(
              'DELETE FROM expenditures WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'void_refund_logs':
            await db.customUpdate(
              'DELETE FROM void_refund_logs WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'invoices':
            await db.customUpdate(
              'DELETE FROM void_refund_logs WHERE invoice_id IN (SELECT id FROM invoices WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM loyalty_transactions WHERE hash_id LIKE ? OR invoice_id IN (SELECT id FROM invoices WHERE hash_id LIKE ?)',
              variables: [
                Variable.withString(tokenPattern),
                Variable.withString(tokenPattern),
              ],
            );
            await db.customUpdate(
              'DELETE FROM invoice_items WHERE invoice_id IN (SELECT id FROM invoices WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM payment_transactions WHERE invoice_id IN (SELECT id FROM invoices WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM invoices WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'orders':
            await db.customUpdate(
              'DELETE FROM void_refund_logs WHERE order_id IN (SELECT id FROM orders WHERE hash_id LIKE ?) OR invoice_id IN (SELECT id FROM invoices WHERE order_id IN (SELECT id FROM orders WHERE hash_id LIKE ?))',
              variables: [
                Variable.withString(tokenPattern),
                Variable.withString(tokenPattern),
              ],
            );
            await db.customUpdate(
              'DELETE FROM loyalty_transactions WHERE order_id IN (SELECT id FROM orders WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM invoice_items WHERE invoice_id IN (SELECT id FROM invoices WHERE order_id IN (SELECT id FROM orders WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM payment_transactions WHERE invoice_id IN (SELECT id FROM invoices WHERE order_id IN (SELECT id FROM orders WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM invoices WHERE order_id IN (SELECT id FROM orders WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM order_items WHERE order_id IN (SELECT id FROM orders WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM orders WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'walk_in_waitlist':
            await db.customUpdate(
              'DELETE FROM walk_in_waitlist WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'reservations':
            await db.customUpdate(
              'DELETE FROM reservations WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'waste_and_shelf':
            await db.customUpdate(
              "DELETE FROM inventory_stock_adjustments WHERE hash_id LIKE ? AND (reason LIKE 'Waste:%' OR reason LIKE 'Shelf Count%')",
              variables: tokenVars,
            );
          case 'purchases':
            await db.customUpdate(
              'DELETE FROM inventory_stock_adjustments WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM purchase WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'combos':
            await db.customUpdate(
              'DELETE FROM combo_items WHERE hash_id LIKE ? OR combo_id IN (SELECT id FROM combos WHERE hash_id LIKE ?)',
              variables: [
                Variable.withString(tokenPattern),
                Variable.withString(tokenPattern),
              ],
            );
            await db.customUpdate(
              'DELETE FROM combos WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'recipes':
            await db.customUpdate(
              'DELETE FROM recipes WHERE recipe_original_name IN ($recipePlaceholders)',
              variables: [
                for (final name in _seededRecipeNames)
                  Variable.withString(name),
              ],
            );
          case 'inventory':
            await db.customUpdate(
              'DELETE FROM stock_alerts WHERE hash_id LIKE ? OR inventory_id IN (SELECT id FROM inventory WHERE hash_id LIKE ?)',
              variables: [
                Variable.withString(tokenPattern),
                Variable.withString(tokenPattern),
              ],
            );
            await db.customUpdate(
              'DELETE FROM stock_thresholds WHERE hash_id LIKE ? OR inventory_id IN (SELECT id FROM inventory WHERE hash_id LIKE ?)',
              variables: [
                Variable.withString(tokenPattern),
                Variable.withString(tokenPattern),
              ],
            );
            await db.customUpdate(
              'DELETE FROM inventory_stock_adjustments WHERE hash_id LIKE ? OR inventory_id IN (SELECT id FROM inventory WHERE hash_id LIKE ?)',
              variables: [
                Variable.withString(tokenPattern),
                Variable.withString(tokenPattern),
              ],
            );
            await db.customUpdate(
              'DELETE FROM purchase WHERE inventory_id IN (SELECT id FROM inventory WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM inventory WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'sold_out_board':
            await db.customUpdate(
              'UPDATE menu_items SET is_today_available = 1 WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
            await db.customUpdate(
              'UPDATE menu_item_variations SET is_today_available = 1 WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'menu_items':
            await db.customUpdate(
              'DELETE FROM combo_items WHERE hash_id LIKE ? OR menu_item_id IN (SELECT id FROM menu_items WHERE hash_id LIKE ?)',
              variables: [
                Variable.withString(tokenPattern),
                Variable.withString(tokenPattern),
              ],
            );
            await db.customUpdate(
              'DELETE FROM combos WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM order_items WHERE menu_item_id IN (SELECT id FROM menu_items WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_item_variations WHERE menu_item_id IN (SELECT id FROM menu_items WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_item_reviews WHERE item_id IN (SELECT id FROM menu_items WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_items WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'subcategories':
            await db.customUpdate(
              'DELETE FROM combo_items WHERE menu_item_id IN (SELECT id FROM menu_items WHERE subcategory_id IN (SELECT id FROM menu_subcategories WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM order_items WHERE menu_item_id IN (SELECT id FROM menu_items WHERE subcategory_id IN (SELECT id FROM menu_subcategories WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_item_variations WHERE menu_item_id IN (SELECT id FROM menu_items WHERE subcategory_id IN (SELECT id FROM menu_subcategories WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_item_reviews WHERE item_id IN (SELECT id FROM menu_items WHERE subcategory_id IN (SELECT id FROM menu_subcategories WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_items WHERE subcategory_id IN (SELECT id FROM menu_subcategories WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_subcategories WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'categories':
            await db.customUpdate(
              'DELETE FROM combo_items WHERE menu_item_id IN (SELECT id FROM menu_items WHERE category_id IN (SELECT id FROM menu_categories WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM order_items WHERE menu_item_id IN (SELECT id FROM menu_items WHERE category_id IN (SELECT id FROM menu_categories WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_item_variations WHERE menu_item_id IN (SELECT id FROM menu_items WHERE category_id IN (SELECT id FROM menu_categories WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_item_reviews WHERE item_id IN (SELECT id FROM menu_items WHERE category_id IN (SELECT id FROM menu_categories WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_items WHERE category_id IN (SELECT id FROM menu_categories WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_subcategories WHERE category_id IN (SELECT id FROM menu_categories WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM menu_categories WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'attendance':
            await db.customUpdate(
              'DELETE FROM attendance WHERE employee_id IN (SELECT id FROM employees WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
          case 'leaves':
            await db.customUpdate(
              'DELETE FROM leaves WHERE employee_id IN (SELECT id FROM employees WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
          case 'employees':
            await db.customUpdate(
              'DELETE FROM attendance WHERE employee_id IN (SELECT id FROM employees WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM leaves WHERE employee_id IN (SELECT id FROM employees WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM employees WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'customers':
            await db.customUpdate(
              'DELETE FROM invoice_items WHERE invoice_id IN (SELECT id FROM invoices WHERE customer_id IN (SELECT id FROM customers WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM payment_transactions WHERE invoice_id IN (SELECT id FROM invoices WHERE customer_id IN (SELECT id FROM customers WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM invoices WHERE customer_id IN (SELECT id FROM customers WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM order_items WHERE order_id IN (SELECT id FROM orders WHERE customer_id IN (SELECT id FROM customers WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM orders WHERE customer_id IN (SELECT id FROM customers WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM reservations WHERE customer_id IN (SELECT id FROM customers WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM loyalty_transactions WHERE customer_id IN (SELECT id FROM customers WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM customer_loyalty WHERE customer_id IN (SELECT id FROM customers WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM customers WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
          case 'table_info':
            await db.customUpdate(
              'DELETE FROM invoice_items WHERE invoice_id IN (SELECT id FROM invoices WHERE order_id IN (SELECT id FROM orders WHERE table_info_id IN (SELECT id FROM table_info WHERE hash_id LIKE ?)))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM payment_transactions WHERE invoice_id IN (SELECT id FROM invoices WHERE order_id IN (SELECT id FROM orders WHERE table_info_id IN (SELECT id FROM table_info WHERE hash_id LIKE ?)))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM invoices WHERE order_id IN (SELECT id FROM orders WHERE table_info_id IN (SELECT id FROM table_info WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM order_items WHERE order_id IN (SELECT id FROM orders WHERE table_info_id IN (SELECT id FROM table_info WHERE hash_id LIKE ?))',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM orders WHERE table_info_id IN (SELECT id FROM table_info WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM walk_in_waitlist WHERE assigned_table_id IN (SELECT id FROM table_info WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM reservations WHERE table_id IN (SELECT id FROM table_info WHERE hash_id LIKE ?)',
              variables: tokenVars,
            );
            await db.customUpdate(
              'DELETE FROM table_info WHERE hash_id LIKE ?',
              variables: tokenVars,
            );
        }
      });
    }
  }

  /// Returns current seed record counts per dataset key in a single SQL query.
  static Future<Map<String, int>> getDatasetCounts(CoozyDatabase db) async {
    final token = await _getSeedToken();
    final tokenPattern = '$token%';
    final recipePlaceholders = List.filled(
      _seededRecipeNames.length,
      '?',
    ).join(',');
    final counts = <String, int>{};

    const scalarQueries = [
      ('customers', 'SELECT COUNT(*) FROM customers WHERE hash_id LIKE ?'),
      ('employees', 'SELECT COUNT(*) FROM employees WHERE hash_id LIKE ?'),
      (
        'attendance',
        'SELECT COUNT(*) FROM attendance WHERE employee_id IN (SELECT id FROM employees WHERE hash_id LIKE ?)',
      ),
      (
        'leaves',
        'SELECT COUNT(*) FROM leaves WHERE employee_id IN (SELECT id FROM employees WHERE hash_id LIKE ?)',
      ),
      ('table_info', 'SELECT COUNT(*) FROM table_info WHERE hash_id LIKE ?'),
      (
        'categories',
        'SELECT COUNT(*) FROM menu_categories WHERE hash_id LIKE ?',
      ),
      (
        'subcategories',
        'SELECT COUNT(*) FROM menu_subcategories WHERE hash_id LIKE ?',
      ),
      ('menu_items', 'SELECT COUNT(*) FROM menu_items WHERE hash_id LIKE ?'),
      (
        'sold_out_items',
        'SELECT COUNT(*) FROM menu_items WHERE hash_id LIKE ? AND is_today_available = 0',
      ),
      (
        'sold_out_vars',
        'SELECT COUNT(*) FROM menu_item_variations WHERE hash_id LIKE ? AND is_today_available = 0',
      ),
      ('combos', 'SELECT COUNT(*) FROM combos WHERE hash_id LIKE ?'),
      ('inventory', 'SELECT COUNT(*) FROM inventory WHERE hash_id LIKE ?'),
      ('purchases', 'SELECT COUNT(*) FROM purchase WHERE hash_id LIKE ?'),
      (
        'waste_and_shelf',
        "SELECT COUNT(*) FROM inventory_stock_adjustments WHERE hash_id LIKE ? AND (reason LIKE 'Waste:%' OR reason LIKE 'Shelf Count%')",
      ),
      (
        'reservations',
        'SELECT COUNT(*) FROM reservations WHERE hash_id LIKE ?',
      ),
      (
        'walk_in_waitlist',
        'SELECT COUNT(*) FROM walk_in_waitlist WHERE hash_id LIKE ?',
      ),
      ('orders', 'SELECT COUNT(*) FROM orders WHERE hash_id LIKE ?'),
      ('invoices', 'SELECT COUNT(*) FROM invoices WHERE hash_id LIKE ?'),
      (
        'void_refund_logs',
        'SELECT COUNT(*) FROM void_refund_logs WHERE hash_id LIKE ?',
      ),
      (
        'expenditures',
        'SELECT COUNT(*) FROM expenditures WHERE hash_id LIKE ?',
      ),
    ];

    try {
      final selectCols = <String>[
        for (final entry in scalarQueries) '(${entry.$2}) AS ${entry.$1}',
        '(SELECT COUNT(*) FROM recipes WHERE recipe_original_name IN ($recipePlaceholders)) AS recipes',
      ];
      final variables = <Variable<Object>>[
        for (int i = 0; i < scalarQueries.length; i++)
          Variable.withString(tokenPattern),
        for (final name in _seededRecipeNames) Variable.withString(name),
      ];

      final row = await db
          .customSelect('SELECT ${selectCols.join(', ')}', variables: variables)
          .getSingle();

      for (final entry in scalarQueries) {
        if (entry.$1 == 'sold_out_items' || entry.$1 == 'sold_out_vars') {
          continue;
        }
        counts[entry.$1] = row.read<int>(entry.$1);
      }
      counts['sold_out_board'] =
          row.read<int>('sold_out_items') + row.read<int>('sold_out_vars');
      counts['recipes'] = row.read<int>('recipes');
    } catch (_) {
      for (final key in allDatasetKeys) {
        counts.putIfAbsent(key, () => 0);
      }
    }

    // Composite keys for backward compatibility
    counts['tables_menu'] =
        (counts['table_info'] ?? 0) +
        (counts['categories'] ?? 0) +
        (counts['subcategories'] ?? 0) +
        (counts['menu_items'] ?? 0) +
        (counts['combos'] ?? 0);
    counts['attendance_leaves'] =
        (counts['attendance'] ?? 0) + (counts['leaves'] ?? 0);
    counts['inventory_purchases'] =
        (counts['inventory'] ?? 0) + (counts['purchases'] ?? 0);
    counts['orders_invoices'] =
        (counts['orders'] ?? 0) + (counts['invoices'] ?? 0);

    return counts;
  }

  /// Shows a responsive, dual-theme, localized module seed-data toggle dialog.
  static Future<void> showFakeDataToggleDialog({
    required BuildContext context,
    required String title,
    required List<String> stageKeys,
    required VoidCallback onRefresh,
  }) async {
    final database = GetIt.instance<CoozyDatabase>();
    final counts = await getDatasetCounts(database);
    final isPresent = stageKeys.any((key) => (counts[key] ?? 0) > 0);

    if (!context.mounted) return;

    final isLoadingNotifier = ValueNotifier<bool>(false);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final scheme = theme.colorScheme;
        final textTheme = theme.textTheme;

        return ValueListenableBuilder<bool>(
          valueListenable: isLoadingNotifier,
          builder: (ctx, isLoading, _) {
            return AlertDialog(
              constraints: const BoxConstraints(maxWidth: 420),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(Icons.data_array_rounded, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      dialogContext.tr(
                            shared.LocaleKeys.fakeDataSampleTitle,
                            track: shared.TrackConstants.utilsTrack,
                            params: {'title': title},
                          ) ??
                          'Sample $title Data',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isPresent
                        ? (dialogContext.tr(
                                shared.LocaleKeys.fakeDataSampleActiveDesc,
                                track: shared.TrackConstants.utilsTrack,
                                params: {'title': title},
                              ) ??
                              'Sample $title data is currently ACTIVE in database.')
                        : (dialogContext.tr(
                                shared.LocaleKeys.fakeDataSampleInactiveDesc,
                                track: shared.TrackConstants.utilsTrack,
                                params: {'title': title},
                              ) ??
                              'Sample $title data is currently INACTIVE.'),
                    style: textTheme.bodyMedium?.copyWith(
                      color: isPresent
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (isLoading) ...[
                    const SizedBox(height: 16),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    dialogContext.tr(
                          shared.LocaleKeys.commonClose,
                          track: shared.TrackConstants.commonTrack,
                        ) ??
                        'Close',
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPresent ? scheme.error : scheme.primary,
                    foregroundColor: isPresent
                        ? scheme.onError
                        : scheme.onPrimary,
                  ),
                  onPressed: isLoading
                      ? null
                      : () async {
                          isLoadingNotifier.value = true;
                          int? generatedCount;
                          final bool wasPresent = isPresent;
                          try {
                            if (wasPresent) {
                              await removeDatasetData(database, stageKeys);
                            } else {
                              generatedCount = await generateDatasetData(
                                database,
                                stageKeys,
                              );
                            }
                          } finally {
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                          }

                          // Defer snackbar & refresh until after the dialog
                          // route is fully removed from the Navigator stack.
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!context.mounted) return;
                            if (wasPresent) {
                              shared.SnackBarUtils.showWarning(
                                context,
                                message:
                                    context.tr(
                                      shared
                                          .LocaleKeys
                                          .fakeDataRemovedFromDatabaseMsg,
                                      track: shared.TrackConstants.utilsTrack,
                                      params: {'name': title},
                                    ) ??
                                    '$title fake data removed from database.',
                              );
                            } else {
                              final formattedCount =
                                  NumberFormat.decimalPattern().format(
                                    generatedCount ?? 0,
                                  );
                              shared.SnackBarUtils.showSuccess(
                                context,
                                message:
                                    context.tr(
                                      shared
                                          .LocaleKeys
                                          .fakedRecordsAddedSuccessfullyMsg,
                                      track: shared.TrackConstants.utilsTrack,
                                      params: {'count': formattedCount},
                                    ) ??
                                    'Faked records of $formattedCount added successfully.',
                              );
                            }
                            onRefresh();
                          });
                        },
                  icon: Icon(
                    isPresent ? Icons.delete_outline : Icons.add_rounded,
                  ),
                  label: Text(
                    isPresent
                        ? (dialogContext.tr(
                                shared.LocaleKeys.removeDataButton,
                                track: shared
                                    .TrackConstants
                                    .staffManagementPageTrack,
                              ) ??
                              'Remove Data')
                        : (dialogContext.tr(
                                shared.LocaleKeys.populateDataButton,
                                track: shared
                                    .TrackConstants
                                    .staffManagementPageTrack,
                              ) ??
                              'Populate Data'),
                  ),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(isLoadingNotifier.dispose);
  }
}
