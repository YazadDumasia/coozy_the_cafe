import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

class SoldOutBoardEmptyView extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback? onClearFilters;

  const SoldOutBoardEmptyView({
    super.key,
    required this.hasActiveFilters,
    this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final title = hasActiveFilters
        ? (context.tr(
                shared.LocaleKeys.soldOutBoardEmptyFilterTitle,
                track: shared.TrackConstants.soldOutBoardPageTrack,
              ) ??
              'No Matching Menu Items')
        : (context.tr(
                shared.LocaleKeys.soldOutBoardEmptyTitle,
                track: shared.TrackConstants.soldOutBoardPageTrack,
              ) ??
              'No Menu Items Found');

    final subtitle = hasActiveFilters
        ? (context.tr(
                shared.LocaleKeys.soldOutBoardEmptyFilterSubtitle,
                track: shared.TrackConstants.soldOutBoardPageTrack,
              ) ??
              'No menu items match the active search or filter criteria.')
        : (context.tr(
                shared.LocaleKeys.soldOutBoardEmptySubtitle,
                track: shared.TrackConstants.soldOutBoardPageTrack,
              ) ??
              'Add menu items first to quickly toggle their daily availability here.');

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          isMobile ? 24.0 : 32.0,
          isMobile ? 24.0 : 32.0,
          isMobile ? 24.0 : 32.0,
          (isMobile ? 24.0 : 32.0) + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  hasActiveFilters
                      ? Icons.filter_alt_off_outlined
                      : Icons.restaurant_menu_outlined,
                  size: isMobile ? 48 : 56,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (hasActiveFilters && onClearFilters != null) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: onClearFilters,
                  icon: const Icon(Icons.clear_all),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.soldOutBoardClearFilters,
                          track: shared.TrackConstants.soldOutBoardPageTrack,
                        ) ??
                        'Clear Filters',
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
