import 'package:equatable/equatable.dart';

enum SoldOutFilterStatus { all, soldOut, available }

class SoldOutCategorySummary extends Equatable {
  final int id;
  final String name;
  final int totalItems;
  final int soldOutItems;

  const SoldOutCategorySummary({
    required this.id,
    required this.name,
    required this.totalItems,
    required this.soldOutItems,
  });

  @override
  List<Object?> get props => [id, name, totalItems, soldOutItems];
}

class SoldOutVariationEntity extends Equatable {
  final int id;
  final int menuItemId;
  final String name;
  final double sellingPrice;
  final bool isTodayAvailable;

  const SoldOutVariationEntity({
    required this.id,
    required this.menuItemId,
    required this.name,
    required this.sellingPrice,
    required this.isTodayAvailable,
  });

  bool get isSoldOut => !isTodayAvailable;

  @override
  List<Object?> get props => [
    id,
    menuItemId,
    name,
    sellingPrice,
    isTodayAvailable,
  ];
}

class SoldOutMenuItemEntity extends Equatable {
  final int menuItemId;
  final String name;
  final String description;
  final int? categoryId;
  final String categoryName;
  final double sellingPrice;
  final bool isTodayAvailable;
  final bool isSimpleVariation;
  final List<SoldOutVariationEntity> variations;

  const SoldOutMenuItemEntity({
    required this.menuItemId,
    required this.name,
    required this.description,
    this.categoryId,
    required this.categoryName,
    required this.sellingPrice,
    required this.isTodayAvailable,
    required this.isSimpleVariation,
    this.variations = const [],
  });

  bool get hasMultipleVariations => !isSimpleVariation && variations.isNotEmpty;

  bool get isSoldOut =>
      !isTodayAvailable ||
      (hasMultipleVariations && variations.every((v) => !v.isTodayAvailable));

  bool get hasPartialSoldOut =>
      hasMultipleVariations &&
      variations.any((v) => !v.isTodayAvailable) &&
      variations.any((v) => v.isTodayAvailable);

  int get soldOutVariationCount =>
      variations.where((v) => !v.isTodayAvailable).length;

  @override
  List<Object?> get props => [
    menuItemId,
    name,
    description,
    categoryId,
    categoryName,
    sellingPrice,
    isTodayAvailable,
    isSimpleVariation,
    variations,
  ];
}

class SoldOutCatalogBundle extends Equatable {
  final List<SoldOutMenuItemEntity> items;
  final List<SoldOutCategorySummary> categories;

  const SoldOutCatalogBundle({required this.items, required this.categories});

  int get totalCount => items.length;
  int get soldOutCount => items.where((i) => i.isSoldOut).length;
  int get partialCount => items.where((i) => i.hasPartialSoldOut).length;
  int get availableCount => totalCount - soldOutCount;

  @override
  List<Object?> get props => [items, categories];
}
