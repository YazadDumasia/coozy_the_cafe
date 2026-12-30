import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../bloc/order_management_bloc.dart';
import 'order_list_screen_actions.dart';
import 'widget/order_card_widget.dart';
import 'widget/order_date_range_picker_bar.dart';
import 'widget/order_list_empty_view.dart';
import 'widget/order_list_filter_bottom_sheet.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  late final ScrollController _scrollController;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  final ValueNotifier<List<shared.AppliedFilterModel>> _appliedFiltersNotifier =
      ValueNotifier([]);
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();

    _scrollController.addListener(_onScroll);

    // Initial load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OrderManagementBloc>().add(
          const LoadOrdersEvent(isRefresh: true),
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _appliedFiltersNotifier.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    if (currentScroll >= (maxScroll * 0.9)) {
      context.read<OrderManagementBloc>().add(const LoadMoreOrdersEvent());
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        OrderListScreenActions.onSearchQueryChanged(context, value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return SafeArea(
      bottom: false,
      child: PrimaryScrollController(
        controller: _scrollController,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              context.tr(
                    shared.LocaleKeys.orderManagementOrderListTitle,
                    track: shared.TrackConstants.orderManagementPageTrack,
                  ) ??
                  'Order Management',
            ),
            actions: [
              BlocBuilder<OrderManagementBloc, OrderManagementState>(
                builder: (context, state) {
                  if (state is! OrderManagementLoadedState ||
                      state.unfilteredTotalCount <= 0) {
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
                          showOrderFilterBottomSheet(
                            context: context,
                            appliedFiltersNotifier: _appliedFiltersNotifier,
                            onApply: (applied) {
                              final statusFilter = applied
                                  .where((e) => e.filterKey == 'order_status')
                                  .firstOrNull;
                              if (statusFilter != null &&
                                  statusFilter.applied.isNotEmpty) {
                                final selectedKey =
                                    statusFilter.applied.first.filterKey ??
                                    'all';
                                OrderListScreenActions.onStatusFilterChanged(
                                  context,
                                  selectedKey,
                                );
                              } else {
                                OrderListScreenActions.onStatusFilterChanged(
                                  context,
                                  'all',
                                );
                              }
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.history_edu_outlined),
                tooltip:
                    context.tr(
                      shared.LocaleKeys.voidRefundLogTooltip,
                      track: shared.TrackConstants.voidRefundLogPageTrack,
                    ) ??
                    'Void & Refund Log',
                onPressed: () =>
                    context.push(core.AppRoutePath.voidRefundLogScreenRoute),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip:
                    context.tr(
                      shared.LocaleKeys.orderManagementRefreshOrders,
                      track: shared.TrackConstants.orderManagementPageTrack,
                    ) ??
                    'Refresh',
                onPressed: () {
                  context.read<OrderManagementBloc>().add(
                    const LoadOrdersEvent(
                      isRefresh: true,
                      preserveFilters: true,
                    ),
                  );
                },
              ),
            ],
          ),
          body: BlocConsumer<OrderManagementBloc, OrderManagementState>(
            listener: (context, state) {
              if (state is OrderManagementLoadedState &&
                  state.unfilteredTotalCount == 0) {
                if (_searchController.text.isNotEmpty) {
                  _searchController.clear();
                }
                if (_appliedFiltersNotifier.value.isNotEmpty) {
                  _appliedFiltersNotifier.value = [];
                }
              }
            },
            builder: (context, state) {
              if (state is OrderManagementInitialState ||
                  state is OrderManagementLoadingState) {
                return const shared.LoadingPage();
              }

              if (state is OrderManagementErrorState) {
                return shared.ErrorPage(
                  errorMsg: state.message,
                  onPressedRetryButton: () {
                    context.read<OrderManagementBloc>().add(
                      const LoadOrdersEvent(isRefresh: true),
                    );
                  },
                );
              }

              if (state is! OrderManagementLoadedState) {
                return const SizedBox.shrink();
              }

              final bool hasRecords = state.unfilteredTotalCount > 0;
              if (!hasRecords) {
                return const OrderListEmptyView(hasActiveFilters: false);
              }

              final bool hasActiveFilters =
                  state.searchQuery.trim().isNotEmpty ||
                  state.dateRange != null ||
                  state.selectedStatus.toLowerCase() != 'all';

              final filterOptions = [
                (
                  'all',
                  context.tr(
                        shared.LocaleKeys.orderManagementAllStatuses,
                        track: shared.TrackConstants.orderManagementPageTrack,
                      ) ??
                      'All',
                ),
                (
                  'newOrder',
                  context.tr(
                        shared.LocaleKeys.orderManagementOrderStatusNew,
                        track: shared.TrackConstants.orderManagementPageTrack,
                      ) ??
                      'New',
                ),
                (
                  'inProgress',
                  context.tr(
                        shared.LocaleKeys.orderManagementOrderStatusInProgress,
                        track: shared.TrackConstants.orderManagementPageTrack,
                      ) ??
                      'In Progress',
                ),
                (
                  'completed',
                  context.tr(
                        shared.LocaleKeys.orderManagementOrderStatusCompleted,
                        track: shared.TrackConstants.orderManagementPageTrack,
                      ) ??
                      'Completed',
                ),
                (
                  'cancelled',
                  context.tr(
                        shared.LocaleKeys.orderManagementOrderStatusCancelled,
                        track: shared.TrackConstants.orderManagementPageTrack,
                      ) ??
                      'Cancelled',
                ),
              ];

              return Column(
                children: [
                  // Search Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      autocorrect: false,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _searchFocusNode.unfocus(),
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText:
                            context.tr(
                              shared.LocaleKeys.orderManagementSearchOrdersHint,
                              track: shared
                                  .TrackConstants
                                  .orderManagementPageTrack,
                            ) ??
                            'Search orders by ID, table, or customer...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _searchController,
                          builder: (context, value, _) {
                            if (value.text.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return IconButton(
                              icon: const Icon(Icons.clear),
                              tooltip:
                                  context.tr(
                                    shared.LocaleKeys.commonClear,
                                    track: shared.TrackConstants.commonTrack,
                                  ) ??
                                  'Clear',
                              onPressed: () {
                                _searchController.clear();
                                _onSearchChanged('');
                              },
                            );
                          },
                        ),
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.3),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),

                  // Date Range Picker Bar
                  OrderDateRangePickerBar(
                    selectedDateRange: state.dateRange,
                    onPickDateRange: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      OrderListScreenActions.onPickDateRange(context);
                    },
                    onClearDateRange: () =>
                        OrderListScreenActions.onClearDateRange(context),
                  ),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      children: filterOptions.map((opt) {
                        final isSelected =
                            state.selectedStatus.toLowerCase() ==
                            opt.$1.toLowerCase();
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Builder(
                            builder: (chipCtx) => FilterChip(
                              selected: isSelected,
                              label: Text(opt.$2),
                              onSelected: (_) {
                                Scrollable.ensureVisible(
                                  chipCtx,
                                  alignment: 0.5,
                                  duration: const Duration(milliseconds: 250),
                                );
                                if (opt.$1.toLowerCase() == 'all') {
                                  _appliedFiltersNotifier.value = [];
                                } else {
                                  _appliedFiltersNotifier.value = [
                                    shared.AppliedFilterModel(
                                      filterKey: 'order_status',
                                      applied: [
                                        shared.FilterItemModel(
                                          filterKey: opt.$1,
                                          filterTitle: opt.$2,
                                        ),
                                      ],
                                    ),
                                  ];
                                }
                                OrderListScreenActions.onStatusFilterChanged(
                                  context,
                                  opt.$1,
                                );
                              },
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Main Order List Body
                  Expanded(
                    child: state.orders.isEmpty
                        ? OrderListEmptyView(
                            hasActiveFilters: hasActiveFilters,
                            onClearFilters: () {
                              _searchDebounce?.cancel();
                              _searchController.clear();
                              _appliedFiltersNotifier.value = [];
                              context.read<OrderManagementBloc>().add(
                                const ClearOrderFiltersEvent(),
                              );
                            },
                          )
                        : RefreshIndicator(
                            onRefresh: () async {
                              context.read<OrderManagementBloc>().add(
                                const LoadOrdersEvent(
                                  isRefresh: true,
                                  preserveFilters: true,
                                ),
                              );
                            },
                            child: Scrollbar(
                              controller: _scrollController,
                              child: ListView.builder(
                                controller: _scrollController,
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.only(
                                  bottom: bottomPadding > 16
                                      ? bottomPadding
                                      : 16,
                                ),
                                addAutomaticKeepAlives: false,
                                addRepaintBoundaries: true,
                                itemCount: state.hasReachedMax
                                    ? state.orders.length
                                    : state.orders.length + 1,
                                itemBuilder: (context, index) {
                                  if (index >= state.orders.length) {
                                    return const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      child: Center(
                                        child:
                                            CircularProgressIndicator.adaptive(),
                                      ),
                                    );
                                  }
                                  final order = state.orders[index];
                                  return OrderCardWidget(
                                    order: order,
                                    onTap: () {
                                      OrderListScreenActions.onOrderCardTap(
                                        context,
                                        order,
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
