import 'package:equatable/equatable.dart';

import 'sales_trend_entry.dart';

sealed class ReportDrillDownQuery extends Equatable {
  const ReportDrillDownQuery();

  String get startIso;
  String get endIso;
}

final class CategoryDrillDownQuery extends ReportDrillDownQuery {
  const CategoryDrillDownQuery({
    required this.categoryName,
    required this.startIso,
    required this.endIso,
  });

  final String categoryName;
  @override
  final String startIso;
  @override
  final String endIso;

  @override
  List<Object?> get props => [categoryName, startIso, endIso];
}

final class MenuItemDrillDownQuery extends ReportDrillDownQuery {
  const MenuItemDrillDownQuery({
    required this.itemName,
    required this.startIso,
    required this.endIso,
  });

  final String itemName;
  @override
  final String startIso;
  @override
  final String endIso;

  @override
  List<Object?> get props => [itemName, startIso, endIso];
}

enum PeriodDrillDownKind { period, paymentMode, peakHour }

final class PeriodSalesDrillDownQuery extends ReportDrillDownQuery {
  const PeriodSalesDrillDownQuery({
    required this.startIso,
    required this.endIso,
    this.kind = PeriodDrillDownKind.period,
    this.period,
    this.format = SalesPeriodFormat.daily,
    this.displayLabel,
    this.paymentMethod,
    this.hour,
  });

  @override
  final String startIso;
  @override
  final String endIso;
  final PeriodDrillDownKind kind;
  final String? period;
  final SalesPeriodFormat format;
  final String? displayLabel;
  final String? paymentMethod;
  final int? hour;

  @override
  List<Object?> get props => [
    startIso,
    endIso,
    kind,
    period,
    format,
    displayLabel,
    paymentMethod,
    hour,
  ];
}

final class OrderChannelDrillDownQuery extends ReportDrillDownQuery {
  const OrderChannelDrillDownQuery({
    required this.orderType,
    required this.startIso,
    required this.endIso,
  });

  final String orderType;
  @override
  final String startIso;
  @override
  final String endIso;

  @override
  List<Object?> get props => [orderType, startIso, endIso];
}

final class CustomerDrillDownQuery extends ReportDrillDownQuery {
  const CustomerDrillDownQuery({
    required this.customerId,
    required this.customerName,
    required this.startIso,
    required this.endIso,
    this.phoneNumber = '',
  });

  final int customerId;
  final String customerName;
  final String phoneNumber;
  @override
  final String startIso;
  @override
  final String endIso;

  @override
  List<Object?> get props => [
    customerId,
    customerName,
    phoneNumber,
    startIso,
    endIso,
  ];
}

final class TableDrillDownQuery extends ReportDrillDownQuery {
  const TableDrillDownQuery({
    required this.tableName,
    required this.startIso,
    required this.endIso,
  });

  final String tableName;
  @override
  final String startIso;
  @override
  final String endIso;

  @override
  List<Object?> get props => [tableName, startIso, endIso];
}

final class StaffShiftDrillDownQuery extends ReportDrillDownQuery {
  const StaffShiftDrillDownQuery({
    required this.employeeId,
    required this.employeeName,
    required this.startIso,
    required this.endIso,
  });

  final int employeeId;
  final String employeeName;
  @override
  final String startIso;
  @override
  final String endIso;

  @override
  List<Object?> get props => [employeeId, employeeName, startIso, endIso];
}

final class InventoryLedgerDrillDownQuery extends ReportDrillDownQuery {
  const InventoryLedgerDrillDownQuery({
    this.inventoryId,
    required this.itemName,
    required this.startIso,
    required this.endIso,
  });

  final int? inventoryId;
  final String itemName;
  @override
  final String startIso;
  @override
  final String endIso;

  @override
  List<Object?> get props => [inventoryId, itemName, startIso, endIso];
}

final class ExpenditureDrillDownQuery extends ReportDrillDownQuery {
  const ExpenditureDrillDownQuery({
    required this.categoryName,
    required this.startIso,
    required this.endIso,
    this.type,
    this.period,
    this.format = SalesPeriodFormat.daily,
    this.periodLabel,
  });

  final String categoryName;
  final String? type;
  final String? period;
  final SalesPeriodFormat format;
  final String? periodLabel;
  @override
  final String startIso;
  @override
  final String endIso;

  @override
  List<Object?> get props => [
    categoryName,
    type,
    period,
    format,
    periodLabel,
    startIso,
    endIso,
  ];
}

// ─────────────────────────────────────────────────────────────────────────────
// Record value objects (pure Dart)
// ─────────────────────────────────────────────────────────────────────────────

class DrillDownItemBreakdown extends Equatable {
  const DrillDownItemBreakdown({
    required this.itemName,
    required this.quantitySold,
    required this.totalRevenue,
    required this.totalCost,
  });

  final String itemName;
  final int quantitySold;
  final double totalRevenue;
  final double totalCost;

  double get totalProfit => totalRevenue - totalCost;
  double get profitMarginPct =>
      totalRevenue > 0 ? (totalProfit / totalRevenue) * 100 : 0.0;

  @override
  List<Object?> get props => [itemName, quantitySold, totalRevenue, totalCost];
}

class DrillDownItemInvoiceLine extends Equatable {
  const DrillDownItemInvoiceLine({
    required this.invoiceId,
    required this.invoiceHashId,
    required this.createdDate,
    required this.customerName,
    required this.orderType,
    required this.quantity,
    required this.sellingPrice,
    required this.totalPrice,
    required this.unitCost,
    required this.taxAmount,
    required this.discountAmount,
  });

  final int invoiceId;
  final String invoiceHashId;
  final String createdDate;
  final String customerName;
  final String orderType;
  final int quantity;
  final double sellingPrice;
  final double totalPrice;
  final double unitCost;
  final double taxAmount;
  final double discountAmount;

  double get lineCost => quantity * unitCost;
  double get lineProfit => totalPrice - lineCost;

  @override
  List<Object?> get props => [
    invoiceId,
    invoiceHashId,
    createdDate,
    customerName,
    orderType,
    quantity,
    sellingPrice,
    totalPrice,
    unitCost,
    taxAmount,
    discountAmount,
  ];
}

class DrillDownInvoiceRecord extends Equatable {
  const DrillDownInvoiceRecord({
    required this.invoiceId,
    required this.invoiceHashId,
    required this.createdDate,
    required this.customerName,
    required this.paymentMethodName,
    required this.orderType,
    required this.grossAmount,
    required this.discountAmount,
    required this.taxAmount,
    required this.netAmount,
    required this.totalCost,
    required this.itemCount,
    this.paymentReference,
    this.tenderAmount,
  });

  final int invoiceId;
  final String invoiceHashId;
  final String createdDate;
  final String customerName;
  final String paymentMethodName;
  final String orderType;
  final double grossAmount;
  final double discountAmount;
  final double taxAmount;
  final double netAmount;
  final double totalCost;
  final int itemCount;
  final String? paymentReference;
  final double? tenderAmount;

  double get profit => netAmount - totalCost;

  @override
  List<Object?> get props => [
    invoiceId,
    invoiceHashId,
    createdDate,
    customerName,
    paymentMethodName,
    orderType,
    grossAmount,
    discountAmount,
    taxAmount,
    netAmount,
    totalCost,
    itemCount,
    paymentReference,
    tenderAmount,
  ];
}

class DrillDownPaymentSplit extends Equatable {
  const DrillDownPaymentSplit({
    required this.paymentMethodName,
    required this.transactionCount,
    required this.totalAmount,
  });

  final String paymentMethodName;
  final int transactionCount;
  final double totalAmount;

  @override
  List<Object?> get props => [paymentMethodName, transactionCount, totalAmount];
}

class DrillDownOrderRecord extends Equatable {
  const DrillDownOrderRecord({
    required this.orderId,
    required this.orderHashId,
    required this.creationDate,
    required this.tableName,
    required this.customerName,
    required this.orderType,
    required this.status,
    required this.isCanceled,
    required this.subtotalAmount,
    required this.discountAmount,
    required this.taxAmount,
    required this.grandTotal,
    required this.itemCount,
  });

  final int orderId;
  final String orderHashId;
  final String creationDate;
  final String tableName;
  final String customerName;
  final String orderType;
  final String status;
  final bool isCanceled;
  final double subtotalAmount;
  final double discountAmount;
  final double taxAmount;
  final double grandTotal;
  final int itemCount;

  @override
  List<Object?> get props => [
    orderId,
    orderHashId,
    creationDate,
    tableName,
    customerName,
    orderType,
    status,
    isCanceled,
    subtotalAmount,
    discountAmount,
    taxAmount,
    grandTotal,
    itemCount,
  ];
}

class DrillDownLoyaltyRecord extends Equatable {
  const DrillDownLoyaltyRecord({
    required this.transactionType,
    required this.points,
    required this.billAmount,
    required this.notes,
    required this.createdDate,
  });

  final String transactionType;
  final int points;
  final double billAmount;
  final String notes;
  final String createdDate;

  @override
  List<Object?> get props => [
    transactionType,
    points,
    billAmount,
    notes,
    createdDate,
  ];
}

class DrillDownAttendanceRecord extends Equatable {
  const DrillDownAttendanceRecord({
    required this.currentStatus,
    required this.creationDate,
    required this.checkIn,
    required this.checkOut,
    required this.workedDuration,
  });

  final int currentStatus;
  final String creationDate;
  final String checkIn;
  final String checkOut;
  final String workedDuration;

  @override
  List<Object?> get props => [
    currentStatus,
    creationDate,
    checkIn,
    checkOut,
    workedDuration,
  ];
}

class DrillDownLeaveRecord extends Equatable {
  const DrillDownLeaveRecord({
    required this.startDate,
    required this.endDate,
    required this.reason,
    required this.currentStatus,
  });

  final String startDate;
  final String endDate;
  final String reason;
  final int currentStatus;

  @override
  List<Object?> get props => [startDate, endDate, reason, currentStatus];
}

class DrillDownPurchaseRecord extends Equatable {
  const DrillDownPurchaseRecord({
    required this.id,
    required this.itemName,
    required this.purchaseUnit,
    required this.quantity,
    required this.unitPrice,
    required this.date,
  });

  final int id;
  final String itemName;
  final String purchaseUnit;
  final double quantity;
  final double unitPrice;
  final String date;

  double get totalCost => quantity * unitPrice;

  @override
  List<Object?> get props => [
    id,
    itemName,
    purchaseUnit,
    quantity,
    unitPrice,
    date,
  ];
}

class DrillDownAdjustmentRecord extends Equatable {
  const DrillDownAdjustmentRecord({
    required this.id,
    required this.adjustmentType,
    required this.adjustedQty,
    required this.previousStock,
    required this.newStock,
    required this.reason,
    required this.createdDate,
  });

  final int id;
  final String adjustmentType;
  final double adjustedQty;
  final double previousStock;
  final double newStock;
  final String reason;
  final String createdDate;

  bool get isAddition => adjustmentType.toLowerCase() == 'add';

  @override
  List<Object?> get props => [
    id,
    adjustmentType,
    adjustedQty,
    previousStock,
    newStock,
    reason,
    createdDate,
  ];
}

class DrillDownExpenditureRecord extends Equatable {
  const DrillDownExpenditureRecord({
    required this.id,
    required this.type,
    required this.categoryName,
    required this.amount,
    required this.partyName,
    required this.paymentMethod,
    required this.referenceType,
    required this.notes,
    required this.date,
  });

  final int id;
  final String type;
  final String categoryName;
  final double amount;
  final String partyName;
  final String paymentMethod;
  final String referenceType;
  final String notes;
  final String date;

  bool get isIncome => type.toUpperCase() == 'INCOME';

  @override
  List<Object?> get props => [
    id,
    type,
    categoryName,
    amount,
    partyName,
    paymentMethod,
    referenceType,
    notes,
    date,
  ];
}

// ─────────────────────────────────────────────────────────────────────────────
// Sealed Drill-Down Result Hierarchy (pure Dart)
// ─────────────────────────────────────────────────────────────────────────────

sealed class ReportDrillDownResult extends Equatable {
  const ReportDrillDownResult();
}

final class CategoryDrillDownResult extends ReportDrillDownResult {
  const CategoryDrillDownResult({
    required this.categoryName,
    required this.totalQuantity,
    required this.totalRevenue,
    required this.totalCost,
    required this.items,
  });

  final String categoryName;
  final int totalQuantity;
  final double totalRevenue;
  final double totalCost;
  final List<DrillDownItemBreakdown> items;

  double get totalProfit => totalRevenue - totalCost;
  double get profitMarginPct =>
      totalRevenue > 0 ? (totalProfit / totalRevenue) * 100 : 0.0;

  @override
  List<Object?> get props => [
    categoryName,
    totalQuantity,
    totalRevenue,
    totalCost,
    items,
  ];
}

final class MenuItemDrillDownResult extends ReportDrillDownResult {
  const MenuItemDrillDownResult({
    required this.itemName,
    required this.categoryName,
    required this.totalQuantity,
    required this.totalRevenue,
    required this.totalCost,
    required this.invoiceCount,
    required this.recentLines,
  });

  final String itemName;
  final String categoryName;
  final int totalQuantity;
  final double totalRevenue;
  final double totalCost;
  final int invoiceCount;
  final List<DrillDownItemInvoiceLine> recentLines;

  double get totalProfit => totalRevenue - totalCost;
  double get profitMarginPct =>
      totalRevenue > 0 ? (totalProfit / totalRevenue) * 100 : 0.0;
  double get avgSellingPrice =>
      totalQuantity > 0 ? totalRevenue / totalQuantity : 0.0;
  double get avgUnitCost => totalQuantity > 0 ? totalCost / totalQuantity : 0.0;

  @override
  List<Object?> get props => [
    itemName,
    categoryName,
    totalQuantity,
    totalRevenue,
    totalCost,
    invoiceCount,
    recentLines,
  ];
}

final class PeriodSalesDrillDownResult extends ReportDrillDownResult {
  const PeriodSalesDrillDownResult({
    required this.kind,
    required this.filterLabel,
    required this.totalInvoices,
    required this.grossSales,
    required this.totalDiscount,
    required this.taxableAmount,
    required this.totalTax,
    required this.netTotal,
    required this.totalCost,
    required this.invoices,
    required this.topItems,
    required this.paymentSplits,
  });

  final PeriodDrillDownKind kind;
  final String filterLabel;
  final int totalInvoices;
  final double grossSales;
  final double totalDiscount;
  final double taxableAmount;
  final double totalTax;
  final double netTotal;
  final double totalCost;
  final List<DrillDownInvoiceRecord> invoices;
  final List<DrillDownItemBreakdown> topItems;
  final List<DrillDownPaymentSplit> paymentSplits;

  double get totalProfit => netTotal - totalCost;
  double get profitMarginPct =>
      netTotal > 0 ? (totalProfit / netTotal) * 100 : 0.0;

  @override
  List<Object?> get props => [
    kind,
    filterLabel,
    totalInvoices,
    grossSales,
    totalDiscount,
    taxableAmount,
    totalTax,
    netTotal,
    totalCost,
    invoices,
    topItems,
    paymentSplits,
  ];
}

final class OrderChannelDrillDownResult extends ReportDrillDownResult {
  const OrderChannelDrillDownResult({
    required this.orderType,
    required this.completedOrders,
    required this.canceledOrders,
    required this.totalRevenue,
    required this.canceledAmount,
    required this.orders,
    required this.topItems,
  });

  final String orderType;
  final int completedOrders;
  final int canceledOrders;
  final double totalRevenue;
  final double canceledAmount;
  final List<DrillDownOrderRecord> orders;
  final List<DrillDownItemBreakdown> topItems;

  double get avgOrderValue =>
      completedOrders > 0 ? totalRevenue / completedOrders : 0.0;

  @override
  List<Object?> get props => [
    orderType,
    completedOrders,
    canceledOrders,
    totalRevenue,
    canceledAmount,
    orders,
    topItems,
  ];
}

final class CustomerDrillDownResult extends ReportDrillDownResult {
  const CustomerDrillDownResult({
    required this.customerId,
    required this.customerName,
    required this.phoneNumber,
    required this.loyaltyTier,
    required this.pointsBalance,
    required this.lifetimeEarned,
    required this.lifetimeRedeemed,
    required this.allTimeSpent,
    required this.allTimeVisits,
    required this.lastVisitDate,
    required this.periodOrders,
    required this.periodSpent,
    required this.invoices,
    required this.favoriteItems,
    required this.loyaltyHistory,
  });

  final int customerId;
  final String customerName;
  final String phoneNumber;
  final String loyaltyTier;
  final int pointsBalance;
  final int lifetimeEarned;
  final int lifetimeRedeemed;
  final double allTimeSpent;
  final int allTimeVisits;
  final String lastVisitDate;
  final int periodOrders;
  final double periodSpent;
  final List<DrillDownInvoiceRecord> invoices;
  final List<DrillDownItemBreakdown> favoriteItems;
  final List<DrillDownLoyaltyRecord> loyaltyHistory;

  double get periodAvgOrder =>
      periodOrders > 0 ? periodSpent / periodOrders : 0.0;

  @override
  List<Object?> get props => [
    customerId,
    customerName,
    phoneNumber,
    loyaltyTier,
    pointsBalance,
    lifetimeEarned,
    lifetimeRedeemed,
    allTimeSpent,
    allTimeVisits,
    lastVisitDate,
    periodOrders,
    periodSpent,
    invoices,
    favoriteItems,
    loyaltyHistory,
  ];
}

final class TableDrillDownResult extends ReportDrillDownResult {
  const TableDrillDownResult({
    required this.tableName,
    required this.seatCount,
    required this.orderCount,
    required this.totalRevenue,
    required this.orders,
    required this.topItems,
  });

  final String tableName;
  final int seatCount;
  final int orderCount;
  final double totalRevenue;
  final List<DrillDownOrderRecord> orders;
  final List<DrillDownItemBreakdown> topItems;

  double get avgOrderValue => orderCount > 0 ? totalRevenue / orderCount : 0.0;

  @override
  List<Object?> get props => [
    tableName,
    seatCount,
    orderCount,
    totalRevenue,
    orders,
    topItems,
  ];
}

final class StaffShiftDrillDownResult extends ReportDrillDownResult {
  const StaffShiftDrillDownResult({
    required this.employeeId,
    required this.employeeName,
    required this.position,
    required this.monthlySalary,
    required this.joiningDate,
    required this.workingHours,
    required this.presentDays,
    required this.halfDays,
    required this.absentDays,
    required this.totalRecords,
    required this.attendanceLogs,
    required this.leaves,
  });

  final int employeeId;
  final String employeeName;
  final String position;
  final double monthlySalary;
  final String joiningDate;
  final String workingHours;
  final int presentDays;
  final int halfDays;
  final int absentDays;
  final int totalRecords;
  final List<DrillDownAttendanceRecord> attendanceLogs;
  final List<DrillDownLeaveRecord> leaves;

  double get attendanceRatePct => totalRecords > 0
      ? ((presentDays + halfDays * 0.5) / totalRecords) * 100
      : 0.0;

  @override
  List<Object?> get props => [
    employeeId,
    employeeName,
    position,
    monthlySalary,
    joiningDate,
    workingHours,
    presentDays,
    halfDays,
    absentDays,
    totalRecords,
    attendanceLogs,
    leaves,
  ];
}

final class InventoryLedgerDrillDownResult extends ReportDrillDownResult {
  const InventoryLedgerDrillDownResult({
    required this.inventoryId,
    required this.itemName,
    required this.purchaseUnit,
    required this.currentStock,
    required this.minThreshold,
    required this.reorderQuantity,
    required this.preferredSupplier,
    required this.activeAlertsCount,
    required this.purchases,
    required this.adjustments,
  });

  final int? inventoryId;
  final String itemName;
  final String purchaseUnit;
  final double currentStock;
  final double minThreshold;
  final double reorderQuantity;
  final String preferredSupplier;
  final int activeAlertsCount;
  final List<DrillDownPurchaseRecord> purchases;
  final List<DrillDownAdjustmentRecord> adjustments;

  bool get isOutOfStock => currentStock <= 0;
  bool get isLowStock => !isOutOfStock && currentStock <= minThreshold;

  double get totalPurchasedQty =>
      purchases.fold<double>(0.0, (s, e) => s + e.quantity);
  double get totalPurchasedCost =>
      purchases.fold<double>(0.0, (s, e) => s + e.totalCost);
  double get totalAddedQty => adjustments
      .where((e) => e.isAddition)
      .fold<double>(0.0, (s, e) => s + e.adjustedQty);
  double get totalRemovedQty => adjustments
      .where((e) => !e.isAddition)
      .fold<double>(0.0, (s, e) => s + e.adjustedQty);

  @override
  List<Object?> get props => [
    inventoryId,
    itemName,
    purchaseUnit,
    currentStock,
    minThreshold,
    reorderQuantity,
    preferredSupplier,
    activeAlertsCount,
    purchases,
    adjustments,
  ];
}

final class ExpenditureDrillDownResult extends ReportDrillDownResult {
  const ExpenditureDrillDownResult({
    required this.categoryName,
    required this.typeFilter,
    required this.periodLabel,
    required this.vouchers,
  });

  final String categoryName;
  final String? typeFilter;
  final String? periodLabel;
  final List<DrillDownExpenditureRecord> vouchers;

  double get totalIncome => vouchers
      .where((v) => v.isIncome)
      .fold<double>(0.0, (s, v) => s + v.amount);
  double get totalExpense => vouchers
      .where((v) => !v.isIncome)
      .fold<double>(0.0, (s, v) => s + v.amount);
  int get transactionCount => vouchers.length;

  @override
  List<Object?> get props => [categoryName, typeFilter, periodLabel, vouchers];
}
