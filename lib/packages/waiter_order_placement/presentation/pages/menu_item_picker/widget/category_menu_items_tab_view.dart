import 'package:coozy_the_cafe/packages/database/src/database_dao/menu_items_dao.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/waiter_order_placement/domain/entities/menu_catalog_data.dart';
import 'package:coozy_the_cafe/packages/waiter_order_placement/presentation/bloc/menu_item_picker_bloc.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';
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
      final descMatch = (item.description ?? '').toLowerCase().contains(q);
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
              : shared.ResponsiveLayout(
                  mobile: _buildScrollableCatalog(
                    context: context,
                    loadedState: loadedState,
                    filteredUncategorized: filteredUncategorized,
                    subcategories: subcategories,
                    subcatMap: subcatMap,
                    matchesSearch: matchesSearch,
                    fallbackSubcategory: fallbackSubcategory,
                    contentPadding: contentPadding,
                    columns: 1,
                  ),
                  tablet: _buildScrollableCatalog(
                    context: context,
                    loadedState: loadedState,
                    filteredUncategorized: filteredUncategorized,
                    subcategories: subcategories,
                    subcatMap: subcatMap,
                    matchesSearch: matchesSearch,
                    fallbackSubcategory: fallbackSubcategory,
                    contentPadding: contentPadding,
                    columns: 2,
                  ),
                  desktop: _buildScrollableCatalog(
                    context: context,
                    loadedState: loadedState,
                    filteredUncategorized: filteredUncategorized,
                    subcategories: subcategories,
                    subcatMap: subcatMap,
                    matchesSearch: matchesSearch,
                    fallbackSubcategory: fallbackSubcategory,
                    contentPadding: contentPadding,
                    columns: 3,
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

  Widget _buildScrollableCatalog({
    required BuildContext context,
    required MenuItemPickerLoadedState? loadedState,
    required List<MenuItemWithVariations> filteredUncategorized,
    required List<dynamic> subcategories,
    required Map<int, List<MenuItemWithVariations>> subcatMap,
    required bool Function(MenuItemWithVariations) matchesSearch,
    required String fallbackSubcategory,
    required EdgeInsets contentPadding,
    required int columns,
  }) {
    return Scrollbar(
      interactive: true,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          const SliverPadding(padding: EdgeInsets.only(top: 8.0)),
          if (filteredUncategorized.isNotEmpty)
            _buildItemsSliverList(
              context: context,
              items: filteredUncategorized,
              loadedState: loadedState,
              contentPadding: contentPadding,
              columns: columns,
            ),
          for (final subcat in subcategories) ...[
            if ((subcatMap[subcat.id] ?? [])
                .where(matchesSearch)
                .isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 10.0),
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
                subcategoryName: subcat.name,
                columns: columns,
              ),
            ],
          ],
          const SliverPadding(padding: EdgeInsets.only(bottom: 8.0)),
        ],
      ),
    );
  }

  Widget _buildItemsSliverList({
    required BuildContext context,
    required List<MenuItemWithVariations> items,
    required MenuItemPickerLoadedState? loadedState,
    required EdgeInsets contentPadding,
    String? subcategoryName,
    int columns = 1,
  }) {
    Widget buildItem(BuildContext context, int index) {
      final itemWithVar = items[index];
      final qty =
          loadedState?.getTotalItemQuantityInCart(itemWithVar.item.id) ?? 0;
      return MenuItemPickerTile(
        itemWithVariations: itemWithVar,
        quantityInCart: qty,
        getVariationQuantity: (vId) =>
            loadedState?.getItemQuantityInCart(itemWithVar.item.id, vId) ?? 0,
        onAdd: () => handleCatalogTileAdd(
          context,
          itemWithVar,
          categoryId: categoryData.category.id,
          subcategoryName: subcategoryName,
        ),
        onRemove: () => handleCatalogTileRemoval(
          context,
          itemWithVar,
          categoryId: categoryData.category.id,
          subcategoryName: subcategoryName,
        ),
        onAddVariation: (v) => handleVariationTileAdd(
          context,
          itemWithVar,
          v,
          categoryId: categoryData.category.id,
          subcategoryName: subcategoryName,
        ),
        onRemoveVariation: (v) =>
            handleVariationTileRemoval(context, itemWithVar, v),
      );
    }

    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: contentPadding.left),
      sliver: columns <= 1
          ? SliverList.builder(
              itemCount: items.length,
              addAutomaticKeepAlives: false,
              addRepaintBoundaries: true,
              itemBuilder: buildItem,
            )
          : SliverMasonryGrid(
              gridDelegate: SliverSimpleGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
              ),
              mainAxisSpacing: 8.0,
              crossAxisSpacing: 8.0,
              delegate: SliverChildBuilderDelegate(
                buildItem,
                childCount: items.length,
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
              ),
            ),
    );
  }
}
