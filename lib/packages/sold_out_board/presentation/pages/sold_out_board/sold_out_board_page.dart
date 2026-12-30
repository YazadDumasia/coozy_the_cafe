import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/sold_out_board_models.dart';
import '../../bloc/sold_out_board_cubit.dart';
import 'sold_out_board_actions.dart';
import 'widget/sold_out_board_empty_view.dart';
import 'widget/sold_out_item_card.dart';
import 'widget/sold_out_summary_header.dart';

class SoldOutBoardPage extends StatefulWidget {
  const SoldOutBoardPage({super.key});

  @override
  State<SoldOutBoardPage> createState() => _SoldOutBoardPageState();
}

class _SoldOutBoardPageState extends State<SoldOutBoardPage> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: PrimaryScrollController(
        controller: _scrollController,
        child: Scaffold(
          appBar: AppBar(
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
                    shared.LocaleKeys.soldOutBoardAppbarTitle,
                    track: shared.TrackConstants.soldOutBoardPageTrack,
                  ) ??
                  'Sold Out Today',
            ),
            actions: [
              BlocBuilder<SoldOutBoardCubit, SoldOutBoardState>(
                builder: (context, state) {
                  if (state is! SoldOutBoardLoaded) {
                    return const SizedBox.shrink();
                  }
                  final hasAnySoldOut =
                      state.soldOutCount > 0 ||
                      state.allItems.any((i) => i.hasPartialSoldOut);
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (shared.ResponsiveLayout.isMobile(context))
                        IconButton(
                          icon: const Icon(Icons.restart_alt),
                          tooltip:
                              context.tr(
                                shared
                                    .LocaleKeys
                                    .soldOutBoardMarkAllAvailableBtn,
                                track:
                                    shared.TrackConstants.soldOutBoardPageTrack,
                              ) ??
                              'Mark All Available',
                          onPressed: hasAnySoldOut && !state.isUpdating
                              ? () =>
                                    SoldOutBoardActions.confirmAndMarkAllAvailable(
                                      context,
                                    )
                              : null,
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: TextButton.icon(
                            icon: const Icon(Icons.restart_alt, size: 18),
                            label: Text(
                              context.tr(
                                    shared
                                        .LocaleKeys
                                        .soldOutBoardMarkAllAvailableBtn,
                                    track: shared
                                        .TrackConstants
                                        .soldOutBoardPageTrack,
                                  ) ??
                                  'Mark All Available',
                            ),
                            onPressed: hasAnySoldOut && !state.isUpdating
                                ? () =>
                                      SoldOutBoardActions.confirmAndMarkAllAvailable(
                                        context,
                                      )
                                : null,
                          ),
                        ),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        tooltip:
                            context.tr(
                              shared.LocaleKeys.commonRefresh,
                              track: shared.TrackConstants.commonTrack,
                            ) ??
                            'Refresh',
                        onPressed: () =>
                            context.read<SoldOutBoardCubit>().loadBoard(),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          body: BlocConsumer<SoldOutBoardCubit, SoldOutBoardState>(
            listener: (context, state) {
              if (state is SoldOutBoardLoaded) {
                if (state.errorMessage != null) {
                  shared.SnackBarUtils.showError(
                    context,
                    message: state.errorMessage!,
                  );
                  context.read<SoldOutBoardCubit>().clearFeedback();
                } else if (state.feedbackAllReset) {
                  shared.SnackBarUtils.showSuccess(
                    context,
                    message:
                        context.tr(
                          shared.LocaleKeys.soldOutBoardMarkAllSuccessMsg,
                          track: shared.TrackConstants.soldOutBoardPageTrack,
                        ) ??
                        'All menu items are now available today',
                  );
                  context.read<SoldOutBoardCubit>().clearFeedback();
                } else if (state.feedbackItemName != null &&
                    state.feedbackMarkedSoldOut != null) {
                  final isSoldOut = state.feedbackMarkedSoldOut!;
                  final name = state.feedbackItemName!;
                  final msg = isSoldOut
                      ? (context.tr(
                              shared
                                  .LocaleKeys
                                  .soldOutBoardItemMarkedSoldOutMsg,
                              track:
                                  shared.TrackConstants.soldOutBoardPageTrack,
                              params: {'name': name},
                            ) ??
                            '$name marked Sold Out today')
                      : (context.tr(
                              shared
                                  .LocaleKeys
                                  .soldOutBoardItemMarkedAvailableMsg,
                              track:
                                  shared.TrackConstants.soldOutBoardPageTrack,
                              params: {'name': name},
                            ) ??
                            '$name is now available today');
                  if (isSoldOut) {
                    shared.SnackBarUtils.showWarning(context, message: msg);
                  } else {
                    shared.SnackBarUtils.showSuccess(context, message: msg);
                  }
                  context.read<SoldOutBoardCubit>().clearFeedback();
                }
              }
            },
            builder: (context, state) {
              if (state is SoldOutBoardInitial ||
                  state is SoldOutBoardLoading) {
                return const shared.LoadingPage();
              }

              if (state is SoldOutBoardError) {
                return shared.ErrorPage(
                  errorMsg: state.message,
                  onPressedRetryButton: () =>
                      context.read<SoldOutBoardCubit>().loadBoard(),
                );
              }

              if (state is! SoldOutBoardLoaded) {
                return const SizedBox.shrink();
              }

              final items = state.filteredItems;
              final hasActiveFilters =
                  state.filterStatus != SoldOutFilterStatus.all ||
                  state.selectedCategoryId != null ||
                  state.searchQuery.trim().isNotEmpty;

              return Column(
                children: [
                  SoldOutSummaryHeader(
                    selectedFilter: state.filterStatus,
                    selectedCategoryId: state.selectedCategoryId,
                    categories: state.categories,
                    totalCount: state.totalCount,
                    soldOutCount: state.soldOutCount,
                    availableCount: state.availableCount,
                    searchController: _searchController,
                    searchFocusNode: _searchFocusNode,
                    onFilterChanged: (status) => context
                        .read<SoldOutBoardCubit>()
                        .setFilterStatus(status),
                    onCategoryChanged: (catId) =>
                        context.read<SoldOutBoardCubit>().selectCategory(catId),
                    onSearchChanged: (query) =>
                        context.read<SoldOutBoardCubit>().setSearchQuery(query),
                    onClearSearch: () {
                      _searchController.clear();
                      context.read<SoldOutBoardCubit>().setSearchQuery('');
                    },
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? SoldOutBoardEmptyView(
                            hasActiveFilters: hasActiveFilters,
                            onClearFilters: () {
                              _searchController.clear();
                              context.read<SoldOutBoardCubit>().clearFilters();
                            },
                          )
                        : RefreshIndicator(
                            onRefresh: () => context
                                .read<SoldOutBoardCubit>()
                                .loadBoard(showLoading: false),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                int crossAxisCount = 1;
                                if (constraints.maxWidth >= 1200) {
                                  crossAxisCount = 3;
                                } else if (constraints.maxWidth >= 550) {
                                  crossAxisCount = 2;
                                }
                                final bottomPadding =
                                    14.0 +
                                    MediaQuery.viewPaddingOf(context).bottom;
                                return Align(
                                  alignment: Alignment.topCenter,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 1400,
                                    ),
                                    child: Scrollbar(
                                      controller: _scrollController,
                                      interactive: true,
                                      child: MasonryGridView.builder(
                                        controller: _scrollController,
                                        keyboardDismissBehavior:
                                            ScrollViewKeyboardDismissBehavior
                                                .onDrag,
                                        padding: EdgeInsets.fromLTRB(
                                          14,
                                          14,
                                          14,
                                          bottomPadding,
                                        ),
                                        gridDelegate:
                                            SliverSimpleGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: crossAxisCount,
                                            ),
                                        mainAxisSpacing: 10,
                                        crossAxisSpacing: 10,
                                        addAutomaticKeepAlives: false,
                                        addRepaintBoundaries: true,
                                        itemCount: items.length,
                                        itemBuilder: (context, index) {
                                          final item = items[index];
                                          return SoldOutItemCard(
                                            item: item,
                                            isBusy: state.isUpdating,
                                            onToggleItemAvailability:
                                                (makeAvail) => context
                                                    .read<SoldOutBoardCubit>()
                                                    .toggleMenuItem(
                                                      item: item,
                                                      makeAvailable: makeAvail,
                                                    ),
                                            onToggleVariationAvailability:
                                                (
                                                  variation,
                                                  makeAvail,
                                                ) => context
                                                    .read<SoldOutBoardCubit>()
                                                    .toggleVariation(
                                                      parentItem: item,
                                                      variation: variation,
                                                      makeAvailable: makeAvail,
                                                    ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                );
                              },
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
