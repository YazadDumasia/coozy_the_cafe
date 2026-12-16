import 'package:equatable/equatable.dart';

enum ReportSection {
  salesAndRevenue,
  profitAndFinancial,
  menuAndCustomers,
  inventoryAndOperations,
  forecastingAndInsights,
}

enum ReportType {
  salesTrends,
  dailySales,
  monthlySales,
  topSellingItems,
  paymentModes,
  salesDashboard,
  inventoryStock,
  purchases,
  expenditure,
  menuItemSales,
  stockAdjustments,
  aiDemandInsights,
  profitAndLoss,
  menuEngineering,
  peakHours,
  categorySales,
  orderTypes,
  customerInsights,
  tablePerformance,
  discountAndTax,
  staffSummary;

  String get slug => switch (this) {
    ReportType.salesTrends => 'sales-trends',
    ReportType.dailySales => 'daily-sales',
    ReportType.monthlySales => 'monthly-sales',
    ReportType.topSellingItems => 'top-items',
    ReportType.paymentModes => 'payment-modes',
    ReportType.salesDashboard => 'sales-dashboard',
    ReportType.inventoryStock => 'inventory-stock',
    ReportType.purchases => 'purchases',
    ReportType.expenditure => 'expenditure',
    ReportType.menuItemSales => 'menu-item-sales',
    ReportType.stockAdjustments => 'stock-adjustments',
    ReportType.aiDemandInsights => 'ai-demand-insights',
    ReportType.profitAndLoss => 'profit-and-loss',
    ReportType.menuEngineering => 'menu-engineering',
    ReportType.peakHours => 'peak-hours',
    ReportType.categorySales => 'category-sales',
    ReportType.orderTypes => 'order-types',
    ReportType.customerInsights => 'customer-insights',
    ReportType.tablePerformance => 'table-performance',
    ReportType.discountAndTax => 'discount-and-tax',
    ReportType.staffSummary => 'staff-summary',
  };

  ReportSection get defaultSection => switch (this) {
    ReportType.salesTrends ||
    ReportType.dailySales ||
    ReportType.monthlySales ||
    ReportType.salesDashboard ||
    ReportType.paymentModes ||
    ReportType.orderTypes => ReportSection.salesAndRevenue,
    ReportType.profitAndLoss ||
    ReportType.expenditure ||
    ReportType.discountAndTax => ReportSection.profitAndFinancial,
    ReportType.topSellingItems ||
    ReportType.menuItemSales ||
    ReportType.categorySales ||
    ReportType.menuEngineering ||
    ReportType.customerInsights => ReportSection.menuAndCustomers,
    ReportType.inventoryStock ||
    ReportType.purchases ||
    ReportType.stockAdjustments ||
    ReportType.peakHours ||
    ReportType.tablePerformance ||
    ReportType.staffSummary => ReportSection.inventoryAndOperations,
    ReportType.aiDemandInsights => ReportSection.forecastingAndInsights,
  };

  static ReportType? fromSlug(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toLowerCase();
    for (final value in ReportType.values) {
      if (value.slug == normalized ||
          value.name.toLowerCase() == normalized ||
          value.slug.replaceAll('-', '_') == normalized) {
        return value;
      }
    }
    return null;
  }
}

class ReportCategory extends Equatable {
  const ReportCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.type,
    ReportSection? section,
    this.colorHex,
    this.filterItemName,
  }) : section = section ?? ReportSection.salesAndRevenue;

  final String id;
  final String title;
  final String subtitle;
  final ReportType type;
  final ReportSection section;
  final String? colorHex;
  final String? filterItemName;

  @override
  List<Object?> get props => [
    id,
    title,
    subtitle,
    type,
    section,
    colorHex,
    filterItemName,
  ];
}
