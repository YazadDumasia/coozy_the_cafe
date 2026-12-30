import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';
import 'package:coozy_the_cafe/packages/shared/gen/assets.gen.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item.dart';
import 'package:coozy_the_cafe/packages/menu_item/presentation/bloc/menu_item_bloc.dart';

class MenuItemListScreenActions {
  static void handleAddMenuItem(BuildContext context) async {
    await context.push(
      '${core.AppRoutePath.menuItemFullListScreenRoute}/${core.AppRoutePath.addNewMenuItemScreenRoute}',
    );
    if (context.mounted) {
      context.read<MenuItemBloc>().add(const LoadMenuItems(isSilent: true));
    }
  }

  static void handleEditMenuItem(BuildContext context, MenuItem item) async {
    await context.push(
      item.id != null
          ? core.AppRoutePath.updateMenuItemRoute(item.id)
          : '${core.AppRoutePath.menuItemFullListScreenRoute}/${core.AppRoutePath.updateMenuItemScreenRoute}',
      extra: item,
    );
    if (context.mounted) {
      context.read<MenuItemBloc>().add(const LoadMenuItems(isSilent: true));
    }
  }

  static void handleDeleteMenuItem(BuildContext context, MenuItem item) {
    context.read<MenuItemBloc>().add(
      DeleteMenuItem(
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
                    shared.LocaleKeys.menuItemPageDeletedSuccessfully,
                    track: shared.TrackConstants.menuItemPageTrack,
                  ) ??
                  (context.tr(
                        shared.LocaleKeys.crudSuccessDelete,
                        track: shared.TrackConstants.commonTrack,
                      ) ??
                      'Menu item deleted successfully.'),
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
            MenuItemListScreenActions,
            'handleDeleteMenuItem:onError: $error',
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
  }
}
