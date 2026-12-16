import 'package:equatable/equatable.dart';

class TablePerformanceEntry extends Equatable {
  const TablePerformanceEntry({
    required this.tableName,
    required this.seatCount,
    required this.orderCount,
    required this.totalRevenue,
    required this.avgOrderValue,
  });

  factory TablePerformanceEntry.fromMap(Map<String, dynamic> map) {
    return TablePerformanceEntry(
      tableName: (map['tableName'] as String?) ?? 'Takeaway / Counter',
      seatCount: (map['seatCount'] as num?)?.toInt() ?? 0,
      orderCount: (map['orderCount'] as num?)?.toInt() ?? 0,
      totalRevenue: (map['totalRevenue'] as num?)?.toDouble() ?? 0.0,
      avgOrderValue: (map['avgOrderValue'] as num?)?.toDouble() ?? 0.0,
    );
  }

  final String tableName;
  final int seatCount;
  final int orderCount;
  final double totalRevenue;
  final double avgOrderValue;

  @override
  List<Object?> get props => [
    tableName,
    seatCount,
    orderCount,
    totalRevenue,
    avgOrderValue,
  ];
}
