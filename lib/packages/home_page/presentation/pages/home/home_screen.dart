import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/coozy_core.dart';
import '../../../../kitchen_management/kitchen_management.dart';
import '../../../../shared/coozy_shared.dart' as shared;
import '../../../../walk_in_waitlist/coozy_walk_in_waitlist.dart';
import '../../cubit/today_invoices_cubit.dart';
import 'home_screen_drawer.dart';
import 'home_tab.dart';
import '../../widgets/home_screen_bottom_nav_bar.dart';
import '../../widgets/home_screen_mobile_body.dart';
import 'home_screen_actions.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  ScrollController? _scrollController;
  bool _isAppBarVisible = true;
  late TabController _tabController;
  final ValueNotifier<int> currentTabIndex = ValueNotifier<int>(
    HomeTab.waiter.index,
  );
  int _previousTabIndex = HomeTab.waiter.index;
  late final TodayInvoicesCubit _todayInvoicesCubit;

  DateTime? currentBackPressTime;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _todayInvoicesCubit = sl<TodayInvoicesCubit>();
    _scrollController = ScrollController();
    _tabController = TabController(
      length: HomeTab.values.length,
      vsync: this,
      initialIndex: HomeTab.waiter.index,
    );

    _tabController.addListener(_onTabChanged);
    _scrollController!.addListener(_scrollListener);
  }

  void _onTabChanged() {
    final nextIndex = _tabController.index;
    currentTabIndex.value = nextIndex;
    if (!_tabController.indexIsChanging) {
      if (nextIndex == HomeTab.today.index &&
          _previousTabIndex != HomeTab.today.index) {
        _todayInvoicesCubit.silentRefresh();
      }
      _previousTabIndex = nextIndex;
    }
  }

  void _scrollListener() {
    if (_scrollController!.position.userScrollDirection ==
        ScrollDirection.reverse) {
      if (_isAppBarVisible) {
        _isAppBarVisible = false;
      }
    } else if (_scrollController!.position.userScrollDirection ==
        ScrollDirection.forward) {
      if (!_isAppBarVisible) {
        _isAppBarVisible = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<KitchenBloc>(
          create: (_) => sl<KitchenBloc>()..add(const LoadKitchenOrdersEvent()),
        ),
        BlocProvider<WalkInWaitlistCubit>(
          create: (_) => sl<WalkInWaitlistCubit>()..startWatching(),
        ),
        BlocProvider<TodayInvoicesCubit>.value(value: _todayInvoicesCubit),
      ],
      child: SafeArea(
        bottom: false,
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (bool didPop, dynamic result) async {
            if (didPop) return;
            final bool shouldPop = await HomeScreenActions.handleBackPress(
              context,
              _scaffoldKey,
              _tabController,
              currentBackPressTime,
              (time) => currentBackPressTime = time,
            );
            if (shouldPop) {
              if (context.mounted) {
                if (kIsWeb) {
                  // Exit app might not make sense in a browser, but handling gracefully
                } else {
                  SystemNavigator.pop();
                }
              }
            }
          },
          child: Scaffold(
            key: _scaffoldKey,
            resizeToAvoidBottomInset: true,
            drawer: const HomeScreenDrawer(),
            bottomNavigationBar: ValueListenableBuilder<int>(
              valueListenable: currentTabIndex,
              builder: (context, tabIndex, child) {
                return HomeScreenBottomNavBar(
                  tabController: _tabController,
                  currentTabIndex: tabIndex,
                );
              },
            ),
            body: shared.ResponsiveLayout(
              mobile: HomeScreenMobileBody(
                scrollController: _scrollController,
                tabController: _tabController,
                currentTabIndex: currentTabIndex,
              ),
              tablet: HomeScreenMobileBody(
                scrollController: _scrollController,
                tabController: _tabController,
                currentTabIndex: currentTabIndex,
              ),
              desktop: HomeScreenMobileBody(
                scrollController: _scrollController,
                tabController: _tabController,
                currentTabIndex: currentTabIndex,
              ),
              // desktop: HomeScreenWebBody(
              //   tabController: _tabController,
              //   scrollController: _scrollController,
              // ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController?.removeListener(_scrollListener);
    _scrollController?.dispose();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    currentTabIndex.dispose();
    _todayInvoicesCubit.close();
    super.dispose();
  }
}
