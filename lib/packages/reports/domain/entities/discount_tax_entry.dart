import 'package:equatable/equatable.dart';

class DiscountTaxEntry extends Equatable {
  const DiscountTaxEntry({
    required this.period,
    required this.invoiceCount,
    required this.grossSales,
    required this.totalDiscount,
    required this.taxableAmount,
    required this.totalTax,
    required this.netTotal,
  });

  factory DiscountTaxEntry.fromMap(Map<String, dynamic> map) {
    return DiscountTaxEntry(
      period: (map['period'] as String?) ?? '',
      invoiceCount: (map['invoiceCount'] as num?)?.toInt() ?? 0,
      grossSales: (map['grossSales'] as num?)?.toDouble() ?? 0.0,
      totalDiscount: (map['totalDiscount'] as num?)?.toDouble() ?? 0.0,
      taxableAmount: (map['taxableAmount'] as num?)?.toDouble() ?? 0.0,
      totalTax: (map['totalTax'] as num?)?.toDouble() ?? 0.0,
      netTotal: (map['netTotal'] as num?)?.toDouble() ?? 0.0,
    );
  }

  final String period;
  final int invoiceCount;
  final double grossSales;
  final double totalDiscount;
  final double taxableAmount;
  final double totalTax;
  final double netTotal;

  double get discountRatePct =>
      grossSales > 0 ? (totalDiscount / grossSales) * 100 : 0.0;

  @override
  List<Object?> get props => [
    period,
    invoiceCount,
    grossSales,
    totalDiscount,
    taxableAmount,
    totalTax,
    netTotal,
  ];
}
