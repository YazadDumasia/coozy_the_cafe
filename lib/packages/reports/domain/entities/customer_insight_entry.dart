import 'package:equatable/equatable.dart';

class CustomerInsightEntry extends Equatable {
  const CustomerInsightEntry({
    required this.customerId,
    required this.customerName,
    required this.phoneNumber,
    required this.orderCount,
    required this.totalSpent,
    required this.avgOrderValue,
    required this.loyaltyTier,
    required this.pointsBalance,
  });

  factory CustomerInsightEntry.fromMap(Map<String, dynamic> map) {
    return CustomerInsightEntry(
      customerId: (map['customerId'] as num?)?.toInt() ?? 0,
      customerName: (map['customerName'] as String?) ?? 'Walk-in Customer',
      phoneNumber: (map['phoneNumber'] as String?) ?? '',
      orderCount: (map['orderCount'] as num?)?.toInt() ?? 0,
      totalSpent: (map['totalSpent'] as num?)?.toDouble() ?? 0.0,
      avgOrderValue: (map['avgOrderValue'] as num?)?.toDouble() ?? 0.0,
      loyaltyTier: (map['loyaltyTier'] as String?) ?? 'Standard',
      pointsBalance: (map['pointsBalance'] as num?)?.toInt() ?? 0,
    );
  }

  final int customerId;
  final String customerName;
  final String phoneNumber;
  final int orderCount;
  final double totalSpent;
  final double avgOrderValue;
  final String loyaltyTier;
  final int pointsBalance;

  @override
  List<Object?> get props => [
    customerId,
    customerName,
    phoneNumber,
    orderCount,
    totalSpent,
    avgOrderValue,
    loyaltyTier,
    pointsBalance,
  ];
}
