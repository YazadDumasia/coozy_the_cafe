import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

import '../../../../domain/entities/sold_out_board_models.dart';

class SoldOutSummaryHeader extends StatelessWidget {
  final SoldOutFilterStatus selectedFilter;
  final int? selectedCategoryId;
  final List<SoldOutCategorySummary> categories;
  final int totalCount;
  final int soldOutCount;
  final int availableCount;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueChanged<SoldOutFilterStatus> onFilterChanged;
  final ValueChanged<int?> onCategoryChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;

  const SoldOutSummaryHeader({
    super.key,
    required this.selectedFilter,
    required this.selectedCategoryId,
    required this.categories,
    required this.totalCount,
    required this.soldOutCount,
    required this.availableCount,
    required this.searchController,
    required this.searchFocusNode,
    required this.onFilterChanged,
    required this.onCategoryChanged,
    required this.onSearchChanged,
    required this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 20,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Subtitle helper banner
              Row(
                children: [
                  Icon(
                    Icons.campaign_outlined,
                    size: 18,
                    color: soldOutCount > 0
                        ? colorScheme.error
                        : colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.tr(
                          shared.LocaleKeys.soldOutBoardSubtitle,
                          track: shared.TrackConstants.soldOutBoardPageTrack,
                        ) ??
                        'Flip a quick switch so waiters see unavailable dishes right away',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ).inExpandedRow(),
                ],
              ),
              const SizedBox(height: 10),

              // Search & Filter controls (stacked on Mobile, row on Tablet/Desktop)
              if (isMobile) ...[
                _buildSearchField(context, theme, colorScheme),
                const SizedBox(height: 10),
                _buildFilterChips(context, theme, colorScheme),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 2,
                      child: _buildSearchField(context, theme, colorScheme),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      flex: 3,
                      child: _buildFilterChips(context, theme, colorScheme),
                    ),
                  ],
                ),

              // Category filter row
              if (categories.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            context.tr(
                                  shared.LocaleKeys.soldOutBoardAllCategories,
                                  track: shared
                                      .TrackConstants
                                      .soldOutBoardPageTrack,
                                ) ??
                                'All Categories',
                          ),
                          selected: selectedCategoryId == null,
                          onSelected: (_) => onCategoryChanged(null),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                      for (final cat in categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              cat.soldOutItems > 0
                                  ? '${cat.name} (${cat.soldOutItems})'
                                  : cat.name,
                            ),
                            selected: selectedCategoryId == cat.id,
                            onSelected: (_) => onCategoryChanged(
                              selectedCategoryId == cat.id ? null : cat.id,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return TextField(
      controller: searchController,
      focusNode: searchFocusNode,
      onChanged: onSearchChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: onClearSearch,
              )
            : null,
        hintText:
            context.tr(
              shared.LocaleKeys.soldOutBoardSearchHint,
              track: shared.TrackConstants.soldOutBoardPageTrack,
            ) ??
            'Search dishes or variations...',
        filled: true,
        fillColor: colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
    );
  }

  Widget _buildFilterChips(
    BuildContext context,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            label: Text(
              context.tr(
                    shared.LocaleKeys.soldOutBoardFilterAll,
                    track: shared.TrackConstants.soldOutBoardPageTrack,
                    params: {'count': '$totalCount'},
                  ) ??
                  'All ($totalCount)',
            ),
            selected: selectedFilter == SoldOutFilterStatus.all,
            onSelected: (_) => onFilterChanged(SoldOutFilterStatus.all),
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: Icon(
              Icons.block,
              size: 16,
              color: selectedFilter == SoldOutFilterStatus.soldOut
                  ? colorScheme.onErrorContainer
                  : colorScheme.error,
            ),
            selectedColor: colorScheme.errorContainer,
            label: Text(
              context.tr(
                    shared.LocaleKeys.soldOutBoardFilterSoldOut,
                    track: shared.TrackConstants.soldOutBoardPageTrack,
                    params: {'count': '$soldOutCount'},
                  ) ??
                  'Sold Out ($soldOutCount)',
            ),
            selected: selectedFilter == SoldOutFilterStatus.soldOut,
            onSelected: (_) => onFilterChanged(SoldOutFilterStatus.soldOut),
          ),
          const SizedBox(width: 8),
          FilterChip(
            avatar: Icon(
              Icons.check_circle_outline,
              size: 16,
              color: colorScheme.primary,
            ),
            label: Text(
              context.tr(
                    shared.LocaleKeys.soldOutBoardFilterAvailable,
                    track: shared.TrackConstants.soldOutBoardPageTrack,
                    params: {'count': '$availableCount'},
                  ) ??
                  'Available ($availableCount)',
            ),
            selected: selectedFilter == SoldOutFilterStatus.available,
            onSelected: (_) => onFilterChanged(SoldOutFilterStatus.available),
          ),
        ],
      ),
    );
  }
}
