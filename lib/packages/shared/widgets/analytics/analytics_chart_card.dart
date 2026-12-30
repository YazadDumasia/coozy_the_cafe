import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../responsive_layout/responsive_layout.dart';

/// Action button descriptor rendered in the header of [AnalyticsChartCard]
/// for switching chart types (e.g., Pie <-> Bar) or metrics (Qty <-> Revenue).
class AnalyticsChartSwitchAction {
  const AnalyticsChartSwitchAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isSelected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool isSelected;
}

/// Theme-aware card container for analytics charts with responsive sizing,
/// header metadata, optional graph-switch actions, and an optional footer.
class AnalyticsChartCard extends StatelessWidget {
  const AnalyticsChartCard({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.accentColor,
    this.actions = const [],
    this.headerTrailing,
    this.footer,
    this.chartHeight,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? accentColor;
  final List<AnalyticsChartSwitchAction> actions;
  final Widget? headerTrailing;
  final Widget? footer;
  final double? chartHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final resolvedAccent = accentColor ?? scheme.primary;

    final resolvedHeight =
        chartHeight ??
        (ResponsiveLayout.isDesktop(context)
            ? 320.0
            : (ResponsiveLayout.isTablet(context) ? 296.0 : 264.0));

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (icon != null) ...[
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: resolvedAccent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: resolvedAccent),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (actions.isNotEmpty || headerTrailing != null) ...[
                  const SizedBox(width: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final action in actions)
                        IconButton.outlined(
                          iconSize: 18,
                          visualDensity: VisualDensity.compact,
                          tooltip: action.tooltip,
                          style: action.isSelected
                              ? IconButton.styleFrom(
                                  backgroundColor: resolvedAccent.withValues(
                                    alpha: 0.14,
                                  ),
                                  foregroundColor: resolvedAccent,
                                  side: BorderSide(
                                    color: resolvedAccent.withValues(
                                      alpha: 0.65,
                                    ),
                                  ),
                                )
                              : IconButton.styleFrom(
                                  foregroundColor: scheme.onSurfaceVariant,
                                  side: BorderSide(
                                    color: scheme.outlineVariant.withValues(
                                      alpha: 0.7,
                                    ),
                                  ),
                                ),
                          icon: Icon(action.icon),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            action.onPressed();
                          },
                        ),
                      ?headerTrailing,
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(height: resolvedHeight, child: child),
            if (footer != null) ...[const SizedBox(height: 10), footer!],
          ],
        ),
      ),
    );
  }
}
