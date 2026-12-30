import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';
import 'package:coozy_the_cafe/packages/shared/gen/assets.gen.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;

import '../../../../inventory/domain/entities/inventory_item.dart';
import '../../bloc/inventroy_bloc/inventory_bloc.dart';

class AdjustStockDialog extends StatefulWidget {
  final InventoryItem item;

  const AdjustStockDialog({super.key, required this.item});

  @override
  State<AdjustStockDialog> createState() => _AdjustStockDialogState();
}

class _AdjustStockDialogState extends State<AdjustStockDialog> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();
  final FocusNode _amountFocusNode = FocusNode();
  final FocusNode _reasonFocusNode = FocusNode();
  final ValueNotifier<bool> _isIncrementNotifier = ValueNotifier<bool>(true);

  @override
  void dispose() {
    _amountController.clear();
    _amountController.dispose();
    _reasonController.clear();
    _reasonController.dispose();
    _amountFocusNode.dispose();
    _reasonFocusNode.dispose();
    _isIncrementNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        context.tr(
              shared.LocaleKeys.inventoryAdjustStockDailogTitle,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Adjust Stock',
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(
                      shared.LocaleKeys.inventoryAdjustStockDailogItemName,
                      track: shared.TrackConstants.inventoryPageTrack,
                      params: {"name": widget.item.name ?? ''},
                    ) ??
                    'Item: ${widget.item.name}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                context.tr(
                      shared.LocaleKeys.inventoryAdjustStockDailogCurrentStock,
                      track: shared.TrackConstants.inventoryPageTrack,
                      params: {
                        "currentStock":
                            widget.item.currentStock?.toStringAsFixed(2) ?? '',
                        "purchaseUnit": widget.item.purchaseUnit ?? '',
                      },
                    ) ??
                    'Current Stock: ${widget.item.currentStock?.toStringAsFixed(2)} ${widget.item.purchaseUnit}',
              ),
              const SizedBox(height: 16),
              ListenableBuilder(
                listenable: Listenable.merge([
                  _isIncrementNotifier,
                  _amountController,
                ]),
                builder: (context, child) {
                  final amount =
                      double.tryParse(_amountController.text) ?? 0.00;
                  double newStock = widget.item.currentStock ?? 0.00;

                  if (_isIncrementNotifier.value) {
                    newStock += amount;
                  } else {
                    newStock -= amount;
                    if (newStock < 0) newStock = 0;
                  }

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<bool>(
                          segments: [
                            ButtonSegment<bool>(
                              value: true,
                              label: Text(
                                context.tr(
                                      shared
                                          .LocaleKeys
                                          .inventoryAdjustStockDailogAddStock,
                                      track: shared
                                          .TrackConstants
                                          .inventoryPageTrack,
                                    ) ??
                                    'Add',
                              ),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              label: Text(
                                context.tr(
                                      shared
                                          .LocaleKeys
                                          .inventoryAdjustStockDailogRemoveStock,
                                      track: shared
                                          .TrackConstants
                                          .inventoryPageTrack,
                                    ) ??
                                    'Remove',
                              ),
                            ),
                          ],
                          selected: {_isIncrementNotifier.value},
                          onSelectionChanged: (Set<bool> newSelection) {
                            _isIncrementNotifier.value = newSelection.first;
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _amountController,
                        focusNode: _amountFocusNode,
                        decoration: InputDecoration(
                          labelText:
                              context.tr(
                                shared
                                    .LocaleKeys
                                    .inventoryAdjustStockDailogAdjustmentAmount,
                                track: shared.TrackConstants.inventoryPageTrack,
                              ) ??
                              'Adjustment Amount',
                          hintText: "0.00",
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        autofocus: true,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _reasonController,
                        focusNode: _reasonFocusNode,
                        decoration: InputDecoration(
                          labelText:
                              context.tr(
                                shared
                                    .LocaleKeys
                                    .inventoryAdjustStockDailogReasonLabel,
                                track: shared.TrackConstants.inventoryPageTrack,
                              ) ??
                              'Reason / Notes (Optional)',
                          hintText:
                              context.tr(
                                shared
                                    .LocaleKeys
                                    .inventoryAdjustStockDailogReasonHint,
                                track: shared.TrackConstants.inventoryPageTrack,
                              ) ??
                              'e.g., Recount, Waste, Damaged',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        context.tr(
                              shared
                                  .LocaleKeys
                                  .inventoryAdjustStockDailogNewStockPreview,
                              track: shared.TrackConstants.inventoryPageTrack,
                              params: {"newStock": newStock.toStringAsFixed(2)},
                            ) ??
                            'New Stock Preview: $newStock',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: newStock == widget.item.currentStock
                              ? Colors.grey
                              : Colors.green,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            context.tr(
                  shared.LocaleKeys.commonCancel,
                  track: shared.TrackConstants.commonTrack,
                ) ??
                'Cancel',
          ),
        ),
        ListenableBuilder(
          listenable: Listenable.merge([
            _isIncrementNotifier,
            _amountController,
          ]),
          builder: (context, child) {
            final amount = double.tryParse(_amountController.text) ?? 0;

            return ElevatedButton(
              onPressed: () {
                if (amount > 0) {
                  final navigator = Navigator.of(context);
                  final rootContext = context;
                  final reason = _reasonController.text.trim();
                  context.read<InventoryBloc>().add(
                    AdjustInventoryStock(
                      item: widget.item,
                      adjustedQty: amount,
                      isIncrement: _isIncrementNotifier.value,
                      reason: reason.isNotEmpty ? reason : null,
                      onSuccess: () {
                        if (rootContext.mounted) {
                          shared.DialogUtils.showAutoDismissDialog(
                            context: rootContext,
                            title:
                                rootContext.tr(
                                  shared.LocaleKeys.commonSuccess,
                                  track: shared.TrackConstants.commonTrack,
                                ) ??
                                'Success',
                            descriptions:
                                rootContext.tr(
                                  shared
                                      .LocaleKeys
                                      .inventoryAddEditDailogUpdateSuccessfully,
                                  track:
                                      shared.TrackConstants.inventoryPageTrack,
                                ) ??
                                (rootContext.tr(
                                      shared.LocaleKeys.crudSuccessUpdate,
                                      track: shared.TrackConstants.commonTrack,
                                    ) ??
                                    'Inventory item updated successfully.'),
                            titleIcon: Lottie.asset(
                              MediaQuery.of(rootContext).platformBrightness ==
                                      Brightness.light
                                  ? Assets.lottie.doneLightBrownColor
                                  : Assets.lottie.doneBrownColor,
                              repeat: false,
                            ),
                          );
                        }
                      },
                      onError: (error) {
                        core.PlatformUtils.debugLog(
                          AdjustStockDialog,
                          'AdjustStockDialog:onError: $error',
                        );
                        if (rootContext.mounted) {
                          shared.DialogUtils.showAutoDismissDialog(
                            context: rootContext,
                            title:
                                rootContext.tr(
                                  shared.LocaleKeys.commonError,
                                  track: shared.TrackConstants.commonTrack,
                                ) ??
                                'Error',
                            descriptions: error.isNotEmpty
                                ? error
                                : (rootContext.tr(
                                        shared.LocaleKeys.commonErrorMsg,
                                        track:
                                            shared.TrackConstants.commonTrack,
                                      ) ??
                                      'Something when wrong. Please try again.'),
                            titleIcon: Lottie.asset(
                              MediaQuery.of(rootContext).platformBrightness ==
                                      Brightness.light
                                  ? Assets.lottie.errorLightLoaderIcon
                                  : Assets.lottie.errorDarkLoaderIcon,
                              repeat: false,
                            ),
                          );
                        }
                      },
                    ),
                  );
                  navigator.pop();
                } else {
                  Navigator.pop(context);
                }
              },
              child: Text(
                context.tr(
                      shared.LocaleKeys.commonSave,
                      track: shared.TrackConstants.commonTrack,
                    ) ??
                    'Save',
              ),
            );
          },
        ),
      ],
    );
  }
}
