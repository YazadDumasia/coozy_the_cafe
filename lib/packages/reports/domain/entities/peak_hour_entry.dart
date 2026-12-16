import 'package:equatable/equatable.dart';

class PeakHourEntry extends Equatable {
  const PeakHourEntry({
    required this.hour,
    required this.orderCount,
    required this.totalRevenue,
    required this.averageOrderValue,
  });

  final int hour;
  final int orderCount;
  final double totalRevenue;
  final double averageOrderValue;

  @override
  List<Object?> get props => [
    hour,
    orderCount,
    totalRevenue,
    averageOrderValue,
  ];
}
