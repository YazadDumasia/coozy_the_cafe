import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

abstract class BaseTable extends Table {
  IntColumn get createdBy => integer().nullable()();
  IntColumn get updatedBy => integer().nullable()();
  BoolColumn get isDirty => boolean().withDefault(const Constant(true))();
  TextColumn get lastSyncedAt => text().nullable()();
}

@DataClassName('TableInfoData')
@TableIndex(name: 'idx_table_info_sort_order', columns: {#sortOrderIndex})
class TableInfoTable extends BaseTable {
  @override
  String get tableName => 'table_info';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get tableLabel => text().nullable()();
  TextColumn get tableNo => text().nullable()();
  TextColumn get colorValue => text().nullable()();
  IntColumn get sortOrderIndex => integer().nullable()();
  IntColumn get nosOfChairs => integer().nullable()();
  BoolColumn get isActive => boolean().nullable()();
}

@DataClassName('Category')
@TableIndex(name: 'idx_categories_position', columns: {#position})
@TableIndex(name: 'idx_categories_name', columns: {#name})
class CategoriesTable extends BaseTable {
  @override
  String get tableName => 'menu_categories';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text().nullable()();
  BoolColumn get isActive => boolean().nullable()();
  IntColumn get position => integer().nullable()();
  TextColumn get createdDate => text().nullable()();
}

@DataClassName('Subcategory')
@TableIndex(name: 'idx_subcategories_category_id', columns: {#categoryId})
@TableIndex(name: 'idx_subcategories_position', columns: {#position})
class SubcategoriesTable extends BaseTable {
  @override
  String get tableName => 'menu_subcategories';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text().nullable()();
  TextColumn get createdDate => text().nullable()();
  IntColumn get categoryId => integer().nullable().references(
    CategoriesTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  BoolColumn get isActive => boolean().nullable()();
  IntColumn get position => integer().nullable()();
}

@DataClassName('MenuItem')
@TableIndex(name: 'idx_menu_items_category_id', columns: {#categoryId})
@TableIndex(name: 'idx_menu_items_subcategory_id', columns: {#subcategoryId})
@TableIndex(name: 'idx_menu_items_name', columns: {#name})
@TableIndex(name: 'idx_menu_items_sort_order', columns: {#sortOrderIndex})
class MenuItemsTable extends BaseTable {
  @override
  String get tableName => 'menu_items';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get foodType => text().nullable()();
  TextColumn get creationDate => text().nullable()();
  TextColumn get modificationDate => text().nullable()();
  IntColumn get duration => integer().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  IntColumn get categoryId => integer().nullable()();
  IntColumn get subcategoryId => integer().nullable()();
  BoolColumn get isTodayAvailable => boolean().nullable()();
  BoolColumn get isSimpleVariation => boolean().nullable()();
  RealColumn get costPrice => real().nullable()();
  RealColumn get sellingPrice => real().nullable()();
  RealColumn get stockQuantity => real().nullable()();
  TextColumn get quantity => text().nullable()();
  TextColumn get purchaseUnit => text().nullable()();
  IntColumn get sortOrderIndex => integer().nullable()();
}

@DataClassName('MenuItemVariation')
@TableIndex(
  name: 'idx_menu_item_variations_menu_item_id',
  columns: {#menuItemId},
)
@TableIndex(
  name: 'idx_menu_item_variations_sort_order',
  columns: {#sortOrderIndex},
)
class MenuItemVariationsTable extends BaseTable {
  @override
  String get tableName => 'menu_item_variations';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text().nullable()();
  IntColumn get menuItemId => integer().nullable().references(
    MenuItemsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get quantity => text().nullable()();
  TextColumn get purchaseUnit => text().nullable()();
  BoolColumn get isTodayAvailable => boolean().nullable()();
  RealColumn get costPrice => real().nullable()();
  RealColumn get sellingPrice => real().nullable()();
  IntColumn get stockQuantity => integer().nullable()();
  IntColumn get sortOrderIndex => integer().nullable()();
  IntColumn get duration => integer().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  TextColumn get creationDate => text().nullable()();
  TextColumn get modificationDate => text().nullable()();
}

@DataClassName('MenuItemReview')
@TableIndex(name: 'idx_menu_item_reviews_item_id', columns: {#itemId})
@TableIndex(name: 'idx_menu_item_reviews_customer_id', columns: {#customerId})
class MenuItemReviewsTable extends BaseTable {
  @override
  String get tableName => 'menu_item_reviews';
  IntColumn get id => integer()();
  IntColumn get itemId => integer().nullable()();
  IntColumn get customerId => integer().nullable()();
  RealColumn get rating => real().nullable()();
  TextColumn get reviewText => text().nullable()();
  DateTimeColumn get reviewDate => dateTime().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('InventoryItem')
@TableIndex(name: 'idx_inventory_name', columns: {#name})
class InventoryTable extends BaseTable {
  @override
  String get tableName => 'inventory';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text().nullable()();
  TextColumn get shortDescription => text().nullable()();
  TextColumn get purchaseUnit => text().nullable()();
  RealColumn get currentStock => real().nullable()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get createdDate => text().nullable()();
  TextColumn get modifiedDate => text().nullable()();
}

@DataClassName('InventoryStockAdjustment')
@TableIndex(name: 'idx_stock_adjustment_inventoryId', columns: {#inventoryId})
@TableIndex(name: 'idx_stock_adjustment_date', columns: {#createdDate})
class InventoryStockAdjustmentsTable extends BaseTable {
  @override
  String get tableName => 'inventory_stock_adjustments';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get inventoryId =>
      integer().nullable().references(InventoryTable, #id)();
  TextColumn get inventoryName => text().nullable()();
  TextColumn get adjustmentType => text().nullable()(); // 'add' or 'remove'
  RealColumn get adjustedQty => real().nullable()();
  RealColumn get previousStock => real().nullable()();
  RealColumn get newStock => real().nullable()();
  TextColumn get reason => text().nullable()();
  TextColumn get createdDate => text().nullable()();
}

@DataClassName('PurchaseRecord')
@TableIndex(name: 'idx_purchase_inventoryId', columns: {#inventoryId})
@TableIndex(name: 'idx_purchase_datetime', columns: {#purchaseDateTime})
class PurchaseTable extends BaseTable {
  @override
  String get tableName => 'purchase';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get inventoryId =>
      integer().nullable().references(InventoryTable, #id)();
  TextColumn get name => text().nullable()();
  TextColumn get purchaseUnit => text().nullable()();
  RealColumn get purchaseQty => real().nullable()();
  TextColumn get purchaseDateTime => text().nullable()();
  RealColumn get purchasePrice => real().nullable()();
  TextColumn get createdDate => text().nullable()();
  TextColumn get modifiedDate => text().nullable()();
}

@DataClassName('Customer')
@TableIndex(name: 'idx_customers_name', columns: {#name})
@TableIndex(name: 'idx_customers_phone', columns: {#phoneNumber})
class CustomersTable extends BaseTable {
  @override
  String get tableName => 'customers';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text().nullable()();
  TextColumn get phoneNumber => text().nullable()();
  TextColumn get isoCode => text().nullable()();
  TextColumn get createdDate => text().nullable()();
}

@DataClassName('Order')
@TableIndex(name: 'idx_orders_table_info_id', columns: {#tableInfoId})
@TableIndex(name: 'idx_orders_customer_id', columns: {#customerId})
@TableIndex(name: 'idx_orders_status', columns: {#status})
@TableIndex(name: 'idx_orders_creation_date', columns: {#creationDate})
@TableIndex(name: 'idx_orders_reservation_id', columns: {#reservationId})
class OrdersTable extends BaseTable {
  @override
  String get tableName => 'orders';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get tableInfoId =>
      integer().nullable().references(TableInfoTable, #id)();
  TextColumn get tableNameText => text().nullable()();
  TextColumn get creationDate => text().nullable()();
  TextColumn get modificationDate => text().nullable()();
  BoolColumn get isCanceled => boolean().nullable()();
  BoolColumn get isDeleted => boolean().nullable()();
  TextColumn get status => text().nullable()();
  TextColumn get orderType => text().nullable()();
  TextColumn get paymentMethodName => text().nullable()();
  TextColumn get paymentMethodDetails => text().nullable()();
  RealColumn get cashReceived =>
      real().nullable().withDefault(const Constant(0.0))();
  RealColumn get changeAmount =>
      real().nullable().withDefault(const Constant(0.0))();
  RealColumn get subtotalAmount =>
      real().nullable().withDefault(const Constant(0.0))();
  RealColumn get discountAmount =>
      real().nullable().withDefault(const Constant(0.0))();
  RealColumn get taxAmount =>
      real().nullable().withDefault(const Constant(0.0))();
  RealColumn get otherChargesAmount =>
      real().nullable().withDefault(const Constant(0.0))();
  RealColumn get grandTotal =>
      real().nullable().withDefault(const Constant(0.0))();
  TextColumn get deliveryAddress => text().nullable()();
  IntColumn get customerId =>
      integer().nullable().references(CustomersTable, #id)();
  TextColumn get customerName => text().nullable()();
  TextColumn get phoneNumber => text().nullable()();
  TextColumn get isoCode => text().nullable()();
  IntColumn get reservationId => integer().nullable().references(
    ReservationsTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get placedAt => text().nullable()();
  TextColumn get preparationStartedAt => text().nullable()();
  TextColumn get readyAt => text().nullable()();
  TextColumn get servedAt => text().nullable()();
}

@DataClassName('OrderItem')
@TableIndex(name: 'idx_order_items_order_id', columns: {#orderId})
@TableIndex(name: 'idx_order_items_item_id', columns: {#itemId})
@TableIndex(name: 'idx_order_items_menu_item_id', columns: {#menuItemId})
@TableIndex(
  name: 'idx_order_items_variation_id',
  columns: {#selectedVariationId},
)
@TableIndex(name: 'idx_order_items_status', columns: {#status})
class OrderItemsTable extends BaseTable {
  @override
  String get tableName => 'order_items';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().nullable().references(OrdersTable, #id)();
  @ReferenceName('orderItemsByItemId')
  IntColumn get itemId =>
      integer().nullable().references(MenuItemsTable, #id)();
  IntColumn get quantity => integer().nullable()();
  RealColumn get sellingPrice => real().nullable()();
  RealColumn get costPrice => real().nullable()();
  TextColumn get status => text().nullable()();
  BoolColumn get isMenuItem => boolean().nullable()();
  @ReferenceName('orderItemsByMenuItemId')
  IntColumn get menuItemId =>
      integer().nullable().references(MenuItemsTable, #id)();
  IntColumn get selectedVariationId => integer().nullable().references(
    MenuItemVariationsTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get remarks => text().nullable()();
  BoolColumn get isParcel => boolean().withDefault(const Constant(false))();
  TextColumn get creationDate => text().nullable()();
  TextColumn get placedAt => text().nullable()();
  TextColumn get preparationStartedAt => text().nullable()();
  TextColumn get readyAt => text().nullable()();
  TextColumn get servedAt => text().nullable()();
}

@DataClassName('PaymentMode')
@TableIndex(name: 'idx_payment_modes_name', columns: {#paymentMethodName})
@TableIndex(name: 'idx_payment_modes_hash', columns: {#hashId})
class PaymentModesTable extends BaseTable {
  @override
  String get tableName => 'payment_modes';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get paymentMethodName => text()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
}

@DataClassName('Invoice')
@TableIndex(name: 'idx_invoices_orderId', columns: {#orderId})
@TableIndex(name: 'idx_invoices_customerId', columns: {#customerId})
@TableIndex(name: 'idx_invoices_paymentModeId', columns: {#paymentModeId})
@TableIndex(
  name: 'idx_invoices_search',
  columns: {#hashId, #customerName, #phoneNumber},
)
@TableIndex(name: 'idx_invoices_createdDate', columns: {#createdDate})
@TableIndex(
  name: 'idx_invoices_feed_cursor',
  columns: {#isDeleted, #dayKey, #createdAtMs, #id},
)
class InvoicesTable extends BaseTable {
  @override
  String get tableName => 'invoices';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId => integer().nullable().references(
    OrdersTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  RealColumn get taxPercentage => real().withDefault(const Constant(0.0))();
  IntColumn get discountType => integer().withDefault(const Constant(0))();
  RealColumn get discountAmount => real().withDefault(const Constant(0.0))();
  RealColumn get totalCost => real().withDefault(const Constant(0.0))();
  RealColumn get taxCost => real().withDefault(const Constant(0.0))();
  RealColumn get taxableAmount => real().withDefault(const Constant(0.0))();
  RealColumn get netPaymentAmount => real().withDefault(const Constant(0.0))();
  TextColumn get createdDate => text().nullable()();
  TextColumn get modifiedDate => text().nullable()();
  IntColumn get customerId => integer().nullable().references(
    CustomersTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get customerName => text().nullable()();
  TextColumn get phoneNumber => text().nullable()();
  TextColumn get isoCode => text().nullable()();
  IntColumn get paymentModeId => integer().nullable().references(
    PaymentModesTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get paymentMethodName => text().nullable()();
  RealColumn get recordAmountPaid => real().withDefault(const Constant(0.0))();
  TextColumn get paymentMethodDetails => text().nullable()();
  RealColumn get cashReceived =>
      real().nullable().withDefault(const Constant(0.0))();
  RealColumn get changeAmount =>
      real().nullable().withDefault(const Constant(0.0))();
  BoolColumn get isDeleted =>
      boolean().nullable().withDefault(const Constant(false))();
  TextColumn get dayKey => text().nullable()();
  IntColumn get createdAtMs => integer().nullable()();
}

@DataClassName('DailyInvoiceSummary')
class DailyInvoiceSummariesTable extends Table {
  @override
  String get tableName => 'daily_invoice_summaries';

  TextColumn get dayKey => text()();
  IntColumn get invoiceCount => integer().withDefault(const Constant(0))();
  RealColumn get receivedTotal => real().withDefault(const Constant(0.0))();
  TextColumn get updatedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {dayKey};
}

@DataClassName('InvoiceItem')
@TableIndex(name: 'idx_invoiceItems_invoiceId', columns: {#invoiceId})
@TableIndex(name: 'idx_invoiceItems_item_id', columns: {#itemId})
class InvoiceItemsTable extends BaseTable {
  @override
  String get tableName => 'invoice_items';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get invoiceId => integer().nullable().references(
    InvoicesTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get orderItemId => integer().nullable()();
  IntColumn get itemId => integer().nullable()();
  TextColumn get itemName => text().nullable()();
  IntColumn get quantity => integer().nullable()();
  RealColumn get sellingPrice => real().nullable()();
  RealColumn get totalPrice => real().nullable()();
  RealColumn get taxPercentage => real().nullable()();
  RealColumn get taxAmount => real().nullable()();
  RealColumn get discountAmount => real().nullable()();
  TextColumn get createdDate => text().nullable()();
}

@DataClassName('PaymentTransaction')
@TableIndex(name: 'idx_paymentTransactions_invoiceId', columns: {#invoiceId})
@TableIndex(
  name: 'idx_paymentTransactions_paymentModeId',
  columns: {#paymentModeId},
)
class PaymentTransactionsTable extends BaseTable {
  @override
  String get tableName => 'payment_transactions';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get invoiceId => integer().nullable().references(
    InvoicesTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get paymentModeId =>
      integer().nullable().references(PaymentModesTable, #id)();
  TextColumn get paymentMethodName => text().nullable()();
  RealColumn get amount => real().nullable()();
  TextColumn get transactionReference => text().nullable()();
  TextColumn get paymentStatus => text().nullable()();
  TextColumn get createdDate => text().nullable()();
}

@DataClassName('Recipe')
@TableIndex(name: 'idx_recipes_id', columns: {#id})
@TableIndex(name: 'idx_recipes_original_name', columns: {#recipeOriginalName})
@TableIndex(name: 'idx_recipes_bookmark', columns: {#isBookmark})
@TableIndex(
  name: 'idx_recipes_translated_ingredient_list',
  columns: {#recipeTranslatedIngredientList},
)
class RecipesTable extends BaseTable {
  @override
  String get tableName => 'recipes';
  IntColumn get recipeId => integer().autoIncrement()();
  IntColumn get id => integer().nullable()();
  TextColumn get recipeOriginalName => text().nullable()();
  TextColumn get translatedRecipeName => text().nullable()();
  TextColumn get recipeOriginalIngredients => text().nullable()();
  TextColumn get recipeTranslatedIngredientList => text().nullable()();
  TextColumn get recipeTranslatedIngredients => text().nullable()();
  IntColumn get recipePreparationTimeInMins => integer().nullable()();
  IntColumn get recipeCookingTimeInMins => integer().nullable()();
  IntColumn get recipeTotalTimeInMins => integer().nullable()();
  IntColumn get recipeServings => integer().nullable()();
  TextColumn get recipeCuisine => text().nullable()();
  TextColumn get recipeCourse => text().nullable()();
  TextColumn get recipeDiet => text().nullable()();
  TextColumn get recipeOriginalInstructions => text().nullable()();
  TextColumn get recipeTranslatedInstructions => text().nullable()();
  TextColumn get recipeReferenceUrl => text().nullable()();
  BoolColumn get isBookmark => boolean().nullable()();
}

@DataClassName('RecipeImage')
class RecipeImagesTable extends BaseTable {
  @override
  String get tableName => 'recipe_images';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get recipeId => integer().nullable().references(
    RecipesTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get fileName => text()();
  TextColumn get base64Data => text()();
}

@DataClassName('Employee')
@TableIndex(name: 'idx_employee_name', columns: {#name})
@TableIndex(name: 'idx_employee_phone', columns: {#phoneNumber}, unique: true)
@TableIndex(name: 'idx_employee_position', columns: {#position})
@TableIndex(name: 'idx_employee_joining_date', columns: {#joiningDate})
@TableIndex(name: 'idx_employee_deleted', columns: {#isDeleted})
class EmployeesTable extends BaseTable {
  @override
  String get tableName => 'employees';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text().nullable()();
  TextColumn get creationDate => text().nullable()();
  TextColumn get modificationDate => text().nullable()();
  TextColumn get phoneNumber => text().nullable()();
  TextColumn get isoCode => text().nullable()();
  TextColumn get position => text().nullable()();
  TextColumn get joiningDate => text().nullable()();
  TextColumn get leavingDate => text().nullable()();
  TextColumn get startWorkingTime => text().nullable()();
  TextColumn get endWorkingTime => text().nullable()();
  TextColumn get workingHours => text().nullable()();
  TextColumn get email => text().nullable()();
  RealColumn get salary => real().nullable()();
  TextColumn get addressLine1 => text().nullable()();
  TextColumn get addressLine2 => text().nullable()();
  TextColumn get idProof => text().nullable()();
  TextColumn get idProofNumber => text().nullable()();
  IntColumn get totalLeaves => integer().nullable()();
  BoolColumn get isDeleted => boolean().nullable()();
}

@DataClassName('AttendanceRecord')
@TableIndex(name: 'idx_attendance_employee', columns: {#employeeId})
@TableIndex(name: 'idx_attendance_status', columns: {#currentStatus})
@TableIndex(name: 'idx_attendance_checkin', columns: {#checkIn})
@TableIndex(name: 'idx_attendance_deleted', columns: {#isDeleted})
@TableIndex(
  name: 'idx_attendance_employee_checkin',
  columns: {#employeeId, #checkIn},
)
class AttendanceTable extends BaseTable {
  @override
  String get tableName => 'attendance';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get employeeId =>
      integer().nullable().references(EmployeesTable, #id)();
  TextColumn get employeeName => text().nullable()();
  TextColumn get employeePosition => text().nullable()();
  IntColumn get currentStatus => integer().nullable()();
  TextColumn get creationDate => text().nullable()();
  TextColumn get modificationDate => text().nullable()();
  TextColumn get checkIn => text().nullable()();
  TextColumn get checkOut => text().nullable()();
  TextColumn get employeeWorkingDurations => text().nullable()();
  TextColumn get workingTimeDurations => text().nullable()();
  BoolColumn get isDeleted => boolean().nullable()();
}

@DataClassName('LeaveRecord')
@TableIndex(name: 'idx_leave_employee', columns: {#employeeId})
@TableIndex(name: 'idx_leave_status', columns: {#currentStatus})
@TableIndex(name: 'idx_leave_start_date', columns: {#startDate})
@TableIndex(name: 'idx_leave_end_date', columns: {#endDate})
@TableIndex(name: 'idx_leave_deleted', columns: {#isDeleted})
@TableIndex(
  name: 'idx_leave_employee_date',
  columns: {#employeeId, #startDate, #endDate},
)
class LeavesTable extends BaseTable {
  @override
  String get tableName => 'leaves';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get employeeId =>
      integer().nullable().references(EmployeesTable, #id)();
  TextColumn get employeeName => text().nullable()();
  TextColumn get employeePosition => text().nullable()();
  IntColumn get currentStatus => integer().nullable()();
  TextColumn get creationDate => text().nullable()();
  TextColumn get modificationDate => text().nullable()();
  TextColumn get startDate => text().nullable()();
  TextColumn get endDate => text().nullable()();
  TextColumn get reason => text().nullable()();
  BoolColumn get isDeleted => boolean().nullable()();
}

@DataClassName('Reservation')
@TableIndex(name: 'idx_reservations_customer_id', columns: {#customerId})
@TableIndex(name: 'idx_reservations_table_id', columns: {#tableId})
@TableIndex(name: 'idx_reservations_status', columns: {#status})
@TableIndex(name: 'idx_reservations_datetime', columns: {#reservationDateTime})
class ReservationsTable extends BaseTable {
  @override
  String get tableName => 'reservations';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get customerName => text().nullable()();
  TextColumn get phoneNumber => text().nullable()();
  TextColumn get isoCode => text().nullable()();
  IntColumn get customerId => integer().nullable().references(
    CustomersTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get tableId => integer().nullable().references(
    TableInfoTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get tableReservedName => text().named('tableName').nullable()();
  TextColumn get reservationDateTime => text().nullable()();
  IntColumn get numberOfPeople => integer().nullable()();
  IntColumn get status => integer().nullable()();
  TextColumn get occasion => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get creationDate => text().nullable()();
  TextColumn get modificationDate => text().nullable()();
}

@DataClassName('UserRole')
@TableIndex(name: 'idx_roles_name', columns: {#name})
class RolesTable extends Table {
  @override
  String get tableName => 'roles';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  TextColumn get description => text().nullable()();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
  TextColumn get updatedAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('UserLogin')
@TableIndex(name: 'idx_user_logins_role_id', columns: {#roleId})
@TableIndex(name: 'idx_user_logins_username', columns: {#username})
@TableIndex(name: 'idx_user_logins_email', columns: {#email})
class UserLoginsTable extends Table {
  @override
  String get tableName => 'user_logins';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get firstName => text()();
  TextColumn get lastName => text()();
  TextColumn get username => text().unique()();
  TextColumn get email => text().unique()();
  TextColumn get phoneNumber => text().nullable()();
  TextColumn get isoCode => text().nullable()();
  TextColumn get gender => text().nullable()();
  TextColumn get passwordHash => text()();
  DateTimeColumn get birthDate => dateTime().nullable()();
  IntColumn get roleId => integer().nullable().references(
    RolesTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
  TextColumn get updatedAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('UserPermission')
@TableIndex(name: 'idx_permissions_name', columns: {#name})
class PermissionsTable extends Table {
  @override
  String get tableName => 'permissions';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  TextColumn get description => text().nullable()();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('RolePermission')
@TableIndex(name: 'idx_role_permissions_role_id', columns: {#roleId})
@TableIndex(
  name: 'idx_role_permissions_permission_id',
  columns: {#permissionId},
)
class RolePermissionsTable extends Table {
  @override
  String get tableName => 'role_permissions';
  IntColumn get id => integer().autoIncrement()();
  IntColumn get roleId =>
      integer().references(RolesTable, #id, onDelete: KeyAction.cascade)();
  IntColumn get permissionId => integer().references(
    PermissionsTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('TaxTableData')
@TableIndex(name: 'idx_taxes_name', columns: {#name})
class TaxesTable extends BaseTable {
  @override
  String get tableName => 'taxes';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text()();
  RealColumn get ratePercent => real()();
  BoolColumn get isDefaultAdd => boolean().withDefault(const Constant(false))();
}

@DataClassName('DiscountTableData')
@TableIndex(name: 'idx_discounts_name', columns: {#name})
class DiscountsTable extends BaseTable {
  @override
  String get tableName => 'discounts';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text()();
  RealColumn get value => real()();
  BoolColumn get isPercentage => boolean().withDefault(const Constant(false))();
  BoolColumn get isDefaultAdd => boolean().withDefault(const Constant(false))();
}

@DataClassName('ExtraChargeTableData')
@TableIndex(name: 'idx_extra_charges_name', columns: {#name})
class ExtraChargesTable extends BaseTable {
  @override
  String get tableName => 'extra_charges';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text()();
  RealColumn get value => real()();
  BoolColumn get isPercentage => boolean().withDefault(const Constant(false))();
  BoolColumn get isDefaultAdd => boolean().withDefault(const Constant(false))();
}

@DataClassName('PaymentMethodTableData')
@TableIndex(name: 'idx_payment_methods_name', columns: {#name})
class PaymentMethodsTable extends BaseTable {
  @override
  String get tableName => 'payment_methods';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text()();
  IntColumn get iconCodePoint => integer()();
  TextColumn get iconFontFamily => text().nullable()();
  TextColumn get iconFontPackage => text().nullable()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
}

@DataClassName('ExpenditureCategoryTableData')
@TableIndex(name: 'idx_expenditure_categories_type', columns: {#type})
@TableIndex(name: 'idx_expenditure_categories_name', columns: {#name})
class ExpenditureCategoriesTable extends BaseTable {
  @override
  String get tableName => 'expenditure_categories';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'EXPENSE' or 'INCOME'
  IntColumn get iconCodePoint => integer().nullable()();
  TextColumn get iconFontFamily => text().nullable()();
  TextColumn get colorHex => text().nullable()();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('ExpenditureTableData')
@TableIndex(name: 'idx_expenditures_type', columns: {#type})
@TableIndex(name: 'idx_expenditures_date', columns: {#date})
@TableIndex(name: 'idx_expenditures_category_id', columns: {#categoryId})
@TableIndex(name: 'idx_expenditures_is_deleted', columns: {#isDeleted})
class ExpendituresTable extends BaseTable {
  @override
  String get tableName => 'expenditures';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get type => text()(); // 'EXPENSE' or 'INCOME'
  IntColumn get categoryId => integer().nullable().references(
    ExpenditureCategoriesTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get categoryName => text()();
  RealColumn get amount => real()();
  TextColumn get partyName => text().nullable()(); // Person or vendor name
  TextColumn get date => text()(); // ISO8601 date-time string
  TextColumn get paymentMethod => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get referenceType =>
      text().nullable()(); // 'MANUAL', 'PURCHASE', 'SALARY', 'ORDER'
  IntColumn get referenceId => integer().nullable()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
  TextColumn get modifiedAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('CustomerLoyaltyData')
@TableIndex(name: 'idx_loyalty_customer_id', columns: {#customerId})
class CustomerLoyaltyTable extends BaseTable {
  @override
  String get tableName => 'customer_loyalty';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get customerId => integer().unique().references(
    CustomersTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get pointsBalance => integer().withDefault(const Constant(0))();
  IntColumn get lifetimePointsEarned =>
      integer().withDefault(const Constant(0))();
  IntColumn get lifetimePointsRedeemed =>
      integer().withDefault(const Constant(0))();
  TextColumn get tier => text().withDefault(
    const Constant('Bronze'),
  )(); // Bronze, Silver, Gold, VIP
  RealColumn get totalSpent => real().withDefault(const Constant(0.0))();
  IntColumn get totalVisits => integer().withDefault(const Constant(0))();
  TextColumn get lastVisitDate => text().nullable()();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
  TextColumn get modifiedAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('LoyaltyTransactionData')
@TableIndex(name: 'idx_loyalty_tx_customer_id', columns: {#customerId})
@TableIndex(name: 'idx_loyalty_tx_date', columns: {#createdDate})
class LoyaltyTransactionsTable extends BaseTable {
  @override
  String get tableName => 'loyalty_transactions';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get customerId =>
      integer().references(CustomersTable, #id, onDelete: KeyAction.cascade)();
  IntColumn get orderId => integer().nullable().references(OrdersTable, #id)();
  IntColumn get invoiceId =>
      integer().nullable().references(InvoicesTable, #id)();
  TextColumn get transactionType =>
      text()(); // 'EARNED', 'REDEEMED', 'ADJUSTED'
  IntColumn get points => integer()(); // Positive for earned/adjusted, positive amount deducted for redeemed
  RealColumn get billAmount => real().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get createdDate =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('ComboData')
@TableIndex(name: 'idx_combos_is_active', columns: {#isActive})
@TableIndex(name: 'idx_combos_sort_order', columns: {#sortOrderIndex})
class CombosTable extends BaseTable {
  @override
  String get tableName => 'combos';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  RealColumn get originalPrice => real().withDefault(const Constant(0.0))();
  RealColumn get sellingPrice => real().withDefault(const Constant(0.0))();
  IntColumn get duration => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrderIndex => integer().nullable()();
  TextColumn get creationDate => text().nullable()();
  TextColumn get modificationDate => text().nullable()();
}

@DataClassName('ComboItemData')
@TableIndex(name: 'idx_combo_items_combo_id', columns: {#comboId})
@TableIndex(name: 'idx_combo_items_menu_item_id', columns: {#menuItemId})
class ComboItemsTable extends BaseTable {
  @override
  String get tableName => 'combo_items';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get comboId =>
      integer().references(CombosTable, #id, onDelete: KeyAction.cascade)();
  IntColumn get menuItemId =>
      integer().references(MenuItemsTable, #id, onDelete: KeyAction.cascade)();
  IntColumn get variationId => integer().nullable().references(
    MenuItemVariationsTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
}

@DataClassName('StockThresholdData')
@TableIndex(name: 'idx_stock_threshold_inventory_id', columns: {#inventoryId})
class StockThresholdsTable extends BaseTable {
  @override
  String get tableName => 'stock_thresholds';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get inventoryId => integer().unique().references(
    InventoryTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  RealColumn get minThreshold => real().withDefault(const Constant(5.0))();
  RealColumn get reorderQuantity => real().withDefault(const Constant(20.0))();
  BoolColumn get isAutoReorderEnabled =>
      boolean().withDefault(const Constant(false))();
  TextColumn get preferredSupplier => text().nullable()();
  RealColumn get preferredUnitCost => real().nullable()();
  TextColumn get createdDate => text().nullable()();
  TextColumn get modifiedDate => text().nullable()();
}

@DataClassName('StockAlertData')
@TableIndex(name: 'idx_stock_alert_inventory_id', columns: {#inventoryId})
@TableIndex(name: 'idx_stock_alert_status', columns: {#status})
@TableIndex(name: 'idx_stock_alert_created_date', columns: {#createdDate})
class StockAlertsTable extends BaseTable {
  @override
  String get tableName => 'stock_alerts';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get inventoryId =>
      integer().references(InventoryTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get inventoryName => text()();
  RealColumn get currentStock => real()();
  RealColumn get minThreshold => real()();
  TextColumn get purchaseUnit => text().nullable()();
  TextColumn get severity => text().withDefault(
    const Constant('warning'),
  )(); // 'warning', 'critical', 'out_of_stock'
  TextColumn get status => text().withDefault(
    const Constant('active'),
  )(); // 'active', 'reordered', 'dismissed'
  TextColumn get createdDate => text().nullable()();
  TextColumn get resolvedDate => text().nullable()();
  TextColumn get remarks => text().nullable()();
}

@DataClassName('SyncQueueEntry')
@TableIndex(name: 'idx_sync_queue_status', columns: {#status})
@TableIndex(name: 'idx_sync_queue_entity_type', columns: {#entityType})
@TableIndex(name: 'idx_sync_queue_created_at', columns: {#createdAt})
class SyncQueueTable extends BaseTable {
  @override
  String get tableName => 'sync_queue';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => text()(); // e.g., 'table_info', 'categories', 'menu_items', 'orders', 'invoices', 'reservations', 'combos'
  TextColumn get operation =>
      text()(); // 'CREATE', 'UPDATE', 'DELETE', 'REORDER'
  TextColumn get recordHashId => text().nullable()();
  TextColumn get payload => text()(); // JSON string
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(
    const Constant('PENDING'),
  )(); // 'PENDING', 'PROCESSING', 'FAILED', 'COMPLETED'
  TextColumn get lastError => text().nullable()();
  TextColumn get lastAttemptAt => text().nullable()();
}

@DataClassName('WalkInWaitlistEntryData')
@TableIndex(name: 'idx_walk_in_waitlist_status', columns: {#status})
@TableIndex(name: 'idx_walk_in_waitlist_joined_at', columns: {#joinedAt})
class WalkInWaitlistTable extends BaseTable {
  @override
  String get tableName => 'walk_in_waitlist';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get guestName => text()();
  IntColumn get partySize => integer().withDefault(const Constant(2))();
  TextColumn get phoneNumber => text().nullable()();
  TextColumn get seatingPreference => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get status => text().withDefault(
    const Constant('waiting'),
  )(); // 'waiting', 'seated', 'cancelled', 'no_show'
  IntColumn get assignedTableId => integer().nullable().references(
    TableInfoTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get assignedTableName => text().nullable()();
  TextColumn get joinedAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
  TextColumn get seatedAt => text().nullable()();
  TextColumn get modificationDate => text().nullable()();
}

@DataClassName('VoidRefundLogData')
@TableIndex(name: 'idx_void_refund_event_type', columns: {#eventType})
@TableIndex(name: 'idx_void_refund_created_at', columns: {#createdAt})
@TableIndex(name: 'idx_void_refund_order_id', columns: {#orderId})
@TableIndex(name: 'idx_void_refund_invoice_id', columns: {#invoiceId})
class VoidRefundLogsTable extends BaseTable {
  @override
  String get tableName => 'void_refund_logs';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get eventType => text()(); // 'item_void', 'order_cancel', 'invoice_void', 'refund', 'invoice_edit'
  TextColumn get referenceType => text()(); // 'order_item', 'order', 'invoice'
  IntColumn get referenceId => integer().nullable()();
  IntColumn get orderId => integer().nullable()();
  IntColumn get invoiceId => integer().nullable()();
  TextColumn get tableLabel => text().named('table_name').nullable()();
  TextColumn get itemName => text().nullable()();
  IntColumn get quantity => integer().withDefault(const Constant(1))();
  RealColumn get amountAffected => real().withDefault(const Constant(0.0))();
  TextColumn get reasonCode => text()();
  TextColumn get reasonLabel => text()();
  TextColumn get customNotes => text().nullable()();
  TextColumn get performedBy => text().nullable()();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('AiChatSessionData')
@TableIndex(name: 'idx_ai_chat_sessions_updated_at', columns: {#updatedAt})
@TableIndex(name: 'idx_ai_chat_sessions_is_deleted', columns: {#isDeleted})
class AiChatSessionsTable extends Table {
  @override
  String get tableName => 'ai_chat_sessions';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  TextColumn get title => text()();
  TextColumn get modelId => text().nullable()();
  TextColumn get userRole => text()();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
  TextColumn get updatedAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
}

@DataClassName('AiChatMessageData')
@TableIndex(name: 'idx_ai_chat_messages_session_id', columns: {#sessionId})
@TableIndex(name: 'idx_ai_chat_messages_created_at', columns: {#createdAt})
class AiChatMessagesTable extends Table {
  @override
  String get tableName => 'ai_chat_messages';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get sessionId => integer().references(
    AiChatSessionsTable,
    #id,
    onDelete: KeyAction.cascade,
  )();
  TextColumn get role => text()();
  TextColumn get content => text()();
  TextColumn get toolSummariesJson => text().nullable()();
  TextColumn get thinkingContent => text().nullable()();
  TextColumn get imagePath => text().nullable()();
  BoolColumn get isError => boolean().withDefault(const Constant(false))();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}

@DataClassName('UserActivityLogData')
@TableIndex(
  name: 'idx_user_activity_logs_created',
  columns: {
    IndexedColumn(#createdAtMs, orderBy: OrderingMode.desc),
    IndexedColumn(#id, orderBy: OrderingMode.desc),
  },
)
@TableIndex(
  name: 'idx_user_activity_logs_tier_created',
  columns: {
    #actorTier,
    #targetTier,
    IndexedColumn(#createdAtMs, orderBy: OrderingMode.desc),
    IndexedColumn(#id, orderBy: OrderingMode.desc),
  },
)
@TableIndex(
  name: 'idx_user_activity_logs_day_created',
  columns: {
    #dayKey,
    IndexedColumn(#createdAtMs, orderBy: OrderingMode.desc),
    IndexedColumn(#id, orderBy: OrderingMode.desc),
  },
)
@TableIndex(
  name: 'idx_user_activity_logs_day_tier_created',
  columns: {
    #dayKey,
    #actorTier,
    IndexedColumn(#createdAtMs, orderBy: OrderingMode.desc),
    IndexedColumn(#id, orderBy: OrderingMode.desc),
  },
)
@TableIndex(
  name: 'idx_user_activity_logs_actor_created',
  columns: {
    #actorUserId,
    IndexedColumn(#createdAtMs, orderBy: OrderingMode.desc),
    IndexedColumn(#id, orderBy: OrderingMode.desc),
  },
)
@TableIndex(
  name: 'idx_user_activity_logs_target_created',
  columns: {
    #targetUserId,
    IndexedColumn(#createdAtMs, orderBy: OrderingMode.desc),
    IndexedColumn(#id, orderBy: OrderingMode.desc),
  },
)
@TableIndex(
  name: 'idx_user_activity_logs_op_created',
  columns: {
    #operationType,
    IndexedColumn(#createdAtMs, orderBy: OrderingMode.desc),
    IndexedColumn(#id, orderBy: OrderingMode.desc),
  },
)
@TableIndex(
  name: 'idx_user_activity_logs_module_created',
  columns: {
    #module,
    IndexedColumn(#createdAtMs, orderBy: OrderingMode.desc),
    IndexedColumn(#id, orderBy: OrderingMode.desc),
  },
)
@TableIndex(
  name: 'idx_user_activity_logs_dirty',
  columns: {#isDirty, #createdAtMs},
)
class UserActivityLogsTable extends BaseTable {
  @override
  String get tableName => 'user_activity_logs';
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hashId =>
      text().unique().clientDefault(() => const Uuid().v8())();
  IntColumn get actorUserId => integer().nullable().references(
    UserLoginsTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get actorUserHashId => text().nullable()();
  TextColumn get actorUsername => text()();
  TextColumn get actorDisplayName => text()();
  TextColumn get actorRoleName => text()();
  IntColumn get actorTier => integer()();
  IntColumn get targetUserId => integer().nullable().references(
    UserLoginsTable,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get targetUserHashId => text().nullable()();
  TextColumn get targetUsername => text().nullable()();
  IntColumn get targetTier => integer().nullable()();
  TextColumn get operationType => text()();
  TextColumn get module => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get summary => text()();
  TextColumn get beforeAfterJson => text().nullable()();
  TextColumn get dayKey => text()();
  IntColumn get createdAtMs => integer()();
  TextColumn get createdAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
  TextColumn get updatedAt =>
      text().clientDefault(() => DateTime.now().toUtc().toIso8601String())();
}
