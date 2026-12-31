import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/table_management/domain/entities/table_entity.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../bloc/menu_item_picker_bloc.dart';
import 'menu_item_picker_screen_actions.dart';
import 'widget/category_dropdown_app_bar_title.dart';
import 'widget/category_menu_items_tab_view.dart';
import 'widget/combos_category_tab_view.dart';
import 'widget/current_order_tab_view.dart';

class MenuItemPickerScreen extends StatefulWidget {
  final TableEntity? table;
  final int? tableId;
  final String? tableName;
  final int? orderId;
  final bool isPickerOnly;
  final bool displayEmptyViewForTab;

  const MenuItemPickerScreen({
    super.key,
    this.table,
    this.tableId,
    this.tableName,
    this.orderId,
    this.isPickerOnly = false,
    this.displayEmptyViewForTab = false,
  });

  @override
  State<MenuItemPickerScreen> createState() => _MenuItemPickerScreenState();
}

class _MenuItemPickerScreenState extends State<MenuItemPickerScreen>
    with
        TickerProviderStateMixin,
        MenuItemPickerScreenActions<MenuItemPickerScreen> {
  TabController? _tabController;
  int _tabCount = 0;

  int get effectiveTableId => widget.table?.id ?? widget.tableId ?? 1;
  String get effectiveTableName {
    if (widget.table != null) {
      return (widget.table!.tableNumber != null &&
              widget.table!.tableNumber!.isNotEmpty)
          ? widget.table!.tableNumber!
          : widget.table!.name;
    }
    return widget.tableName ?? 'Table';
  }

  @override
  void initState() {
    super.initState();
    initActions();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    disposeActions();
    super.dispose();
  }

  void _syncTabController(int requiredCount) {
    if (_tabController == null || _tabCount != requiredCount) {
      final previousIndex = _tabController?.index ?? 0;
      _tabController?.dispose();
      _tabCount = requiredCount;
      final initialIndex = (previousIndex < _tabCount) ? previousIndex : 0;
      _tabController = TabController(
        length: _tabCount,
        vsync: this,
        initialIndex: initialIndex,
      );
      _tabController!.addListener(() {
        if (!_tabController!.indexIsChanging) {
          context.read<MenuItemPickerBloc>().add(
            SelectCategoryTabEvent(_tabController!.index),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MenuItemPickerBloc, MenuItemPickerState>(
      listener: (context, state) {
        if (state is MenuItemPickerLoadedState) {
          if (state.orderSuccessMessage != null &&
              state.orderSuccessMessage!.isNotEmpty) {
            final tName = state.submittedTableName ?? effectiveTableName;
            final oId = state.createdOrderId?.toString() ?? '';
            final localizedMsg =
                context.tr(
                  shared.LocaleKeys.orderPlacedSuccessfullyForTableMsg,
                  params: {'tableName': tName, 'orderId': oId},
                  track: shared.TrackConstants.tablePageTrack,
                ) ??
                'Order placed successfully for $tName! (ID: #$oId)';
            context.go(core.AppRoutePath.homeRoute);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final rootContext = shared.navigatorKey.currentContext;
              if (rootContext != null) {
                shared.SnackBarUtils.showSuccess(
                  rootContext,
                  message: localizedMsg,
                );
              }
            });
          } else if (state.errorMessage != null &&
              state.errorMessage!.isNotEmpty) {
            final errText =
                (state.errorMessage ==
                    'Cart is empty. Please add items to place order.')
                ? (context.tr(
                        shared.LocaleKeys.cartIsEmptyMsg,
                        track: shared.TrackConstants.tablePageTrack,
                      ) ??
                      state.errorMessage!)
                : state.errorMessage!;
            shared.SnackBarUtils.showError(context, message: errText);
          }

          if (_tabController != null &&
              state.selectedTabIndex < _tabController!.length &&
              _tabController!.index != state.selectedTabIndex) {
            _tabController!.animateTo(state.selectedTabIndex);
          }
        }
      },
      builder: (context, state) {
        if (state is MenuItemPickerLoadingState ||
            state is MenuItemPickerInitialState) {
          return const SafeArea(
            bottom: false,
            child: Scaffold(body: shared.LoadingPage(isEmbedded: true)),
          );
        }

        if (state is MenuItemPickerErrorState) {
          return SafeArea(
            bottom: false,
            child: Scaffold(
              body: shared.ErrorPage(
                onPressedRetryButton: () {
                  context.read<MenuItemPickerBloc>().add(
                    const LoadMenuCatalogEvent(),
                  );
                },
              ),
            ),
          );
        }

        if (state is! MenuItemPickerLoadedState) {
          return const SizedBox.shrink();
        }

        final catalogData = state.catalogData;
        final hasCombos = catalogData.hasCombos;
        final categories = catalogData.getDisplayCategories(
          displayEmptyViewForTab: widget.displayEmptyViewForTab,
        );
        final categoryDataList = catalogData.getDisplayCategoryDataList(
          displayEmptyViewForTab: widget.displayEmptyViewForTab,
        );
        // Tab 0 = Current Order; Tab 1 = Combos (if active combos exist); following tabs = Menu Categories
        final totalTabs = 1 + (hasCombos ? 1 : 0) + categories.length;

        _syncTabController(totalTabs);

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final appBarFgColor =
            theme.appBarTheme.foregroundColor ?? theme.colorScheme.onPrimary;
        final tabUnselectedColor = appBarFgColor.withValues(alpha: 0.7);

        return OrientationBuilder(
          builder: (context, orientation) {
            final isLandscape = orientation == Orientation.landscape;
            final isShortLandscape = isLandscape && context.safeHeight < 500;
            final tabBarView = TabBarView(
              controller: _tabController,
              children: [
                // Tab 0: Current Order Tab
                CurrentOrderTabView(
                  cartItems: state.cartItems,
                  tableId: state.loadedTableId ?? effectiveTableId,
                  tableName: state.loadedTableName ?? effectiveTableName,
                  orderId: widget.orderId ?? state.editingOrderId,
                  isSubmitting: state.isSubmitting,
                  isPickerOnly: widget.isPickerOnly,
                ),

                // Tab 1 (Optional): Combos & Promotions Tab
                if (hasCombos)
                  CombosCategoryTabView(
                    combos: catalogData.activeCombos,
                    searchQuery: state.searchQuery,
                    onReviewOrder: () {
                      if (_tabController != null) {
                        onTabSelected(_tabController!, 0);
                      }
                    },
                  ),

                // Remaining Tabs: Category Tabs
                for (int i = 0; i < categoryDataList.length; i++)
                  CategoryMenuItemsTabView(
                    categoryData: categoryDataList[i],
                    searchQuery: state.searchQuery,
                    onReviewOrder: () {
                      if (_tabController != null) {
                        onTabSelected(_tabController!, 0);
                      }
                    },
                  ),
              ],
            );

            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) {
                if (!didPop && context.mounted) {
                  if (widget.isPickerOnly && Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else if (widget.isPickerOnly && context.canPop()) {
                    context.pop();
                  } else {
                    context.go(core.AppRoutePath.homeRoute);
                  }
                }
              },
              child: Scaffold(
                appBar: AppBar(
                  toolbarHeight: isShortLandscape ? 48 : null,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      if (widget.isPickerOnly &&
                          Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else if (widget.isPickerOnly && context.canPop()) {
                        context.pop();
                      } else {
                        context.go(core.AppRoutePath.homeRoute);
                      }
                    },
                  ),
                  title: ValueListenableBuilder<bool>(
                    valueListenable: isSearchModeNotifier,
                    builder: (context, isSearchMode, _) {
                      if (isSearchMode) {
                        return TextField(
                          controller: searchController,
                          focusNode: searchFocusNode,
                          textInputAction: TextInputAction.search,
                          autocorrect: false,
                          decoration: InputDecoration(
                            hintText:
                                context.tr(
                                  shared.LocaleKeys.searchDishNameHint,
                                  track: shared.TrackConstants.tablePageTrack,
                                ) ??
                                'Search dish name...',
                            border: InputBorder.none,
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: appBarFgColor,
                          ),
                        );
                      }
                      return CategoryDropdownAppBarTitle(
                        categories: categories,
                        selectedTabIndex: state.selectedTabIndex,
                        hasCombos: hasCombos,
                        onCategorySelected: (index) {
                          onTabSelected(_tabController!, index);
                        },
                      );
                    },
                  ),
                  actions: [
                    if (widget.isPickerOnly) ...[
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: TextButton.icon(
                          onPressed: state.cartItems.isEmpty
                              ? null
                              : () {
                                  if (Navigator.of(context).canPop()) {
                                    Navigator.of(context).pop(state.cartItems);
                                  } else if (context.canPop()) {
                                    context.pop(state.cartItems);
                                  }
                                },
                          icon: Icon(Icons.check, color: appBarFgColor),
                          label: Text(
                            '${context.tr(shared.LocaleKeys.commonSubmit, track: shared.TrackConstants.commonTrack) ?? 'Submit'} (${state.cartItems.length})',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: appBarFgColor,
                              fontWeight: FontWeight.bold,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],

                    // Fast Forward / Order Summary Action Button (>> icon)
                    IconButton(
                      tooltip:
                          context.tr(
                            shared.LocaleKeys.currentOrderTabTitle,
                            track: shared.TrackConstants.tablePageTrack,
                          ) ??
                          'Current Order',
                      icon: Icon(
                        Icons.fast_forward_rounded,
                        color: appBarFgColor,
                        size: 26,
                      ),
                      onPressed: () {
                        onTabSelected(_tabController!, 0);
                      },
                    ),

                    // Search Action Button
                    IconButton(
                      tooltip:
                          context.tr(
                            shared.LocaleKeys.commonSearchLabel,
                            track: shared.TrackConstants.commonTrack,
                          ) ??
                          'Search',
                      icon: const Icon(Icons.search),
                      onPressed: () => openSearchScreen(context),
                    ),
                  ],
                  bottom: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: isDark
                        ? theme.colorScheme.primary
                        : appBarFgColor,
                    unselectedLabelColor: tabUnselectedColor,
                    indicatorColor: isDark
                        ? theme.colorScheme.primary
                        : appBarFgColor,
                    indicatorWeight: 3,
                    labelStyle: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                    unselectedLabelStyle: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.normal,
                      color: tabUnselectedColor,
                    ),
                    tabs: [
                      Tab(
                        text:
                            context.tr(
                              shared.LocaleKeys.currentOrderTabTitle,
                              track: shared.TrackConstants.tablePageTrack,
                            ) ??
                            'Current Order',
                      ),
                      if (hasCombos)
                        Tab(
                          text:
                              context.tr(
                                shared.LocaleKeys.combosTabTitle,
                                track: shared.TrackConstants.tablePageTrack,
                              ) ??
                              'Combos',
                        ),
                      for (final cat in categories) Tab(text: cat.name ?? ''),
                    ],
                  ),
                ),
                body: SafeArea(
                  top: false,
                  bottom: false,
                  left: isLandscape,
                  right: isLandscape,
                  child: shared.ResponsiveLayout(
                    mobile: tabBarView,
                    tablet: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isLandscape ? 1140 : 860,
                        ),
                        child: tabBarView,
                      ),
                    ),
                    desktop: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1400),
                        child: tabBarView,
                      ),
                    ),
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
