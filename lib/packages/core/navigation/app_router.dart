import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../auth/presentation/navigation/auth_routes.dart';
import '../../home_page/presentation/navigation/home_routes.dart';
import '../../shared/coozy_shared.dart' as shared;
import '../../table_management/presentation/navigation/table_routes.dart';
import '../../menu_category/presentation/navigation/menu_category_routes.dart';
import '../../menu_subcategory/presentation/navigation/menu_subcategory_routes.dart';
import '../../menu_item/presentation/navigation/menu_item_routes.dart';
import '../../inventory/presentation/navigation/inventory_routes.dart';
import '../../purchase/presentation/navigation/purchase_routes.dart';
import '../../customer/presentation/navigation/customer_routes.dart';
import '../../recipes/presentation/navigation/recipes_routes.dart';
import '../../reservation/presentation/navigation/reservation_routes.dart';
import '../../rbac_management/coozy_rbac_management.dart';
import '../../staff_management/presentation/navigation/staff_routes.dart';
import '../../settings/presentation/navigation/settings_routes.dart';
import '../../waiter_order_placement/presentation/navigation/waiter_order_placement_routes.dart';
import '../../kitchen_management/presentation/navigation/kitchen_routes.dart';
import '../../checkout/presentation/navigation/checkout_routes.dart';
import '../../order_management/presentation/navigation/order_management_routes.dart';
import '../../invoice_management/presentation/navigation/invoice_management_routes.dart';
import '../../expenditure/presentation/navigation/expenditure_routes.dart';
import '../../reports/presentation/navigation/reports_routes.dart';
import '../../business_profile/presentation/navigation/business_profile_routes.dart';
import '../../combo_engine/presentation/navigation/combo_engine_routes.dart';
import '../../inventory_intelligence/presentation/navigation/inventory_intelligence_routes.dart';
import '../../waste_and_shelf/presentation/navigation/waste_and_shelf_routes.dart';
import '../../sold_out_board/presentation/navigation/sold_out_board_routes.dart';
import '../../walk_in_waitlist/presentation/navigation/walk_in_waitlist_routes.dart';
import '../../void_refund_log/presentation/navigation/void_refund_log_routes.dart';
import '../../activity_tracking/coozy_activity_tracking.dart';
import '../../../packages/ai_assistant/coozy_ai_assistant.dart';
import '../../auth/data/datasources/auth_local_data_source.dart';
import '../di/injection_container.dart';
import 'app_routes.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = shared.navigatorKey;

class AppWebTitleObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (route is PageRoute<dynamic>) {
      _updateTitle(route);
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute is PageRoute<dynamic>) {
      _updateTitle(newRoute);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (previousRoute is PageRoute<dynamic>) {
      _updateTitle(previousRoute);
    }
  }

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    super.didChangeTop(topRoute, previousTopRoute);
    if (topRoute is PageRoute<dynamic>) {
      _updateTitle(topRoute);
    }
  }

  void _updateTitle(Route<dynamic> route) {
    final routeName = route.settings.name;
    final title = AppRouteName.getTitleForRouteName(routeName);
    SystemChrome.setApplicationSwitcherDescription(
      ApplicationSwitcherDescription(label: title, primaryColor: 0xFF000000),
    );
  }
}

class AppRouter {
  static const Set<String> _publicRoutes = <String>{
    AppRoutePath.splashRoute,
    AppRoutePath.loginRoute,
    AppRoutePath.registrationRoute,
    AppRoutePath.loginViaPhoneNumberRoute,
    AppRoutePath.forgotPasswordRoute,
    AppRoutePath.resetPasswordRoute,
    AppRoutePath.otpVerificationRoute,
    AppRoutePath.licenseRoute,
  };

  /// Enforces authentication across protected routes on deep links and Web URLs.
  static String? evaluateRedirect({
    required String matchedLocation,
    required bool isLoggedIn,
    bool isWebPlatform = kIsWeb,
    bool isHardwareSupported = true,
    String? userRole,
    bool isSuperUser = false,
  }) {
    if (!isLoggedIn) {
      if (_publicRoutes.contains(matchedLocation)) return null;
      return AppRoutePath.loginRoute;
    }
    if (matchedLocation == AppRoutePath.aiAssistantScreenRoute) {
      if (isWebPlatform ||
          !isHardwareSupported ||
          !AiAccessPolicy.isPrivilegedRole(
            userRole: userRole,
            isSuperUser: isSuperUser,
          )) {
        return AppRoutePath.homeRoute;
      }
    }
    return null;
  }

  static final GoRouter router = GoRouter(
    initialLocation: AppRoutePath.splashRoute,
    navigatorKey: _rootNavigatorKey,
    debugLogDiagnostics: kDebugMode,
    observers: [AppWebTitleObserver()],
    redirect: (context, state) {
      final authLocal = sl.isRegistered<AuthLocalDataSource>()
          ? sl<AuthLocalDataSource>()
          : null;
      final capDataSource = sl.isRegistered<AiDeviceCapabilityDataSource>()
          ? sl<AiDeviceCapabilityDataSource>()
          : null;
      final capability = capDataSource?.cachedCapability;
      final isHardwareSupported = capDataSource == null
          ? true
          : (capability != null &&
                capability.isSupportedPlatform &&
                !capability.isWeb);
      return evaluateRedirect(
        matchedLocation: state.matchedLocation,
        isLoggedIn: shared.LocalManager.instance.isLoggedIn,
        isWebPlatform: kIsWeb,
        isHardwareSupported: isHardwareSupported,
        userRole: authLocal?.getUserRole(),
        isSuperUser: authLocal?.getSuperUserFlag() ?? false,
      );
    },
    routes: [
      ...AuthRoutes.routes,
      ...HomeRoutes.routes,
      ...TableRoutes.routes,
      ...MenuCategoryRoutes.routes,
      ...MenuSubCategoryRoutes.routes,
      ...MenuItemRoutes.routes,
      ...InventoryRoutes.routes,
      ...PurchaseRoutes.routes,
      ...CustomerRoutes.routes,
      ...RecipesRoutes.routes,
      ...ReservationRoutes.routes,
      ...RbacRoutes.routes,
      ...StaffRoutes.routes,
      ...SettingsRoutes.routes,
      ...WaiterOrderPlacementRoutes.routes,
      ...KitchenRoutes.routes,
      ...CheckoutRoutes.routes,
      ...OrderManagementRoutes.routes,
      ...InvoiceManagementRoutes.routes,
      ...ExpenditureRoutes.routes,
      ...ReportsRoutes.routes,
      ...BusinessProfileRoutes.routes,
      ...ComboEngineRoutes.routes,
      ...InventoryIntelligenceRoutes.routes,
      ...WasteAndShelfRoutes.routes,
      ...SoldOutBoardRoutes.routes,
      ...WalkInWaitlistRoutes.routes,
      ...VoidRefundLogRoutes.routes,
      ...ActivityTrackingRoutes.routes,
      ...AiAssistantRoutes.routes,
    ],

    errorBuilder: (context, state) => Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          context.tr(
                shared.LocaleKeys.commonPageNotFound,
                track: shared.TrackConstants.commonTrack,
              ) ??
              'Page Not Found',
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('No route defined for ${state.uri.path}'),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => router.go(AppRoutePath.splashRoute),
              child: Text('Go to Splash'),
            ),
          ],
        ),
      ),
    ),
  );
}
