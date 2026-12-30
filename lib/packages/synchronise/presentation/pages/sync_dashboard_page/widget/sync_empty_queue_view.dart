import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class SyncEmptyQueueView extends StatelessWidget {
  final VoidCallback? onRefresh;

  const SyncEmptyQueueView({super.key, this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark
                    ? theme.colorScheme.primary.withValues(alpha: 0.15)
                    : theme.colorScheme.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_done_rounded,
                size: 56,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context.tr(
                    shared.LocaleKeys.syncAllCaughtUpTitle,
                    track: shared.TrackConstants.syncPageTrack,
                  ) ??
                  'All Caught Up!',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              context.tr(
                    shared.LocaleKeys.syncAllCaughtUpSubtitle,
                    track: shared.TrackConstants.syncPageTrack,
                  ) ??
                  'All offline operations and records have been synchronized with the cloud server.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodyMedium?.color?.withValues(
                  alpha: 0.7,
                ),
              ),
              textAlign: TextAlign.center,
            ),
            if (onRefresh != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.syncCheckStatusBtn,
                        track: shared.TrackConstants.syncPageTrack,
                      ) ??
                      'Check Status',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
