enum SyncEntityType {
  tableInfo('table_info'),
  categories('categories'),
  subcategories('subcategories'),
  menuItems('menu_items'),
  menuItemVariations('menu_item_variations'),
  combos('combos'),
  comboItems('combo_items'),
  reservations('reservations'),
  staffManagement('staff_management'),
  employees('employees'),
  attendance('attendance'),
  leaves('leaves'),
  orders('orders'),
  orderItems('order_items'),
  invoices('invoices'),
  invoiceItems('invoice_items'),
  paymentTransactions('payment_transactions'),
  customers('customers'),
  customerLoyalty('customer_loyalty'),
  inventory('inventory'),
  inventoryStockAdjustments('inventory_stock_adjustments'),
  purchases('purchases'),
  expenditures('expenditures'),
  expenditureCategories('expenditure_categories'),
  taxes('taxes'),
  discounts('discounts'),
  extraCharges('extra_charges'),
  paymentMethods('payment_methods'),
  recipes('recipes'),
  walkInWaitlist('walk_in_waitlist'),
  voidRefundLogs('void_refund_logs'),
  userActivityLogs('user_activity_logs');

  final String key;
  const SyncEntityType(this.key);

  static SyncEntityType? fromKey(String key) {
    for (final value in SyncEntityType.values) {
      if (value.key == key) return value;
    }
    return null;
  }
}
