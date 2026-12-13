import 'package:coozy_the_cafe/packages/database/src/database_dao/menu_items_dao.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/waiter_order_placement/domain/entities/menu_catalog_data.dart';
import 'package:coozy_the_cafe/packages/waiter_order_placement/presentation/bloc/menu_item_picker_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'menu_item_picker_tile.dart';
import 'placed_item_void_helper.dart';
import 'subcategory_header_widget.dart';

class CategoryMenuItemsTabView extends StatelessWidget {
  final MenuCatalogCategoryData categoryData;
  final String searchQuery;
  final VoidCallback? onReviewOrder;

  const CategoryMenuItemsTabView({
    super.key,
    required this.categoryData,
    required this.searchQuery,
    this.onReviewOrder,
  });

  @override
  Widget build(BuildContext context) {
    const double buttonHeight = 40.0;
    const EdgeInsets contentPadding = EdgeInsets.symmetric(
      horizontal: 10.0,
      vertical: 8.0,
    );
    const double horizontalPadding = 10.0;
    final state = context.watch<MenuItemPickerBloc>().state;
    final loadedState = state is MenuItemPickerLoadedState ? state : null;

    final subcategories = categoryData.subcategories;
    final subcatMap = categoryData.subcategoryItems;
    final uncategorizedItems = categoryData.uncategorizedItems;

    // Filter items based on search query
    bool matchesSearch(MenuItemWithVariations itemWithVar) {
      final q = searchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;

      final item = itemWithVar.item;
      final nameMatch = item.name.toLowerCase().contains(q);
      final descMatch = item.description.toLowerCase().contains(q);
      final codeMatch = (item.quantity ?? '').toLowerCase().contains(q);
      final variationMatch = itemWithVar.variations.any(
        (v) => (v.name ?? '').toLowerCase().contains(q),
      );

      return nameMatch || descMatch || codeMatch || variationMatch;
    }

    final filteredUncategorized = uncategorizedItems
        .where(matchesSearch)
        .toList();

    // Check if category has any content
    bool hasAnyItems = filteredUncategorized.isNotEmpty;
    for (final subcat in subcategories) {
      final items = (subcatMap[subcat.id] ?? []).where(matchesSearch).toList();
      if (items.isNotEmpty) {
        hasAnyItems = true;
        break;
      }
    }

    final theme = Theme.of(context);
    final orientation = MediaQuery.of(context).orientation;
    final isLandscape = orientation == Orientation.landscape;
    final fallbackSubcategory =
        context.tr(
          shared.LocaleKeys.menuPickerDefaultSubcategory,
          track: shared.TrackConstants.tablePageTrack,
        ) ??
        'Subcategory';
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Column(
      children: [
        Expanded(
          child: !hasAnyItems
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20.0),
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.noItemsAvailableInCategoryMsg,
                            track: shared.TrackConstants.tablePageTrack,
                          ) ??
                          'No items available in this category',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Scrollbar(
                      interactive: true,
                      child: CustomScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        slivers: [
                          const SliverPadding(
                            padding: EdgeInsets.only(top: 8.0),
                          ),
                          if (filteredUncategorized.isNotEmpty)
                            _buildItemsSliverList(
                              context: context,
                              items: filteredUncategorized,
                              loadedState: loadedState,
                              contentPadding: contentPadding,
                            ),
                          for (final subcat in subcategories) ...[
                            if ((subcatMap[subcat.id] ?? [])
                                .where(matchesSearch)
                                .isNotEmpty) ...[
                              SliverPadding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10.0,
                                ),
                                sliver: SliverToBoxAdapter(
                                  child: SubcategoryHeaderWidget(
                                    title:
                                        (subcat.name != null &&
                                            subcat.name!.trim().isNotEmpty &&
                                            subcat.name!.trim() != 'null')
                                        ? subcat.name!
                                        : fallbackSubcategory,
                                  ),
                                ),
                              ),
                              _buildItemsSliverList(
                                context: context,
                                items: (subcatMap[subcat.id] ?? [])
                                    .where(matchesSearch)
                                    .toList(),
                                loadedState: loadedState,
                                contentPadding: contentPadding,
                              ),
                            ],
                          ],
                          const SliverPadding(
                            padding: EdgeInsets.only(bottom: 8.0),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),

        // Bottom "Review Order" Button Container
        Padding(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            isLandscape ? 8 : 12,
            horizontalPadding,
            (isLandscape ? 8 : 12) + bottomInset,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: SizedBox(
                  height: buttonHeight,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 2,
                    ),
                    onPressed: onReviewOrder,
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.reviewOrderBtnText,
                            track: shared.TrackConstants.tablePageTrack,
                          ) ??
                          'Review Order',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemsSliverList({
    required BuildContext context,
    required List<MenuItemWithVariations> items,
    required MenuItemPickerLoadedState? loadedState,
    required EdgeInsets contentPadding,
  }) {
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: contentPadding.left),
      sliver: SliverList.builder(
        itemCount: items.length,
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: true,
        itemBuilder: (context, index) {
          final itemWithVar = items[index];
          final qty =
              loadedState?.getItemQuantityInCart(itemWithVar.item.id, null) ??
              0;
          return MenuItemPickerTile(
            itemWithVariations: itemWithVar,
            quantityInCart: qty,
            onAdd: () {
              context.read<MenuItemPickerBloc>().add(
                AddItemToCartEvent(
                  item: itemWithVar.item,
                  categoryId: categoryData.category.id,
                ),
              );
            },
            onRemove: () => handleCatalogTileRemoval(context, itemWithVar),
          );
        },
      ),
    );
  }
}
