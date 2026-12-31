import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:drift/drift.dart' as drift;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart' as path_provider;

/// Service for exporting and importing the entire Coozy The Cafe database
/// to and from portable JSON format.
class DatabaseJsonExportService {
  final CoozyDatabase db;

  DatabaseJsonExportService(this.db);

  /// Exports all core cafe tables into a single formatted JSON map.
  /// Defaults to including full employee records on Web (where JSON is the
  /// primary backup format) and redacting sensitive staff PII on native builds.
  Future<Map<String, dynamic>> exportAllTablesToJson({
    bool? includeSensitiveStaffPii,
    void Function(double progress, String status)? onProgress,
  }) async {
    final includeStaffPii = includeSensitiveStaffPii ?? kIsWeb;
    onProgress?.call(0.05, 'Starting JSON export...');

    final exportData = <String, dynamic>{
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'appName': 'Coozy The Cafe',
    };

    onProgress?.call(0.10, 'Exporting Tables & Categories...');
    final tableInfo = await db.select(db.tableInfoTable).get();
    exportData['table_info'] = tableInfo.map((e) => e.toJson()).toList();

    final categories = await db.select(db.categoriesTable).get();
    exportData['categories'] = categories.map((e) => e.toJson()).toList();

    final subcategories = await db.select(db.subcategoriesTable).get();
    exportData['subcategories'] = subcategories.map((e) => e.toJson()).toList();

    onProgress?.call(0.25, 'Exporting Menu Items & Variations...');
    final menuItems = await db.select(db.menuItemsTable).get();
    exportData['menu_items'] = menuItems.map((e) => e.toJson()).toList();

    final menuItemVariations = await db
        .select(db.menuItemVariationsTable)
        .get();
    exportData['menu_item_variations'] = menuItemVariations
        .map((e) => e.toJson())
        .toList();

    onProgress?.call(0.40, 'Exporting Inventory & Purchases...');
    final inventory = await db.select(db.inventoryTable).get();
    exportData['inventory'] = inventory.map((e) => e.toJson()).toList();

    final purchases = await db.select(db.purchaseTable).get();
    exportData['purchases'] = purchases.map((e) => e.toJson()).toList();

    final stockAdjustments = await db
        .select(db.inventoryStockAdjustmentsTable)
        .get();
    exportData['inventory_stock_adjustments'] = stockAdjustments
        .map((e) => e.toJson())
        .toList();

    onProgress?.call(0.55, 'Exporting Customers & Loyalty...');
    final customers = await db.select(db.customersTable).get();
    exportData['customers'] = customers.map((e) => e.toJson()).toList();

    final customerLoyalty = await db.select(db.customerLoyaltyTable).get();
    exportData['customer_loyalty'] = customerLoyalty
        .map((e) => e.toJson())
        .toList();

    final loyaltyTransactions = await db
        .select(db.loyaltyTransactionsTable)
        .get();
    exportData['loyalty_transactions'] = loyaltyTransactions
        .map((e) => e.toJson())
        .toList();

    onProgress?.call(0.70, 'Exporting Orders & Invoices...');
    final orders = await db.select(db.ordersTable).get();
    exportData['orders'] = orders.map((e) => e.toJson()).toList();

    final orderItems = await db.select(db.orderItemsTable).get();
    exportData['order_items'] = orderItems.map((e) => e.toJson()).toList();

    final invoices = await db.select(db.invoicesTable).get();
    exportData['invoices'] = invoices.map((e) => e.toJson()).toList();

    final invoiceItems = await db.select(db.invoiceItemsTable).get();
    exportData['invoice_items'] = invoiceItems.map((e) => e.toJson()).toList();

    final paymentModes = await db.select(db.paymentModesTable).get();
    exportData['payment_modes'] = paymentModes.map((e) => e.toJson()).toList();

    onProgress?.call(0.85, 'Exporting Taxes, Discounts & Charges...');
    final taxes = await db.select(db.taxesTable).get();
    exportData['taxes'] = taxes.map((e) => e.toJson()).toList();

    final discounts = await db.select(db.discountsTable).get();
    exportData['discounts'] = discounts.map((e) => e.toJson()).toList();

    final extraCharges = await db.select(db.extraChargesTable).get();
    exportData['extra_charges'] = extraCharges.map((e) => e.toJson()).toList();

    final paymentMethods = await db.select(db.paymentMethodsTable).get();
    exportData['payment_methods'] = paymentMethods
        .map((e) => e.toJson())
        .toList();

    onProgress?.call(0.92, 'Exporting Expenditures & Staff...');
    final expenditureCats = await db
        .select(db.expenditureCategoriesTable)
        .get();
    exportData['expenditure_categories'] = expenditureCats
        .map((e) => e.toJson())
        .toList();

    final expenditures = await db.select(db.expendituresTable).get();
    exportData['expenditures'] = expenditures.map((e) => e.toJson()).toList();

    final employees = await db.select(db.employeesTable).get();
    exportData['employees'] = employees.map((e) {
      final map = e.toJson();
      if (!includeStaffPii) {
        map['idProof'] = null;
        map['idProofNumber'] = null;
        map['salary'] = null;
        map['addressLine1'] = null;
        map['addressLine2'] = null;
      }
      return map;
    }).toList();

    final reservations = await db.select(db.reservationsTable).get();
    exportData['reservations'] = reservations.map((e) => e.toJson()).toList();

    final recipes = await db.select(db.recipesTable).get();
    exportData['recipes'] = recipes.map((e) => e.toJson()).toList();

    final activityLogs = await db.select(db.userActivityLogsTable).get();
    exportData['user_activity_logs'] = activityLogs
        .map((e) => e.toJson())
        .toList();

    onProgress?.call(1.0, 'Export complete!');
    return exportData;
  }

  /// Writes exported JSON to a local timestamped file (or prepares string on web) and returns its path.
  Future<String> exportToFile({
    bool? includeSensitiveStaffPii,
    void Function(double progress, String status)? onProgress,
  }) async {
    final data = await exportAllTablesToJson(
      includeSensitiveStaffPii: includeSensitiveStaffPii,
      onProgress: onProgress,
    );
    onProgress?.call(0.95, 'Writing JSON export file...');

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final filename = 'coozy_backup_data_$timestamp.json';

    if (kIsWeb) {
      onProgress?.call(1.0, 'File created: $filename');
      return filename;
    }

    final tempDir = await path_provider.getTemporaryDirectory();
    final filePath = p.join(tempDir.path, filename);

    final file = File(filePath);
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));

    onProgress?.call(1.0, 'File created: ${p.basename(filePath)}');
    return filePath;
  }

  static int? parseOptionalInt(
    dynamic raw, {
    required String fieldName,
    bool allowNegative = false,
  }) {
    if (raw == null) return null;
    if (raw is! int) {
      if (raw is num && raw.isFinite && raw == raw.truncateToDouble()) {
        final v = raw.toInt();
        if (!allowNegative && v < 0) {
          throw FormatException('$fieldName must not be negative.');
        }
        return v;
      }
      throw FormatException('$fieldName must be a valid integer.');
    }
    if (!allowNegative && raw < 0) {
      throw FormatException('$fieldName must not be negative.');
    }
    return raw;
  }

  static double? parseOptionalNonNegativeDouble(
    dynamic raw, {
    required String fieldName,
    double? maxValue,
  }) {
    if (raw == null) return null;
    if (raw is! num || !raw.isFinite) {
      throw FormatException('$fieldName must be a finite number.');
    }
    final value = raw.toDouble();
    if (value < 0) {
      throw FormatException('$fieldName must not be negative.');
    }
    if (maxValue != null && value > maxValue) {
      throw FormatException('$fieldName exceeds maximum allowed ($maxValue).');
    }
    return value;
  }

  static String? parseOptionalString(dynamic raw, {required String fieldName}) {
    if (raw == null) return null;
    if (raw is! String) {
      throw FormatException('$fieldName must be a string.');
    }
    return raw;
  }

  static String? parseOptionalQuantityText(
    dynamic raw, {
    required String fieldName,
  }) {
    if (raw == null) return null;
    if (raw is String) return raw;
    if (raw is num && raw.isFinite) {
      return raw == raw.truncateToDouble()
          ? raw.toInt().toString()
          : raw.toString();
    }
    throw FormatException('$fieldName must be a string or number.');
  }

  static bool? parseOptionalBool(dynamic raw, {required String fieldName}) {
    if (raw == null) return null;
    if (raw is! bool) {
      throw FormatException('$fieldName must be a boolean.');
    }
    return raw;
  }

  /// Imports and restores database records from exported JSON map.
  Future<int> importFromJsonString(
    String jsonString, {
    void Function(double progress, String status)? onProgress,
  }) async {
    onProgress?.call(0.05, 'Parsing JSON backup...');
    final dynamic decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid JSON backup file format');
    }

    int totalImported = 0;

    await db.transaction(() async {
      // 1. Table Info
      if (decoded['table_info'] is List) {
        onProgress?.call(0.10, 'Importing Table Info...');
        for (final item in (decoded['table_info'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(item['id'], fieldName: 'table_info.id');
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'table_info.hashId',
            );
            await db
                .into(db.tableInfoTable)
                .insertOnConflictUpdate(
                  TableInfoTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    tableLabel: drift.Value(
                      parseOptionalString(
                        item['tableLabel'],
                        fieldName: 'table_info.tableLabel',
                      ),
                    ),
                    tableNo: drift.Value(
                      parseOptionalString(
                        item['tableNo'],
                        fieldName: 'table_info.tableNo',
                      ),
                    ),
                    colorValue: drift.Value(
                      parseOptionalString(
                        item['colorValue'],
                        fieldName: 'table_info.colorValue',
                      ),
                    ),
                    sortOrderIndex: drift.Value(
                      parseOptionalInt(
                        item['sortOrderIndex'],
                        fieldName: 'table_info.sortOrderIndex',
                      ),
                    ),
                    nosOfChairs: drift.Value(
                      parseOptionalInt(
                        item['nosOfChairs'],
                        fieldName: 'table_info.nosOfChairs',
                      ),
                    ),
                    isActive: drift.Value(
                      parseOptionalBool(
                        item['isActive'],
                        fieldName: 'table_info.isActive',
                      ),
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      // 2. Categories & Subcategories
      if (decoded['categories'] is List) {
        onProgress?.call(0.20, 'Importing Categories...');
        for (final item in (decoded['categories'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(item['id'], fieldName: 'categories.id');
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'categories.hashId',
            );
            await db
                .into(db.categoriesTable)
                .insertOnConflictUpdate(
                  CategoriesTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    name: drift.Value(
                      parseOptionalString(
                        item['name'],
                        fieldName: 'categories.name',
                      ),
                    ),
                    isActive: drift.Value(
                      parseOptionalBool(
                        item['isActive'],
                        fieldName: 'categories.isActive',
                      ),
                    ),
                    position: drift.Value(
                      parseOptionalInt(
                        item['position'],
                        fieldName: 'categories.position',
                      ),
                    ),
                    createdDate: drift.Value(
                      parseOptionalString(
                        item['createdDate'],
                        fieldName: 'categories.createdDate',
                      ),
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      if (decoded['subcategories'] is List) {
        onProgress?.call(0.25, 'Importing Subcategories...');
        for (final item in (decoded['subcategories'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(
              item['id'],
              fieldName: 'subcategories.id',
            );
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'subcategories.hashId',
            );
            await db
                .into(db.subcategoriesTable)
                .insertOnConflictUpdate(
                  SubcategoriesTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    name: drift.Value(
                      parseOptionalString(
                        item['name'],
                        fieldName: 'subcategories.name',
                      ),
                    ),
                    createdDate: drift.Value(
                      parseOptionalString(
                        item['createdDate'],
                        fieldName: 'subcategories.createdDate',
                      ),
                    ),
                    categoryId: drift.Value(
                      parseOptionalInt(
                        item['categoryId'],
                        fieldName: 'subcategories.categoryId',
                      ),
                    ),
                    isActive: drift.Value(
                      parseOptionalBool(
                        item['isActive'],
                        fieldName: 'subcategories.isActive',
                      ),
                    ),
                    position: drift.Value(
                      parseOptionalInt(
                        item['position'],
                        fieldName: 'subcategories.position',
                      ),
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      // 3. Menu Items & Variations
      if (decoded['menu_items'] is List) {
        onProgress?.call(0.35, 'Importing Menu Items...');
        for (final item in (decoded['menu_items'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(item['id'], fieldName: 'menu_items.id');
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'menu_items.hashId',
            );
            await db
                .into(db.menuItemsTable)
                .insertOnConflictUpdate(
                  MenuItemsTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    name: drift.Value(
                      parseOptionalString(
                            item['name'],
                            fieldName: 'menu_items.name',
                          ) ??
                          'Item',
                    ),
                    description: drift.Value(
                      parseOptionalString(
                        item['description'],
                        fieldName: 'menu_items.description',
                      ),
                    ),
                    foodType: drift.Value(
                      parseOptionalString(
                        item['foodType'],
                        fieldName: 'menu_items.foodType',
                      ),
                    ),
                    creationDate: drift.Value(
                      parseOptionalString(
                        item['creationDate'],
                        fieldName: 'menu_items.creationDate',
                      ),
                    ),
                    modificationDate: drift.Value(
                      parseOptionalString(
                        item['modificationDate'],
                        fieldName: 'menu_items.modificationDate',
                      ),
                    ),
                    duration: drift.Value(
                      parseOptionalInt(
                        item['duration'],
                        fieldName: 'menu_items.duration',
                      ),
                    ),
                    durationSeconds: drift.Value(
                      parseOptionalInt(
                        item['durationSeconds'],
                        fieldName: 'menu_items.durationSeconds',
                      ),
                    ),
                    categoryId: drift.Value(
                      parseOptionalInt(
                        item['categoryId'],
                        fieldName: 'menu_items.categoryId',
                      ),
                    ),
                    subcategoryId: drift.Value(
                      parseOptionalInt(
                        item['subcategoryId'],
                        fieldName: 'menu_items.subcategoryId',
                      ),
                    ),
                    isTodayAvailable: drift.Value(
                      parseOptionalBool(
                        item['isTodayAvailable'],
                        fieldName: 'menu_items.isTodayAvailable',
                      ),
                    ),
                    isSimpleVariation: drift.Value(
                      parseOptionalBool(
                        item['isSimpleVariation'],
                        fieldName: 'menu_items.isSimpleVariation',
                      ),
                    ),
                    costPrice: drift.Value(
                      parseOptionalNonNegativeDouble(
                        item['costPrice'],
                        fieldName: 'menu_items.costPrice',
                      ),
                    ),
                    sellingPrice: drift.Value(
                      parseOptionalNonNegativeDouble(
                        item['sellingPrice'],
                        fieldName: 'menu_items.sellingPrice',
                      ),
                    ),
                    stockQuantity: drift.Value(
                      parseOptionalNonNegativeDouble(
                        item['stockQuantity'],
                        fieldName: 'menu_items.stockQuantity',
                      ),
                    ),
                    quantity: drift.Value(
                      parseOptionalString(
                        item['quantity'],
                        fieldName: 'menu_items.quantity',
                      ),
                    ),
                    purchaseUnit: drift.Value(
                      parseOptionalString(
                        item['purchaseUnit'],
                        fieldName: 'menu_items.purchaseUnit',
                      ),
                    ),
                    sortOrderIndex: drift.Value(
                      parseOptionalInt(
                        item['sortOrderIndex'],
                        fieldName: 'menu_items.sortOrderIndex',
                      ),
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      if (decoded['menu_item_variations'] is List) {
        onProgress?.call(0.40, 'Importing Menu Item Variations...');
        for (final item in (decoded['menu_item_variations'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(
              item['id'],
              fieldName: 'menu_item_variations.id',
            );
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'menu_item_variations.hashId',
            );
            await db
                .into(db.menuItemVariationsTable)
                .insertOnConflictUpdate(
                  MenuItemVariationsTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    name: drift.Value(
                      parseOptionalString(
                        item['name'],
                        fieldName: 'menu_item_variations.name',
                      ),
                    ),
                    menuItemId: drift.Value(
                      parseOptionalInt(
                        item['menuItemId'],
                        fieldName: 'menu_item_variations.menuItemId',
                      ),
                    ),
                    quantity: drift.Value(
                      parseOptionalQuantityText(
                        item['quantity'],
                        fieldName: 'menu_item_variations.quantity',
                      ),
                    ),
                    purchaseUnit: drift.Value(
                      parseOptionalString(
                        item['purchaseUnit'],
                        fieldName: 'menu_item_variations.purchaseUnit',
                      ),
                    ),
                    isTodayAvailable: drift.Value(
                      parseOptionalBool(
                        item['isTodayAvailable'],
                        fieldName: 'menu_item_variations.isTodayAvailable',
                      ),
                    ),
                    costPrice: drift.Value(
                      parseOptionalNonNegativeDouble(
                        item['costPrice'],
                        fieldName: 'menu_item_variations.costPrice',
                      ),
                    ),
                    sellingPrice: drift.Value(
                      parseOptionalNonNegativeDouble(
                        item['sellingPrice'],
                        fieldName: 'menu_item_variations.sellingPrice',
                      ),
                    ),
                    stockQuantity: drift.Value(
                      parseOptionalInt(
                        item['stockQuantity'],
                        fieldName: 'menu_item_variations.stockQuantity',
                      ),
                    ),
                    sortOrderIndex: drift.Value(
                      parseOptionalInt(
                        item['sortOrderIndex'],
                        fieldName: 'menu_item_variations.sortOrderIndex',
                      ),
                    ),
                    duration: drift.Value(
                      parseOptionalInt(
                        item['duration'],
                        fieldName: 'menu_item_variations.duration',
                      ),
                    ),
                    durationSeconds: drift.Value(
                      parseOptionalInt(
                        item['durationSeconds'],
                        fieldName: 'menu_item_variations.durationSeconds',
                      ),
                    ),
                    creationDate: drift.Value(
                      parseOptionalString(
                        item['creationDate'],
                        fieldName: 'menu_item_variations.creationDate',
                      ),
                    ),
                    modificationDate: drift.Value(
                      parseOptionalString(
                        item['modificationDate'],
                        fieldName: 'menu_item_variations.modificationDate',
                      ),
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      // 4. Inventory
      if (decoded['inventory'] is List) {
        onProgress?.call(0.50, 'Importing Inventory...');
        for (final item in (decoded['inventory'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(item['id'], fieldName: 'inventory.id');
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'inventory.hashId',
            );
            await db
                .into(db.inventoryTable)
                .insertOnConflictUpdate(
                  InventoryTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    name: drift.Value(
                      parseOptionalString(
                        item['name'],
                        fieldName: 'inventory.name',
                      ),
                    ),
                    shortDescription: drift.Value(
                      parseOptionalString(
                        item['shortDescription'],
                        fieldName: 'inventory.shortDescription',
                      ),
                    ),
                    purchaseUnit: drift.Value(
                      parseOptionalString(
                        item['purchaseUnit'],
                        fieldName: 'inventory.purchaseUnit',
                      ),
                    ),
                    currentStock: drift.Value(
                      parseOptionalNonNegativeDouble(
                        item['currentStock'],
                        fieldName: 'inventory.currentStock',
                      ),
                    ),
                    isEnabled: drift.Value(
                      parseOptionalBool(
                            item['isEnabled'],
                            fieldName: 'inventory.isEnabled',
                          ) ??
                          true,
                    ),
                    createdDate: drift.Value(
                      parseOptionalString(
                        item['createdDate'],
                        fieldName: 'inventory.createdDate',
                      ),
                    ),
                    modifiedDate: drift.Value(
                      parseOptionalString(
                        item['modifiedDate'],
                        fieldName: 'inventory.modifiedDate',
                      ),
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      // 5. Customers & Loyalty
      if (decoded['customers'] is List) {
        onProgress?.call(0.60, 'Importing Customers...');
        for (final item in (decoded['customers'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(item['id'], fieldName: 'customers.id');
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'customers.hashId',
            );
            await db
                .into(db.customersTable)
                .insertOnConflictUpdate(
                  CustomersTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    name: drift.Value(
                      parseOptionalString(
                        item['name'],
                        fieldName: 'customers.name',
                      ),
                    ),
                    phoneNumber: drift.Value(
                      parseOptionalString(
                        item['phoneNumber'],
                        fieldName: 'customers.phoneNumber',
                      ),
                    ),
                    isoCode: drift.Value(
                      parseOptionalString(
                        item['isoCode'],
                        fieldName: 'customers.isoCode',
                      ),
                    ),
                    createdDate: drift.Value(
                      parseOptionalString(
                        item['createdDate'],
                        fieldName: 'customers.createdDate',
                      ),
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      // 6. Taxes & Discounts
      if (decoded['taxes'] is List) {
        onProgress?.call(0.70, 'Importing Taxes...');
        for (final item in (decoded['taxes'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(item['id'], fieldName: 'taxes.id');
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'taxes.hashId',
            );
            final ratePercent =
                parseOptionalNonNegativeDouble(
                  item['ratePercent'],
                  fieldName: 'taxes.ratePercent',
                  maxValue: 100.0,
                ) ??
                0.0;
            await db
                .into(db.taxesTable)
                .insertOnConflictUpdate(
                  TaxesTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    name: drift.Value(
                      parseOptionalString(
                            item['name'],
                            fieldName: 'taxes.name',
                          ) ??
                          'Tax',
                    ),
                    ratePercent: drift.Value(ratePercent),
                    isDefaultAdd: drift.Value(
                      parseOptionalBool(
                            item['isDefaultAdd'],
                            fieldName: 'taxes.isDefaultAdd',
                          ) ??
                          false,
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      if (decoded['discounts'] is List) {
        onProgress?.call(0.80, 'Importing Discounts...');
        for (final item in (decoded['discounts'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(item['id'], fieldName: 'discounts.id');
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'discounts.hashId',
            );
            final isPercentage =
                parseOptionalBool(
                  item['isPercentage'],
                  fieldName: 'discounts.isPercentage',
                ) ??
                false;
            final discountVal =
                parseOptionalNonNegativeDouble(
                  item['value'],
                  fieldName: 'discounts.value',
                  maxValue: isPercentage ? 100.0 : null,
                ) ??
                0.0;
            await db
                .into(db.discountsTable)
                .insertOnConflictUpdate(
                  DiscountsTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    name: drift.Value(
                      parseOptionalString(
                            item['name'],
                            fieldName: 'discounts.name',
                          ) ??
                          'Discount',
                    ),
                    value: drift.Value(discountVal),
                    isPercentage: drift.Value(isPercentage),
                    isDefaultAdd: drift.Value(
                      parseOptionalBool(
                            item['isDefaultAdd'],
                            fieldName: 'discounts.isDefaultAdd',
                          ) ??
                          false,
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      // 7. Payment Modes
      if (decoded['payment_modes'] is List) {
        onProgress?.call(0.90, 'Importing Payment Modes...');
        for (final item in (decoded['payment_modes'] as List)) {
          if (item is Map<String, dynamic>) {
            final id = parseOptionalInt(
              item['id'],
              fieldName: 'payment_modes.id',
            );
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'payment_modes.hashId',
            );
            await db
                .into(db.paymentModesTable)
                .insertOnConflictUpdate(
                  PaymentModesTableCompanion(
                    id: id != null
                        ? drift.Value(id)
                        : const drift.Value.absent(),
                    hashId: hashId != null
                        ? drift.Value(hashId)
                        : const drift.Value.absent(),
                    paymentMethodName: drift.Value(
                      parseOptionalString(
                            item['paymentMethodName'],
                            fieldName: 'payment_modes.paymentMethodName',
                          ) ??
                          'Cash',
                    ),
                  ),
                );
            totalImported++;
          }
        }
      }

      if (decoded['user_activity_logs'] is List) {
        onProgress?.call(0.95, 'Importing Activity Logs...');
        for (final item in (decoded['user_activity_logs'] as List)) {
          if (item is Map<String, dynamic>) {
            final hashId = parseOptionalString(
              item['hashId'],
              fieldName: 'user_activity_logs.hashId',
            );
            final actorUsername = parseOptionalString(
              item['actorUsername'],
              fieldName: 'user_activity_logs.actorUsername',
            );
            final actorDisplayName = parseOptionalString(
              item['actorDisplayName'],
              fieldName: 'user_activity_logs.actorDisplayName',
            );
            final actorRoleName = parseOptionalString(
              item['actorRoleName'],
              fieldName: 'user_activity_logs.actorRoleName',
            );
            final actorTier = parseOptionalInt(
              item['actorTier'],
              fieldName: 'user_activity_logs.actorTier',
            );
            final operationType = parseOptionalString(
              item['operationType'],
              fieldName: 'user_activity_logs.operationType',
            );
            final module = parseOptionalString(
              item['module'],
              fieldName: 'user_activity_logs.module',
            );
            final entityType = parseOptionalString(
              item['entityType'],
              fieldName: 'user_activity_logs.entityType',
            );
            final title = parseOptionalString(
              item['title'],
              fieldName: 'user_activity_logs.title',
            );
            final summary = parseOptionalString(
              item['summary'],
              fieldName: 'user_activity_logs.summary',
            );
            final dayKey = parseOptionalString(
              item['dayKey'],
              fieldName: 'user_activity_logs.dayKey',
            );
            final createdAtMs = parseOptionalInt(
              item['createdAtMs'],
              fieldName: 'user_activity_logs.createdAtMs',
            );
            if (hashId == null ||
                actorUsername == null ||
                actorDisplayName == null ||
                actorRoleName == null ||
                actorTier == null ||
                operationType == null ||
                module == null ||
                entityType == null ||
                title == null ||
                summary == null ||
                dayKey == null ||
                createdAtMs == null) {
              continue;
            }
            await db.userActivityLogsDao.upsertSyncedLog(
              UserActivityLogsTableCompanion(
                hashId: drift.Value(hashId),
                actorUserHashId: drift.Value(
                  parseOptionalString(
                    item['actorUserHashId'],
                    fieldName: 'user_activity_logs.actorUserHashId',
                  ),
                ),
                actorUsername: drift.Value(actorUsername),
                actorDisplayName: drift.Value(actorDisplayName),
                actorRoleName: drift.Value(actorRoleName),
                actorTier: drift.Value(actorTier.clamp(1, 3)),
                targetUserHashId: drift.Value(
                  parseOptionalString(
                    item['targetUserHashId'],
                    fieldName: 'user_activity_logs.targetUserHashId',
                  ),
                ),
                targetUsername: drift.Value(
                  parseOptionalString(
                    item['targetUsername'],
                    fieldName: 'user_activity_logs.targetUsername',
                  ),
                ),
                targetTier: drift.Value(
                  parseOptionalInt(
                    item['targetTier'],
                    fieldName: 'user_activity_logs.targetTier',
                  )?.clamp(1, 3),
                ),
                operationType: drift.Value(operationType),
                module: drift.Value(module),
                entityType: drift.Value(entityType),
                entityId: drift.Value(
                  parseOptionalString(
                    item['entityId'],
                    fieldName: 'user_activity_logs.entityId',
                  ),
                ),
                title: drift.Value(title),
                summary: drift.Value(summary),
                beforeAfterJson: drift.Value(
                  parseOptionalString(
                    item['beforeAfterJson'],
                    fieldName: 'user_activity_logs.beforeAfterJson',
                  ),
                ),
                dayKey: drift.Value(dayKey),
                createdAtMs: drift.Value(createdAtMs),
                createdAt: drift.Value(
                  parseOptionalString(
                        item['createdAt'],
                        fieldName: 'user_activity_logs.createdAt',
                      ) ??
                      DateTime.now().toUtc().toIso8601String(),
                ),
                updatedAt: drift.Value(
                  parseOptionalString(
                        item['updatedAt'],
                        fieldName: 'user_activity_logs.updatedAt',
                      ) ??
                      DateTime.now().toUtc().toIso8601String(),
                ),
                isDirty: drift.Value(
                  parseOptionalBool(
                        item['isDirty'],
                        fieldName: 'user_activity_logs.isDirty',
                      ) ??
                      true,
                ),
              ),
            );
            totalImported++;
          }
        }
      }
      await db.repairMenuItemVariationFlags();
    });

    core.PlatformUtils.debugLog(
      DatabaseJsonExportService,
      'JSON Backup import completed with $totalImported records restored.',
    );
    onProgress?.call(1.0, 'Import finished: $totalImported items processed.');
    return totalImported;
  }
}
