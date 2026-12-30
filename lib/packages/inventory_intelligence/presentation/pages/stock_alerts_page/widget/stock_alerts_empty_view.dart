import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class StockAlertsEmptyView extends StatelessWidget {
  final VoidCallback? onRefresh;

  const StockAlertsEmptyView({super.key, this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          32,
          24,
          32 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_circle_outline_rounded,
                size: 52,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              context.tr(
                    shared.LocaleKeys.stockAlertsEmptyTitle,
                    track: shared.TrackConstants.stockAlertsPageTrack,
                  ) ??
                  'All Inventory Stocks Healthy',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Text(
                context.tr(
                      shared.LocaleKeys.stockAlertsEmptySubtitle,
                      track: shared.TrackConstants.stockAlertsPageTrack,
                    ) ??
                    'No ingredients or items are currently below their minimum safety thresholds. Your kitchen inventory is fully stocked!',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            if (onRefresh != null) ...[
              const SizedBox(height: 24),
              FilledButton.tonalIcon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.stockAlertsEmptyRescanBtn,
                        track: shared.TrackConstants.stockAlertsPageTrack,
                      ) ??
                      'Re-scan Stock Deficits',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
