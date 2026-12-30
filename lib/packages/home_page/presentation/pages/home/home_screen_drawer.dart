import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../ai_assistant/coozy_ai_assistant.dart';
import '../../../../auth/data/datasources/auth_local_data_source.dart';
import '../../../../core/coozy_core.dart' as core;

import '../../../../shared/coozy_shared.dart' as shared;

import 'package:package_info_plus/package_info_plus.dart';

import 'home_screen_drawer_actions.dart';

class HomeScreenDrawer extends StatefulWidget {
  const HomeScreenDrawer({super.key});

  @override
  State<HomeScreenDrawer> createState() => _HomeScreenDrawerState();
}

class _HomeScreenDrawerState extends State<HomeScreenDrawer> {
  late final ScrollController _scrollController;
  final ValueNotifier<bool> _aiAssistantVisibleNotifier = ValueNotifier<bool>(
    false,
  );
  final ValueNotifier<bool> _canManageRbacNotifier = ValueNotifier<bool>(true);
  final ValueNotifier<PackageInfo> _packageInfoNotifier = ValueNotifier(
    PackageInfo(
      appName: 'Unknown',
      packageName: 'Unknown',
      version: 'Unknown',
      buildNumber: 'Unknown',
      buildSignature: 'Unknown',
      installerStore: 'Unknown',
    ),
  );

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    HomeScreenDrawerActions.initPackageInfo().then((info) {
      if (mounted) {
        _packageInfoNotifier.value = info;
      }
    });
    _resolveAiAssistantVisibility();
    _resolveRbacVisibility();
  }

  void _resolveRbacVisibility() {
    if (!core.sl.isRegistered<AuthLocalDataSource>()) {
      _canManageRbacNotifier.value = true;
      return;
    }
    final authLocal = core.sl<AuthLocalDataSource>();
    final isSuperUser = authLocal.getSuperUserFlag();
    final role = (authLocal.getUserRole() ?? '').trim().toLowerCase();
    _canManageRbacNotifier.value =
        isSuperUser ||
        role.isEmpty ||
        const {'superuser', 'owner', 'admin', 'manager'}.contains(role);
  }

  Future<void> _resolveAiAssistantVisibility() async {
    if (kIsWeb) return;
    if (!core.sl.isRegistered<AuthLocalDataSource>() ||
        !core.sl.isRegistered<DetectAiDeviceCapabilityUseCase>()) {
      return;
    }
    final authLocal = core.sl<AuthLocalDataSource>();
    final userRole = authLocal.getUserRole();
    final isSuperUser = authLocal.getSuperUserFlag();
    if (!AiAccessPolicy.isPrivilegedRole(
      userRole: userRole,
      isSuperUser: isSuperUser,
    )) {
      return;
    }
    final res = await core.sl<DetectAiDeviceCapabilityUseCase>()();
    res.fold((_) {}, (cap) {
      if (mounted &&
          AiAccessPolicy.canAccess(
            capability: cap,
            userRole: userRole,
            isSuperUser: isSuperUser,
          )) {
        _aiAssistantVisibleNotifier.value = true;
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _aiAssistantVisibleNotifier.dispose();
    _canManageRbacNotifier.dispose();
    _packageInfoNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentLocation = GoRouterState.of(context).matchedLocation;
    final theme = Theme.of(context);

    return Drawer(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.max,
        children: <Widget>[
          DrawerHeader(
            decoration: BoxDecoration(color: theme.colorScheme.primary),
            child: Center(
              child: Text(
                shared.AppConfig.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            child: PrimaryScrollController(
              controller: _scrollController,
              child: Scrollbar(
                controller: _scrollController,
                interactive: true,
                child: ListView(
                  primary: true,
                  addAutomaticKeepAlives: false,
                  addRepaintBoundaries: true,
                  key: const PageStorageKey<String>('drawer_list_scroll_key'),
                  physics: const ClampingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: EdgeInsets.zero,
                  children: <Widget>[
                    _buildDrawerItem(
                      context,
                      icon: Icons.home,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerHomeLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Home',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.homeRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.homeRoute,
                        isGo: true,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.table_restaurant,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerTableInfoLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Table Info',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.tableInfoScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.tableInfoScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.groups_outlined,
                      title:
                          context.tr(
                            shared.LocaleKeys.walkInWaitlistDrawerLabel,
                            track:
                                shared.TrackConstants.walkInWaitlistPageTrack,
                          ) ??
                          'Walk-In Waitlist',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.walkInWaitlistScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.walkInWaitlistScreenRoute,
                      ),
                    ),

                    _buildDrawerItem(
                      context,
                      icon: Icons.category,

                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerCategoriesLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Menu Categories',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.menuCategoryFullListRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.menuCategoryFullListRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.category,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerMenuSubCategoryLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Menu Sub-Categories',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.menuSubCategoryFullListRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.menuSubCategoryFullListRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.restaurant_menu,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerMenuItemLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Menu Items',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.menuItemFullListScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.menuItemFullListScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.block,
                      title:
                          context.tr(
                            shared.LocaleKeys.soldOutBoardDrawerLabel,
                            track: shared.TrackConstants.soldOutBoardPageTrack,
                          ) ??
                          'Sold Out Today',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.soldOutBoardScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.soldOutBoardScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.fastfood_rounded,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerCombosLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Menu Item Combos',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.combosScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.combosScreenRoute,
                      ),
                    ),

                    _buildDrawerItem(
                      context,
                      icon: Icons.inventory_2_outlined,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerInventoryLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Inventory',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.inventoryListScreenRoute,
                        exact: true,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.inventoryListScreenRoute,
                        exact: true,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.fact_check_outlined,
                      title:
                          context.tr(
                            shared.LocaleKeys.inventoryListWasteCountTooltip,
                            track: shared.TrackConstants.inventoryPageTrack,
                          ) ??
                          'Food Waste & Shelf Count',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.wasteAndShelfCountRoute(),
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.wasteAndShelfCountRoute(),
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.shopping_cart_checkout,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerPurchasesLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Purchases',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.purchaseListScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.purchaseListScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.notification_important_outlined,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerStockAlertsLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Stock Deficit & Reorder',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.stockAlertsScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.stockAlertsScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.kitchen_outlined,
                      title:
                          context.tr(
                            shared
                                .LocaleKeys
                                .homeDrawerKitchenDisplaySystemLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          context.tr(
                            shared.LocaleKeys.kitchenDisplaySystem,
                            track: shared.TrackConstants.orderPageTrack,
                          ) ??
                          'Kitchen Display System',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.kitchenScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.kitchenScreenRoute,
                      ),
                    ),

                    _buildDrawerItem(
                      context,
                      icon: Icons.calendar_today,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerReservationsLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Reservations',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.reservationListScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.reservationListScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.receipt_long,
                      title:
                          context.tr(
                            shared.LocaleKeys.orderManagementOrderListTitle,
                            track:
                                shared.TrackConstants.orderManagementPageTrack,
                          ) ??
                          context.tr(
                            shared.LocaleKeys.homeDrawerOrderListLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Order List',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.orderListScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.orderListScreenRoute,
                      ),
                    ),

                    _buildDrawerItem(
                      context,
                      icon: Icons.sort,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerInvoicesLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Invoices',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.invoiceListScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.invoiceListScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.history_edu_outlined,
                      title:
                          context.tr(
                            shared.LocaleKeys.voidRefundLogDrawerLabel,
                            track: shared.TrackConstants.voidRefundLogPageTrack,
                          ) ??
                          'Void & Refund Log',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.voidRefundLogScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.voidRefundLogScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.analytics_outlined,
                      title:
                          context.tr(
                            shared
                                .LocaleKeys
                                .homeDrawerReportsAndAnalyticsLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Reports & Analytics',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.reportScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.reportScreenRoute,
                      ),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: _aiAssistantVisibleNotifier,
                      builder: (context, isVisible, _) {
                        if (!isVisible) return const SizedBox.shrink();
                        return _buildDrawerItem(
                          context,
                          icon: Icons.forum_outlined,
                          title:
                              context.tr(
                                shared.LocaleKeys.homeDrawerAiAssistantLabel,
                                track: shared.TrackConstants.homePageTrack,
                              ) ??
                              'AI Assistant',
                          isSelected: _isRouteActive(
                            currentLocation,
                            core.AppRoutePath.aiAssistantScreenRoute,
                          ),
                          onTap: () => _navigateToRoute(
                            context,
                            currentLocation,
                            core.AppRoutePath.aiAssistantScreenRoute,
                          ),
                        );
                      },
                    ),

                    // _buildDrawerItem(
                    //   context,
                    //   icon: Icons.menu_book,
                    //   title:
                    //       context.tr(
                    //         shared.LocaleKeys.homeDrawerSalesLabel,
                    //         track: shared.TrackConstants.homePageTrack,
                    //       ) ??
                    //       'Sales',
                    //   isSelected: _isRouteActive(currentLocation, '/sales'),
                    //   onTap: () => HomeScreenDrawerActions.showComingSoon(
                    //     context,
                    //     'Sales Screen Coming Soon!',
                    //   ),
                    // ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.menu_book,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerRecipesLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Recipes',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.recipesListScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.recipesListScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.account_balance_wallet_outlined,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerExpenditureLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Expenditure',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.expenditureListScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.expenditureListScreenRoute,
                      ),
                    ),

                    _buildDrawerItem(
                      context,
                      icon: Icons.people,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerStaffLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Staff',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.staffManagementScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.staffManagementScreenRoute,
                      ),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: _canManageRbacNotifier,
                      builder: (context, canManageRbac, _) {
                        if (!canManageRbac) return const SizedBox.shrink();
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildDrawerItem(
                              context,
                              icon: Icons.admin_panel_settings_outlined,
                              title: 'Users & Access',
                              isSelected: _isRouteActive(
                                currentLocation,
                                core.AppRoutePath.rbacManagementScreenRoute,
                              ),
                              onTap: () => _navigateToRoute(
                                context,
                                currentLocation,
                                core.AppRoutePath.rbacManagementScreenRoute,
                              ),
                            ),
                            _buildDrawerItem(
                              context,
                              icon: Icons.history_rounded,
                              title:
                                  context.tr(
                                    shared
                                        .LocaleKeys
                                        .activityTrackingDrawerLabel,
                                    track: shared
                                        .TrackConstants
                                        .activityTrackingPageTrack,
                                  ) ??
                                  'Activity Timeline',
                              isSelected: _isRouteActive(
                                currentLocation,
                                core.AppRoutePath.activityTimelineScreenRoute,
                              ),
                              onTap: () => _navigateToRoute(
                                context,
                                currentLocation,
                                core.AppRoutePath.activityTimelineScreenRoute,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.person_outline,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerCustomersLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Customers',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.customerListScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.customerListScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.settings,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerSettingsLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'Settings',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.settingsScreenRoute,
                        exact: true,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.settingsScreenRoute,
                        exact: true,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.code_rounded,
                      title:
                          context.tr(
                            shared.LocaleKeys.settingsDeveloperTitle,
                            track: shared.TrackConstants.settingTrack,
                          ) ??
                          'Developer & Contributors',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.developerScreenRoute,
                      ),
                      onTap: () => _navigateToRoute(
                        context,
                        currentLocation,
                        core.AppRoutePath.developerScreenRoute,
                      ),
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.workspace_premium,
                      title:
                          context.tr(
                            shared.LocaleKeys.homeDrawerLicenseLabel,
                            track: shared.TrackConstants.homePageTrack,
                          ) ??
                          'License',
                      isSelected: _isRouteActive(
                        currentLocation,
                        core.AppRoutePath.licenseRoute,
                      ),
                      onTap: () =>
                          HomeScreenDrawerActions.onLicenseTap(context),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Divider(
            color: Theme.of(context).dividerColor,
            thickness: 1,
            height: 1,
          ),
          ValueListenableBuilder<PackageInfo>(
                valueListenable: _packageInfoNotifier,
                builder: (context, packageInfo, _) {
                  return Text(
                    context.tr(
                          shared.LocaleKeys.homeDrawerVersionLabel,
                          params: {'version': packageInfo.version},
                          track: shared.TrackConstants.homePageTrack,
                        ) ??
                        'Version ${packageInfo.version}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  );
                },
              )
              .inExpandedRow(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
              )
              .paddingSymmetric(vertical: 15),
        ],
      ),
    );
  }

  void _navigateToRoute(
    BuildContext context,
    String currentLocation,
    String targetRoute, {
    bool isGo = false,
    bool exact = false,
  }) {
    final isAlreadyActive = _isRouteActive(
      currentLocation,
      targetRoute,
      exact: exact,
    );
    final router = GoRouter.of(context);
    Navigator.pop(context);
    if (!isAlreadyActive) {
      if (isGo) {
        router.go(targetRoute);
      } else {
        router.push(targetRoute);
      }
    }
  }

  Widget _buildDrawerItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      selected: isSelected,
      selectedTileColor: theme.colorScheme.primaryContainer.withValues(
        alpha: 0.25,
      ),
      leading: Icon(icon, color: isSelected ? theme.colorScheme.primary : null),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(
          decoration: TextDecoration.none,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? theme.colorScheme.primary : null,
        ),
      ),
      onTap: onTap,
    );
  }

  bool _isRouteActive(
    String currentLocation,
    String targetRoute, {
    bool exact = false,
  }) {
    final currentPath = Uri.parse(currentLocation).path;
    final targetPath = Uri.parse(targetRoute).path;
    if (exact || targetPath == core.AppRoutePath.homeRoute) {
      return currentPath == targetPath;
    }
    return currentPath == targetPath || currentPath.startsWith('$targetPath/');
  }
}
