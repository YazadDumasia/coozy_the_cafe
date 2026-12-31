import 'package:coozy_the_cafe/packages/database/coozy_database.dart'
    show MenuItemVariation;
import 'package:coozy_the_cafe/packages/database/src/database_dao/menu_items_dao.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/void_refund_log/coozy_void_refund_log.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../bloc/menu_item_picker_bloc.dart';

bool isMenuItemMultiVariant(MenuItemWithVariations itemWithVar) {
  final variations = itemWithVar.variations;
  if (variations.isEmpty) return false;
  if (variations.length > 1) return true;
  if (variations.any((v) => (v.name?.trim().isNotEmpty ?? false))) return true;
  return itemWithVar.item.isSimpleVariation == false;
}

/// Handles adding a simple-variation dish from the waiter catalog or search view.
Future<void> handleCatalogTileAdd(
  BuildContext context,
  MenuItemWithVariations itemWithVar, {
  int? categoryId,
  String? subcategoryName,
}) async {
  final singleVar = itemWithVar.variations.isNotEmpty
      ? itemWithVar.variations.first
      : null;
  context.read<MenuItemPickerBloc>().add(
    AddItemToCartEvent(
      item: itemWithVar.item,
      variation: singleVar,
      categoryId: categoryId ?? itemWithVar.item.categoryId,
      subcategoryName: subcategoryName,
    ),
  );
}

/// Handles adding a specific variation selected inline within a multi-variant dish card.
void handleVariationTileAdd(
  BuildContext context,
  MenuItemWithVariations itemWithVar,
  MenuItemVariation variation, {
  int? categoryId,
  String? subcategoryName,
}) {
  context.read<MenuItemPickerBloc>().add(
    AddItemToCartEvent(
      item: itemWithVar.item,
      variation: variation,
      categoryId: categoryId ?? itemWithVar.item.categoryId,
      subcategoryName: subcategoryName,
    ),
  );
}

/// Prompts for a void reason when decrementing an already-placed unit from
/// an active table order, staging the reason so it persists atomically when the
/// updated order is saved. Returns `true` if removal should proceed.
Future<bool> confirmPlacedItemRemovalIfNeeded(
  BuildContext context, {
  required int menuItemId,
  required int? variationId,
  required String itemName,
  required double unitPrice,
}) async {
  final bloc = context.read<MenuItemPickerBloc>();
  final state = bloc.state;
  if (state is! MenuItemPickerLoadedState) return true;
  if (!state.isDecrementingPlacedUnit(menuItemId, variationId)) {
    return true;
  }

  final fallbackTable =
      context.tr(
        shared.LocaleKeys.voidRefundLogDefaultTable,
        track: shared.TrackConstants.voidRefundLogPageTrack,
      ) ??
      'Table';
  final tableLabel = state.loadedTableName ?? fallbackTable;

  final result = await VoidReasonDialog.show(
    context,
    amountAffected: unitPrice > 0 ? unitPrice : null,
    contextSummary:
        context.tr(
          shared.LocaleKeys.voidRefundLogItemVoidContext,
          track: shared.TrackConstants.voidRefundLogPageTrack,
          params: {'item': itemName, 'table': tableLabel},
        ) ??
        'Removing $itemName from $tableLabel',
  );

  if (result == null) return false;

  bloc.add(
    StagePlacedItemVoidEvent(
      menuItemId: menuItemId,
      variationId: variationId,
      itemName: itemName,
      unitPrice: unitPrice,
      reasonCode: result.reasonCode,
      reasonLabel: result.reasonLabel,
      customNotes: result.notes,
    ),
  );
  return true;
}

/// Handles decrementing a specific variation selected inline within a multi-variant dish card.
Future<void> handleVariationTileRemoval(
  BuildContext context,
  MenuItemWithVariations itemWithVar,
  MenuItemVariation variation,
) async {
  final bloc = context.read<MenuItemPickerBloc>();
  final state = bloc.state;
  final item = itemWithVar.item;
  final unitPrice = variation.sellingPrice ?? item.sellingPrice ?? 0.0;
  final vName = variation.name?.trim();
  final displayName = (vName != null && vName.isNotEmpty)
      ? '${item.name} ($vName)'
      : item.name;

  final allowed = await confirmPlacedItemRemovalIfNeeded(
    context,
    menuItemId: item.id,
    variationId: variation.id,
    itemName: displayName,
    unitPrice: unitPrice,
  );
  if (!allowed || !context.mounted) return;

  if (state is MenuItemPickerLoadedState) {
    final matchedCart = state
        .getCartItemsForMenuItem(item.id)
        .where((c) => c.variationId == variation.id)
        .firstOrNull;
    if (matchedCart != null && matchedCart.variationId == null) {
      bloc.add(
        UpdateCartItemQuantityEvent(
          cartItem: matchedCart,
          newQuantity: matchedCart.quantity - 1,
        ),
      );
      return;
    }
  }

  bloc.add(RemoveItemFromCartEvent(item: item, variation: variation));
}

/// Dispatches [RemoveItemFromCartEvent] for a simple dish after prompting for
/// a void reason when decrementing a placed item from an existing order.
Future<void> handleCatalogTileRemoval(
  BuildContext context,
  MenuItemWithVariations itemWithVar, {
  int? categoryId,
  String? subcategoryName,
}) async {
  final bloc = context.read<MenuItemPickerBloc>();
  final state = bloc.state;
  final singleVar = itemWithVar.variations.isNotEmpty
      ? itemWithVar.variations.first
      : null;
  final cartMatch = state is MenuItemPickerLoadedState
      ? state.getCartItemsForMenuItem(itemWithVar.item.id).firstOrNull
      : null;
  final effectiveVarId = cartMatch != null
      ? cartMatch.variationId
      : singleVar?.id;
  final unitPrice =
      singleVar?.sellingPrice ?? itemWithVar.item.sellingPrice ?? 0.0;
  final allowed = await confirmPlacedItemRemovalIfNeeded(
    context,
    menuItemId: itemWithVar.item.id,
    variationId: effectiveVarId,
    itemName: itemWithVar.item.name,
    unitPrice: unitPrice,
  );
  if (!allowed || !context.mounted) return;
  if (cartMatch != null && cartMatch.variationId == null) {
    bloc.add(
      UpdateCartItemQuantityEvent(
        cartItem: cartMatch,
        newQuantity: cartMatch.quantity - 1,
      ),
    );
  } else {
    bloc.add(
      RemoveItemFromCartEvent(item: itemWithVar.item, variation: singleVar),
    );
  }
}
