import 'dart:convert';

import 'package:coozy_the_cafe/packages/checkout/checkout.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/customer/customer_injection.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CoozyDatabase db;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await shared.LocalManager.preferencesInit();
  });

  setUp(() async {
    await sl.reset();
    db = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
    sl.registerSingleton<CoozyDatabase>(db);
    registerCustomerDependencies(sl);
    registerCheckoutDependencies(sl);
  });

  tearDown(() async {
    await db.close();
    await sl.reset();
  });

  Future<({int orderId, int customerId, List<int> menuItemIds})> seedOrder({
    List<({String name, int qty, double price})> items = const [
      (name: 'Cappuccino', qty: 2, price: 200.0),
      (name: 'Sandwich', qty: 1, price: 300.0),
      (name: 'Brownie', qty: 1, price: 300.0),
    ],
    bool withDefaultTax = false,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final customerId = await db
        .into(db.customersTable)
        .insert(
          CustomersTableCompanion.insert(
            name: const Value('Alice'),
            phoneNumber: const Value('9999988888'),
            isoCode: const Value('IN'),
            createdDate: Value(nowIso),
          ),
        );

    if (withDefaultTax) {
      await db
          .into(db.taxesTable)
          .insert(
            TaxesTableCompanion.insert(
              name: 'GST',
              ratePercent: 10.0,
              isDefaultAdd: const Value(true),
            ),
          );
    }

    final orderId = await db
        .into(db.ordersTable)
        .insert(
          OrdersTableCompanion.insert(
            customerId: Value(customerId),
            customerName: const Value('Alice'),
            phoneNumber: const Value('9999988888'),
            isoCode: const Value('IN'),
            status: const Value('inProgress'),
            orderType: const Value('Dine-In'),
            creationDate: Value(nowIso),
          ),
        );

    final menuItemIds = <int>[];
    for (final item in items) {
      final menuId = await db
          .into(db.menuItemsTable)
          .insert(
            MenuItemsTableCompanion.insert(
              name: item.name,
              description: Value('${item.name} desc'),
              sellingPrice: Value(item.price),
              costPrice: Value(item.price * 0.4),
            ),
          );
      menuItemIds.add(menuId);

      await db
          .into(db.orderItemsTable)
          .insert(
            OrderItemsTableCompanion.insert(
              orderId: Value(orderId),
              itemId: Value(menuId),
              menuItemId: Value(menuId),
              isMenuItem: const Value(true),
              quantity: Value(item.qty),
              sellingPrice: Value(item.price),
              status: const Value('newOrder'),
              creationDate: Value(nowIso),
            ),
          );
    }

    return (orderId: orderId, customerId: customerId, menuItemIds: menuItemIds);
  }

  Future<CheckoutState> waitUntilLoaded(
    CheckoutBloc bloc,
    String orderId,
  ) async {
    final futureState = bloc.stream.firstWhere(
      (s) => !s.isLoading && s.orderId == orderId,
    );
    bloc.add(CheckoutFetchStarted(orderId));
    return futureState;
  }

  Future<CheckoutState> waitForPaymentFinish(
    CheckoutBloc bloc,
    void Function() dispatch,
  ) async {
    final futureState = bloc.stream.firstWhere(
      (s) => !s.isSubmittingPayment && s.paidSoFar > 0,
    );
    dispatch();
    return futureState;
  }

  group('CheckoutBloc Tip, Multi-Tender, & Split Bill Business Logic', () {
    test(
      'loads order and updates percentage, custom, and cleared tip',
      () async {
        final seeded = await seedOrder();
        final bloc = sl<CheckoutBloc>();

        final loaded = await waitUntilLoaded(bloc, seeded.orderId.toString());
        expect(loaded.cartItems.length, 3);
        expect(loaded.summary.subtotal, 1000.0);
        expect(loaded.summary.grandTotal, 1000.0);

        bloc.add(const CheckoutTipUpdated(tipPercentage: 10.0));
        final pctState = await bloc.stream.firstWhere(
          (s) => s.tipPercentage == 10.0,
        );
        expect(pctState.summary.tipAmount, 100.0);
        expect(pctState.summary.grandTotal, 1100.0);

        bloc.add(const CheckoutTipUpdated(customTipAmount: 75.5));
        final customState = await bloc.stream.firstWhere(
          (s) => s.customTipAmount == 75.5,
        );
        expect(customState.tipPercentage, isNull);
        expect(customState.summary.tipAmount, 75.5);
        expect(customState.summary.grandTotal, 1075.5);

        bloc.add(const CheckoutTipUpdated(clearTip: true));
        final clearedTipState = await bloc.stream.firstWhere(
          (s) => s.summary.tipAmount == 0.0,
        );
        expect(clearedTipState.summary.grandTotal, 1000.0);

        await bloc.close();
      },
    );

    test('CheckoutMultiPaymentConfirmed persists multiple tenders, tip, and awards loyalty points once', () async {
      final seeded = await seedOrder();
      final bloc = sl<CheckoutBloc>();

      await waitUntilLoaded(bloc, seeded.orderId.toString());
      bloc.add(const CheckoutTipUpdated(customTipAmount: 100.0));
      await bloc.stream.firstWhere((s) => s.summary.tipAmount == 100.0);

      // Total = 1100.0 -> Pay 400 Cash (500 tendered, 100 change) + 700 UPI
      final paidState = await waitForPaymentFinish(bloc, () {
        bloc.add(
          const CheckoutMultiPaymentConfirmed(
            note: 'Split Cash & UPI',
            entries: [
              PaymentTenderEntry(
                id: 't1',
                methodId: 'cash',
                methodName: 'Cash',
                appliedAmount: 400.0,
                cashReceived: 500.0,
                changeAmount: 100.0,
              ),
              PaymentTenderEntry(
                id: 't2',
                methodId: 'upi',
                methodName: 'UPI',
                appliedAmount: 700.0,
              ),
            ],
          ),
        );
      });

      expect(paidState.isOrderCompleted, isTrue);
      expect(paidState.paidSoFar, 1100.0);
      expect(paidState.remainingDue, 0.0);
      expect(paidState.lastCreatedInvoiceId, isNotNull);

      final orderRow = await (db.select(
        db.ordersTable,
      )..where((t) => t.id.equals(seeded.orderId))).getSingle();
      expect(orderRow.status, 'completed');
      expect(orderRow.paymentMethodName, 'Cash + UPI');
      expect(orderRow.cashReceived, 500.0);
      expect(orderRow.changeAmount, 100.0);
      expect(orderRow.grandTotal, 1100.0);

      final invoice = await db.invoicesDao.getInvoiceById(
        paidState.lastCreatedInvoiceId!,
      );
      expect(invoice, isNotNull);
      expect(invoice!.netPaymentAmount, 1100.0);
      expect(invoice.recordAmountPaid, 1100.0);
      expect(invoice.paymentMethodName, 'Cash + UPI');

      final decodedDetails =
          jsonDecode(invoice.paymentMethodDetails!) as Map<String, dynamic>;
      expect(decodedDetails['tipAmount'], 100.0);
      expect((decodedDetails['paymentSplits'] as List).length, 2);

      final txRows = await db.invoicesDao.getPaymentTransactionsByInvoiceId(
        invoice.id,
      );
      expect(txRows.length, 2);
      expect(txRows[0].paymentMethodName, 'Cash');
      expect(txRows[0].amount, 400.0);
      expect(txRows[1].paymentMethodName, 'UPI');
      expect(txRows[1].amount, 700.0);

      // Reports payment mode aggregation sums exact applied amounts
      final nowUtc = DateTime.now().toUtc();
      final reportRows = await db.reportsDao.getPaymentModeReport(
        nowUtc.subtract(const Duration(days: 1)).toIso8601String(),
        nowUtc.add(const Duration(days: 1)).toIso8601String(),
      );
      final cashReport = reportRows.firstWhere(
        (r) => r['paymentMethodName'] == 'Cash',
      );
      final upiReport = reportRows.firstWhere(
        (r) => r['paymentMethodName'] == 'UPI',
      );
      expect(cashReport['totalAmount'], 400.0);
      expect(upiReport['totalAmount'], 700.0);

      // Loyalty points awarded once for 1100 -> 110 points
      final loyaltyTx = await (db.select(
        db.loyaltyTransactionsTable,
      )..where((t) => t.orderId.equals(seeded.orderId))).get();
      expect(loyaltyTx.length, 1);
      expect(loyaltyTx.first.points, 110);

      await bloc.close();
    });

    test('Equal Split Bill persists partial payments, restores progress on reopen, and awards loyalty once at finish', () async {
      final seeded = await seedOrder(withDefaultTax: true);
      // Subtotal = 1000, GST 10% = 100 -> Grand Total = 1100
      final bloc1 = sl<CheckoutBloc>();
      await waitUntilLoaded(bloc1, seeded.orderId.toString());

      bloc1.add(
        const CheckoutSplitSessionStarted(mode: SplitMode.equal, guestCount: 3),
      );
      final splitStarted = await bloc1.stream.firstWhere(
        (s) => s.splitSession != null,
      );
      // 1100 / 3 -> 366.67, 366.67, 366.66
      expect(splitStarted.splitSession!.shares[0].allocatedTotal, 366.67);
      expect(splitStarted.splitSession!.shares[1].allocatedTotal, 366.67);
      expect(splitStarted.splitSession!.shares[2].allocatedTotal, 366.66);

      // Guest 1 pays by Cash
      bloc1.add(
        const CheckoutSplitGuestPaymentConfirmed(
          guestIndex: 0,
          entries: [
            PaymentTenderEntry(
              id: 'g1_cash',
              methodId: 'cash',
              methodName: 'Cash',
              appliedAmount: 366.67,
            ),
          ],
        ),
      );
      final afterG1 = await bloc1.stream.firstWhere(
        (s) => !s.isSubmittingPayment && s.paidSoFar > 0,
      );
      expect(afterG1.hasPartialPayment, isTrue);
      expect(afterG1.isOrderCompleted, isFalse);
      expect(afterG1.remainingDue, 733.33);

      // Mode & guest count must stay locked after first guest pays
      bloc1.add(const CheckoutSplitModeChanged(SplitMode.byItems));
      bloc1.add(const CheckoutSplitGuestCountChanged(5));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc1.state.splitSession!.mode, SplitMode.equal);
      expect(bloc1.state.splitSession!.guestCount, 3);

      // Verify DB has pending_payment and 0 loyalty awards yet
      final midOrder = await (db.select(
        db.ordersTable,
      )..where((t) => t.id.equals(seeded.orderId))).getSingle();
      expect(midOrder.status, 'pending_payment');
      final midLoyalty = await (db.select(
        db.loyaltyTransactionsTable,
      )..where((t) => t.orderId.equals(seeded.orderId))).get();
      expect(midLoyalty, isEmpty);

      await bloc1.close();

      // Reopen Checkout with a brand new CheckoutBloc instance -> must restore partial progress!
      final bloc2 = sl<CheckoutBloc>();
      final restored = await waitUntilLoaded(bloc2, seeded.orderId.toString());
      expect(restored.hasPartialPayment, isTrue);
      expect(restored.paidSoFar, 366.67);
      expect(restored.remainingDue, 733.33);
      expect(restored.appliedTaxes.length, 1);
      expect(restored.splitSession, isNotNull);
      expect(restored.splitSession!.shares[0].isPaid, isTrue);
      expect(restored.splitSession!.shares[1].isPaid, isFalse);

      // Guest 2 pays by UPI
      bloc2.add(
        const CheckoutSplitGuestPaymentConfirmed(
          guestIndex: 1,
          entries: [
            PaymentTenderEntry(
              id: 'g2_upi',
              methodId: 'upi',
              methodName: 'UPI',
              appliedAmount: 366.67,
            ),
          ],
        ),
      );
      final afterG2 = await bloc2.stream.firstWhere(
        (s) => !s.isSubmittingPayment && s.paidSoFar > 500,
      );
      expect(afterG2.isOrderCompleted, isFalse);
      expect(afterG2.remainingDue, 366.66);

      // Guest 3 pays by Card + Cash (multi-tender inside split!)
      bloc2.add(
        const CheckoutSplitGuestPaymentConfirmed(
          guestIndex: 2,
          entries: [
            PaymentTenderEntry(
              id: 'g3_card',
              methodId: 'credit_card',
              methodName: 'Credit Card',
              appliedAmount: 200.0,
            ),
            PaymentTenderEntry(
              id: 'g3_cash',
              methodId: 'cash',
              methodName: 'Cash',
              appliedAmount: 166.66,
            ),
          ],
        ),
      );
      final afterG3 = await bloc2.stream.firstWhere(
        (s) => !s.isSubmittingPayment && s.isOrderCompleted,
      );
      expect(afterG3.isOrderCompleted, isTrue);
      expect(afterG3.paidSoFar, 1100.0);
      expect(afterG3.remainingDue, 0.0);
      expect(afterG3.splitSession!.allSharesPaid, isTrue);

      final finalOrder = await (db.select(
        db.ordersTable,
      )..where((t) => t.id.equals(seeded.orderId))).getSingle();
      expect(finalOrder.status, 'completed');

      final txRows = await db.invoicesDao.getPaymentTransactionsByInvoiceId(
        afterG3.lastCreatedInvoiceId!,
      );
      expect(txRows.length, 4);

      final finalLoyalty = await (db.select(
        db.loyaltyTransactionsTable,
      )..where((t) => t.orderId.equals(seeded.orderId))).get();
      expect(finalLoyalty.length, 1);
      expect(finalLoyalty.first.points, 110);

      await bloc2.close();
    });

    test('By-Items Split Bill assigns quantities, allocates remaining, and settles order', () async {
      final seeded = await seedOrder();
      final bloc = sl<CheckoutBloc>();
      final loaded = await waitUntilLoaded(bloc, seeded.orderId.toString());

      final latteId = loaded.cartItems[0].id; // qty 2, 200 each = 400
      bloc.add(
        const CheckoutSplitSessionStarted(
          mode: SplitMode.byItems,
          guestCount: 2,
        ),
      );
      await bloc.stream.firstWhere((s) => s.splitSession != null);

      bloc.add(
        CheckoutSplitItemQuantityUpdated(
          guestIndex: 0,
          cartItemId: latteId,
          quantity: 1,
        ),
      );
      final afterAssign1 = await bloc.stream.firstWhere(
        (s) => (s.splitSession?.shares[0].allocatedTotal ?? 0) == 200.0,
      );
      expect(afterAssign1.splitSession!.shares[0].allocatedTotal, 200.0);

      // Assign all remaining items (1 Latte + 1 Sandwich + 1 Brownie = 800) to Guest 2
      bloc.add(const CheckoutSplitAssignRemainingToGuest(1));
      final afterAssignRest = await bloc.stream.firstWhere(
        (s) => (s.splitSession?.shares[1].allocatedTotal ?? 0) == 800.0,
      );
      expect(afterAssignRest.splitSession!.shares[1].allocatedTotal, 800.0);

      bloc.add(
        const CheckoutSplitGuestPaymentConfirmed(
          guestIndex: 0,
          entries: [
            PaymentTenderEntry(
              id: 'p1',
              methodId: 'upi',
              methodName: 'UPI',
              appliedAmount: 200.0,
            ),
          ],
        ),
      );
      await bloc.stream.firstWhere(
        (s) => !s.isSubmittingPayment && s.paidSoFar == 200.0,
      );

      bloc.add(
        const CheckoutSplitGuestPaymentConfirmed(
          guestIndex: 1,
          entries: [
            PaymentTenderEntry(
              id: 'p2',
              methodId: 'cash',
              methodName: 'Cash',
              appliedAmount: 800.0,
            ),
          ],
        ),
      );
      final completed = await bloc.stream.firstWhere(
        (s) => !s.isSubmittingPayment && s.isOrderCompleted,
      );
      expect(completed.paidSoFar, 1000.0);
      expect(completed.splitSession!.allSharesPaid, isTrue);

      await bloc.close();
    });

    test('CheckoutCleared resets tip, partial payments, split session, and completion flags', () async {
      final seeded = await seedOrder();
      final bloc = sl<CheckoutBloc>();
      await waitUntilLoaded(bloc, seeded.orderId.toString());

      bloc.add(const CheckoutTipUpdated(tipPercentage: 15.0));
      await bloc.stream.firstWhere((s) => s.tipPercentage == 15.0);

      bloc.add(const CheckoutCleared());
      final cleared = await bloc.stream.firstWhere(
        (s) => s.cartItems.isEmpty && s.summary.grandTotal == 0.0,
      );
      expect(cleared.tipPercentage, isNull);
      expect(cleared.customTipAmount, 0.0);
      expect(cleared.paidSoFar, 0.0);
      expect(cleared.recordedPayments, isEmpty);
      expect(cleared.splitSession, isNull);
      expect(cleared.isOrderCompleted, isFalse);

      await bloc.close();
    });
  });

  group('CheckoutBloc Large Order Stress Test', () {
    test(
      'loads and splits a 200-item order across 20 guests in SQLite cleanly',
      () async {
        final largeItems = List.generate(
          200,
          (i) => (name: 'Item $i', qty: (i % 3) + 1, price: 25.0 + (i % 10)),
        );
        final seeded = await seedOrder(items: largeItems);
        final bloc = sl<CheckoutBloc>();

        final loaded = await waitUntilLoaded(bloc, seeded.orderId.toString());
        expect(loaded.cartItems.length, 200);

        bloc.add(const CheckoutTipUpdated(tipPercentage: 10.0));
        final withTip = await bloc.stream.firstWhere(
          (s) => s.tipPercentage == 10.0,
        );

        bloc.add(
          const CheckoutSplitSessionStarted(
            mode: SplitMode.equal,
            guestCount: 20,
          ),
        );
        final split = await bloc.stream.firstWhere(
          (s) => s.splitSession != null,
        );

        final shareSumCents = split.splitSession!.shares.fold<int>(
          0,
          (sum, s) => sum + (s.allocatedTotal * 100).round(),
        );
        expect(shareSumCents, (withTip.summary.grandTotal * 100).round());

        await bloc.close();
      },
    );
  });
}
