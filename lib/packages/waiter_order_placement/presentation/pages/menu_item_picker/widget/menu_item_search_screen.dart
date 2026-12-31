import 'package:coozy_the_cafe/packages/database/src/database_dao/menu_items_dao.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/waiter_order_placement/presentation/bloc/menu_item_picker_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'menu_item_picker_tile.dart';
import 'placed_item_void_helper.dart';

class MenuItemSearchScreen extends StatefulWidget {
  const MenuItemSearchScreen({super.key});

  static Future<void> push(BuildContext context) {
    final bloc = context.read<MenuItemPickerBloc>();
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider<MenuItemPickerBloc>.value(
          value: bloc,
          child: const MenuItemSearchScreen(),
        ),
      ),
    );
  }

  @override
  State<MenuItemSearchScreen> createState() => _MenuItemSearchScreenState();
}

class _MenuItemSearchScreenState extends State<MenuItemSearchScreen> {
  late TextEditingController _searchController;
  late FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    final blocQuery =
        context.read<MenuItemPickerBloc>().state is MenuItemPickerLoadedState
        ? (context.read<MenuItemPickerBloc>().state
                  as MenuItemPickerLoadedState)
              .searchQuery
        : '';
    _searchController = TextEditingController(text: blocQuery);
    _searchFocusNode = FocusNode();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _searchFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchQueryChanged(String query) {
    context.read<MenuItemPickerBloc>().add(
      FilterSearchQueryEvent(query.trim()),
    );
  }

  bool _matchesQuery(MenuItemWithVariations itemWithVar, String query) {
    if (query.isEmpty) return false;
    final q = query.toLowerCase();
    final item = itemWithVar.item;

    final nameMatch = item.name.toLowerCase().contains(q);
    final descMatch = (item.description ?? '').toLowerCase().contains(q);
    final codeMatch = (item.quantity ?? '').toLowerCase().contains(q);
    final variationMatch = itemWithVar.variations.any(
      (v) => (v.name ?? '').toLowerCase().contains(q),
    );

    return nameMatch || descMatch || codeMatch || variationMatch;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appBarFgColor =
        theme.appBarTheme.foregroundColor ?? theme.colorScheme.onPrimary;
    final bottomPadding = 16.0 + MediaQuery.viewPaddingOf(context).bottom;

    return OrientationBuilder(
      builder: (context, orientation) {
        final isLandscape = orientation == Orientation.landscape;
        final isShortLandscape = isLandscape && context.safeHeight < 500;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: isShortLandscape ? 48 : null,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            title: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              autofocus: true,
              autocorrect: false,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchFocusNode.unfocus(),
              decoration: InputDecoration(
                hintText:
                    context.tr(
                      shared.LocaleKeys.searchDishNameHint,
                      track: shared.TrackConstants.tablePageTrack,
                    ) ??
                    'Search dish name...',
                hintStyle: theme.textTheme.titleMedium?.copyWith(
                  color: appBarFgColor.withValues(alpha: 0.7),
                ),
                border: InputBorder.none,
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return IconButton(
                      icon: Icon(Icons.clear, color: appBarFgColor),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchQueryChanged('');
                      },
                    );
                  },
                ),
              ),
              style: theme.textTheme.titleMedium?.copyWith(
                color: appBarFgColor,
              ),
              onChanged: _onSearchQueryChanged,
            ),
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            left: isLandscape,
            right: isLandscape,
            child: shared.ResponsiveLayout(
              mobile: _buildSearchBody(
                context,
                theme: theme,
                isDark: isDark,
                bottomPadding: bottomPadding,
              ),
              tablet: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isLandscape ? 980 : 780,
                  ),
                  child: _buildSearchBody(
                    context,
                    theme: theme,
                    isDark: isDark,
                    bottomPadding: bottomPadding,
                  ),
                ),
              ),
              desktop: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: _buildSearchBody(
                    context,
                    theme: theme,
                    isDark: isDark,
                    bottomPadding: bottomPadding,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchBody(
    BuildContext context, {
    required ThemeData theme,
    required bool isDark,
    required double bottomPadding,
  }) {
    return BlocBuilder<MenuItemPickerBloc, MenuItemPickerState>(
      builder: (context, state) {
        if (state is! MenuItemPickerLoadedState) {
          return const shared.LoadingPage(isEmbedded: true);
        }

        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchController,
          builder: (context, searchVal, _) {
            final query = searchVal.text.trim();
            final catalogData = state.catalogData;
            final fallbackCategory =
                context.tr(
                  shared.LocaleKeys.menuPickerDefaultCategory,
                  track: shared.TrackConstants.tablePageTrack,
                ) ??
                'Category';

            // Collect all matching items with category details
            final List<_SearchResultItem> searchResults = [];

            for (final catData in catalogData.categoryDataList) {
              final rawCatName = catData.category.name;
              final catName =
                  (rawCatName != null &&
                      rawCatName.trim().isNotEmpty &&
                      rawCatName.trim() != 'null')
                  ? rawCatName
                  : fallbackCategory;

              // 1. Uncategorized items under category
              for (final itemWithVar in catData.uncategorizedItems) {
                if (_matchesQuery(itemWithVar, query)) {
                  searchResults.add(
                    _SearchResultItem(
                      itemWithVariations: itemWithVar,
                      categoryId: catData.category.id,
                      categoryName: catName,
                    ),
                  );
                }
              }

              // 2. Subcategory items
              for (final subcat in catData.subcategories) {
                final subcatItems = catData.subcategoryItems[subcat.id] ?? [];
                for (final itemWithVar in subcatItems) {
                  if (_matchesQuery(itemWithVar, query)) {
                    searchResults.add(
                      _SearchResultItem(
                        itemWithVariations: itemWithVar,
                        categoryId: catData.category.id,
                        categoryName: catName,
                        subcategoryName: subcat.name,
                      ),
                    );
                  }
                }
              }
            }

            if (query.isEmpty) {
              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, 24, 24, bottomPadding),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search,
                        size: 48,
                        color: theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.tr(
                              shared.LocaleKeys.searchDishNameHint,
                              track: shared.TrackConstants.tablePageTrack,
                            ) ??
                            'Type dish name to search...',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            if (searchResults.isEmpty) {
              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, 24, 24, bottomPadding),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 48,
                        color: theme.colorScheme.error.withValues(alpha: 0.7),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        context.tr(
                              shared.LocaleKeys.commonNoSearchResultFoundMsg,
                              track: shared.TrackConstants.commonTrack,
                            ) ??
                            'No search result found',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            return Scrollbar(
              interactive: true,
              child: ListView.builder(
                primary: true,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
                padding: EdgeInsets.fromLTRB(10, 8, 10, bottomPadding),
                itemCount: searchResults.length,
                itemBuilder: (context, index) {
                  final result = searchResults[index];
                  final itemWithVar = result.itemWithVariations;
                  final qty = state.getTotalItemQuantityInCart(
                    itemWithVar.item.id,
                  );

                  final rawSub = result.subcategoryName;
                  final hasSub =
                      rawSub != null &&
                      rawSub.trim().isNotEmpty &&
                      rawSub.trim() != 'null';
                  final subtitleText = hasSub
                      ? '${result.categoryName} • $rawSub'
                      : result.categoryName;

                  final prev = index > 0 ? searchResults[index - 1] : null;
                  final showGroupHeader =
                      prev == null ||
                      prev.categoryName != result.categoryName ||
                      prev.subcategoryName != result.subcategoryName;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showGroupHeader) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 6,
                            top: 12,
                            bottom: 4,
                          ),
                          child: Text(
                            subtitleText,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.secondary,
                            ),
                          ),
                        ),
                      ],
                      MenuItemPickerTile(
                        itemWithVariations: itemWithVar,
                        quantityInCart: qty,
                        getVariationQuantity: (vId) => state
                            .getItemQuantityInCart(itemWithVar.item.id, vId),
                        onAdd: () => handleCatalogTileAdd(
                          context,
                          itemWithVar,
                          categoryId: result.categoryId,
                          subcategoryName: result.subcategoryName,
                        ),
                        onRemove: () => handleCatalogTileRemoval(
                          context,
                          itemWithVar,
                          categoryId: result.categoryId,
                          subcategoryName: result.subcategoryName,
                        ),
                        onAddVariation: (v) => handleVariationTileAdd(
                          context,
                          itemWithVar,
                          v,
                          categoryId: result.categoryId,
                          subcategoryName: result.subcategoryName,
                        ),
                        onRemoveVariation: (v) =>
                            handleVariationTileRemoval(context, itemWithVar, v),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _SearchResultItem {
  final MenuItemWithVariations itemWithVariations;
  final int categoryId;
  final String categoryName;
  final String? subcategoryName;

  _SearchResultItem({
    required this.itemWithVariations,
    required this.categoryId,
    required this.categoryName,
    this.subcategoryName,
  });
}
