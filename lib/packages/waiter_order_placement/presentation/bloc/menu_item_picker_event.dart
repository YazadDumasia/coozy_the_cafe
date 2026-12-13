part of 'menu_item_picker_bloc.dart';

sealed class MenuItemPickerEvent extends Equatable {
  const MenuItemPickerEvent();

  @override
  List<Object?> get props => [];
}

class LoadMenuCatalogEvent extends MenuItemPickerEvent {
  final int? orderId;
  const LoadMenuCatalogEvent({this.orderId});

  @override
  List<Object?> get props => [orderId];
}

class SelectCategoryTabEvent extends MenuItemPickerEvent {
  final int index;
  const SelectCategoryTabEvent(this.index);

  @override
  List<Object?> get props => [index];
}

class AddItemToCartEvent extends MenuItemPickerEvent {
  final MenuItem item;
  final MenuItemVariation? variation;
  final String? subcategoryName;
  final int? categoryId;

  const AddItemToCartEvent({
    required this.item,
    this.variation,
    this.subcategoryName,
    this.categoryId,
  });

  @override
  List<Object?> get props => [item, variation, subcategoryName, categoryId];
}

class AddCustomCartItemEvent extends MenuItemPickerEvent {
  final OrderCartItem cartItem;

  const AddCustomCartItemEvent(this.cartItem);

  @override
  List<Object?> get props => [cartItem];
}

class RemoveItemFromCartEvent extends MenuItemPickerEvent {
  final MenuItem item;
  final MenuItemVariation? variation;

  const RemoveItemFromCartEvent({required this.item, this.variation});

  @override
  List<Object?> get props => [item, variation];
}

class UpdateCartItemQuantityEvent extends MenuItemPickerEvent {
  final OrderCartItem cartItem;
  final int newQuantity;

  const UpdateCartItemQuantityEvent({
    required this.cartItem,
    required this.newQuantity,
  });

  @override
  List<Object?> get props => [cartItem, newQuantity];
}

class UpdateCartItemRemarksEvent extends MenuItemPickerEvent {
  final OrderCartItem cartItem;
  final String remarks;

  const UpdateCartItemRemarksEvent({
    required this.cartItem,
    required this.remarks,
  });

  @override
  List<Object?> get props => [cartItem, remarks];
}

class UpdateOverallOrderRemarksEvent extends MenuItemPickerEvent {
  final String overallRemarks;

  const UpdateOverallOrderRemarksEvent(this.overallRemarks);

  @override
  List<Object?> get props => [overallRemarks];
}

class FilterSearchQueryEvent extends MenuItemPickerEvent {
  final String query;
  const FilterSearchQueryEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class SubmitOrderEvent extends MenuItemPickerEvent {
  final int tableId;
  final String tableName;
  final int? orderId;

  const SubmitOrderEvent({
    required this.tableId,
    required this.tableName,
    this.orderId,
  });

  @override
  List<Object?> get props => [tableId, tableName, orderId];
}

class StagePlacedItemVoidEvent extends MenuItemPickerEvent {
  final int menuItemId;
  final int? variationId;
  final String itemName;
  final double unitPrice;
  final String reasonCode;
  final String reasonLabel;
  final String? customNotes;

  const StagePlacedItemVoidEvent({
    required this.menuItemId,
    this.variationId,
    required this.itemName,
    required this.unitPrice,
    required this.reasonCode,
    required this.reasonLabel,
    this.customNotes,
  });

  @override
  List<Object?> get props => [
    menuItemId,
    variationId,
    itemName,
    unitPrice,
    reasonCode,
    reasonLabel,
    customNotes,
  ];
}
