import 'package:equatable/equatable.dart';

/// Represents a single payment line in a single, multi-tender, or split checkout.
class PaymentTenderEntry extends Equatable {
  final String id;
  final String methodId;
  final String methodName;
  final double appliedAmount;
  final double cashReceived;
  final double changeAmount;
  final String? note;

  const PaymentTenderEntry({
    required this.id,
    required this.methodId,
    required this.methodName,
    required this.appliedAmount,
    this.cashReceived = 0.0,
    this.changeAmount = 0.0,
    this.note,
  });

  bool get isCash => methodName.toLowerCase().contains('cash');

  PaymentTenderEntry copyWith({
    String? id,
    String? methodId,
    String? methodName,
    double? appliedAmount,
    double? cashReceived,
    double? changeAmount,
    String? note,
    bool clearNote = false,
  }) {
    return PaymentTenderEntry(
      id: id ?? this.id,
      methodId: methodId ?? this.methodId,
      methodName: methodName ?? this.methodName,
      appliedAmount: appliedAmount ?? this.appliedAmount,
      cashReceived: cashReceived ?? this.cashReceived,
      changeAmount: changeAmount ?? this.changeAmount,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'methodId': methodId,
      'methodName': methodName,
      'appliedAmount': appliedAmount,
      'cashReceived': cashReceived,
      'changeAmount': changeAmount,
      if (note != null && note!.isNotEmpty) 'note': note,
    };
  }

  factory PaymentTenderEntry.fromJson(Map<String, dynamic> json) {
    return PaymentTenderEntry(
      id: json['id']?.toString() ?? '',
      methodId: json['methodId']?.toString() ?? '',
      methodName: json['methodName']?.toString() ?? 'Cash',
      appliedAmount: (json['appliedAmount'] as num?)?.toDouble() ?? 0.0,
      cashReceived: (json['cashReceived'] as num?)?.toDouble() ?? 0.0,
      changeAmount: (json['changeAmount'] as num?)?.toDouble() ?? 0.0,
      note: json['note']?.toString(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    methodId,
    methodName,
    appliedAmount,
    cashReceived,
    changeAmount,
    note,
  ];
}
