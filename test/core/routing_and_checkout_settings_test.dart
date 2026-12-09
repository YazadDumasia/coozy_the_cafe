import 'package:coozy_the_cafe/packages/checkout/presentation/navigation/checkout_routes.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/waste_and_shelf/coozy_waste_and_shelf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Web URL Path Builders & Header Titles', () {
    test('builds clean kebab-case / RESTful URLs across checkout, inventory, menu, and recipes', () {
      expect(AppRoutePath.loginViaPhoneNumberRoute, '/login-via-phone');
      expect(AppRoutePath.checkoutRoute(42), '/checkout/42');
      expect(AppRoutePath.checkoutRoute('99'), '/checkout/99');
      expect(AppRoutePath.wasteAndShelfCountRoute(), '/waste-shelf-count');
      expect(
        AppRoutePath.wasteAndShelfCountRoute(initialTabIndex: 1),
        '/waste-shelf-count?tab=shelf',
      );
      expect(
        AppRoutePath.wasteAndShelfCountRoute(
          initialTabIndex: 0,
          initialInventoryId: 7,
        ),
        '/waste-shelf-count?tab=waste&itemId=7',
      );
      expect(
        AppRoutePath.updateInventoryRoute(15),
        '/inventory/inventory-update/15',
      );
      expect(
        AppRoutePath.updateMenuItemRoute(24),
        '/menu-items/menu-item-update?id=24',
      );
      expect(
        AppRoutePath.updateMenuCategoryRoute(3),
        '/menu-categories/menu-category-update?id=3',
      );
      expect(
        AppRoutePath.recipesInfoRoute(18, index: 2),
        '/recipes/recipe-info?id=18&index=2',
      );
      expect(
        AppRoutePath.recipesEditRoute(id: 18),
        '/recipes/recipe-edit?id=18',
      );
      expect(
        AppRoutePath.invoiceDetailRoute(50, fromCheckout: true),
        '/invoices/info/50?fromCheckout=true',
      );
    });

    test(
      'formats branded browser tab header titles cleanly and falls back safely',
      () {
        expect(
          AppRouteName.getTitleForRouteName(AppRouteName.home),
          'Home | Coozy The Cafe',
        );
        expect(
          AppRouteName.getTitleForRouteName(AppRouteName.checkout),
          'Checkout | Coozy The Cafe',
        );
        expect(
          AppRouteName.getTitleForRouteName(AppRouteName.checkoutOrder),
          'Checkout | Coozy The Cafe',
        );
        expect(
          AppRouteName.getTitleForRouteName(AppRouteName.wasteAndShelfCount),
          'Waste & Shelf Count | Coozy The Cafe',
        );
        expect(
          AppRouteName.getTitleForRouteName(AppRouteName.menuItemPicker),
          'Menu Picker | Coozy The Cafe',
        );
        expect(
          AppRouteName.getTitleForRouteName(AppRouteName.tableQrScanner),
          'Scan Table QR | Coozy The Cafe',
        );
        expect(
          AppRouteName.getTitleForRouteName(AppRouteName.invoiceInfoEdit),
          'Edit Invoice | Coozy The Cafe',
        );
        expect(AppRouteName.getTitleForRouteName(null), 'Coozy The Cafe');
        expect(
          AppRouteName.getTitleForRouteName('unregistered-route'),
          'Coozy The Cafe',
        );
      },
    );
  });

  group('Route Argument Resolvers', () {
    test('CheckoutRoutes.resolveOrderId prioritizes path param, then extra, then query param', () {
      expect(
        CheckoutRoutes.resolveOrderId(
          pathOrderId: '101',
          extra: '202',
          queryOrderId: '303',
        ),
        '101',
      );
      expect(CheckoutRoutes.resolveOrderId(extra: '202'), '202');
      expect(CheckoutRoutes.resolveOrderId(extra: 205), '205');
      expect(CheckoutRoutes.resolveOrderId(extra: {'orderId': 208}), '208');
      expect(CheckoutRoutes.resolveOrderId(queryOrderId: '303'), '303');
      expect(CheckoutRoutes.resolveOrderId(), '');
    });

    test('WasteAndShelfRoutes resolvers handle query params and extra fallback safely', () {
      expect(WasteAndShelfRoutes.resolveTabIndex(queryTab: 'shelf'), 1);
      expect(WasteAndShelfRoutes.resolveTabIndex(queryTab: 'shelf-count'), 1);
      expect(WasteAndShelfRoutes.resolveTabIndex(queryTab: '1'), 1);
      expect(WasteAndShelfRoutes.resolveTabIndex(queryTab: 'waste'), 0);
      expect(WasteAndShelfRoutes.resolveTabIndex(queryTab: '0'), 0);
      expect(
        WasteAndShelfRoutes.resolveTabIndex(
          args: const WasteAndShelfCountArgs(initialTabIndex: 1),
        ),
        1,
      );
      expect(
        WasteAndShelfRoutes.resolveTabIndex(
          args: const WasteAndShelfCountArgs(initialTabIndex: 99),
        ),
        1,
      );

      expect(WasteAndShelfRoutes.resolveInventoryId(queryItemId: '44'), 44);
      expect(
        WasteAndShelfRoutes.resolveInventoryId(
          args: const WasteAndShelfCountArgs(initialInventoryId: 19),
        ),
        19,
      );
      expect(
        WasteAndShelfRoutes.resolveInventoryId(queryItemId: 'abc'),
        isNull,
      );
    });
  });

  group('Settings Checkout Feature Flags', () {
    test(
      'defaults enabled to true and persists per-flag toggle cleanly',
      () async {
        SharedPreferences.setMockInitialValues({});
        await shared.LocalManager.preferencesInit();

        expect(
          shared.LocalManager.instance.getBoolValue(
            key: shared.PreferencesKeys.enableCheckoutTip,
            defaultValue: true,
          ),
          isTrue,
        );
        expect(
          shared.LocalManager.instance.getBoolValue(
            key: shared.PreferencesKeys.enableMultiTenderPayment,
            defaultValue: true,
          ),
          isTrue,
        );
        expect(
          shared.LocalManager.instance.getBoolValue(
            key: shared.PreferencesKeys.enableSplitBill,
            defaultValue: true,
          ),
          isTrue,
        );

        await shared.LocalManager.instance.setBoolValue(
          key: shared.PreferencesKeys.enableCheckoutTip,
          value: false,
        );
        await shared.LocalManager.instance.setBoolValue(
          key: shared.PreferencesKeys.enableSplitBill,
          value: false,
        );

        expect(
          shared.LocalManager.instance.getBoolValue(
            key: shared.PreferencesKeys.enableCheckoutTip,
            defaultValue: true,
          ),
          isFalse,
        );
        expect(
          shared.LocalManager.instance.getBoolValue(
            key: shared.PreferencesKeys.enableMultiTenderPayment,
            defaultValue: true,
          ),
          isTrue,
        );
        expect(
          shared.LocalManager.instance.getBoolValue(
            key: shared.PreferencesKeys.enableSplitBill,
            defaultValue: true,
          ),
          isFalse,
        );
      },
    );
  });
}
