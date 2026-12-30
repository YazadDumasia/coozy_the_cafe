import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class InventoryPickerEmptyView extends StatelessWidget {
  final bool hasSearchQuery;
  final VoidCallback? onClearSearch;

  const InventoryPickerEmptyView({
    super.key,
    this.hasSearchQuery = false,
    this.onClearSearch,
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
                shared.InventoryIcon.borderInventory,
                size: 150,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 20),
              Text(
                context.tr(
                      shared.LocaleKeys.inventoryListPageNoDataFound,
                      track: shared.TrackConstants.inventoryPageTrack,
                    ) ??
                    'No inventory items found.',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (hasSearchQuery && onClearSearch != null) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: onClearSearch,
                  icon: const Icon(Icons.clear),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.commonClear,
                          track: shared.TrackConstants.commonTrack,
                        ) ??
                        'Clear',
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
