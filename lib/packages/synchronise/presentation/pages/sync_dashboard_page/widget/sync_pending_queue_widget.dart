import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class SyncPendingQueueWidget extends StatelessWidget {
  final int pendingCount;
  final VoidCallback onFlush;
  final bool isSyncing;

  const SyncPendingQueueWidget({
    super.key,
    required this.pendingCount,
    required this.onFlush,
    required this.isSyncing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: pendingCount > 0
                    ? Colors.orange.withValues(alpha: 0.15)
                    : Colors.grey.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.outbox_rounded,
                color: pendingCount > 0 ? Colors.orange[800] : Colors.grey,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${context.tr(shared.LocaleKeys.syncPendingRecordsLabel, track: shared.TrackConstants.syncPageTrack) ?? 'Pending Local Records'}: $pendingCount',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    pendingCount > 0
                        ? (context.tr(
                                shared.LocaleKeys.syncPendingSubtitle,
                                track: shared.TrackConstants.syncPageTrack,
                              ) ??
                              'Records saved offline, waiting to push to server.')
                        : (context.tr(
                                shared.LocaleKeys.syncPendingEmptySubtitle,
                                track: shared.TrackConstants.syncPageTrack,
                              ) ??
                              'No pending records in offline outbox.'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.textTheme.bodySmall?.color?.withValues(
                        alpha: 0.7,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (pendingCount > 0)
              FilledButton.tonalIcon(
                onPressed: isSyncing ? null : onFlush,
                icon: const Icon(Icons.upload_rounded, size: 18),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.syncPushNowBtn,
                        track: shared.TrackConstants.syncPageTrack,
                      ) ??
                      'Push Now',
                ),
              ),
          ],
        ),
      ),
    );
  }
}
