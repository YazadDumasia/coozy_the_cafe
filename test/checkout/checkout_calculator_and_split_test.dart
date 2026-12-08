import 'package:coozy_the_cafe/packages/checkout/checkout.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = CheckoutCalculator();
  const splitCalculator = SplitBillCalculator();
  const billCalculator = shared.BillCalculator();

  group('CheckoutCalculator & Tip Calculation Tests', () {
    final sampleItems = [
      const CartItem(
        id: 'item_1',
        name: 'Cappuccino',
        quantity: 2,
        unitPrice: 150.0,
      ),
      const CartItem(
        id: 'item_2',
        name: 'Butter Croissant',
        quantity: 1,
        unitPrice: 100.0,
      ),
    ];

    test(
      'calculates percentage tip on post-discount, post-tax, post-charge total',
      () {
        // Subtotal = 400
        // Discount = 50 -> Taxable Base = 350
        // Tax 10% = 35
        // Charge = 15
        // Pre-tip total = 350 + 35 + 15 = 400
        // 10% Tip = 40 -> Grand Total = 440
        final summary = calculator.calculate(
          cartItems: sampleItems,
          appliedTaxes: const [Tax(id: 't1', name: 'GST', ratePercent: 10.0)],
          appliedDiscounts: const [
            Discount(id: 'd1', name: 'Flat', value: 50.0, isPercentage: false),
          ],
          appliedOtherCharges: const [
            ExtraCharge(
              id: 'c1',
              name: 'Packing',
              value: 15.0,
              isPercentage: false,
            ),
          ],
          tipPercentage: 10.0,
          isRoundOffEnabled: false,
        );

        expect(summary.subtotal, 400.0);
        expect(summary.taxableBase, 350.0);
        expect(summary.totalTaxes, 35.0);
        expect(summary.totalDiscounts, 50.0);
        expect(summary.totalOtherCharges, 15.0);
        expect(summary.tipAmount, 40.0);
        expect(summary.grandTotal, 440.0);
      },
    );

    test('calculates custom flat tip and applies round-off after tip', () {
      // Subtotal = 400, Tax 5% = 20 -> Pre-tip = 420
      // Custom tip = 17.35 -> Unrounded = 437.35 -> Rounded = 437.0 (-0.35)
      final summary = calculator.calculate(
        cartItems: sampleItems,
        appliedTaxes: const [Tax(id: 't1', name: 'GST', ratePercent: 5.0)],
        appliedDiscounts: const [],
        appliedOtherCharges: const [],
        tipAmount: 17.35,
        isRoundOffEnabled: true,
      );

      expect(summary.tipAmount, 17.35);
      expect(summary.grandTotal, 437.0);
      expect(summary.roundingAmount, closeTo(-0.35, 0.001));
    });

    test('returns zero tip when pre-tip total is zero or cart is empty', () {
      final emptySummary = calculator.calculate(
        cartItems: const [],
        appliedTaxes: const [],
        appliedDiscounts: const [],
        appliedOtherCharges: const [],
        tipPercentage: 15.0,
        tipAmount: 50.0,
        isRoundOffEnabled: false,
      );

      expect(emptySummary.grandTotal, 0.0);
      expect(emptySummary.tipAmount, 0.0);

      final fullyDiscountedSummary = calculator.calculate(
        cartItems: sampleItems,
        appliedTaxes: const [],
        appliedDiscounts: const [
          Discount(id: 'd1', name: '100%', value: 100.0, isPercentage: true),
        ],
        appliedOtherCharges: const [],
        tipPercentage: 10.0,
        isRoundOffEnabled: false,
      );

      expect(fullyDiscountedSummary.taxableBase, 0.0);
      expect(fullyDiscountedSummary.tipAmount, 0.0);
      expect(fullyDiscountedSummary.grandTotal, 0.0);
    });

    test('shared BillCalculator matches tip and rounding math', () {
      final bill = billCalculator.calculate(
        subtotal: 400.0,
        appliedTaxes: const [
          shared.Tax(id: 't1', name: 'GST', ratePercent: 5.0),
        ],
        appliedDiscounts: const [],
        appliedOtherCharges: const [],
        tipAmount: 25.4,
        isRoundOffEnabled: true,
      );

      expect(bill.tipAmount, 25.4);
      expect(bill.grandTotal, 445.0);
      expect(bill.roundingAmount, closeTo(-0.4, 0.001));
    });
  });

  group('SplitBillCalculator Equal Split Tests', () {
    test('distributes remainder pennies across first guests so sum equals grandTotal', () {
      final session = splitCalculator.buildEqualSession(
        grandTotal: 100.0,
        guestCount: 3,
      );

      expect(session.mode, SplitMode.equal);
      expect(session.guestCount, 3);
      expect(session.shares.length, 3);
      expect(session.shares[0].allocatedTotal, 33.34);
      expect(session.shares[1].allocatedTotal, 33.33);
      expect(session.shares[2].allocatedTotal, 33.33);

      final total = session.shares.fold(0.0, (s, e) => s + e.allocatedTotal);
      expect(total, closeTo(100.0, 0.001));
    });

    test('handles tricky 7-way split without floating point drift', () {
      final session = splitCalculator.buildEqualSession(
        grandTotal: 10.0,
        guestCount: 7,
      );

      final sumCents = session.shares.fold<int>(
        0,
        (sum, s) => sum + (s.allocatedTotal * 100).round(),
      );
      expect(sumCents, 1000);
    });

    test('clamps guest count below 2 to 2 and preserves paid shares', () {
      const paidShare = SplitGuestShare(
        guestIndex: 0,
        allocatedTotal: 50.0,
        isPaid: true,
        paymentEntries: [
          PaymentTenderEntry(
            id: 'p1',
            methodId: 'cash',
            methodName: 'Cash',
            appliedAmount: 50.0,
          ),
        ],
      );

      final session = splitCalculator.buildEqualSession(
        grandTotal: 100.0,
        guestCount: 1,
        existingShares: const [paidShare],
      );

      expect(session.guestCount, 2);
      expect(session.shares[0].isPaid, isTrue);
      expect(session.shares[0].paidMethodsSummary, 'Cash');
      expect(session.shares[1].isPaid, isFalse);
      expect(session.shares[1].allocatedTotal, 50.0);
    });
  });

  group('SplitBillCalculator By-Items Split Tests', () {
    final items = [
      const CartItem(
        id: 'item_1',
        name: 'Latte',
        quantity: 2,
        unitPrice: 200.0,
      ),
      const CartItem(
        id: 'item_2',
        name: 'Sandwich',
        quantity: 1,
        unitPrice: 300.0,
      ),
      const CartItem(
        id: 'item_3',
        name: 'Brownie',
        quantity: 1,
        unitPrice: 100.0,
      ),
    ];

    final summary = calculator.calculate(
      cartItems: items,
      appliedTaxes: const [Tax(id: 't1', name: 'GST', ratePercent: 10.0)],
      appliedDiscounts: const [],
      appliedOtherCharges: const [],
      tipAmount: 40.0,
      isRoundOffEnabled: false,
    );
    // Subtotal = 800, Tax = 80, Tip = 40 -> GrandTotal = 920

    test('allocates proportional tax & tip and reconciles exact total when all items assigned', () {
      final session = splitCalculator.recalculateByItemsSession(
        cartItems: items,
        summary: summary,
        guestCount: 2,
        currentShares: const [
          SplitGuestShare(
            guestIndex: 0,
            assignedQuantities: {'item_1': 1, 'item_2': 1}, // 200 + 300 = 500
            allocatedTotal: 0.0,
          ),
          SplitGuestShare(
            guestIndex: 1,
            assignedQuantities: {'item_1': 1, 'item_3': 1}, // 200 + 100 = 300
            allocatedTotal: 0.0,
          ),
        ],
      );

      // Guest 0: 500/800 * 920 = 575.0
      // Guest 1: 300/800 * 920 = 345.0
      expect(session.shares[0].subtotalShare, 500.0);
      expect(session.shares[0].allocatedTotal, 575.0);
      expect(session.shares[1].subtotalShare, 300.0);
      expect(session.shares[1].allocatedTotal, 345.0);
      expect(splitCalculator.totalUnassignedUnits(session, items), 0);
    });

    test('clamps over-allocated quantities across guests and tracks unassigned counts', () {
      final session = splitCalculator.recalculateByItemsSession(
        cartItems: items,
        summary: summary,
        guestCount: 2,
        currentShares: const [
          SplitGuestShare(
            guestIndex: 0,
            assignedQuantities: {'item_1': 2},
            allocatedTotal: 0.0,
          ),
          SplitGuestShare(
            guestIndex: 1,
            assignedQuantities: {'item_1': 2, 'item_2': 1},
            allocatedTotal: 0.0,
          ),
        ],
      );

      // Guest 0 took both Lattes, so Guest 1 should be clamped to 0 Lattes
      expect(session.shares[0].assignedQuantities['item_1'], 2);
      expect(
        session.shares[1].assignedQuantities.containsKey('item_1'),
        isFalse,
      );
      expect(session.shares[1].assignedQuantities['item_2'], 1);
      expect(splitCalculator.unassignedQuantityForItem(session, items[2]), 1);
      expect(splitCalculator.totalUnassignedUnits(session, items), 1);
    });

    test('PaymentTenderEntry & SplitBillSession round-trip JSON cleanly', () {
      const original = SplitBillSession(
        mode: SplitMode.byItems,
        guestCount: 2,
        shares: [
          SplitGuestShare(
            guestIndex: 0,
            assignedQuantities: {'item_1': 1},
            subtotalShare: 200.0,
            allocatedTotal: 230.0,
            isPaid: true,
            paymentEntries: [
              PaymentTenderEntry(
                id: 'e1',
                methodId: 'cash',
                methodName: 'Cash',
                appliedAmount: 100.0,
                cashReceived: 200.0,
                changeAmount: 100.0,
                note: 'Split Guest 1',
              ),
              PaymentTenderEntry(
                id: 'e2',
                methodId: 'upi',
                methodName: 'UPI',
                appliedAmount: 130.0,
              ),
            ],
          ),
          SplitGuestShare(
            guestIndex: 1,
            assignedQuantities: {'item_1': 1},
            subtotalShare: 200.0,
            allocatedTotal: 230.0,
          ),
        ],
      );

      final decoded = SplitBillSession.fromJson(original.toJson());
      expect(decoded, original);
      expect(decoded.paidCount, 1);
      expect(decoded.totalPaidAmount, 230.0);
      expect(decoded.shares[0].paidMethodsSummary, 'Cash + UPI');
    });
  });

  group('Large Dataset Stress Tests', () {
    test('calculates and splits 1000 items across 50 guests accurately and quickly', () {
      final largeItems = List<CartItem>.generate(
        1000,
        (i) => CartItem(
          id: 'item_$i',
          name: 'Menu Item $i',
          quantity: (i % 5) + 1,
          unitPrice: 12.34 + (i % 7),
        ),
      );

      final stopwatch = Stopwatch()..start();
      final summary = calculator.calculate(
        cartItems: largeItems,
        appliedTaxes: const [Tax(id: 't1', name: 'GST', ratePercent: 18.0)],
        appliedDiscounts: const [
          Discount(id: 'd1', name: 'Promo', value: 10.0, isPercentage: true),
        ],
        appliedOtherCharges: const [],
        tipPercentage: 10.0,
        isRoundOffEnabled: false,
      );

      final equalSplit = splitCalculator.buildEqualSession(
        grandTotal: summary.grandTotal,
        guestCount: 50,
      );

      final equalSumCents = equalSplit.shares.fold<int>(
        0,
        (sum, s) => sum + (s.allocatedTotal * 100).round(),
      );
      expect(equalSumCents, (summary.grandTotal * 100).round());

      // Assign 20 items to each of the 50 guests
      final guestShares = List<SplitGuestShare>.generate(50, (g) {
        final Map<String, int> qtyMap = {};
        for (int k = g * 20; k < (g + 1) * 20; k++) {
          qtyMap[largeItems[k].id] = largeItems[k].quantity;
        }
        return SplitGuestShare(
          guestIndex: g,
          assignedQuantities: qtyMap,
          allocatedTotal: 0.0,
        );
      });

      final itemSplit = splitCalculator.recalculateByItemsSession(
        cartItems: largeItems,
        summary: summary,
        guestCount: 50,
        currentShares: guestShares,
      );
      stopwatch.stop();

      final itemSumCents = itemSplit.shares.fold<int>(
        0,
        (sum, s) => sum + (s.allocatedTotal * 100).round(),
      );
      expect(itemSumCents, (summary.grandTotal * 100).round());
      expect(splitCalculator.totalUnassignedUnits(itemSplit, largeItems), 0);
      expect(stopwatch.elapsedMilliseconds, lessThan(1500));
    });
  });
}
