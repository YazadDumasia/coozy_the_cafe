import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/waiter_order_placement/waiter_order_placement.dart';
import 'package:coozy_the_cafe/packages/kitchen_management/kitchen_management.dart';
import 'package:coozy_the_cafe/packages/walk_in_waitlist/coozy_walk_in_waitlist.dart';

import '../pages/home/home_tab.dart';

class HomeScreenTabBarView extends StatelessWidget {
  final TabController tabController;

  const HomeScreenTabBarView({super.key, required this.tabController});

  Widget buildPageTransitionSwitcher({Widget? screen, int? currentIndex}) {
    return PageTransitionSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, primaryAnimation, secondaryAnimation) =>
          FadeThroughTransition(
            animation: primaryAnimation,
            secondaryAnimation: secondaryAnimation,
            child: child,
          ),
      child: screen ?? Container(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      controller: tabController,
      children: <Widget>[
        buildPageTransitionSwitcher(
          screen: Center(
            child: Text(
              context.tr(
                    shared.LocaleKeys.homeTabToday,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'Today',
            ),
          ),
          currentIndex: HomeTab.today.index,
        ),
        buildPageTransitionSwitcher(
          screen: const WaiterOrderPlacementScreen(),
          currentIndex: HomeTab.waiter.index,
        ),
        buildPageTransitionSwitcher(
          screen: const KitchenPage(),
          currentIndex: HomeTab.kitchen.index,
        ),
        buildPageTransitionSwitcher(
          screen: const WalkInWaitlistPage(),
          currentIndex: HomeTab.waitlist.index,
        ),
        buildPageTransitionSwitcher(
          screen: Center(
            child: Text(
              context.tr(
                    shared.LocaleKeys.homeTabMore,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'More',
            ),
          ),
          currentIndex: HomeTab.more.index,
        ),
      ],
    );
  }
}
