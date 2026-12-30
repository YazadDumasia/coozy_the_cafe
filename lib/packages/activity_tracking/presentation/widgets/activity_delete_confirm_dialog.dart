import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/activity_tracking_models.dart';
import 'activity_ui_helpers.dart';

enum ActivityPurgeScope {
  olderThan30Days,
  olderThan90Days,
  customRange,
  allLogs,
}

class PurgeDialogSelection {
  const PurgeDialogSelection({
    this.beforeDayKey,
    this.fromDayKey,
    this.toDayKey,
    this.confirmAll = false,
  });

  final String? beforeDayKey;
  final String? fromDayKey;
  final String? toDayKey;
  final bool confirmAll;
}

Future<bool> showDeleteActivityConfirmDialog(
  BuildContext context, {
  required UserActivityLogEntity entry,
}) async {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;
  const t = shared.TrackConstants.activityTrackingPageTrack;

  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        icon: Icon(
          Icons.delete_forever_outlined,
          color: colorScheme.error,
          size: 32,
        ),
        title: Text(
          context.tr(
                shared.LocaleKeys.activityTrackingDeleteDialogTitle,
                track: t,
              ) ??
              'Delete Activity Log Entry?',
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(
                      shared.LocaleKeys.activityTrackingDeleteDialogBody,
                      track: t,
                    ) ??
                    'This permanently removes this audit entry from local storage and server logs (only Owner or Superuser can perform this action).',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '@${entry.actorUsername} • ${ActivityUiHelpers.formatDateTimeAmPm(entry.createdAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              context.tr(
                    shared.LocaleKeys.activityTrackingCancelBtn,
                    track: t,
                  ) ??
                  'Cancel',
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            child: Text(
              context.tr(
                    shared.LocaleKeys.activityTrackingDeleteBtn,
                    track: t,
                  ) ??
                  'Delete Entry',
            ),
          ),
        ],
      );
    },
  );

  return result == true;
}

Future<PurgeDialogSelection?> showPurgeActivityConfirmDialog(
  BuildContext context, {
  String? activeFromDayKey,
  String? activeToDayKey,
}) {
  return showDialog<PurgeDialogSelection>(
    context: context,
    builder: (dialogContext) => _PurgeActivityDialog(
      activeFromDayKey: activeFromDayKey,
      activeToDayKey: activeToDayKey,
    ),
  );
}

class _PurgeActivityDialog extends StatefulWidget {
  const _PurgeActivityDialog({this.activeFromDayKey, this.activeToDayKey});

  final String? activeFromDayKey;
  final String? activeToDayKey;

  @override
  State<_PurgeActivityDialog> createState() => _PurgeActivityDialogState();
}

class _PurgeActivityDialogState extends State<_PurgeActivityDialog> {
  late final ValueNotifier<ActivityPurgeScope> _scopeNotifier;
  late final ValueNotifier<DateTimeRange> _customRangeNotifier;
  late final ValueNotifier<bool> _ackAllNotifier;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final parsedStart = widget.activeFromDayKey != null
        ? DateTime.tryParse(widget.activeFromDayKey!)
        : null;
    final parsedEnd = widget.activeToDayKey != null
        ? DateTime.tryParse(widget.activeToDayKey!)
        : null;
    _scopeNotifier = ValueNotifier<ActivityPurgeScope>(
      ActivityPurgeScope.olderThan30Days,
    );
    _customRangeNotifier = ValueNotifier<DateTimeRange>(
      DateTimeRange(
        start: parsedStart ?? now.subtract(const Duration(days: 7)),
        end: parsedEnd ?? now,
      ),
    );
    _ackAllNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _scopeNotifier.dispose();
    _customRangeNotifier.dispose();
    _ackAllNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const t = shared.TrackConstants.activityTrackingPageTrack;
    final fmt = DateFormat(core.DateUtil.dateFormat7);

    return AlertDialog(
      icon: Icon(
        Icons.delete_sweep_outlined,
        color: colorScheme.error,
        size: 32,
      ),
      title: Text(
        context.tr(
              shared.LocaleKeys.activityTrackingPurgeDialogTitle,
              track: t,
            ) ??
            'Purge Activity Logs',
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: ValueListenableBuilder<ActivityPurgeScope>(
          valueListenable: _scopeNotifier,
          builder: (context, scope, _) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(
                          shared.LocaleKeys.activityTrackingDeleteDialogBody,
                          track: t,
                        ) ??
                        'This permanently removes matching audit entries from local storage and server logs (only Owner or Superuser can perform this action).',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  RadioGroup<ActivityPurgeScope>(
                    groupValue: scope,
                    onChanged: (v) {
                      if (v != null) _scopeNotifier.value = v;
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RadioListTile<ActivityPurgeScope>(
                          value: ActivityPurgeScope.olderThan30Days,
                          title: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .activityTrackingPurgeBefore30,
                                  track: t,
                                ) ??
                                'Older than 30 days',
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                        RadioListTile<ActivityPurgeScope>(
                          value: ActivityPurgeScope.olderThan90Days,
                          title: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .activityTrackingPurgeBefore90,
                                  track: t,
                                ) ??
                                'Older than 90 days',
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                        RadioListTile<ActivityPurgeScope>(
                          value: ActivityPurgeScope.customRange,
                          title: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .activityTrackingPurgeCustomRange,
                                  track: t,
                                ) ??
                                'Selected Date Range',
                          ),
                          subtitle: ValueListenableBuilder<DateTimeRange>(
                            valueListenable: _customRangeNotifier,
                            builder: (context, range, _) {
                              return Text(
                                '${fmt.format(range.start)} -> ${fmt.format(range.end)}',
                              );
                            },
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                        if (scope == ActivityPurgeScope.customRange)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: 16,
                                bottom: 8,
                              ),
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final picked = await showDateRangePicker(
                                    context: context,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now().add(
                                      const Duration(days: 1),
                                    ),
                                    initialDateRange:
                                        _customRangeNotifier.value,
                                  );
                                  if (picked != null) {
                                    _customRangeNotifier.value = picked;
                                  }
                                },
                                icon: const Icon(
                                  Icons.date_range_rounded,
                                  size: 18,
                                ),
                                label: const Text('Choose Dates'),
                              ),
                            ),
                          ),
                        RadioListTile<ActivityPurgeScope>(
                          value: ActivityPurgeScope.allLogs,
                          title: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .activityTrackingPurgeAllOption,
                                  track: t,
                                ) ??
                                'All Activity Logs',
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _ackAllNotifier,
                    builder: (context, ack, _) {
                      return CheckboxListTile(
                        value: ack,
                        onChanged: (v) => _ackAllNotifier.value = v ?? false,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          context.tr(
                                shared
                                    .LocaleKeys
                                    .activityTrackingDeleteAckLabel,
                                track: t,
                              ) ??
                              'I understand deleted activity logs cannot be restored.',
                          style: theme.textTheme.bodySmall,
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            context.tr(shared.LocaleKeys.activityTrackingCancelBtn, track: t) ??
                'Cancel',
          ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: _ackAllNotifier,
          builder: (context, ack, _) {
            return FilledButton(
              onPressed: !ack
                  ? null
                  : () {
                      final scope = _scopeNotifier.value;
                      final nowLocal = DateTime.now();
                      switch (scope) {
                        case ActivityPurgeScope.olderThan30Days:
                          Navigator.of(context).pop(
                            PurgeDialogSelection(
                              beforeDayKey: fmt.format(
                                nowLocal.subtract(const Duration(days: 30)),
                              ),
                            ),
                          );
                        case ActivityPurgeScope.olderThan90Days:
                          Navigator.of(context).pop(
                            PurgeDialogSelection(
                              beforeDayKey: fmt.format(
                                nowLocal.subtract(const Duration(days: 90)),
                              ),
                            ),
                          );
                        case ActivityPurgeScope.customRange:
                          final range = _customRangeNotifier.value;
                          Navigator.of(context).pop(
                            PurgeDialogSelection(
                              fromDayKey: fmt.format(range.start),
                              toDayKey: fmt.format(range.end),
                            ),
                          );
                        case ActivityPurgeScope.allLogs:
                          Navigator.of(
                            context,
                          ).pop(const PurgeDialogSelection(confirmAll: true));
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              child: Text(
                context.tr(
                      shared.LocaleKeys.activityTrackingPurgeConfirmBtn,
                      track: t,
                    ) ??
                    'Purge Selected',
              ),
            );
          },
        ),
      ],
    );
  }
}
