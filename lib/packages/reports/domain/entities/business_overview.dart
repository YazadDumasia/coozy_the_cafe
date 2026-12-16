import 'package:equatable/equatable.dart';

class BusinessOverview extends Equatable {
  const BusinessOverview({
    this.todayRevenue = 0,
    this.yesterdayRevenue = 0,
    this.revenueChangePct,
    this.todayOrders = 0,
    this.yesterdayOrders = 0,
    this.ordersChangePct,
    this.todayAov = 0,
    this.yesterdayAov = 0,
    this.aovChangePct,
    this.todayOtherIncome = 0,
    this.todayExpenses = 0,
    this.todayNetProfit = 0,
    this.todayNetMarginPct,
    this.lowStockCount = 0,
    this.outOfStockCount = 0,
  });

  final double todayRevenue;
  final double yesterdayRevenue;
  final double? revenueChangePct;

  final int todayOrders;
  final int yesterdayOrders;
  final double? ordersChangePct;

  final double todayAov;
  final double yesterdayAov;
  final double? aovChangePct;

  final double todayOtherIncome;
  final double todayExpenses;
  final double todayNetProfit;
  final double? todayNetMarginPct;

  final int lowStockCount;
  final int outOfStockCount;

  static BusinessOverview empty() => const BusinessOverview();

  @override
  List<Object?> get props => [
    todayRevenue,
    yesterdayRevenue,
    revenueChangePct,
    todayOrders,
    yesterdayOrders,
    ordersChangePct,
    todayAov,
    yesterdayAov,
    aovChangePct,
    todayOtherIncome,
    todayExpenses,
    todayNetProfit,
    todayNetMarginPct,
    lowStockCount,
    outOfStockCount,
  ];
}
