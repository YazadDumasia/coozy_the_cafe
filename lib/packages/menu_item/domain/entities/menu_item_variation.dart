import 'package:equatable/equatable.dart';

class MenuItemVariation extends Equatable {
  final int? id;
  final String? hashId;
  final String? name;
  final int? menuItemId;
  final String? quantity;
  final String? purchaseUnit;
  final bool? isTodayAvailable;
  final double? costPrice;
  final double? sellingPrice;
  final int? stockQuantity;
  final int? sortOrderIndex;
  final int? duration;
  final int? durationSeconds;
  final String? creationDate;
  final String? modificationDate;

  const MenuItemVariation({
    this.id,
    this.hashId,
    this.name,
    this.menuItemId,
    this.quantity,
    this.purchaseUnit,
    this.isTodayAvailable,
    this.costPrice,
    this.sellingPrice,
    this.stockQuantity,
    this.sortOrderIndex,
    this.duration,
    this.durationSeconds,
    this.creationDate,
    this.modificationDate,
  });

  MenuItemVariation copyWith({
    int? id,
    String? hashId,
    String? name,
    int? menuItemId,
    String? quantity,
    String? purchaseUnit,
    bool? isTodayAvailable,
    double? costPrice,
    double? sellingPrice,
    int? stockQuantity,
    int? sortOrderIndex,
    int? duration,
    int? durationSeconds,
    String? creationDate,
    String? modificationDate,
  }) {
    return MenuItemVariation(
      id: id ?? this.id,
      hashId: hashId ?? this.hashId,
      name: name ?? this.name,
      menuItemId: menuItemId ?? this.menuItemId,
      quantity: quantity ?? this.quantity,
      purchaseUnit: purchaseUnit ?? this.purchaseUnit,
      isTodayAvailable: isTodayAvailable ?? this.isTodayAvailable,
      costPrice: costPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      sortOrderIndex: sortOrderIndex ?? this.sortOrderIndex,
      duration: duration ?? this.duration,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      creationDate: creationDate ?? this.creationDate,
      modificationDate: modificationDate ?? this.modificationDate,
    );
  }

  @override
  List<Object?> get props => [
    id,
    hashId,
    name,
    menuItemId,
    quantity,
    purchaseUnit,
    isTodayAvailable,
    costPrice,
    sellingPrice,
    stockQuantity,
    sortOrderIndex,
    duration,
    durationSeconds,
    creationDate,
    modificationDate,
  ];
}
