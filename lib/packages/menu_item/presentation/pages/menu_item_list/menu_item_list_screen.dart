import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/menu_item/presentation/bloc/menu_item_bloc.dart';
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
  void dispose() {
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

        return ListenableBuilder(
          listenable: Listenable.merge([
            _selectedCategoryIdNotifier,
            _selectedSubcategoryIdNotifier,
            _searchQueryNotifier,
            _appliedFiltersNotifier,
          ]),
          builder: (context, _) {
            var filteredItems = state.items.where((item) {
              if (_selectedCategoryIdNotifier.value != null &&
                  item.categoryId != _selectedCategoryIdNotifier.value) {
                return false;
              }
              if (_selectedSubcategoryIdNotifier.value != null &&
                  item.subcategoryId != _selectedSubcategoryIdNotifier.value) {
                return false;
              }
              if (_searchQueryNotifier.value.isNotEmpty &&
                  !(item.name).toLowerCase().contains(
                    _searchQueryNotifier.value,
                  )) {
                return false;
              }

              if (_appliedFiltersNotifier.value.isNotEmpty) {
                for (var appliedFilter in _appliedFiltersNotifier.value) {
                  if (appliedFilter.filterKey == 'food_type' &&
                      appliedFilter.applied.isNotEmpty) {
                    var types = appliedFilter.applied
                        .map((e) => e.filterKey.toLowerCase())
                        .toList();
                    final itemFoodType = (item.foodType ?? '').toLowerCase();
                    bool matches = types.any((t) {
                      if (t == itemFoodType) return true;
                      if (t == 'veg' &&
                          (itemFoodType == 'vegetarian' ||
                              itemFoodType == 'veg')) {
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
                    if (!matches) {
                      return false;
                    }
                  }
                  if (appliedFilter.filterKey == 'availability' &&
                      appliedFilter.applied.isNotEmpty) {
                    var keys = appliedFilter.applied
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

            final categoryFilterHeader = MenuItemCategoryFilterHeader(
              selectedCategoryId: _selectedCategoryIdNotifier.value,
              selectedSubcategoryId: _selectedSubcategoryIdNotifier.value,
              onCategoryChanged: (val) {
                _selectedCategoryIdNotifier.value = val;
                _selectedSubcategoryIdNotifier.value = null;
              },
              onSubcategoryChanged: (val) {
                _selectedSubcategoryIdNotifier.value = val;
              },
            );
            final searchBar = MenuItemListSearchBar(
              controller: _searchController,
              onChanged: (val) {
                _searchQueryNotifier.value = val.toLowerCase();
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
              },
              onClearSubcategory: () {
                _selectedSubcategoryIdNotifier.value = null;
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
              },
            );
            final contentView = Expanded(
              child: filteredItems.isEmpty
                  ? const MenuItemEmptyView()
                  : MenuItemListContentView(filteredItems: filteredItems),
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
