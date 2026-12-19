import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/table_management/domain/entities/table_entity.dart';
import 'package:coozy_the_cafe/packages/waiter_order_placement/waiter_order_placement.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../bloc/walk_in_waitlist_cubit.dart';
import '../../../domain/entities/walk_in_waitlist_models.dart';
import 'widget/seat_guest_table_dialog.dart';
import 'widget/waitlist_guest_form_sheet.dart';

class WalkInWaitlistActions {
  WalkInWaitlistActions._();

  static Future<void> onAddGuest(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await WaitlistGuestFormSheet.show(context);
    if (result == null || !context.mounted) return;

    final cubit = context.read<WalkInWaitlistCubit>();
    final saved = await cubit.addGuest(
      guestName: result.guestName,
      partySize: result.partySize,
      phoneNumber: result.phoneNumber,
      seatingPreference: result.seatingPreference,
      notes: result.notes,
    );

    if (saved && context.mounted) {
      shared.SnackBarUtils.showSuccess(
        context,
        message:
            context.tr(
              shared.LocaleKeys.walkInWaitlistGuestAddedMsg,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
              params: {'name': result.guestName, 'size': '${result.partySize}'},
            ) ??
            'Added ${result.guestName} (Party of ${result.partySize}) to waitlist',
      );
    }
  }

  static Future<void> onEditGuest(
    BuildContext context,
    WaitlistEntryEntity entry,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await WaitlistGuestFormSheet.show(
      context,
      existingEntry: entry,
    );
    if (result == null || !context.mounted) return;

    final cubit = context.read<WalkInWaitlistCubit>();
    final saved = await cubit.updateGuest(
      id: entry.id,
      guestName: result.guestName,
      partySize: result.partySize,
      phoneNumber: result.phoneNumber,
      seatingPreference: result.seatingPreference,
      notes: result.notes,
    );

    if (saved && context.mounted) {
      shared.SnackBarUtils.showSuccess(
        context,
        message:
            context.tr(
              shared.LocaleKeys.walkInWaitlistGuestUpdatedMsg,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
              params: {'name': result.guestName},
            ) ??
            'Updated ${result.guestName}',
      );
    }
  }

  static Future<void> onSeatGuests(
    BuildContext context, {
    required WaitlistEntryEntity entry,
    required List<TableEntity> tables,
    bool? navigateToMenuOnSeat,
  }) async {
    final shouldNavigateToMenu =
        navigateToMenuOnSeat ??
        shared.LocalManager.instance.getBoolValue(
          key: shared.PreferencesKeys.navigateToMenuOnWaitlistSeat,
          defaultValue: true,
        );
    FocusManager.instance.primaryFocus?.unfocus();
    final selectedTable = await SeatGuestTableDialog.show(
      context,
      entry: entry,
      tables: tables,
      navigateToMenuOnSeat: shouldNavigateToMenu,
    );
    if (selectedTable == null || !context.mounted) return;

    final cubit = context.read<WalkInWaitlistCubit>();
    final seated = await cubit.seatGuestAtTable(
      entry: entry,
      table: selectedTable,
    );
    if (!seated || !context.mounted) return;

    final tableLabel =
        (selectedTable.tableNumber != null &&
            selectedTable.tableNumber!.trim().isNotEmpty)
        ? '${selectedTable.name} (${selectedTable.tableNumber})'
        : selectedTable.name;

    shared.SnackBarUtils.showSuccess(
      context,
      message:
          context.tr(
            shared.LocaleKeys.walkInWaitlistSeatedAtTableMsg,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
            params: {'name': entry.guestName, 'table': tableLabel},
          ) ??
          'Seated ${entry.guestName} at $tableLabel',
    );

    if (shouldNavigateToMenu) {
      await context.push(
        WaiterOrderPlacementRoutes.menuItemPickerRoute,
        extra: selectedTable,
      );
    }
  }

  static Future<void> onCancelEntry(
    BuildContext context,
    WaitlistEntryEntity entry,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await shared.DialogUtils.showConfirmationDialog<bool>(
      context: context,
      title:
          context.tr(
            shared.LocaleKeys.walkInWaitlistCancelGuestTitle,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
          ) ??
          'Cancel Waitlist Entry',
      content:
          context.tr(
            shared.LocaleKeys.walkInWaitlistCancelGuestMsg,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
            params: {'name': entry.guestName},
          ) ??
          'Remove ${entry.guestName} from the active waiting list?',
      cancelText:
          context.tr(
            shared.LocaleKeys.commonCancel,
            track: shared.TrackConstants.commonTrack,
          ) ??
          'Cancel',
      confirmText:
          context.tr(
            shared.LocaleKeys.commonConfirm,
            track: shared.TrackConstants.commonTrack,
          ) ??
          'Confirm',
    );

    if (confirmed == true && context.mounted) {
      await context.read<WalkInWaitlistCubit>().markStatus(
        entryId: entry.id,
        status: WaitlistEntryStatus.cancelled,
      );
    }
  }

  static Future<void> onClearPastEntries(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await shared.DialogUtils.showConfirmationDialog<bool>(
      context: context,
      title:
          context.tr(
            shared.LocaleKeys.walkInWaitlistClearHistoryTitle,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
          ) ??
          'Clear Past Entries',
      content:
          context.tr(
            shared.LocaleKeys.walkInWaitlistClearHistoryMsg,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
          ) ??
          'Remove all seated, cancelled, and no-show history entries?',
      cancelText:
          context.tr(
            shared.LocaleKeys.commonCancel,
            track: shared.TrackConstants.commonTrack,
          ) ??
          'Cancel',
      confirmText:
          context.tr(
            shared.LocaleKeys.walkInWaitlistClearHistoryBtn,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
          ) ??
          'Clear History',
    );

    if (confirmed == true && context.mounted) {
      await context.read<WalkInWaitlistCubit>().clearPastEntries();
    }
  }

  static void handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(core.AppRoutePath.homeRoute);
    }
  }
}
