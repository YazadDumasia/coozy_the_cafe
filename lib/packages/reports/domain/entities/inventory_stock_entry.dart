import 'package:equatable/equatable.dart';

class InventoryStockEntry extends Equatable {
  const InventoryStockEntry({
    required this.id,
    required this.name,
    this.currentStock = 0.0,
    this.purchaseUnit = '',
    this.isEnabled = true,
    this.minThreshold = 5.0,
    this.reorderQuantity = 20.0,
  });

  factory InventoryStockEntry.fromMap(Map<String, dynamic> map) {
    return InventoryStockEntry(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: map['name'] as String? ?? '',
      currentStock: (map['currentStock'] as num?)?.toDouble() ?? 0.0,
      purchaseUnit: map['purchaseUnit'] as String? ?? '',
      isEnabled: (map['isEnabled'] == 1 || map['isEnabled'] == true),
      minThreshold: (map['minThreshold'] as num?)?.toDouble() ?? 5.0,
      reorderQuantity: (map['reorderQuantity'] as num?)?.toDouble() ?? 20.0,
    );
  }

  final int id;
  final String name;
  final double currentStock;
  final String purchaseUnit;
  final bool isEnabled;
  final double minThreshold;
  final double reorderQuantity;

  bool get isOutOfStock => currentStock <= 0;
  bool get isLowStock => currentStock > 0 && currentStock <= minThreshold;

  @override
  List<Object?> get props => [
    id,
    name,
    currentStock,
    purchaseUnit,
    isEnabled,
    minThreshold,
    reorderQuantity,
  ];
}
