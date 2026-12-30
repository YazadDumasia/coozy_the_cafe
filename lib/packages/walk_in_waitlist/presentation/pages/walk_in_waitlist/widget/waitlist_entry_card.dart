import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/walk_in_waitlist_models.dart';

class WaitlistEntryCard extends StatelessWidget {
  final WaitlistEntryEntity entry;
  final int? queuePosition;
  final DateTime now;
  final bool navigateToMenuOnSeat;
  final VoidCallback? onSeatGuests;
  final VoidCallback? onNotifyGuest;
  final VoidCallback? onEditGuest;
  final VoidCallback? onMarkNoShow;
  final VoidCallback? onCancelGuest;
  final VoidCallback? onOpenMenu;
  final VoidCallback? onChangeTable;
  final VoidCallback? onCompleteSeated;
  final VoidCallback? onReturnToWaitlist;
  final VoidCallback? onCallGuest;

  const WaitlistEntryCard({
    super.key,
    required this.entry,
    this.queuePosition,
    required this.now,
    this.navigateToMenuOnSeat = true,
    this.onSeatGuests,
    this.onNotifyGuest,
    this.onEditGuest,
    this.onMarkNoShow,
    this.onCancelGuest,
    this.onOpenMenu,
    this.onChangeTable,
    this.onCompleteSeated,
    this.onReturnToWaitlist,
    this.onCallGuest,
  });

  String _formatWaitDuration(BuildContext context, Duration diff) {
    final mins = diff.inMinutes;
    if (mins < 1) {
      return context.tr(
            shared.LocaleKeys.walkInWaitlistWaitJustNow,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
          ) ??
          'Just added';
    }
    if (mins < 60) {
      return context.tr(
            shared.LocaleKeys.walkInWaitlistWaitMins,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
            params: {'mins': '$mins'},
          ) ??
          '${mins}m waiting';
    }
    final hours = diff.inHours;
    final remMins = mins % 60;
    return context.tr(
          shared.LocaleKeys.walkInWaitlistWaitHoursMins,
          track: shared.TrackConstants.walkInWaitlistPageTrack,
          params: {'hours': '$hours', 'mins': '$remMins'},
        ) ??
        '${hours}h ${remMins}m waiting';
  }

  String _formatPastWaitedDuration(BuildContext context, Duration diff) {
    final mins = diff.inMinutes;
    if (mins < 1) {
      return context.tr(
            shared.LocaleKeys.walkInWaitlistWaitedLessMin,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
          ) ??
          'Waited <1m';
    }
    if (mins < 60) {
      return context.tr(
            shared.LocaleKeys.walkInWaitlistWaitedDuration,
            track: shared.TrackConstants.walkInWaitlistPageTrack,
            params: {'mins': '$mins'},
          ) ??
          'Waited ${mins}m';
    }
    final hours = diff.inHours;
    final remMins = mins % 60;
    return context.tr(
          shared.LocaleKeys.walkInWaitlistWaitedHoursMins,
          track: shared.TrackConstants.walkInWaitlistPageTrack,
          params: {'hours': '$hours', 'mins': '$remMins'},
        ) ??
        'Waited ${hours}h ${remMins}m';
  }

  String _preferenceLabel(BuildContext context, SeatingPreference pref) {
    switch (pref) {
      case SeatingPreference.any:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefAny,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Any Table';
      case SeatingPreference.indoor:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefIndoor,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Indoor';
      case SeatingPreference.outdoor:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefOutdoor,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Outdoor / Patio';
      case SeatingPreference.window:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefWindow,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Window Seat';
      case SeatingPreference.quiet:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefQuiet,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Quiet Corner';
    }
  }

  String _statusLabel(BuildContext context, WaitlistEntryStatus status) {
    switch (status) {
      case WaitlistEntryStatus.waiting:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistStatusWaiting,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Waiting';
      case WaitlistEntryStatus.notified:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistStatusNotified,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Table Ready';
      case WaitlistEntryStatus.seated:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistStatusSeated,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Seated';
      case WaitlistEntryStatus.completed:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistStatusCompleted,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Completed';
      case WaitlistEntryStatus.cancelled:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistStatusCancelled,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Cancelled';
      case WaitlistEntryStatus.noShow:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistStatusNoShow,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'No-Show';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final waitDuration = entry.waitDurationAt(now);
    final isWaiting = entry.isWaiting;
    final isNotified = entry.isNotified;
    final isSeated = entry.isSeated;
    final isLongWait = isWaiting && waitDuration.inMinutes >= 20;

    final Color badgeBg;
    final Color badgeFg;
    switch (entry.status) {
      case WaitlistEntryStatus.waiting:
        badgeBg = isLongWait
            ? colorScheme.errorContainer
            : colorScheme.primaryContainer;
        badgeFg = isLongWait
            ? colorScheme.onErrorContainer
            : colorScheme.onPrimaryContainer;
        break;
      case WaitlistEntryStatus.notified:
        badgeBg = colorScheme.tertiaryContainer;
        badgeFg = colorScheme.onTertiaryContainer;
        break;
      case WaitlistEntryStatus.seated:
        badgeBg = colorScheme.secondaryContainer;
        badgeFg = colorScheme.onSecondaryContainer;
        break;
      case WaitlistEntryStatus.completed:
      case WaitlistEntryStatus.cancelled:
      case WaitlistEntryStatus.noShow:
        badgeBg = colorScheme.surfaceContainerHighest;
        badgeFg = colorScheme.onSurfaceVariant;
        break;
    }

    final hasPhone =
        entry.phoneNumber != null && entry.phoneNumber!.trim().isNotEmpty;
    final hasTable =
        entry.assignedTableName != null &&
        entry.assignedTableName!.trim().isNotEmpty;
    final hasNotes = entry.notes != null && entry.notes!.trim().isNotEmpty;
    final showWaitSummaryBadge =
        !isWaiting &&
        (entry.seatedAt != null || entry.modificationDate != null);

    return Card(
      elevation: (isWaiting || isSeated) ? 2 : 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isWaiting
              ? (isNotified
                    ? colorScheme.tertiary.withValues(alpha: 0.7)
                    : isLongWait
                    ? colorScheme.error.withValues(alpha: 0.6)
                    : colorScheme.outlineVariant)
              : isSeated
              ? colorScheme.secondary.withValues(alpha: 0.6)
              : colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: badgeBg,
                  foregroundColor: badgeFg,
                  child: queuePosition != null
                      ? Text(
                          '#$queuePosition',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: badgeFg,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        )
                      : Text(
                          '${entry.partySize}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: badgeFg,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.guestName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ).inExpandedRow(),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.groups_outlined,
                                  size: 14,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .walkInWaitlistPartySizeValue,
                                        track: shared
                                            .TrackConstants
                                            .walkInWaitlistPageTrack,
                                        params: {'size': '${entry.partySize}'},
                                      ) ??
                                      'Party of ${entry.partySize}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isWaiting
                                  ? _formatWaitDuration(context, waitDuration)
                                  : _statusLabel(context, entry.status),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: badgeFg,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          if (isNotified)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.tertiary,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.notifications_active,
                                    size: 13,
                                    color: colorScheme.onTertiary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _statusLabel(context, entry.status),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onTertiary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (showWaitSummaryBadge)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _formatPastWaitedDuration(
                                  context,
                                  waitDuration,
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          if (entry.seatingPreference != SeatingPreference.any)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.tertiaryContainer.withValues(
                                  alpha: 0.7,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _preferenceLabel(
                                  context,
                                  entry.seatingPreference,
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onTertiaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isWaiting && onEditGuest != null)
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    tooltip:
                        context.tr(
                          shared.LocaleKeys.commonEdit,
                          track: shared.TrackConstants.commonTrack,
                        ) ??
                        'Edit',
                    onPressed: onEditGuest,
                  ),
              ],
            ),

            if (hasPhone || hasNotes || hasTable || isSeated || isNotified) ...[
              const SizedBox(height: 10),
              Divider(
                height: 1,
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (hasPhone)
                    Tooltip(
                      message:
                          context.tr(
                            shared.LocaleKeys.walkInWaitlistCallGuestTooltip,
                            track:
                                shared.TrackConstants.walkInWaitlistPageTrack,
                            params: {'name': entry.guestName},
                          ) ??
                          'Call ${entry.guestName}',
                      child: Material(
                        color: colorScheme.primaryContainer.withValues(
                          alpha: 0.45,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: onCallGuest,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.phone_outlined,
                                  size: 14,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  entry.phoneNumber!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (hasTable)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.table_restaurant,
                          size: 15,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          entry.assignedTableName!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  if (entry.seatedAt != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.event_seat_outlined,
                          size: 15,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          context.tr(
                                shared.LocaleKeys.walkInWaitlistSeatedAtTime,
                                track: shared
                                    .TrackConstants
                                    .walkInWaitlistPageTrack,
                                params: {
                                  'time':
                                      core.DateUtil.dateToString(
                                        entry.seatedAt!,
                                        core.DateUtil.timeFormat2,
                                      ) ??
                                      '',
                                },
                              ) ??
                              'Seated ${core.DateUtil.dateToString(entry.seatedAt!, core.DateUtil.timeFormat2) ?? ''}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 15,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          core.DateUtil.dateToString(
                                entry.joinedAt,
                                core.DateUtil.timeFormat2,
                              ) ??
                              '',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  if (isNotified && entry.modificationDate != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          size: 14,
                          color: colorScheme.tertiary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          context.tr(
                                shared.LocaleKeys.walkInWaitlistCalledAt,
                                track: shared
                                    .TrackConstants
                                    .walkInWaitlistPageTrack,
                                params: {
                                  'time':
                                      core.DateUtil.dateToString(
                                        entry.modificationDate!,
                                        core.DateUtil.timeFormat2,
                                      ) ??
                                      '',
                                },
                              ) ??
                              'Called ${core.DateUtil.dateToString(entry.modificationDate!, core.DateUtil.timeFormat2) ?? ''}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.tertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              if (hasNotes) ...[
                const SizedBox(height: 6),
                Text(
                  entry.notes!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],

            if (isWaiting) ...[
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, cardConstraints) {
                  final seatButton = ElevatedButton.icon(
                    onPressed: onSeatGuests,
                    icon: Icon(
                      navigateToMenuOnSeat
                          ? Icons.restaurant_menu_rounded
                          : Icons.chair_alt,
                      size: 18,
                    ),
                    label: Text(
                      navigateToMenuOnSeat
                          ? (context.tr(
                                  shared
                                      .LocaleKeys
                                      .walkInWaitlistSeatAndOrderCta,
                                  track: shared
                                      .TrackConstants
                                      .walkInWaitlistPageTrack,
                                ) ??
                                'Seat & Order')
                          : (context.tr(
                                  shared
                                      .LocaleKeys
                                      .walkInWaitlistSeatAndOrderBtn,
                                  track: shared
                                      .TrackConstants
                                      .walkInWaitlistPageTrack,
                                ) ??
                                'Seat Guests'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                  final secondaryActions = Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!isNotified && onNotifyGuest != null)
                        OutlinedButton.icon(
                          onPressed: onNotifyGuest,
                          icon: const Icon(
                            Icons.notifications_active_outlined,
                            size: 16,
                          ),
                          label: Text(
                            context.tr(
                                  shared.LocaleKeys.walkInWaitlistMarkReadyBtn,
                                  track: shared
                                      .TrackConstants
                                      .walkInWaitlistPageTrack,
                                ) ??
                                'Notify',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (onMarkNoShow != null)
                        OutlinedButton(
                          onPressed: onMarkNoShow,
                          child: Text(
                            context.tr(
                                  shared.LocaleKeys.walkInWaitlistNoShowBtn,
                                  track: shared
                                      .TrackConstants
                                      .walkInWaitlistPageTrack,
                                ) ??
                                'No-Show',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      if (onCancelGuest != null)
                        IconButton(
                          icon: Icon(
                            Icons.cancel_outlined,
                            color: colorScheme.error,
                          ),
                          tooltip:
                              context.tr(
                                shared.LocaleKeys.walkInWaitlistCancelGuestBtn,
                                track: shared
                                    .TrackConstants
                                    .walkInWaitlistPageTrack,
                              ) ??
                              'Cancel',
                          onPressed: onCancelGuest,
                        ),
                    ],
                  );
                  if (cardConstraints.maxWidth < 360) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        seatButton,
                        if ((!isNotified && onNotifyGuest != null) ||
                            onMarkNoShow != null ||
                            onCancelGuest != null) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: secondaryActions,
                          ),
                        ],
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: seatButton),
                      if ((!isNotified && onNotifyGuest != null) ||
                          onMarkNoShow != null ||
                          onCancelGuest != null) ...[
                        const SizedBox(width: 8),
                        secondaryActions,
                      ],
                    ],
                  );
                },
              ),
            ] else if (isSeated) ...[
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, cardConstraints) {
                  final openMenuButton = ElevatedButton.icon(
                    onPressed: hasTable ? onOpenMenu : null,
                    icon: const Icon(Icons.restaurant_menu_rounded, size: 18),
                    label: Text(
                      context.tr(
                            shared.LocaleKeys.walkInWaitlistOpenMenuBtn,
                            track:
                                shared.TrackConstants.walkInWaitlistPageTrack,
                          ) ??
                          'Open Menu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                  final freeTableButton = OutlinedButton.icon(
                    onPressed: onCompleteSeated,
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: Text(
                      context.tr(
                            shared.LocaleKeys.walkInWaitlistClearTableBtn,
                            track:
                                shared.TrackConstants.walkInWaitlistPageTrack,
                          ) ??
                          'Free Table',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                  final overflowMenu = PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (value) {
                      if (value == 'change_table') {
                        onChangeTable?.call();
                      } else if (value == 'requeue') {
                        onReturnToWaitlist?.call();
                      }
                    },
                    itemBuilder: (context) => [
                      if (onChangeTable != null)
                        PopupMenuItem<String>(
                          value: 'change_table',
                          child: Row(
                            children: [
                              const Icon(Icons.swap_horiz, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                context.tr(
                                      shared
                                          .LocaleKeys
                                          .walkInWaitlistChangeTableBtn,
                                      track: shared
                                          .TrackConstants
                                          .walkInWaitlistPageTrack,
                                    ) ??
                                    'Change Table',
                              ),
                            ],
                          ),
                        ),
                      if (onReturnToWaitlist != null)
                        PopupMenuItem<String>(
                          value: 'requeue',
                          child: Row(
                            children: [
                              const Icon(Icons.undo, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                context.tr(
                                      shared
                                          .LocaleKeys
                                          .walkInWaitlistReturnWaitingBtn,
                                      track: shared
                                          .TrackConstants
                                          .walkInWaitlistPageTrack,
                                    ) ??
                                    'Re-queue',
                              ),
                            ],
                          ),
                        ),
                    ],
                  );

                  if (cardConstraints.maxWidth < 340) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (onOpenMenu != null && hasTable) openMenuButton,
                        if (onCompleteSeated != null ||
                            onChangeTable != null ||
                            onReturnToWaitlist != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (onCompleteSeated != null) freeTableButton,
                              if (onChangeTable != null ||
                                  onReturnToWaitlist != null)
                                overflowMenu,
                            ],
                          ),
                        ],
                      ],
                    );
                  }

                  return Row(
                    children: [
                      if (onOpenMenu != null && hasTable)
                        Expanded(child: openMenuButton),
                      if (onCompleteSeated != null) ...[
                        if (onOpenMenu != null && hasTable)
                          const SizedBox(width: 8),
                        freeTableButton,
                      ],
                      if (onChangeTable != null || onReturnToWaitlist != null)
                        overflowMenu,
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
