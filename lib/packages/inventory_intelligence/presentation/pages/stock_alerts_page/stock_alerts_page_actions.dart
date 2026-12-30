import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/inventory_intelligence/domain/entities/stock_alert.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/presentation/cubit/stock_alerts_cubit.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/presentation/pages/stock_alerts_page/widget/threshold_config_dialog.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/presentation/pages/stock_alerts_page/widget/reorder_summary_dialog.dart';

class StockAlertsPageActions {
  static void scanDeficits(BuildContext context, StockAlertsCubit cubit) {
    cubit.scanDeficits();
    shared.SnackBarUtils.showInfo(
      context,
      message:
          context.tr(
            shared.LocaleKeys.stockAlertsScanningMsg,
            track: shared.TrackConstants.stockAlertsPageTrack,
          ) ??
          'Scanning inventory for low-stock deficits...',
    );
  }

  static void dismissAlert(
    BuildContext context,
    StockAlertsCubit cubit,
    StockAlert alert,
  ) {
    if (alert.id != null) {
      cubit.dismissAlert(alert.id!);
      final msg =
          context.tr(
            shared.LocaleKeys.stockAlertsDismissedMsg,
            track: shared.TrackConstants.stockAlertsPageTrack,
            params: {'name': alert.inventoryName},
          ) ??
          'Dismissed alert for ${alert.inventoryName}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          action: SnackBarAction(
            label:
                context.tr(
                  shared.LocaleKeys.stockAlertsScanAgainAction,
                  track: shared.TrackConstants.stockAlertsPageTrack,
                ) ??
                'Scan Again',
            onPressed: () => cubit.scanDeficits(),
          ),
        ),
      );
    }
  }

  static void openConfigureThresholdDialog({
    required BuildContext context,
    required StockAlertsCubit cubit,
    required int inventoryId,
    required String itemName,
    required double currentMinThreshold,
    required double currentReorderQuantity,
    bool currentAutoReorder = true,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    shared.showResponsiveModal(
      context: context,
      maxWidth: 500,
      title:
          context.tr(
            shared.LocaleKeys.stockAlertsConfigTitle,
            track: shared.TrackConstants.stockAlertsPageTrack,
          ) ??
          'Configure Safety Stock',
      child: ThresholdConfigDialog(
        inventoryId: inventoryId,
        itemName: itemName,
        currentMinThreshold: currentMinThreshold,
        currentReorderQuantity: currentReorderQuantity,
        currentAutoReorder: currentAutoReorder,
        onSave: (minThreshold, reorderQuantity, autoReorder) {
          cubit.updateThreshold(
            inventoryId: inventoryId,
            minThreshold: minThreshold,
            suggestedReorderQuantity: reorderQuantity,
            autoReorderEnabled: autoReorder,
          );
        },
      ),
    );
  }

  static Future<void> openReorderSummaryDialog({
    required BuildContext context,
    required StockAlertsCubit cubit,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final suggestions = await cubit.fetchSuggestions();
    if (!context.mounted) return;

    if (suggestions.isEmpty) {
      shared.SnackBarUtils.showInfo(
        context,
        message:
            context.tr(
              shared.LocaleKeys.stockAlertsNoSuggestionsMsg,
              track: shared.TrackConstants.stockAlertsPageTrack,
            ) ??
            'No reorder suggestions available at this time.',
      );
      return;
    }

    shared.showResponsiveModal(
      context: context,
      maxWidth: 650,
      title:
          context.tr(
            shared.LocaleKeys.stockAlertsReorderDialogTitle,
            track: shared.TrackConstants.stockAlertsPageTrack,
          ) ??
          '1-Click Auto-Reorder',
      child: ReorderSummaryDialog(
        suggestions: suggestions,
        onConfirmReorder: () {
          cubit.reorderBatch(suggestions);
        },
      ),
    );
  }
}
