import 'package:equatable/equatable.dart';

import '../discount_model/discount_model.dart';
import '../extra_charge_model/extra_charge_model.dart';
import '../tax_model/tax_model.dart';

class AppliedTaxDetail extends Equatable {
  final String name;
  final double ratePercent;
  final double taxableSubtotal;
  final double calculatedAmount;

  const AppliedTaxDetail({
    required this.name,
    required this.ratePercent,
    required this.taxableSubtotal,
    required this.calculatedAmount,
  });

  @override
  List<Object?> get props => [
    name,
    ratePercent,
    taxableSubtotal,
    calculatedAmount,
  ];
}

class AppliedDiscountDetail extends Equatable {
  final String name;
  final double value;
  final bool isPercentage;
  final double calculatedAmount;

  const AppliedDiscountDetail({
    required this.name,
    required this.value,
    required this.isPercentage,
    required this.calculatedAmount,
  });

  @override
  List<Object?> get props => [name, value, isPercentage, calculatedAmount];
}

class AppliedChargeDetail extends Equatable {
  final String name;
  final double value;
  final bool isPercentage;
  final double calculatedAmount;

  const AppliedChargeDetail({
    required this.name,
    required this.value,
    required this.isPercentage,
    required this.calculatedAmount,
  });

  @override
  List<Object?> get props => [name, value, isPercentage, calculatedAmount];
}

class BillSummary extends Equatable {
  final double subtotal;
  final double taxableBase;
  final double totalTaxes;
  final double totalDiscounts;
  final double totalOtherCharges;
  final double tipAmount;
  final double roundingAmount;
  final double grandTotal;

  final List<AppliedTaxDetail> taxDetails;
  final List<AppliedDiscountDetail> discountDetails;
  final List<AppliedChargeDetail> chargeDetails;

  const BillSummary({
    required this.subtotal,
    required this.taxableBase,
    required this.totalTaxes,
    required this.totalDiscounts,
    required this.totalOtherCharges,
    this.tipAmount = 0.0,
    required this.roundingAmount,
    required this.grandTotal,
    required this.taxDetails,
    required this.discountDetails,
    required this.chargeDetails,
  });

  factory BillSummary.empty() => const BillSummary(
    subtotal: 0.0,
    taxableBase: 0.0,
    totalTaxes: 0.0,
    totalDiscounts: 0.0,
    totalOtherCharges: 0.0,
    tipAmount: 0.0,
    roundingAmount: 0.0,
    grandTotal: 0.0,
    taxDetails: [],
    discountDetails: [],
    chargeDetails: [],
  );

  @override
  List<Object?> get props => [
    subtotal,
    taxableBase,
    totalTaxes,
    totalDiscounts,
    totalOtherCharges,
    tipAmount,
    roundingAmount,
    grandTotal,
    taxDetails,
    discountDetails,
    chargeDetails,
  ];
}

class BillCalculator {
  const BillCalculator();

  static double _sanitizeNonNegative(double value, {double? max}) {
    if (!value.isFinite || value <= 0.0) return 0.0;
    if (max != null && value > max) return max;
    return value;
  }

  BillSummary calculate({
    required double subtotal,
    required List<Tax> appliedTaxes,
    required List<Discount> appliedDiscounts,
    required List<ExtraCharge> appliedOtherCharges,
    double tipAmount = 0.0,
    required bool isRoundOffEnabled,
  }) {
    final double safeSubtotal = _sanitizeNonNegative(subtotal);

    // 1. Order Level Discounts & Taxable Base = Subtotal - Sum(Order Level Discounts)
    double totalDiscounts = 0.0;
    final List<AppliedDiscountDetail> discountDetails = [];

    for (final discount in appliedDiscounts) {
      final safeValue = _sanitizeNonNegative(
        discount.value,
        max: discount.isPercentage ? 100.0 : null,
      );
      double amount = discount.isPercentage
          ? safeSubtotal * (safeValue / 100.0)
          : safeValue;
      final remainingDiscountRoom = _sanitizeNonNegative(
        safeSubtotal - totalDiscounts,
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

    double taxableBase = safeSubtotal - totalDiscounts;
    if (taxableBase < 0) taxableBase = 0.0;

    // 2. Total Taxes = Sum(Taxable Base × (Tax Rate / 100))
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

    // 3. Total Other Fees = Sum(Fixed Charges + (Subtotal × Fee Percentage / 100))
    double totalOtherCharges = 0.0;
    final List<AppliedChargeDetail> chargeDetails = [];

    for (final charge in appliedOtherCharges) {
      final safeValue = _sanitizeNonNegative(
        charge.value,
        max: charge.isPercentage ? 100.0 : null,
      );
      final amount = charge.isPercentage
          ? safeSubtotal * (safeValue / 100.0)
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

    // 4. Grand Total = Taxable Base + Total Taxes + Total Other Fees + Tip (± Rounding if enabled)
    final double safeTip = _sanitizeNonNegative(tipAmount);
    final double unroundedGrandTotal =
        taxableBase + totalTaxes + totalOtherCharges + safeTip;
    double finalGrandTotal = unroundedGrandTotal;
    double roundingAmount = 0.0;

    if (isRoundOffEnabled) {
      finalGrandTotal = unroundedGrandTotal.roundToDouble();
      roundingAmount = finalGrandTotal - unroundedGrandTotal;
    }

    return BillSummary(
      subtotal: safeSubtotal,
      taxableBase: taxableBase,
      totalTaxes: totalTaxes,
      totalDiscounts: totalDiscounts,
      totalOtherCharges: totalOtherCharges,
      tipAmount: safeTip,
      roundingAmount: roundingAmount,
      grandTotal: finalGrandTotal,
      taxDetails: taxDetails,
      discountDetails: discountDetails,
      chargeDetails: chargeDetails,
    );
  }
}
