import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../../bloc/kitchen_bloc.dart';
import 'kitchen_page_actions.dart';
import 'widget/kitchen_summary_view.dart';
import 'widget/kitchen_ticket_card.dart';

class KitchenPage extends StatefulWidget {
  final bool showAppBar;

  const KitchenPage({super.key, this.showAppBar = false});

  @override
  State<KitchenPage> createState() => _KitchenPageState();
}

class _KitchenPageState extends State<KitchenPage> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    KitchenPageActions.refreshOrders(context);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final content = BlocBuilder<KitchenBloc, KitchenState>(
      builder: (context, state) {
        if (state is KitchenLoadingState || state is KitchenInitialState) {
          return shared.LoadingPage(isEmbedded: widget.showAppBar);
        } else if (state is KitchenErrorState) {
          return shared.ErrorPage(
            errorMsg: state.message,
            onPressedRetryButton: () =>
                KitchenPageActions.refreshOrders(context),
          );
        } else if (state is KitchenLoadedState) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<KitchenViewMode>(
                        segments: [
                          ButtonSegment(
                            value: KitchenViewMode.tickets,
                            icon: const Icon(Icons.receipt_long),
                            label: Text(
                              context.tr(
                                    shared.LocaleKeys.kitchenViewTickets,
                                    track: shared.TrackConstants.orderPageTrack,
                                  ) ??
                                  'Tickets',
                            ),
                          ),
                          ButtonSegment(
                            value: KitchenViewMode.aggregated,
                            icon: const Icon(Icons.restaurant),
                            label: Text(
                              context.tr(
                                    shared.LocaleKeys.kitchenViewSummary,
                                    track: shared.TrackConstants.orderPageTrack,
                                  ) ??
                                  'Summary',
                            ),
                          ),
                        ],
                        selected: {state.viewMode},
                        onSelectionChanged: (selected) {
                          if (selected.isNotEmpty) {
                            KitchenPageActions.changeViewMode(
                              context,
                              selected.first,
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (shared.ResponsiveLayout.isMobile(context))
                      IconButton.filledTonal(
                        icon: const Icon(Icons.block),
                        tooltip:
                            context.tr(
                              shared.LocaleKeys.soldOutBoardTooltip,
                              track:
                                  shared.TrackConstants.soldOutBoardPageTrack,
                            ) ??
                            'Quick Sold Out Board',
                        onPressed: () => context.push(
                          core.AppRoutePath.soldOutBoardScreenRoute,
                        ),
                      )
                    else
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.block, size: 18),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.soldOutBoardAppbarTitle,
                                track:
                                    shared.TrackConstants.soldOutBoardPageTrack,
                              ) ??
                              'Sold Out Today',
                        ),
                        onPressed: () => context.push(
                          core.AppRoutePath.soldOutBoardScreenRoute,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: state.viewMode == KitchenViewMode.aggregated
                    ? KitchenSummaryView(items: state.aggregatedItems)
                    : (state.filteredOrders.isEmpty
                          ? Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 24,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline,
                                      size: 72,
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.5),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                          context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .kitchenAllOrdersPreparedTitle,
                                              ) ??
                                              'All Kitchen Orders Prepared!',
                                          style: theme.textTheme.headlineSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                              ),
                                          textAlign: TextAlign.center,
                                        )
                                        .inExpandedRow(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                        )
                                        .paddingSymmetric(horizontal: 10),
                                    const SizedBox(height: 8),
                                    Text(
                                          context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .kitchenNoPendingOrdersSubtitle,
                                              ) ??
                                              'No pending orders in queue.',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                          textAlign: TextAlign.center,
                                        )
                                        .inExpandedRow(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                        )
                                        .paddingSymmetric(horizontal: 10),
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      onPressed: () =>
                                          KitchenPageActions.refreshOrders(
                                            context,
                                          ),
                                      icon: const Icon(Icons.refresh),
                                      label: Text(
                                        context.tr(
                                              shared
                                                  .LocaleKeys
                                                  .kitchenRefreshQueueBtn,
                                            ) ??
                                            'Refresh Kitchen Queue',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                int crossAxisCount = 1;
                                if (constraints.maxWidth >= 1200) {
                                  crossAxisCount = 4;
                                } else if (constraints.maxWidth >= 850) {
                                  crossAxisCount = 3;
                                } else if (constraints.maxWidth >= 550) {
                                  crossAxisCount = 2;
                                }

                                final bottomPadding =
                                    16.0 +
                                    MediaQuery.viewPaddingOf(context).bottom;

                                return PrimaryScrollController(
                                  controller: _scrollController,
                                  child: Scrollbar(
                                    controller: _scrollController,
                                    interactive: true,
                                    child: MasonryGridView.count(
                                      controller: _scrollController,
                                      keyboardDismissBehavior:
                                          ScrollViewKeyboardDismissBehavior
                                              .onDrag,
                                      padding: EdgeInsets.fromLTRB(
                                        16,
                                        16,
                                        16,
                                        bottomPadding,
                                      ),
                                      crossAxisCount: crossAxisCount,
                                      crossAxisSpacing: 10,
                                      mainAxisSpacing: 10,
                                      itemCount: state.filteredOrders.length,
                                      itemBuilder: (context, index) {
                                        final order =
                                            state.filteredOrders[index];
                                        return KitchenTicketCard(
                                          order: order,
                                          onItemStatusChanged:
                                              (orderItemId, newStatus) {
                                                KitchenPageActions.updateItemStatus(
                                                  context,
                                                  orderItemId: orderItemId,
                                                  newStatus: newStatus,
                                                );
                                              },
                                          onBumpOrder: (orderId, newStatus) {
                                            KitchenPageActions.bumpOrder(
                                              context,
                                              orderId: orderId,
                                              newStatus: newStatus,
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            )),
              ),
            ],
          );
        }
        return const SizedBox.shrink();
      },
    );

    if (!widget.showAppBar) {
      return content;
    }

    return SafeArea(
      bottom: false,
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
                  shared.LocaleKeys.homeDrawerKitchenDisplaySystemLabel,
                  track: shared.TrackConstants.homePageTrack,
                ) ??
                context.tr(
                  shared.LocaleKeys.kitchenDisplaySystem,
                  track: shared.TrackConstants.orderPageTrack,
                ) ??
                'Kitchen Display System',
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip:
                  context.tr(
                    shared.LocaleKeys.commonRefresh,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'Refresh',
              onPressed: () => KitchenPageActions.refreshOrders(context),
            ),
          ],
        ),
        body: content,
      ),
    );
  }
}
