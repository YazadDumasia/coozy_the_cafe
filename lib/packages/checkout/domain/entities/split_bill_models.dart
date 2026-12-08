import 'package:equatable/equatable.dart';

import 'payment_tender_entry.dart';

enum SplitMode { equal, byItems }

class SplitGuestShare extends Equatable {
  final int guestIndex;
  final Map<String, int> assignedQuantities;
  final double subtotalShare;
  final double allocatedTotal;
  final bool isPaid;
  final List<PaymentTenderEntry> paymentEntries;

  const SplitGuestShare({
    required this.guestIndex,
    this.assignedQuantities = const {},
    this.subtotalShare = 0.0,
    required this.allocatedTotal,
    this.isPaid = false,
    this.paymentEntries = const [],
  });

  String get paidMethodsSummary {
    if (paymentEntries.isEmpty) return '';
    return paymentEntries.map((e) => e.methodName).toSet().join(' + ');
  }

  double get totalPaid {
    double sum = 0.0;
    for (final entry in paymentEntries) {
      sum += entry.appliedAmount;
    }
    return sum;
  }

  SplitGuestShare copyWith({
    int? guestIndex,
    Map<String, int>? assignedQuantities,
    double? subtotalShare,
    double? allocatedTotal,
    bool? isPaid,
    List<PaymentTenderEntry>? paymentEntries,
  }) {
    return SplitGuestShare(
      guestIndex: guestIndex ?? this.guestIndex,
      assignedQuantities: assignedQuantities ?? this.assignedQuantities,
      subtotalShare: subtotalShare ?? this.subtotalShare,
      allocatedTotal: allocatedTotal ?? this.allocatedTotal,
      isPaid: isPaid ?? this.isPaid,
      paymentEntries: paymentEntries ?? this.paymentEntries,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'guestIndex': guestIndex,
      'assignedQuantities': assignedQuantities,
      'subtotalShare': subtotalShare,
      'allocatedTotal': allocatedTotal,
      'isPaid': isPaid,
      'paymentEntries': paymentEntries.map((e) => e.toJson()).toList(),
    };
  }

  factory SplitGuestShare.fromJson(Map<String, dynamic> json) {
    final rawQty = json['assignedQuantities'];
    final Map<String, int> parsedQty = {};
    if (rawQty is Map) {
      for (final entry in rawQty.entries) {
        final val = (entry.value as num?)?.toInt() ?? 0;
        if (val > 0) {
          parsedQty[entry.key.toString()] = val;
        }
      }
    }

    final rawPayments = json['paymentEntries'];
    final List<PaymentTenderEntry> parsedPayments = [];
    if (rawPayments is List) {
      for (final p in rawPayments) {
        if (p is Map<String, dynamic>) {
          parsedPayments.add(PaymentTenderEntry.fromJson(p));
        } else if (p is Map) {
          parsedPayments.add(
            PaymentTenderEntry.fromJson(Map<String, dynamic>.from(p)),
          );
        }
      }
    }

    return SplitGuestShare(
      guestIndex: (json['guestIndex'] as num?)?.toInt() ?? 0,
      assignedQuantities: parsedQty,
      subtotalShare: (json['subtotalShare'] as num?)?.toDouble() ?? 0.0,
      allocatedTotal: (json['allocatedTotal'] as num?)?.toDouble() ?? 0.0,
      isPaid: json['isPaid'] == true,
      paymentEntries: parsedPayments,
    );
  }

  @override
  List<Object?> get props => [
    guestIndex,
    assignedQuantities,
    subtotalShare,
    allocatedTotal,
    isPaid,
    paymentEntries,
  ];
}

class SplitBillSession extends Equatable {
  final SplitMode mode;
  final int guestCount;
  final List<SplitGuestShare> shares;

  const SplitBillSession({
    required this.mode,
    required this.guestCount,
    required this.shares,
  });

  bool get hasAnyPaidShare => shares.any((s) => s.isPaid);
  bool get allSharesPaid => shares.isNotEmpty && shares.every((s) => s.isPaid);

  int get paidCount => shares.where((s) => s.isPaid).length;

  double get totalPaidAmount {
    double sum = 0.0;
    for (final s in shares) {
      if (s.isPaid) {
        sum += s.allocatedTotal;
      }
    }
    return sum;
  }

  SplitBillSession copyWith({
    SplitMode? mode,
    int? guestCount,
    List<SplitGuestShare>? shares,
  }) {
    return SplitBillSession(
      mode: mode ?? this.mode,
      guestCount: guestCount ?? this.guestCount,
      shares: shares ?? this.shares,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mode': mode.name,
      'guestCount': guestCount,
      'shares': shares.map((s) => s.toJson()).toList(),
    };
  }

  factory SplitBillSession.fromJson(Map<String, dynamic> json) {
    final modeName = json['mode']?.toString() ?? 'equal';
    final mode = modeName == SplitMode.byItems.name
        ? SplitMode.byItems
        : SplitMode.equal;
    final rawShares = json['shares'];
    final List<SplitGuestShare> parsedShares = [];
    if (rawShares is List) {
      for (final item in rawShares) {
        if (item is Map<String, dynamic>) {
          parsedShares.add(SplitGuestShare.fromJson(item));
        } else if (item is Map) {
          parsedShares.add(
            SplitGuestShare.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return SplitBillSession(
      mode: mode,
      guestCount: (json['guestCount'] as num?)?.toInt() ?? parsedShares.length,
      shares: parsedShares,
    );
  }

  @override
  List<Object?> get props => [mode, guestCount, shares];
}
