import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/walk_in_waitlist/coozy_walk_in_waitlist.dart';

class HomeScreenBottomNavBar extends StatelessWidget {
  final TabController tabController;
  final int currentTabIndex;

  const HomeScreenBottomNavBar({
    super.key,
    required this.tabController,
    required this.currentTabIndex,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentTabIndex,
      onTap: (index) {
        if (index != currentTabIndex) {
          HapticFeedback.selectionClick();
          tabController.animateTo(index);
        }
      },
      items: [
        BottomNavigationBarItem(
          icon: const Icon(Icons.today),
          label:
              context.tr(
                shared.LocaleKeys.homeTabToday,
                track: shared.TrackConstants.commonTrack,
              ) ??
              'Today',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.person),
          label:
              context.tr(
                shared.LocaleKeys.homeTabWaiter,
                track: shared.TrackConstants.commonTrack,
              ) ??
              'Waiter',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.kitchen),
          label:
              context.tr(
                shared.LocaleKeys.homeTabKitchen,
                track: shared.TrackConstants.commonTrack,
              ) ??
              'Kitchen',
        ),
        BottomNavigationBarItem(
          icon: _buildWaitlistNavIcon(context, active: false),
          activeIcon: _buildWaitlistNavIcon(context, active: true),
          label:
              context.tr(
                shared.LocaleKeys.homeTabWaitlist,
                track: shared.TrackConstants.homePageTrack,
              ) ??
              'Waitlist',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.more_horiz),
          label:
              context.tr(
                shared.LocaleKeys.homeTabMore,
                track: shared.TrackConstants.commonTrack,
              ) ??
              'More',
        ),
      ],
    );
  }

  Widget _buildWaitlistNavIcon(BuildContext context, {required bool active}) {
    final baseIcon = Icon(active ? Icons.groups : Icons.groups_outlined);
    return BlocBuilder<WalkInWaitlistCubit, WalkInWaitlistState>(
      builder: (context, state) {
        if (state is! WalkInWaitlistLoaded) {
          return baseIcon;
        }
        final count = state.waitingEntries.length;
        if (count <= 0) {
          return baseIcon;
        }
        final colorScheme = Theme.of(context).colorScheme;
        final isUrgent = state.hasLongWaitAt(DateTime.now());
        final badgeBg = isUrgent ? colorScheme.error : colorScheme.primary;
        final badgeFg = isUrgent ? colorScheme.onError : colorScheme.onPrimary;
        final labelText = count > 99 ? '99+' : '$count';

        return Badge(
          backgroundColor: badgeBg,
          textColor: badgeFg,
          label: Text(
            labelText,
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          child: baseIcon,
        );
      },
    );
  }
}
