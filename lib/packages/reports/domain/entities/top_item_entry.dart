import 'package:equatable/equatable.dart';

class TopItemEntry extends Equatable {
  const TopItemEntry({
    required this.itemName,
    this.totalQuantity = 0,
    this.totalRevenue = 0,
    this.totalCost = 0,
  });

  factory TopItemEntry.fromMap(Map<String, dynamic> map) {
    return TopItemEntry(
      itemName: map['itemName'] as String? ?? '',
      totalQuantity: (map['totalQuantity'] as num?)?.toInt() ?? 0,
      totalRevenue: (map['totalRevenue'] as num?)?.toDouble() ?? 0,
      totalCost: (map['totalCost'] as num?)?.toDouble() ?? 0,
    );
  }

  final String itemName;
  final int totalQuantity;
  final double totalRevenue;
  final double totalCost;

  double get profit => totalRevenue - totalCost;

  @override
  List<Object?> get props => [itemName, totalQuantity, totalRevenue, totalCost];
}

class TopSellingItemsAnalytics extends Equatable {
  const TopSellingItemsAnalytics({
    this.topByQuantity = const [],
    this.topByRevenue = const [],
    this.totalMenuQuantity = 0,
    this.totalMenuRevenue = 0.0,
  });

  final List<TopItemEntry> topByQuantity;
  final List<TopItemEntry> topByRevenue;
  final int totalMenuQuantity;
  final double totalMenuRevenue;

  @override
  List<Object?> get props => [
    topByQuantity,
    topByRevenue,
    totalMenuQuantity,
    totalMenuRevenue,
  ];
}
