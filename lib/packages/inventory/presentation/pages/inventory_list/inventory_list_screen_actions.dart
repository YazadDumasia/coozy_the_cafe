import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/shared/gen/assets.gen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';
import 'package:coozy_the_cafe/packages/inventory/presentation/bloc/inventroy_bloc/inventory_bloc.dart';
import 'package:coozy_the_cafe/packages/inventory/presentation/widgets/adjust_stock/adjust_stock_dialog.dart';
import 'package:coozy_the_cafe/packages/waste_and_shelf/coozy_waste_and_shelf.dart';
import 'package:coozy_the_cafe/packages/purchase/presentation/pages/purchase_list/purchase_list_screen_actions.dart';

class InventoryListScreenActions {
  static Future<void> navigateToAddPurchase(BuildContext context) async {
    final selectedItem = await context.push<InventoryItem?>(
      '${core.AppRoutePath.inventoryListScreenRoute}/${core.AppRoutePath.inventoryPickerPageRoute}',
    );
    if (selectedItem != null && context.mounted) {
      await PurchaseListScreenActions.showPurchaseForm(
        context: context,
        item: selectedItem,
        onSuccess: () {
          if (context.mounted) {
            context.read<InventoryBloc>().add(LoadInventoryItems());
          }
        },
      );
    }
  }

  static void navigateToAddInventory(BuildContext context) {
    context
        .push(
          '${core.AppRoutePath.inventoryListScreenRoute}/${core.AppRoutePath.addNewInventoryScreenRoute}',
        )
        .then((_) {
          if (context.mounted) {
            context.read<InventoryBloc>().add(LoadInventoryItems());
          }
        });
  }

  static Future<void> navigateToWasteAndShelfCount(
    BuildContext context, {
    int initialTabIndex = 0,
    int? initialInventoryId,
  }) async {
    await context.push(
      core.AppRoutePath.wasteAndShelfCountRoute(
        initialTabIndex: initialTabIndex,
        initialInventoryId: initialInventoryId,
      ),
      extra: WasteAndShelfCountArgs(
        initialTabIndex: initialTabIndex,
        initialInventoryId: initialInventoryId,
      ),
    );
    if (context.mounted) {
      context.read<InventoryBloc>().add(LoadInventoryItems());
    }
  }

  static void showAdjustStockDialog(BuildContext context, InventoryItem item) {
    final inventoryBloc = context.read<InventoryBloc>();
    showDialog(
      context: context,
      builder: (ctx) {
        return BlocProvider<InventoryBloc>.value(
          value: inventoryBloc,
          child: AdjustStockDialog(item: item),
        );
      },
    );
  }

  static void showFilterBottomSheet(
    BuildContext context,
    ValueNotifier<List<shared.AppliedFilterModel>> appliedFiltersNotifier,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return FractionallySizedBox(
          heightFactor: 0.8,
          child: shared.FilterWidget(
            filterProps: shared.FilterProps(
              title:
                  context.tr(
                    shared.LocaleKeys.commonFilters,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'Filters',
              onFilterChange: (applied) {
                appliedFiltersNotifier.value = applied;
              },
              themeProps: shared.ThemeProps.defaultThemeProps(context),
              filters: [
                shared.FilterListModel(
                  filterKey: 'status',
                  title:
                      context.tr(
                        shared.LocaleKeys.inventoryListPageStatus,
                        track: shared.TrackConstants.inventoryPageTrack,
                      ) ??
                      'Status',
                  type: shared.FilterType.checkboxList,
                  previousApplied: appliedFiltersNotifier.value
                      .where((e) => e.filterKey == 'status')
                      .expand((e) => e.applied)
                      .toList(),
                  filterOptions: [
                    shared.FilterItemModel(
                      filterKey: 'enabled',
                      filterTitle:
                          context.tr(
                            shared.LocaleKeys.inventoryListPageEnabled,
                            track: shared.TrackConstants.inventoryPageTrack,
                          ) ??
                          'Enabled',
                    ),
                    shared.FilterItemModel(
                      filterKey: 'disabled',
                      filterTitle:
                          context.tr(
                            shared.LocaleKeys.inventoryListPageDisabled,
                            track: shared.TrackConstants.inventoryPageTrack,
                          ) ??
                          'Disabled',
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static void handleItemAction(
    BuildContext context,
    InventoryItem item,
    String value,
  ) {
    if (value == 'enable') {
      context.read<InventoryBloc>().add(
        UpdateInventoryItem(
          item.copyWith(
            isEnabled: true,
            modifiedDate: DateTime.now().toIso8601String(),
          ),
          onSuccess: () {
            if (context.mounted) {
              shared.DialogUtils.showAutoDismissDialog(
                context: context,
                title:
                    context.tr(
                      shared.LocaleKeys.commonSuccess,
                      track: shared.TrackConstants.commonTrack,
                    ) ??
                    'Success',
                descriptions:
                    context.tr(
                      shared
                          .LocaleKeys
                          .inventoryAddEditDailogUpdateSuccessfully,
                      track: shared.TrackConstants.inventoryPageTrack,
                    ) ??
                    (context.tr(
                          shared.LocaleKeys.crudSuccessUpdate,
                          track: shared.TrackConstants.commonTrack,
                        ) ??
                        'Inventory item updated successfully.'),
                titleIcon: Lottie.asset(
                  MediaQuery.of(context).platformBrightness == Brightness.light
                      ? Assets.lottie.doneLightBrownColor
                      : Assets.lottie.doneBrownColor,
                  repeat: false,
                ),
              );
            }
          },
          onError: (error) {
            core.PlatformUtils.debugLog(
              InventoryListScreenActions,
              'enableInventoryItem:onError: $error',
            );
            if (context.mounted) {
              shared.DialogUtils.showAutoDismissDialog(
                context: context,
                title:
                    context.tr(
                      shared.LocaleKeys.commonError,
                      track: shared.TrackConstants.commonTrack,
                    ) ??
                    'Error',
                descriptions: error.isNotEmpty
                    ? error
                    : (context.tr(
                            shared.LocaleKeys.commonErrorMsg,
                            track: shared.TrackConstants.commonTrack,
                          ) ??
                          'Something when wrong. Please try again.'),
                titleIcon: Lottie.asset(
                  MediaQuery.of(context).platformBrightness == Brightness.light
                      ? Assets.lottie.errorLightLoaderIcon
                      : Assets.lottie.errorDarkLoaderIcon,
                  repeat: false,
                ),
              );
            }
          },
        ),
      );
    } else if (value == 'disable') {
      context.read<InventoryBloc>().add(
        UpdateInventoryItem(
          item.copyWith(
            isEnabled: false,
            modifiedDate: DateTime.now().toIso8601String(),
          ),
          onSuccess: () {
            if (context.mounted) {
              shared.DialogUtils.showAutoDismissDialog(
                context: context,
                title:
                    context.tr(
                      shared.LocaleKeys.commonSuccess,
                      track: shared.TrackConstants.commonTrack,
                    ) ??
                    'Success',
                descriptions:
                    context.tr(
                      shared
                          .LocaleKeys
                          .inventoryAddEditDailogUpdateSuccessfully,
                      track: shared.TrackConstants.inventoryPageTrack,
                    ) ??
                    (context.tr(
                          shared.LocaleKeys.crudSuccessUpdate,
                          track: shared.TrackConstants.commonTrack,
                        ) ??
                        'Inventory item updated successfully.'),
                titleIcon: Lottie.asset(
                  MediaQuery.of(context).platformBrightness == Brightness.light
                      ? Assets.lottie.doneLightBrownColor
                      : Assets.lottie.doneBrownColor,
                  repeat: false,
                ),
              );
            }
          },
          onError: (error) {
            core.PlatformUtils.debugLog(
              InventoryListScreenActions,
              'disableInventoryItem:onError: $error',
            );
            if (context.mounted) {
              shared.DialogUtils.showAutoDismissDialog(
                context: context,
                title:
                    context.tr(
                      shared.LocaleKeys.commonError,
                      track: shared.TrackConstants.commonTrack,
                    ) ??
                    'Error',
                descriptions: error.isNotEmpty
                    ? error
                    : (context.tr(
                            shared.LocaleKeys.commonErrorMsg,
                            track: shared.TrackConstants.commonTrack,
                          ) ??
                          'Something when wrong. Please try again.'),
                titleIcon: Lottie.asset(
                  MediaQuery.of(context).platformBrightness == Brightness.light
                      ? Assets.lottie.errorLightLoaderIcon
                      : Assets.lottie.errorDarkLoaderIcon,
                  repeat: false,
                ),
              );
            }
          },
        ),
      );
    } else if (value == 'edit') {
      final editRoutePath = core.AppRoutePath.updateInventoryRoute(item.id);
      context.push(editRoutePath, extra: item).then((_) {
        if (context.mounted) {
          context.read<InventoryBloc>().add(LoadInventoryItems());
        }
      });
    } else if (value == 'purchase') {
      PurchaseListScreenActions.showPurchaseForm(
        context: context,
        item: item,
        onSuccess: () {
          if (context.mounted) {
            context.read<InventoryBloc>().add(LoadInventoryItems());
          }
        },
      );
    } else if (value == 'adjust') {
      showAdjustStockDialog(context, item);
    } else if (value == 'waste') {
      navigateToWasteAndShelfCount(
        context,
        initialTabIndex: 0,
        initialInventoryId: item.id,
      );
    } else if (value == 'delete') {
      final inventoryBloc = context.read<InventoryBloc>();
      showDialog(
        context: context,
        builder: (ctx) => BlocProvider<InventoryBloc>.value(
          value: inventoryBloc,
          child: AlertDialog(
            title: Text(
              context.tr(
                    shared.LocaleKeys.inventoryDeleteDialogTitleText,
                    track: shared.TrackConstants.inventoryPageTrack,
                  ) ??
                  'Delete Inventory Item?',
            ),
            content: Text(
              context.tr(
                    shared.LocaleKeys.inventoryDeleteDialogContentText,
                    track: shared.TrackConstants.inventoryPageTrack,
                  ) ??
                  'Are you sure you want to delete this item?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  context.tr(
                        shared.LocaleKeys.commonCancel,
                        track: shared.TrackConstants.commonTrack,
                      ) ??
                      'Cancel',
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  if (item.id != null) {
                    inventoryBloc.add(
                      DeleteInventoryItem(
                        item.id!,
                        onSuccess: () {
                          if (context.mounted) {
                            shared.DialogUtils.showAutoDismissDialog(
                              context: context,
                              title:
                                  context.tr(
                                    shared.LocaleKeys.commonSuccess,
                                    track: shared.TrackConstants.commonTrack,
                                  ) ??
                                  'Success',
                              descriptions:
                                  context.tr(
                                    shared
                                        .LocaleKeys
                                        .inventoryDeleteSuccessfully,
                                    track: shared
                                        .TrackConstants
                                        .inventoryPageTrack,
                                  ) ??
                                  (context.tr(
                                        shared.LocaleKeys.crudSuccessDelete,
                                        track:
                                            shared.TrackConstants.commonTrack,
                                      ) ??
                                      'Inventory item deleted successfully.'),
                              titleIcon: Lottie.asset(
                                MediaQuery.of(context).platformBrightness ==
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
                            InventoryListScreenActions,
                            'DeleteInventoryItem:onError: $error',
                          );
                          if (context.mounted) {
                            shared.DialogUtils.showAutoDismissDialog(
                              context: context,
                              title:
                                  context.tr(
                                    shared.LocaleKeys.commonError,
                                    track: shared.TrackConstants.commonTrack,
                                  ) ??
                                  'Error',
                              descriptions: error.isNotEmpty
                                  ? error
                                  : (context.tr(
                                          shared.LocaleKeys.commonErrorMsg,
                                          track:
                                              shared.TrackConstants.commonTrack,
                                        ) ??
                                        'Something when wrong. Please try again.'),
                              titleIcon: Lottie.asset(
                                MediaQuery.of(context).platformBrightness ==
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
                  }
                },
                child: Text(
                  context.tr(
                        shared.LocaleKeys.commonDelete,
                        track: shared.TrackConstants.commonTrack,
                      ) ??
                      'Delete',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}
