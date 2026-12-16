import 'package:equatable/equatable.dart';

class OrderTypeEntry extends Equatable {
  const OrderTypeEntry({
    required this.orderType,
    required this.completedOrders,
    required this.canceledOrders,
    required this.totalRevenue,
    required this.canceledAmount,
    required this.averageOrderValue,
  });

  factory OrderTypeEntry.fromMap(Map<String, dynamic> map) {
    final completed = (map['completedOrders'] as num?)?.toInt() ?? 0;
    final revenue = (map['totalRevenue'] as num?)?.toDouble() ?? 0.0;
    return OrderTypeEntry(
      orderType: (map['orderType'] as String?) ?? 'Dine-In',
      completedOrders: completed,
      canceledOrders: (map['canceledOrders'] as num?)?.toInt() ?? 0,
      totalRevenue: revenue,
      canceledAmount: (map['canceledAmount'] as num?)?.toDouble() ?? 0.0,
      averageOrderValue: completed > 0 ? revenue / completed : 0.0,
    );
  }

  final String orderType;
  final int completedOrders;
  final int canceledOrders;
  final double totalRevenue;
  final double canceledAmount;
  final double averageOrderValue;

  @override
  List<Object?> get props => [
    orderType,
    completedOrders,
    canceledOrders,
    totalRevenue,
    canceledAmount,
    averageOrderValue,
  ];
}
