import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/activity_tracking_models.dart';
import '../../bloc/activity_timeline_cubit.dart';
import '../../widgets/activity_delete_confirm_dialog.dart';
import '../../widgets/activity_person_directory.dart';

class ActivityTimelineActions {
  const ActivityTimelineActions._();

  static void handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(core.AppRoutePath.homeRoute);
    }
  }

  static Future<void> pickCustomDateRange(
    BuildContext context,
    ActivityTimelineLoaded loaded,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final cubit = context.read<ActivityTimelineCubit>();
    final now = DateTime.now();
    final initialStart = loaded.filter.fromDayKey != null
        ? DateTime.tryParse(loaded.filter.fromDayKey!)
        : null;
    final initialEnd = loaded.filter.toDayKey != null
        ? DateTime.tryParse(loaded.filter.toDayKey!)
        : null;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: (initialStart != null && initialEnd != null)
          ? DateTimeRange(start: initialStart, end: initialEnd)
          : DateTimeRange(
              start: now.subtract(const Duration(days: 7)),
              end: now,
            ),
    );
    if (picked != null && context.mounted) {
      await cubit.setDatePreset(ActivityDatePreset.custom, customRange: picked);
    }
  }

  static Future<void> openPersonPicker(
    BuildContext context,
    ActivityTimelineLoaded loaded,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final cubit = context.read<ActivityTimelineCubit>();
    final result = await showActivityPersonPickerModal(
      context,
      users: loaded.users,
      selectedPerson: loaded.selectedPerson,
    );
    if (result != null && context.mounted) {
      await cubit.selectPerson(result.cleared ? null : result.user);
    }
  }

  static Future<void> handleDeleteEntry(
    BuildContext context,
    UserActivityLogEntity entry,
  ) async {
    final cubit = context.read<ActivityTimelineCubit>();
    final confirmed = await showDeleteActivityConfirmDialog(
      context,
      entry: entry,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await cubit.deleteEntry(entry);
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
                  shared.LocaleKeys.activityTrackingDeleteSuccess,
                  track: shared.TrackConstants.activityTrackingPageTrack,
                ) ??
                'Activity log entry deleted.',
          ),
        ),
      );
    }
  }

  static Future<void> handlePurge(
    BuildContext context,
    ActivityTimelineLoaded loaded,
  ) async {
    final cubit = context.read<ActivityTimelineCubit>();
    final selection = await showPurgeActivityConfirmDialog(
      context,
      activeFromDayKey: loaded.filter.fromDayKey,
      activeToDayKey: loaded.filter.toDayKey,
    );
    if (selection == null || !context.mounted) return;
    final count = await cubit.purgeByScope(
      beforeDayKey: selection.beforeDayKey,
      fromDayKey: selection.fromDayKey,
      toDayKey: selection.toDayKey,
      confirmAll: selection.confirmAll,
    );
    if (count != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${context.tr(shared.LocaleKeys.activityTrackingPurgeSuccess, track: shared.TrackConstants.activityTrackingPageTrack) ?? 'Purged activity log entries.'} ($count)',
          ),
        ),
      );
    }
  }
}
