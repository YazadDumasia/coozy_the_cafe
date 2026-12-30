import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class CategorySelectionEmptyView extends StatelessWidget {
  final String type;
  final bool isSearching;
  final VoidCallback onAddCustomCategory;
  final VoidCallback? onClearSearch;

  const CategorySelectionEmptyView({
    super.key,
    required this.type,
    required this.isSearching,
    required this.onAddCustomCategory,
    this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isExpense = type == 'EXPENSE';

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 64),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: isExpense
                        ? colorScheme.errorContainer
                        : colorScheme.primaryContainer,
                    child: Icon(
                      isSearching
                          ? Icons.search_off_rounded
                          : Icons.category_outlined,
                      size: 36,
                      color: isExpense
                          ? colorScheme.onErrorContainer
                          : colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isSearching
                        ? (context.tr(
                                shared
                                    .LocaleKeys
                                    .expenditureCategoriesSearchEmptyTitle,
                                track:
                                    shared.TrackConstants.expenditurePageTrack,
                              ) ??
                              'No matching categories')
                        : (context.tr(
                                shared
                                    .LocaleKeys
                                    .expenditureCategoriesEmptyTitle,
                                track:
                                    shared.TrackConstants.expenditurePageTrack,
                              ) ??
                              'No categories available'),
                    textAlign: TextAlign.center,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSearching
                        ? (context.tr(
                                shared
                                    .LocaleKeys
                                    .expenditureCategoriesSearchEmptySubtitle,
                                track:
                                    shared.TrackConstants.expenditurePageTrack,
                              ) ??
                              'Try a different search term or add a new category.')
                        : (context.tr(
                                shared
                                    .LocaleKeys
                                    .expenditureCategoriesEmptySubtitle,
                                track:
                                    shared.TrackConstants.expenditurePageTrack,
                              ) ??
                              'Add a custom category to get started.'),
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      if (isSearching && onClearSearch != null)
                        OutlinedButton.icon(
                          onPressed: onClearSearch,
                          icon: const Icon(Icons.close_rounded),
                          label: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .expenditureCategoriesClearSearch,
                                  track: shared
                                      .TrackConstants
                                      .expenditurePageTrack,
                                ) ??
                                'Clear Search',
                          ),
                        ),
                      FilledButton.icon(
                        onPressed: onAddCustomCategory,
                        icon: const Icon(Icons.add_rounded),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.expenditureCustom,
                                track:
                                    shared.TrackConstants.expenditurePageTrack,
                              ) ??
                              'Custom',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
