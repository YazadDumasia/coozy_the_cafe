import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/sold_out_board_cubit.dart';

class SoldOutBoardActions {
  SoldOutBoardActions._();

  static Future<void> confirmAndMarkAllAvailable(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await shared.DialogUtils.showConfirmationDialog<bool>(
      context: context,
      title:
          context.tr(
            shared.LocaleKeys.soldOutBoardMarkAllConfirmTitle,
            track: shared.TrackConstants.soldOutBoardPageTrack,
          ) ??
          'Mark All Items Available',
      content:
          context.tr(
            shared.LocaleKeys.soldOutBoardMarkAllConfirmMsg,
            track: shared.TrackConstants.soldOutBoardPageTrack,
          ) ??
          'Restore daily availability for all menu items and variations?',
      cancelText:
          context.tr(
            shared.LocaleKeys.commonCancel,
            track: shared.TrackConstants.commonTrack,
          ) ??
          'Cancel',
      confirmText:
          context.tr(
            shared.LocaleKeys.soldOutBoardMarkAllAvailableBtn,
            track: shared.TrackConstants.soldOutBoardPageTrack,
          ) ??
          'Mark All Available',
    );

    if (confirmed == true && context.mounted) {
      await context.read<SoldOutBoardCubit>().markAllAvailable();
    }
  }
}
