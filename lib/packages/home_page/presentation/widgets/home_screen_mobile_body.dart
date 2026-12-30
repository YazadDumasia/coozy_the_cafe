import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/kitchen_management/kitchen_management.dart';
import 'package:coozy_the_cafe/packages/walk_in_waitlist/coozy_walk_in_waitlist.dart';

import '../pages/home/home_tab.dart';
import 'home_screen_popup_menu.dart';
import 'home_screen_tab_bar_view.dart';

class HomeScreenMobileBody extends StatelessWidget {
  final ScrollController? scrollController;
  final TabController tabController;
  final ValueNotifier<int>? currentTabIndex;

  const HomeScreenMobileBody({
    super.key,
    this.scrollController,
    required this.tabController,
    this.currentTabIndex,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: scrollController,
      slivers: <Widget>[
        SliverAppBar(
          shape: const RoundedRectangleBorder(),
          floating: true,
          pinned: true,
          title: Text(
            context.tr(
                  shared.LocaleKeys.homePageCoozyTheCafe,
                  track: shared.TrackConstants.homePageTrack,
                ) ??
                'Coozy the Cafe',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: <Widget>[
            if (currentTabIndex != null)
              ValueListenableBuilder<int>(
                valueListenable: currentTabIndex!,
                builder: (context, activeIndex, _) {
                  if (activeIndex == HomeTab.kitchen.index) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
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
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh),
                          tooltip:
                              context.tr(
                                shared.LocaleKeys.kitchenRefreshOrders,
                                track: shared.TrackConstants.orderPageTrack,
                              ) ??
                              'Refresh Orders',
                          onPressed: () =>
                              KitchenPageActions.refreshOrders(context),
                        ),
                      ],
                    );
                  }
                  if (activeIndex == HomeTab.waitlist.index) {
                    return const WalkInWaitlistAppBarActions();
                  }
                  if (activeIndex == HomeTab.waiter.index) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.groups_outlined),
                          tooltip:
                              context.tr(
                                shared.LocaleKeys.walkInWaitlistTooltip,
                                track: shared
                                    .TrackConstants
                                    .walkInWaitlistPageTrack,
                              ) ??
                              'Walk-In Waitlist',
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            tabController.animateTo(HomeTab.waitlist.index);
                          },
                        ),
                        const HomeScreenPopupMenu(),
                      ],
                    );
                  }
                  return const HomeScreenPopupMenu();
                },
              )
            else
              const HomeScreenPopupMenu(),
          ],
        ),
        SliverFillRemaining(
          child: HomeScreenTabBarView(tabController: tabController),
        ),
      ],
    );
  }
}
