import 'package:coozy_the_cafe/packages/database/src/database_dao/menu_items_dao.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/void_refund_log/coozy_void_refund_log.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../bloc/menu_item_picker_bloc.dart';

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

/// Dispatches [RemoveItemFromCartEvent] after prompting for a void reason when
/// decrementing a placed item from an existing order.
Future<void> handleCatalogTileRemoval(
  BuildContext context,
  MenuItemWithVariations itemWithVar,
) async {
  final unitPrice = itemWithVar.variations.isNotEmpty
      ? (itemWithVar.variations.first.sellingPrice ??
            itemWithVar.item.sellingPrice ??
            0.0)
      : (itemWithVar.item.sellingPrice ?? 0.0);
  final allowed = await confirmPlacedItemRemovalIfNeeded(
    context,
    menuItemId: itemWithVar.item.id,
    variationId: null,
    itemName: itemWithVar.item.name,
    unitPrice: unitPrice,
  );
  if (!allowed || !context.mounted) return;
  context.read<MenuItemPickerBloc>().add(
    RemoveItemFromCartEvent(item: itemWithVar.item),
  );
}
