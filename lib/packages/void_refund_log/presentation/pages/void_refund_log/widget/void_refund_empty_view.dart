import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

class VoidRefundEmptyView extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback? onClearFilters;

  const VoidRefundEmptyView({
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
                shared.LocaleKeys.voidRefundLogEmptyFilterTitle,
                track: shared.TrackConstants.voidRefundLogPageTrack,
              ) ??
              'No Matching Log Entries')
        : (context.tr(
                shared.LocaleKeys.voidRefundLogEmptyTitle,
                track: shared.TrackConstants.voidRefundLogPageTrack,
              ) ??
              'No Voids or Refunds Logged Yet');

    final subtitle = hasActiveFilters
        ? (context.tr(
                shared.LocaleKeys.voidRefundLogEmptyFilterSubtitle,
                track: shared.TrackConstants.voidRefundLogPageTrack,
              ) ??
              'No void, cancellation, or refund events match the selected filters.')
        : (context.tr(
                shared.LocaleKeys.voidRefundLogEmptySubtitle,
                track: shared.TrackConstants.voidRefundLogPageTrack,
              ) ??
              'Cancelled items, voided orders, receipt edits, and refunds will automatically appear here with their reasons.');

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          isMobile ? 24.0 : 32.0,
          isMobile ? 24.0 : 32.0,
          isMobile ? 24.0 : 32.0,
          (isMobile ? 24.0 : 32.0) + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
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
                      : Icons.fact_check_outlined,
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
