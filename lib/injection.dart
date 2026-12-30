import 'package:shared_preferences/shared_preferences.dart';
import 'package:coozy_the_cafe/packages/auth/coozy_auth.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import 'package:coozy_the_cafe/packages/home_page/home_injection.dart';

import 'package:coozy_the_cafe/packages/table_management/table_injection.dart';
import 'package:coozy_the_cafe/packages/menu_category/menu_category_injection.dart';
import 'package:coozy_the_cafe/packages/menu_subcategory/menu_subcategory_injection.dart';
import 'package:coozy_the_cafe/packages/menu_item/menu_item_injection.dart';
import 'package:coozy_the_cafe/packages/inventory/inventory_injection.dart';
import 'package:coozy_the_cafe/packages/purchase/purchase_injection.dart';
import 'package:coozy_the_cafe/packages/customer/customer_injection.dart';
import 'package:coozy_the_cafe/packages/recipes/recipes_injection.dart';
import 'package:coozy_the_cafe/packages/reservation/reservation_injection.dart';
import 'package:coozy_the_cafe/packages/staff_management/staff_management_injection.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/settings/coozy_settings.dart';
import 'package:coozy_the_cafe/packages/business_profile/business_profile_injection.dart';
import 'package:coozy_the_cafe/packages/waiter_order_placement/waiter_order_placement.dart';
import 'package:coozy_the_cafe/packages/kitchen_management/kitchen_management.dart';
import 'package:coozy_the_cafe/packages/checkout/checkout.dart';
import 'package:coozy_the_cafe/packages/order_management/order_management.dart';
import 'package:coozy_the_cafe/packages/invoice_management/invoice_management.dart';
import 'package:coozy_the_cafe/packages/expenditure/expenditure.dart';
import 'package:coozy_the_cafe/packages/reports/reports.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';
import 'package:coozy_the_cafe/packages/combo_engine/coozy_combo_engine.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/inventory_intelligence_injection.dart';
import 'package:coozy_the_cafe/packages/waste_and_shelf/coozy_waste_and_shelf.dart';
import 'package:coozy_the_cafe/packages/sold_out_board/coozy_sold_out_board.dart';
import 'package:coozy_the_cafe/packages/walk_in_waitlist/coozy_walk_in_waitlist.dart';
import 'package:coozy_the_cafe/packages/rbac_management/coozy_rbac_management.dart';
import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:coozy_the_cafe/packages/void_refund_log/coozy_void_refund_log.dart';
import 'package:coozy_the_cafe/packages/ai_assistant/coozy_ai_assistant.dart';

Future<void> initDI() async {
  // Shared Preferences Registration
  if (!sl.isRegistered<SharedPreferences>()) {
    final sharedPreferences = await SharedPreferences.getInstance();
    sl.registerSingleton<SharedPreferences>(sharedPreferences);
  }

  // Runtime Backend / MCP Connection Service (zero hardcoding)
  if (!sl.isRegistered<BackendConnectionService>()) {
    final backendConnectionService = BackendConnectionService(
      sharedPreferences: sl<SharedPreferences>(),
    );
    await backendConnectionService.initialize();
    sl.registerSingleton<BackendConnectionService>(backendConnectionService);
  }

  // Auth Package Dependencies
  registerAuthDependencies(sl);

  // Home Package Dependencies
  registerHomeDependencies(sl);

  // Table Info Package Dependencies
  registerTableDependencies(sl);

  // Menu Category Package Dependencies
  registerMenuCategoryDependencies(sl);

  // Menu Subcategory Package Dependencies
  registerMenuSubcategoryDependencies(sl);

  // Menu Item Package Dependencies
  registerMenuItemDependencies(sl);

  // Inventory Package Dependencies
  registerInventoryDependencies(sl);
  registerPurchaseDependencies(sl);
  registerCustomerDependencies(sl);
  registerRecipesDependencies(sl);

  // Reservation Package Dependencies
  registerReservationDependencies(sl);

  // Staff Management Package Dependencies
  registerStaffManagementDependencies(sl);

  // Settings Package Dependencies
  registerSettingsDependencies(sl);

  // Business Profile Package Dependencies
  registerBusinessProfileDependencies(sl);

  // Waiter Order Placement Dependencies
  registerWaiterOrderPlacementDependencies(sl);

  // Kitchen Management Dependencies
  registerKitchenManagementDependencies(sl);

  // Checkout Package Dependencies
  registerCheckoutDependencies(sl);

  // Order Management Package Dependencies
  registerOrderManagementDependencies(sl);

  // Invoice Management Package Dependencies
  registerInvoiceManagementDependencies(sl);

  // Expenditure Package Dependencies
  registerExpenditureDependencies(sl);

  // Reports Package Dependencies
  registerReportsDependencies(sl);

  // Combo Engine Package Dependencies
  registerComboEngineDependencies(sl);

  // Inventory Intelligence Package Dependencies
  initInventoryIntelligenceDependencies();

  // Waste & Shelf Count Package Dependencies
  registerWasteAndShelfDependencies(sl);

  // Sold Out Board Package Dependencies
  registerSoldOutBoardDependencies(sl);

  // Walk-In Waitlist Package Dependencies
  registerWalkInWaitlistDependencies(sl);

  // Void & Refund Log Package Dependencies
  registerVoidRefundLogDependencies(sl);

  // RBAC User & Permission Management Package Dependencies
  registerRbacManagementDependencies(sl);

  // Activity Tracking Audit & Timeline Dependencies
  registerActivityTrackingDependencies(sl);

  // Synchronise Package Dependencies (before AI Assistant so MCP sync bridge can resolve them)
  await initSynchroniseInjection();

  // AI Assistant Package Dependencies
  registerAiAssistantDependencies(sl);
  await warmUpAiCapabilityCache(sl);

  // Initialize Local Wi-Fi Peer-to-Peer Sync Service with Database
  if (sl.isRegistered<CoozyDatabase>()) {
    sl<LocalP2pSyncService>().initialize(database: sl<CoozyDatabase>());
  }
}
