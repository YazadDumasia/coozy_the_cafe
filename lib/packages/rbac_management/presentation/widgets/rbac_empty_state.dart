import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

/// Orientation-aware empty view used across all RBAC directories, inspectors,
/// role templates, and filtered permission lists.
class RbacEmptyState extends StatelessWidget {
  const RbacEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    this.primaryLabel,
    this.onPrimaryTap,
    this.secondaryLabel,
    this.onSecondaryTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final String? primaryLabel;
  final VoidCallback? onPrimaryTap;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isShortLandscape = context.isLandscape && context.safeHeight < 500;

    return LayoutBuilder(
      builder: (context, constraints) {
        final standardCompact = _buildPortraitOrStandard(
          context,
          theme,
          colorScheme,
          compact: true,
        );
        final wideBody = isShortLandscape
            ? _buildCompactLandscape(context, theme, colorScheme)
            : _buildPortraitOrStandard(
                context,
                theme,
                colorScheme,
                compact: false,
              );

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16)
              .copyWith(bottom: shared.BottomPadding.of(context, minimum: 16)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  (constraints.maxHeight.isFinite && constraints.maxHeight > 32)
                  ? constraints.maxHeight - 32
                  : 0,
            ),
            child: Center(
              child: shared.ResponsiveLayout(
                mobile: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: standardCompact,
                ),
                tablet: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: wideBody,
                ),
                desktop: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: wideBody,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompactLandscape(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Card(
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: colorScheme.onPrimaryContainer,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (primaryLabel != null || secondaryLabel != null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (primaryLabel != null && onPrimaryTap != null)
                          ElevatedButton(
                            onPressed: onPrimaryTap,
                            child: Text(primaryLabel!),
                          ),
                        if (secondaryLabel != null && onSecondaryTap != null)
                          OutlinedButton(
                            onPressed: onSecondaryTap,
                            child: Text(secondaryLabel!),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortraitOrStandard(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme, {
    bool compact = false,
  }) {
    return Card(
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 24,
          vertical: compact ? 16 : 28,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 48 : 60,
              height: compact ? 48 : 60,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(compact ? 14 : 18),
              ),
              child: Icon(
                icon,
                color: colorScheme.onPrimaryContainer,
                size: compact ? 24 : 30,
              ),
            ),
            if (badge != null && badge!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Text(
                  badge!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (primaryLabel != null || secondaryLabel != null) ...[
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  if (primaryLabel != null && onPrimaryTap != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: ElevatedButton(
                        onPressed: onPrimaryTap,
                        child: Text(primaryLabel!),
                      ),
                    ),
                  if (secondaryLabel != null && onSecondaryTap != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: OutlinedButton(
                        onPressed: onSecondaryTap,
                        child: Text(secondaryLabel!),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
