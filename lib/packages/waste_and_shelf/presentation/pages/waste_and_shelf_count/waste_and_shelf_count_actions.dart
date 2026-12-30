import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';

import '../../../domain/entities/waste_and_shelf_count_models.dart';

class WasteAndShelfCountArgs {
  final int initialTabIndex;
  final int? initialInventoryId;

  const WasteAndShelfCountArgs({
    this.initialTabIndex = 0,
    this.initialInventoryId,
  });
}

class WasteAndShelfCountActions {
  static String resolveItemUnit(List<InventoryItem> items, int? inventoryId) {
    if (inventoryId == null) return '';
    for (final item in items) {
      if (item.id == inventoryId) {
        return item.purchaseUnit ?? '';
      }
    }
    return '';
  }

  static String formatQty(double qty) {
    if ((qty - qty.roundToDouble()).abs() < 0.0001) {
      return qty.toStringAsFixed(0);
    }
    return qty.toStringAsFixed(2);
  }

  static String formatDateTime(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    return core.DateUtil.localFormat(iso, core.DateUtil.dateFormat3) ?? iso;
  }

  static String localizedReasonLabel(BuildContext context, WasteReason reason) {
    return switch (reason) {
      WasteReason.spoiled =>
        context.tr(
              shared.LocaleKeys.inventoryWasteReasonSpoiled,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Spoiled',
      WasteReason.expired =>
        context.tr(
              shared.LocaleKeys.inventoryWasteReasonExpired,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Expired',
      WasteReason.droppedSpilled =>
        context.tr(
              shared.LocaleKeys.inventoryWasteReasonDropped,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Dropped / Spilled',
      WasteReason.overcookedBurned =>
        context.tr(
              shared.LocaleKeys.inventoryWasteReasonOvercooked,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Overcooked / Burned',
      WasteReason.qualityReject =>
        context.tr(
              shared.LocaleKeys.inventoryWasteReasonQuality,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Quality Reject',
      WasteReason.other =>
        context.tr(
              shared.LocaleKeys.inventoryWasteReasonOther,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Other',
    };
  }
}
