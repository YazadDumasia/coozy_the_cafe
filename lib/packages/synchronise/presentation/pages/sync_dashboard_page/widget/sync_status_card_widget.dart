import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/sync_status.dart';

class SyncStatusCardWidget extends StatelessWidget {
  final SyncStatus status;
  final int timerIntervalMinutes;
  final VoidCallback onManualSync;
  final ValueChanged<int> onIntervalChanged;

  const SyncStatusCardWidget({
    super.key,
    required this.status,
    required this.timerIntervalMinutes,
    required this.onManualSync,
    required this.onIntervalChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final String lastSyncFormatted = status.lastSyncTime != null
        ? '${DateUtil.formatReadable(status.lastSyncTime!)} ${status.lastSyncTime!.hour.toString().padLeft(2, '0')}:${status.lastSyncTime!.minute.toString().padLeft(2, '0')}'
        : 'Never';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: status.isOnline
                        ? (status.isSyncing
                              ? Colors.amber.withValues(alpha: 0.15)
                              : Colors.green.withValues(alpha: 0.15))
                        : Colors.red.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    status.isOnline
                        ? (status.isSyncing
                              ? Icons.sync_rounded
                              : Icons.cloud_done_rounded)
                        : Icons.cloud_off_rounded,
                    color: status.isOnline
                        ? (status.isSyncing ? Colors.amber[800] : Colors.green)
                        : Colors.red,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        status.isOnline
                            ? (status.isSyncing
                                  ? (context.tr(
                                          shared.LocaleKeys.syncStatusSyncing,
                                          track: shared
                                              .TrackConstants
                                              .syncPageTrack,
                                        ) ??
                                        'Syncing in Background...')
                                  : (context.tr(
                                          shared.LocaleKeys.syncStatusOnline,
                                          track: shared
                                              .TrackConstants
                                              .syncPageTrack,
                                        ) ??
                                        'Online - Cloud Connected'))
                            : (context.tr(
                                    shared.LocaleKeys.syncStatusOffline,
                                    track: shared.TrackConstants.syncPageTrack,
                                  ) ??
                                  'Offline - Queuing Changes Locally'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${context.tr(shared.LocaleKeys.syncLastSyncLabel, track: shared.TrackConstants.syncPageTrack) ?? 'Last sync'}: $lastSyncFormatted',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: status.isSyncing ? null : onManualSync,
                  icon: status.isSyncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded, size: 18),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.syncNowBtn,
                          track: shared.TrackConstants.syncPageTrack,
                        ) ??
                        'Sync Now',
                  ),
                ),
              ],
            ),
            if (status.isSyncing && status.progress != null) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: status.progress),
              if (status.currentAction != null) ...[
                const SizedBox(height: 4),
                Text(status.currentAction!, style: theme.textTheme.bodySmall),
              ],
            ],
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.syncTimerLabel,
                              track: shared.TrackConstants.syncPageTrack,
                            ) ??
                            'Background Auto-Sync Interval',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.tr(
                              shared.LocaleKeys.syncTimerDescription,
                              track: shared.TrackConstants.syncPageTrack,
                            ) ??
                            'Periodically syncs pending local data when online',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withValues(
                            alpha: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: timerIntervalMinutes,
                    borderRadius: BorderRadius.circular(12),
                    padding: EdgeInsets.only(left: 10),
                    dropdownColor: isDark
                        ? theme.colorScheme.surfaceContainerHigh
                        : theme.colorScheme.surface,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                    icon: Icon(
                      Icons.arrow_drop_down,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 5,
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.syncTimerInterval5Mins,
                                track: shared.TrackConstants.syncPageTrack,
                              ) ??
                              'Every 5 mins',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 15,
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.syncTimerInterval15Mins,
                                track: shared.TrackConstants.syncPageTrack,
                              ) ??
                              'Every 15 mins',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 30,
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.syncTimerInterval30Mins,
                                track: shared.TrackConstants.syncPageTrack,
                              ) ??
                              'Every 30 mins',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 60,
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.syncTimerInterval1Hour,
                                track: shared.TrackConstants.syncPageTrack,
                              ) ??
                              'Every 1 hour',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 0,
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.syncTimerIntervalManual,
                                track: shared.TrackConstants.syncPageTrack,
                              ) ??
                              'Manual only',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) onIntervalChanged(val);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
