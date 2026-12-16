import 'package:equatable/equatable.dart';

class CategorySalesEntry extends Equatable {
  const CategorySalesEntry({
    required this.categoryName,
    required this.quantitySold,
    required this.totalAmount,
    required this.totalCost,
    required this.profit,
  });

  factory CategorySalesEntry.fromMap(Map<String, dynamic> map) {
    final amount = (map['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final cost = (map['totalCost'] as num?)?.toDouble() ?? 0.0;
    return CategorySalesEntry(
      categoryName: (map['categoryName'] as String?) ?? 'Uncategorized',
      quantitySold: (map['quantitySold'] as num?)?.toInt() ?? 0,
      totalAmount: amount,
      totalCost: cost,
      profit: amount - cost,
    );
  }

  final String categoryName;
  final int quantitySold;
  final double totalAmount;
  final double totalCost;
  final double profit;

  @override
  List<Object?> get props => [
    categoryName,
    quantitySold,
    totalAmount,
    totalCost,
    profit,
  ];
}
