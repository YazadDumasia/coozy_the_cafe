import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item.dart';
import 'package:coozy_the_cafe/packages/menu_item/presentation/bloc/menu_item_bloc.dart';
import 'package:coozy_the_cafe/packages/menu_subcategory/presentation/bloc/menu_subcategory_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../widgets/menu_item_list/menu_item_category_filter_header.dart';
import '../../widgets/menu_item_list/menu_item_empty_view.dart';
import 'menu_item_list_screen_actions.dart';
import '../menu_item_barcode_dialog/menu_item_barcode_dialog.dart';
import '../menu_item_barcode_dialog/menu_item_barcode_preview_screen.dart';
import 'widget/menu_item_list_active_filters_row.dart';
import 'widget/menu_item_list_content_view.dart';
import 'widget/menu_item_list_filter_bottom_sheet.dart';
import 'widget/menu_item_list_search_bar.dart';

class MenuItemListScreen extends StatefulWidget {
  const MenuItemListScreen({super.key});

  @override
  State<MenuItemListScreen> createState() => _MenuItemListScreenState();
}

class _MenuItemListScreenState extends State<MenuItemListScreen> {
  final ValueNotifier<String> _searchQueryNotifier = ValueNotifier('');
  final ValueNotifier<int?> _selectedCategoryIdNotifier = ValueNotifier(null);
  final ValueNotifier<int?> _selectedSubcategoryIdNotifier = ValueNotifier(
    null,
  );
  final SearchController _searchController = SearchController();
  final ValueNotifier<List<shared.AppliedFilterModel>> _appliedFiltersNotifier =
      ValueNotifier([]);

  @override
  void initState() {
    super.initState();
    _appliedFiltersNotifier.addListener(_onFiltersChanged);
  }

  void _onFiltersChanged() {
    _exitReorderIfActive();
  }

  void _exitReorderIfActive() {
    if (!mounted) return;
    final bloc = context.read<MenuItemBloc>();
    if (!bloc.isClosed &&
        bloc.state is MenuItemLoaded &&
        (bloc.state as MenuItemLoaded).isReorderAllowed) {
      bloc.add(const ToggleMenuItemReorderMode(isAllowed: false));
    }
  }

  Set<int> _activeSubcategoryIdsForCategory(
    MenuSubcategoryState subState,
    int? categoryId,
  ) {
    if (categoryId == null || subState is! MenuSubcategoryLoaded) {
      return const {};
    }
    return subState.subcategories
        .where((s) => s.categoryId == categoryId && (s.isActive ?? true))
        .map((s) => s.id)
        .whereType<int>()
        .toSet();
  }

  List<MenuItem> _filterItems(
    List<MenuItem> items, {
    required Set<int> activeSubcategoryIds,
  }) {
    final selectedCatId = _selectedCategoryIdNotifier.value;
    final selectedSubId = _selectedSubcategoryIdNotifier.value;
    final searchQuery = _searchQueryNotifier.value;
    final appliedFilters = _appliedFiltersNotifier.value;

    return items.where((item) {
      if (selectedCatId != null && item.categoryId != selectedCatId) {
        return false;
      }
      if (selectedSubId ==
          MenuItemCategoryFilterHeader.uncategorizedSubcategoryId) {
        if (item.subcategoryId != null &&
            activeSubcategoryIds.contains(item.subcategoryId)) {
          return false;
        }
      } else if (selectedSubId != null && item.subcategoryId != selectedSubId) {
        return false;
      }
      if (searchQuery.isNotEmpty &&
          !item.name.toLowerCase().contains(searchQuery)) {
        return false;
      }

      if (appliedFilters.isNotEmpty) {
        for (final appliedFilter in appliedFilters) {
          if (appliedFilter.filterKey == 'food_type' &&
              appliedFilter.applied.isNotEmpty) {
            final types = appliedFilter.applied
                .map((e) => e.filterKey.toLowerCase())
                .toList();
            final itemFoodType = (item.foodType ?? '').toLowerCase();
            final matches = types.any((t) {
              if (t == itemFoodType) return true;
              if (t == 'veg' &&
                  (itemFoodType == 'vegetarian' || itemFoodType == 'veg')) {
                return true;
              }
              if (t == 'non-veg' &&
                  (itemFoodType == 'non-vegetarian' ||
                      itemFoodType == 'non_vegetarian' ||
                      itemFoodType == 'non-veg')) {
                return true;
              }
              if (t == 'egg' &&
                  (itemFoodType == 'egg' ||
                      itemFoodType == 'ovo-vegetarian')) {
                return true;
              }
              return false;
            });
            if (!matches) return false;
          }
          if (appliedFilter.filterKey == 'availability' &&
              appliedFilter.applied.isNotEmpty) {
            final keys = appliedFilter.applied
                .map((e) => e.filterKey)
                .toList();
            if (keys.contains('true') && keys.contains('false')) {
              // both selected, ignore
            } else if (keys.contains('true')) {
              if (item.isTodayAvailable != true) return false;
            } else if (keys.contains('false')) {
              if (item.isTodayAvailable == true) return false;
            }
          }
        }
      }
      return true;
    }).toList();
  }

  bool _canReorderScopedItems({
    required bool hasActiveSubcategories,
    required int filteredCount,
    required bool isCurrentlyReordering,
  }) {
    if (_selectedCategoryIdNotifier.value == null) return false;
    if (_searchQueryNotifier.value.isNotEmpty ||
        _appliedFiltersNotifier.value.isNotEmpty) {
      return false;
    }
    final scopeResolved =
        _selectedSubcategoryIdNotifier.value != null || !hasActiveSubcategories;
    if (!scopeResolved) return false;
    return filteredCount > 1 || isCurrentlyReordering;
  }

  @override
  void dispose() {
    _appliedFiltersNotifier.removeListener(_onFiltersChanged);
    _selectedCategoryIdNotifier.dispose();
    _selectedSubcategoryIdNotifier.dispose();
    _searchQueryNotifier.dispose();
    _searchController.clear();
    _searchController.dispose();
    _appliedFiltersNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(core.AppRoutePath.homeRoute);
                }
              },
            ),
            title: Text(
              context.tr(
                    shared.LocaleKeys.homeDrawerMenuItemLabel,
                    track: shared.TrackConstants.homePageTrack,
                  ) ??
                  'Menu Items',
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.block),
                tooltip:
                    context.tr(
                      shared.LocaleKeys.soldOutBoardTooltip,
                      track: shared.TrackConstants.soldOutBoardPageTrack,
                    ) ??
                    'Quick Sold Out Board',
                onPressed: () =>
                    context.push(core.AppRoutePath.soldOutBoardScreenRoute),
              ),
              BlocBuilder<MenuItemBloc, MenuItemState>(
                builder: (context, state) {
                  Uint8List? prebuiltPdf;
                  Map<int, Uint8List>? prebuiltColumnsPdf;
                  if (state is MenuItemLoaded) {
                    prebuiltPdf = state.prebuiltBarcodePdfBytes;
                    prebuiltColumnsPdf = state.prebuiltColumnsBarcodePdfBytes;
                  }
                  return IconButton(
                    icon: const Icon(Icons.qr_code_2_rounded),
                    tooltip: 'Print Menu Item Barcodes PDF',
                    onPressed: () {
                      if (!shared.ResponsiveLayout.isDesktop(context)) {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MenuItemBarcodePreviewScreen(
                              prebuiltPdfBytes: prebuiltPdf,
                              prebuiltColumnsPdfBytes: prebuiltColumnsPdf,
                            ),
                          ),
                        );
                        return;
                      }
                      showDialog(
                        context: context,
                        builder: (_) => MenuItemBarcodeDialog(
                          prebuiltPdfBytes: prebuiltPdf,
                          prebuiltColumnsPdfBytes: prebuiltColumnsPdf,
                        ),
                      );
                    },
                  );
                },
              ),
              BlocBuilder<MenuItemBloc, MenuItemState>(
                builder: (context, state) {
                  if (state is! MenuItemLoaded) {
                    return const SizedBox.shrink();
                  }
                  final subState = context.watch<MenuSubcategoryBloc>().state;
                  return ListenableBuilder(
                    listenable: Listenable.merge([
                      _selectedCategoryIdNotifier,
                      _selectedSubcategoryIdNotifier,
                      _searchQueryNotifier,
                      _appliedFiltersNotifier,
                    ]),
                    builder: (context, _) {
                      final activeSubIds = _activeSubcategoryIdsForCategory(
                        subState,
                        _selectedCategoryIdNotifier.value,
                      );
                      final filteredItems = _filterItems(
                        state.items,
                        activeSubcategoryIds: activeSubIds,
                      );
                      final canReorder = _canReorderScopedItems(
                        hasActiveSubcategories: activeSubIds.isNotEmpty,
                        filteredCount: filteredItems.length,
                        isCurrentlyReordering: state.isReorderAllowed,
                      );
                      if (!canReorder) {
                        return const SizedBox.shrink();
                      }
                      return IconButton(
                        icon: Icon(
                          state.isReorderAllowed ? Icons.close : Icons.sort,
                        ),
                        tooltip: state.isReorderAllowed
                            ? (context.tr(
                                    shared
                                        .LocaleKeys
                                        .menuItemPageExitReorderTooltip,
                                    track:
                                        shared.TrackConstants.menuItemPageTrack,
                                  ) ??
                                  'Exit reorder mode')
                            : (context.tr(
                                    shared
                                        .LocaleKeys
                                        .menuItemPageReorderItemsTooltip,
                                    track:
                                        shared.TrackConstants.menuItemPageTrack,
                                  ) ??
                                  'Reorder menu items'),
                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          context.read<MenuItemBloc>().add(
                            const ToggleMenuItemReorderMode(),
                          );
                        },
                      );
                    },
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip:
                    context.tr(
                      shared.LocaleKeys.menuItemPageAddMenuItemAppbarTitle,
                      track: shared.TrackConstants.menuItemPageTrack,
                    ) ??
                    'Add Menu Item',
                onPressed: () =>
                    MenuItemListScreenActions.handleAddMenuItem(context),
              ),
              BlocBuilder<MenuItemBloc, MenuItemState>(
                builder: (context, state) {
                  final bool hasRecords =
                      state is MenuItemLoaded &&
                      (state.items.isNotEmpty ||
                          state.categoryIdFilter != null ||
                          state.subcategoryIdFilter != null);
                  if (!hasRecords) {
                    return const SizedBox.shrink();
                  }

                  return ValueListenableBuilder<
                    List<shared.AppliedFilterModel>
                  >(
                    valueListenable: _appliedFiltersNotifier,
                    builder: (context, appliedFilters, _) {
                      final hasFilters = appliedFilters.isNotEmpty;
                      return IconButton(
                        icon: Badge(
                          isLabelVisible: hasFilters,
                          child: const Icon(Icons.filter_list),
                        ),
                        tooltip:
                            context.tr(
                              shared.LocaleKeys.commonFilter,
                              track: shared.TrackConstants.commonTrack,
                            ) ??
                            'Filter',
                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          showMenuItemFilterBottomSheet(
                            context: context,
                            appliedFiltersNotifier: _appliedFiltersNotifier,
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ],
          ),
          body: SafeArea(
            top: false,
            bottom: false,
            left: isLandscape,
            right: isLandscape,
            child: _buildBody(context, isLandscape: isLandscape),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, {required bool isLandscape}) {
    return BlocConsumer<MenuItemBloc, MenuItemState>(
      listener: (context, state) {
        if (state is MenuItemLoaded &&
            state.items.isEmpty &&
            state.categoryIdFilter == null &&
            state.subcategoryIdFilter == null) {
          if (_selectedCategoryIdNotifier.value != null) {
            _selectedCategoryIdNotifier.value = null;
          }
          if (_selectedSubcategoryIdNotifier.value != null) {
            _selectedSubcategoryIdNotifier.value = null;
          }
          if (_searchController.text.isNotEmpty) {
            _searchController.clear();
          }
          if (_searchQueryNotifier.value.isNotEmpty) {
            _searchQueryNotifier.value = '';
          }
          if (_appliedFiltersNotifier.value.isNotEmpty) {
            _appliedFiltersNotifier.value = [];
          }
        }
      },
      builder: (context, state) {
        if (state is MenuItemLoading || state is MenuItemInitial) {
          return const shared.LoadingPage();
        } else if (state is MenuItemError) {
          return shared.ErrorPage(
            onPressedRetryButton: () {
              context.read<MenuItemBloc>().add(LoadMenuItems());
            },
          );
        } else if (state is! MenuItemLoaded) {
          return const SizedBox.shrink();
        }

        final bool hasRecords =
            state.items.isNotEmpty ||
            state.categoryIdFilter != null ||
            state.subcategoryIdFilter != null;

        if (!hasRecords) {
          return const MenuItemEmptyView();
        }

        final subState = context.watch<MenuSubcategoryBloc>().state;

        return ListenableBuilder(
          listenable: Listenable.merge([
            _selectedCategoryIdNotifier,
            _selectedSubcategoryIdNotifier,
            _searchQueryNotifier,
            _appliedFiltersNotifier,
          ]),
          builder: (context, _) {
            final activeSubIds = _activeSubcategoryIdsForCategory(
              subState,
              _selectedCategoryIdNotifier.value,
            );
            final filteredItems = _filterItems(
              state.items,
              activeSubcategoryIds: activeSubIds,
            );
            final canReorder = _canReorderScopedItems(
              hasActiveSubcategories: activeSubIds.isNotEmpty,
              filteredCount: filteredItems.length,
              isCurrentlyReordering: state.isReorderAllowed,
            );

            final categoryFilterHeader = MenuItemCategoryFilterHeader(
              selectedCategoryId: _selectedCategoryIdNotifier.value,
              selectedSubcategoryId: _selectedSubcategoryIdNotifier.value,
              onCategoryChanged: (val) {
                _selectedCategoryIdNotifier.value = val;
                _selectedSubcategoryIdNotifier.value = null;
                _exitReorderIfActive();
              },
              onSubcategoryChanged: (val) {
                _selectedSubcategoryIdNotifier.value = val;
                _exitReorderIfActive();
              },
            );
            final searchBar = MenuItemListSearchBar(
              controller: _searchController,
              onChanged: (val) {
                _searchQueryNotifier.value = val.toLowerCase();
                if (val.trim().isNotEmpty) {
                  _exitReorderIfActive();
                }
              },
              onClear: () {
                _searchController.clear();
                _searchQueryNotifier.value = '';
              },
            );
            final activeFiltersRow = MenuItemListActiveFiltersRow(
              selectedCategoryId: _selectedCategoryIdNotifier.value,
              selectedSubcategoryId: _selectedSubcategoryIdNotifier.value,
              searchQuery: _searchQueryNotifier.value,
              appliedFilters: _appliedFiltersNotifier.value,
              onClearCategory: () {
                _selectedCategoryIdNotifier.value = null;
                _selectedSubcategoryIdNotifier.value = null;
                _exitReorderIfActive();
              },
              onClearSubcategory: () {
                _selectedSubcategoryIdNotifier.value = null;
                _exitReorderIfActive();
              },
              onClearSearch: () {
                _searchController.clear();
                _searchQueryNotifier.value = '';
              },
              onRemoveAppliedFilterKey: (filterKey) {
                final current = List<shared.AppliedFilterModel>.from(
                  _appliedFiltersNotifier.value,
                );
                current.removeWhere((f) => f.filterKey == filterKey);
                _appliedFiltersNotifier.value = current;
              },
              onClearAll: () {
                _selectedCategoryIdNotifier.value = null;
                _selectedSubcategoryIdNotifier.value = null;
                _searchController.clear();
                _searchQueryNotifier.value = '';
                _appliedFiltersNotifier.value = [];
                _exitReorderIfActive();
              },
            );
            final contentView = Expanded(
              child: filteredItems.isEmpty
                  ? const MenuItemEmptyView()
                  : MenuItemListContentView(
                      filteredItems: filteredItems,
                      isReorderMode: state.isReorderAllowed && canReorder,
                    ),
            );

            return shared.ResponsiveLayout(
              mobile: Column(
                children: [
                  categoryFilterHeader,
                  searchBar,
                  activeFiltersRow,
                  contentView,
                ],
              ),
              tablet: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1140),
                  child: Column(
                    children: [
                      if (isLandscape)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(flex: 6, child: categoryFilterHeader),
                            Expanded(flex: 4, child: searchBar),
                          ],
                        )
                      else ...[
                        categoryFilterHeader,
                        searchBar,
                      ],
                      activeFiltersRow,
                      contentView,
                    ],
                  ),
                ),
              ),
              desktop: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1440),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(flex: 6, child: categoryFilterHeader),
                          Expanded(flex: 4, child: searchBar),
                        ],
                      ),
                      activeFiltersRow,
                      contentView,
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
