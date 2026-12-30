import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

class ActivityTimelineEmptyView extends StatelessWidget {
  const ActivityTimelineEmptyView({
    super.key,
    required this.hasActiveFilters,
    this.onClearFilters,
  });

  final bool hasActiveFilters;
  final VoidCallback? onClearFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final title = hasActiveFilters
        ? (context.tr(
                shared.LocaleKeys.activityTrackingEmptyFilterTitle,
                track: shared.TrackConstants.activityTrackingPageTrack,
              ) ??
              'No Matching Activity')
        : (context.tr(
                shared.LocaleKeys.activityTrackingEmptyTitle,
                track: shared.TrackConstants.activityTrackingPageTrack,
              ) ??
              'No Activity Recorded Yet');

    final subtitle = hasActiveFilters
        ? (context.tr(
                shared.LocaleKeys.activityTrackingEmptyFilterSubtitle,
                track: shared.TrackConstants.activityTrackingPageTrack,
              ) ??
              'Try clearing a filter, widening the date range, or picking another team member.')
        : (context.tr(
                shared.LocaleKeys.activityTrackingEmptySubtitle,
                track: shared.TrackConstants.activityTrackingPageTrack,
              ) ??
              'Operations performed across orders, billing, menu, inventory, staff, and access control will appear here automatically.');

    final isShortLandscape = context.isLandscape && context.safeHeight < 500;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double vPad = isShortLandscape ? 12 : (isMobile ? 24 : 36);
        final double hPad = isMobile ? 20 : 32;
        final double bottomPad = shared.BottomPadding.of(
          context,
          minimum: vPad,
        );

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(hPad, vPad, hPad, bottomPad),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  (constraints.maxHeight.isFinite &&
                      constraints.maxHeight > (vPad + bottomPad))
                  ? constraints.maxHeight - vPad - bottomPad
                  : 0,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.all(isShortLandscape ? 12 : 18),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer.withValues(
                          alpha: 0.35,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        hasActiveFilters
                            ? Icons.filter_alt_off_outlined
                            : Icons.history_toggle_off_rounded,
                        size: isShortLandscape ? 32 : (isMobile ? 42 : 48),
                        color: colorScheme.primary,
                      ),
                    ),
                    SizedBox(height: isShortLandscape ? 10 : 14),
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (hasActiveFilters && onClearFilters != null) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: onClearFilters,
                        icon: const Icon(Icons.clear_all),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.activityTrackingClearFilters,
                                track: shared
                                    .TrackConstants
                                    .activityTrackingPageTrack,
                              ) ??
                              'Clear Filters',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
