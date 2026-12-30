import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../responsive_layout/responsive_layout.dart';

/// Descriptor for a single KPI tile inside [AnalyticsKpiStrip].
class AnalyticsKpiItem {
  const AnalyticsKpiItem({
    required this.label,
    required this.value,
    this.subtitle,
    this.icon,
    this.accentColor,
    this.valueColor,
    this.onTap,
  });

  final String label;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Color? accentColor;
  final Color? valueColor;
  final VoidCallback? onTap;
}

/// Responsive KPI strip rendering 2 columns on Mobile, [tabletColumns] on Tablet,
/// and [desktopColumns] on Desktop/Web without clipping text at larger font scales.
class AnalyticsKpiStrip extends StatelessWidget {
  const AnalyticsKpiStrip({
    super.key,
    required this.items,
    this.desktopColumns = 4,
    this.tabletColumns = 2,
    this.mobileColumns = 2,
  });

  final List<AnalyticsKpiItem> items;
  final int desktopColumns;
  final int tabletColumns;
  final int mobileColumns;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final crossAxisCount = ResponsiveLayout.isDesktop(context)
        ? desktopColumns.clamp(1, items.length)
        : (ResponsiveLayout.isTablet(context)
              ? tabletColumns.clamp(1, items.length)
              : mobileColumns.clamp(1, items.length));

    return AlignedGridView.count(
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) => _AnalyticsKpiTile(item: items[index]),
    );
  }
}

class _AnalyticsKpiTile extends StatelessWidget {
  const _AnalyticsKpiTile({required this.item});

  final AnalyticsKpiItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = item.accentColor ?? scheme.primary;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (item.icon != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(item.icon, size: 16, color: accent),
                    ),
                  ] else if (item.onTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: item.valueColor ?? scheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (item.subtitle != null && item.subtitle!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
