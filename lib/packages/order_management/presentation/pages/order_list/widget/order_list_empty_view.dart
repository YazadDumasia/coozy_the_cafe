import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class OrderListEmptyView extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback? onClearFilters;

  const OrderListEmptyView({
    super.key,
    required this.hasActiveFilters,
    this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          24 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 120,
                color: colorScheme.primary.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 16),
              Text(
                context.tr(
                      shared.LocaleKeys.orderManagementNoOrdersFound,
                      track: shared.TrackConstants.orderManagementPageTrack,
                    ) ??
                    'No orders found',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              if (hasActiveFilters) ...[
                const SizedBox(height: 8),
                Text(
                  context.tr(
                        shared.LocaleKeys.orderManagementNoOrdersFoundSubtitle,
                        track: shared.TrackConstants.orderManagementPageTrack,
                      ) ??
                      'Try adjusting your search query, status filter, or date range.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (onClearFilters != null) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: onClearFilters,
                    icon: const Icon(Icons.clear_all),
                    label: Text(
                      context.tr(
                            shared.LocaleKeys.commonClearFilters,
                            track: shared.TrackConstants.commonTrack,
                          ) ??
                          'Clear Filters',
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
