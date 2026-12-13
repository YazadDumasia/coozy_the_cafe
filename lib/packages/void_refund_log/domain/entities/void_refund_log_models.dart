import 'package:equatable/equatable.dart';

enum VoidRefundEventType {
  all('all'),
  itemVoid('item_void'),
  orderCancel('order_cancel'),
  invoiceVoid('invoice_void'),
  refund('refund'),
  invoiceEdit('invoice_edit');

  final String dbValue;
  const VoidRefundEventType(this.dbValue);

  static VoidRefundEventType fromDb(String? value) {
    for (final item in VoidRefundEventType.values) {
      if (item.dbValue == value) return item;
    }
    return VoidRefundEventType.itemVoid;
  }
}

enum VoidReasonPreset {
  wrongItemTapped('wrong_item_tapped', 'Wrong item tapped'),
  customerChangedMind('customer_changed_mind', 'Customer changed mind'),
  tooLongWait('too_long_wait', 'Too long wait'),
  outOfStock('out_of_stock', 'Item out of stock'),
  qualityIssue('quality_issue', 'Quality issue'),
  kitchenMistake('kitchen_mistake', 'Kitchen / prep mistake'),
  pricingCorrection('pricing_correction', 'Price / billing correction'),
  other('other', 'Other');

  final String code;
  final String defaultLabel;
  const VoidReasonPreset(this.code, this.defaultLabel);
}

class VoidReasonPromptResult extends Equatable {
  final String reasonCode;
  final String reasonLabel;
  final String? notes;

  const VoidReasonPromptResult({
    required this.reasonCode,
    required this.reasonLabel,
    this.notes,
  });

  @override
  List<Object?> get props => [reasonCode, reasonLabel, notes];
}

class VoidRefundLogEntity extends Equatable {
  final int id;
  final String hashId;
  final VoidRefundEventType eventType;
  final String referenceType;
  final int? referenceId;
  final int? orderId;
  final int? invoiceId;
  final String? tableLabel;
  final String? itemName;
  final int quantity;
  final double amountAffected;
  final String reasonCode;
  final String reasonLabel;
  final String? customNotes;
  final String? performedBy;
  final DateTime createdAt;

  const VoidRefundLogEntity({
    required this.id,
    required this.hashId,
    required this.eventType,
    required this.referenceType,
    this.referenceId,
    this.orderId,
    this.invoiceId,
    this.tableLabel,
    this.itemName,
    this.quantity = 1,
    this.amountAffected = 0.0,
    required this.reasonCode,
    required this.reasonLabel,
    this.customNotes,
    this.performedBy,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
    id,
    hashId,
    eventType,
    referenceType,
    referenceId,
    orderId,
    invoiceId,
    tableLabel,
    itemName,
    quantity,
    amountAffected,
    reasonCode,
    reasonLabel,
    customNotes,
    performedBy,
    createdAt,
  ];
}

class VoidRefundSummary extends Equatable {
  final int totalEvents;
  final double totalAmountAffected;
  final int itemVoidCount;
  final int orderCancelCount;
  final int refundAndBillVoidCount;
  final int invoiceEditCount;

  const VoidRefundSummary({
    required this.totalEvents,
    required this.totalAmountAffected,
    required this.itemVoidCount,
    required this.orderCancelCount,
    required this.refundAndBillVoidCount,
    required this.invoiceEditCount,
  });

  factory VoidRefundSummary.fromLogs(List<VoidRefundLogEntity> logs) {
    double amount = 0.0;
    int itemVoids = 0;
    int orderCancels = 0;
    int refundsOrBillVoids = 0;
    int billEdits = 0;

    for (final log in logs) {
      amount += log.amountAffected;
      switch (log.eventType) {
        case VoidRefundEventType.itemVoid:
          itemVoids++;
          break;
        case VoidRefundEventType.orderCancel:
          orderCancels++;
          break;
        case VoidRefundEventType.invoiceVoid:
        case VoidRefundEventType.refund:
          refundsOrBillVoids++;
          break;
        case VoidRefundEventType.invoiceEdit:
          billEdits++;
          break;
        case VoidRefundEventType.all:
          break;
      }
    }

    return VoidRefundSummary(
      totalEvents: logs.length,
      totalAmountAffected: amount,
      itemVoidCount: itemVoids,
      orderCancelCount: orderCancels,
      refundAndBillVoidCount: refundsOrBillVoids,
      invoiceEditCount: billEdits,
    );
  }

  @override
  List<Object?> get props => [
    totalEvents,
    totalAmountAffected,
    itemVoidCount,
    orderCancelCount,
    refundAndBillVoidCount,
    invoiceEditCount,
  ];
}
