import 'package:equatable/equatable.dart';

class ProfitLossSummary extends Equatable {
  const ProfitLossSummary({
    this.totalInvoices = 0,
    this.grossSales = 0,
    this.totalDiscount = 0,
    this.totalTax = 0,
    this.netRevenue = 0,
    this.totalCogs = 0,
    this.grossProfit = 0,
    this.grossMarginPct,
    this.otherIncome = 0,
    this.totalPurchases = 0,
    this.totalExpenditure = 0,
    this.netProfit = 0,
    this.netMarginPct,
  });

  final int totalInvoices;
  final double grossSales;
  final double totalDiscount;
  final double totalTax;
  final double netRevenue;
  final double totalCogs;
  final double grossProfit;
  final double? grossMarginPct;
  final double otherIncome;
  final double totalPurchases;
  final double totalExpenditure;
  final double netProfit;
  final double? netMarginPct;

  static ProfitLossSummary empty() => const ProfitLossSummary();

  @override
  List<Object?> get props => [
    totalInvoices,
    grossSales,
    totalDiscount,
    totalTax,
    netRevenue,
    totalCogs,
    grossProfit,
    grossMarginPct,
    otherIncome,
    totalPurchases,
    totalExpenditure,
    netProfit,
    netMarginPct,
  ];
}
