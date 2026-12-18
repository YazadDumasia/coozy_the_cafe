import '../entities/cart_item.dart';
import '../entities/checkout_summary.dart';
import '../entities/discount.dart';
import '../entities/extra_charge.dart';
import '../entities/tax.dart';

class CheckoutCalculator {
  const CheckoutCalculator();

  static double _sanitizeNonNegative(double value, {double? max}) {
    if (!value.isFinite || value <= 0.0) return 0.0;
    if (max != null && value > max) return max;
    return value;
  }

  CheckoutSummary calculate({
    required List<CartItem> cartItems,
    required List<Tax> appliedTaxes,
    required List<Discount> appliedDiscounts,
    required List<ExtraCharge> appliedOtherCharges,
    double tipAmount = 0.0,
    double? tipPercentage,
    required bool isRoundOffEnabled,
  }) {
    // 1. Subtotal = Sum(Item Selling Price × Quantity - Item Discounts)
    double subtotal = 0.0;
    for (final item in cartItems) {
      subtotal += _sanitizeNonNegative(item.lineTotal);
    }

    // 2. Order Level Discounts & Taxable Base = Subtotal - Sum(Order Level Discounts)
    double totalDiscounts = 0.0;
    final List<AppliedDiscountDetail> discountDetails = [];

    for (final discount in appliedDiscounts) {
      final safeValue = _sanitizeNonNegative(
        discount.value,
        max: discount.isPercentage ? 100.0 : null,
      );
      double amount = discount.isPercentage
          ? subtotal * (safeValue / 100.0)
          : safeValue;
      final remainingDiscountRoom = _sanitizeNonNegative(
        subtotal - totalDiscounts,
      );
      if (amount > remainingDiscountRoom) {
        amount = remainingDiscountRoom;
      }
      totalDiscounts += amount;
      discountDetails.add(
        AppliedDiscountDetail(
          name: discount.name,
          value: safeValue,
          isPercentage: discount.isPercentage,
          calculatedAmount: amount,
        ),
      );
    }

    double taxableBase = subtotal - totalDiscounts;
    if (taxableBase < 0) taxableBase = 0.0;

    // 3. Total Taxes = Sum(Taxable Base × (Tax Rate / 100))
    double totalTaxes = 0.0;
    final List<AppliedTaxDetail> taxDetails = [];

    for (final tax in appliedTaxes) {
      final safeRate = _sanitizeNonNegative(tax.ratePercent);
      final taxAmount = taxableBase * (safeRate / 100.0);
      totalTaxes += taxAmount;
      taxDetails.add(
        AppliedTaxDetail(
          name: tax.name,
          ratePercent: safeRate,
          taxableSubtotal: taxableBase,
          calculatedAmount: taxAmount,
        ),
      );
    }

    // 4. Total Other Fees = Sum(Fixed Charges + (Subtotal × Fee Percentage / 100))
    double totalOtherCharges = 0.0;
    final List<AppliedChargeDetail> chargeDetails = [];

    for (final charge in appliedOtherCharges) {
      final safeValue = _sanitizeNonNegative(
        charge.value,
        max: charge.isPercentage ? 100.0 : null,
      );
      final amount = charge.isPercentage
          ? subtotal * (safeValue / 100.0)
          : safeValue;
      totalOtherCharges += amount;
      chargeDetails.add(
        AppliedChargeDetail(
          name: charge.name,
          value: safeValue,
          isPercentage: charge.isPercentage,
          calculatedAmount: amount,
        ),
      );
    }

    // 5. Optional Tip (calculated on pre-tip total if percentage, or fixed amount)
    final double preTipTotal = taxableBase + totalTaxes + totalOtherCharges;
    double resolvedTip = 0.0;
    if (preTipTotal > 0) {
      final safeTipPct = tipPercentage != null
          ? _sanitizeNonNegative(tipPercentage)
          : 0.0;
      final safeFlatTip = _sanitizeNonNegative(tipAmount);
      if (safeTipPct > 0) {
        resolvedTip =
            ((preTipTotal * (safeTipPct / 100.0)) * 100).round() / 100.0;
      } else if (safeFlatTip > 0) {
        resolvedTip = (safeFlatTip * 100).round() / 100.0;
      }
    }

    // 6. Grand Total = Taxable Base + Total Taxes + Total Other Fees + Tip (± Rounding)
    final double unroundedGrandTotal = preTipTotal + resolvedTip;
    double finalGrandTotal = unroundedGrandTotal;
    double roundingAmount = 0.0;

    if (isRoundOffEnabled) {
      finalGrandTotal = unroundedGrandTotal.roundToDouble();
      roundingAmount = finalGrandTotal - unroundedGrandTotal;
    }

    return CheckoutSummary(
      subtotal: subtotal,
      taxableBase: taxableBase,
      totalTaxes: totalTaxes,
      totalDiscounts: totalDiscounts,
      totalOtherCharges: totalOtherCharges,
      tipAmount: resolvedTip,
      roundingAmount: roundingAmount,
      grandTotal: finalGrandTotal,
      taxDetails: taxDetails,
      discountDetails: discountDetails,
      chargeDetails: chargeDetails,
    );
  }
}
