import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../domain/entities/report_category.dart';
import 'report_theme_colors.dart';

/// Presentation-layer catalog and visual metadata for [ReportCategory] and [ReportSection].
class ReportCategoryCatalog {
  ReportCategoryCatalog._();

  static IconData iconForType(ReportType type) => switch (type) {
    ReportType.salesTrends ||
    ReportType.dailySales ||
    ReportType.monthlySales => Icons.trending_up_rounded,
    ReportType.topSellingItems => Icons.star_rate_rounded,
    ReportType.menuItemSales => Icons.restaurant_menu_rounded,
    ReportType.paymentModes => Icons.payments_rounded,
    ReportType.salesDashboard => Icons.dashboard_rounded,
    ReportType.profitAndLoss => Icons.account_balance_rounded,
    ReportType.menuEngineering => Icons.grid_view_rounded,
    ReportType.peakHours => Icons.schedule_rounded,
    ReportType.categorySales => Icons.category_rounded,
    ReportType.orderTypes => Icons.storefront_rounded,
    ReportType.customerInsights => Icons.people_alt_rounded,
    ReportType.tablePerformance => Icons.table_restaurant_rounded,
    ReportType.discountAndTax => Icons.receipt_long_rounded,
    ReportType.staffSummary => Icons.badge_rounded,
    ReportType.inventoryStock => Icons.inventory_2_rounded,
    ReportType.purchases => Icons.shopping_cart_checkout_rounded,
    ReportType.expenditure => Icons.account_balance_wallet_rounded,
    ReportType.stockAdjustments => Icons.tune_rounded,
    ReportType.aiDemandInsights => Icons.insights_rounded,
  };

  /// Subject-appropriate accent color per report type for both Light and Dark mode.
  static Color accentForType(BuildContext context, ReportType type) {
    final scheme = Theme.of(context).colorScheme;
    return switch (type) {
      ReportType.salesTrends ||
      ReportType.dailySales ||
      ReportType.monthlySales => ReportThemeColors.info(context),
      ReportType.topSellingItems ||
      ReportType.peakHours => ReportThemeColors.warning(context),
      ReportType.paymentModes ||
      ReportType.staffSummary => ReportThemeColors.accentTeal(context),
      ReportType.salesDashboard => scheme.primary,
      ReportType.inventoryStock ||
      ReportType.categorySales ||
      ReportType.orderTypes => ReportThemeColors.accentTeal(context),
      ReportType.purchases ||
      ReportType.expenditure => ReportThemeColors.warning(context),
      ReportType.menuItemSales ||
      ReportType.tablePerformance => scheme.tertiary,
      ReportType.stockAdjustments ||
      ReportType.discountAndTax => scheme.secondary,
      ReportType.aiDemandInsights ||
      ReportType.menuEngineering ||
      ReportType.customerInsights => ReportThemeColors.accentPurple(context),
      ReportType.profitAndLoss => ReportThemeColors.positive(context),
    };
  }

  static String sectionTitle(BuildContext context, ReportSection section) {
    return switch (section) {
      ReportSection.salesAndRevenue =>
        context.tr(
              shared.LocaleKeys.reportPageSectionSalesRevenue,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Sales & Revenue',
      ReportSection.profitAndFinancial =>
        context.tr(
              shared.LocaleKeys.reportPageSectionProfitFinancial,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Profit & Financial',
      ReportSection.menuAndCustomers =>
        context.tr(
              shared.LocaleKeys.reportPageSectionMenuCustomers,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Menu & Customers',
      ReportSection.inventoryAndOperations =>
        context.tr(
              shared.LocaleKeys.reportPageSectionInventoryOps,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Inventory & Operations',
      ReportSection.forecastingAndInsights =>
        context.tr(
              shared.LocaleKeys.reportPageSectionForecastingInsights,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Forecasting & Insights',
    };
  }

  static List<ReportCategory> buildCategories(BuildContext context) {
    return [
      ReportCategory(
        id: 'sales_trends',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategorySalesTrendsTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Sales Trends',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategorySalesTrendsSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Track sales performance by day, week, month, or year',
        type: ReportType.salesTrends,
        section: ReportSection.salesAndRevenue,
      ),
      ReportCategory(
        id: 'dashboard',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryDashboardTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Sales Dashboard',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryDashboardSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'KPI overview — profit, averages, totals',
        type: ReportType.salesDashboard,
        section: ReportSection.salesAndRevenue,
      ),
      ReportCategory(
        id: 'payment_modes',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryPaymentModesTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Payment Modes',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryPaymentModesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Breakdown of revenue by payment method',
        type: ReportType.paymentModes,
        section: ReportSection.salesAndRevenue,
      ),
      ReportCategory(
        id: 'order_types',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryOrderTypesTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Order Channels',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryOrderTypesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Dine-in vs Takeaway, Delivery & cancellations',
        type: ReportType.orderTypes,
        section: ReportSection.salesAndRevenue,
      ),
      ReportCategory(
        id: 'profit_and_loss',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryProfitLossTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Profit & Loss (P&L)',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryProfitLossSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Revenue, COGS, expenses & true net margin',
        type: ReportType.profitAndLoss,
        section: ReportSection.profitAndFinancial,
      ),
      ReportCategory(
        id: 'expenditure',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryExpenditureTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Expenditure Report',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryExpenditureSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Expense vs income and category breakdown',
        type: ReportType.expenditure,
        section: ReportSection.profitAndFinancial,
      ),
      ReportCategory(
        id: 'discount_and_tax',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryDiscountTaxTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Discounts & Tax',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryDiscountTaxSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Discount leakage, taxable base & tax collected',
        type: ReportType.discountAndTax,
        section: ReportSection.profitAndFinancial,
      ),
      ReportCategory(
        id: 'top_items',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryTopItemsTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Top Selling Items',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryTopItemsSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Discover your best-performing menu items',
        type: ReportType.topSellingItems,
        section: ReportSection.menuAndCustomers,
      ),
      ReportCategory(
        id: 'menu_item_sales',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryMenuItemSalesTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Menu Item Sales',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryMenuItemSalesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Detailed sales and profit by menu item',
        type: ReportType.menuItemSales,
        section: ReportSection.menuAndCustomers,
      ),
      ReportCategory(
        id: 'category_sales',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryCategorySalesTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Category Sales',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryCategorySalesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Items sold & revenue per menu category',
        type: ReportType.categorySales,
        section: ReportSection.menuAndCustomers,
      ),
      ReportCategory(
        id: 'menu_engineering',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryMenuEngineeringTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Menu Engineering',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryMenuEngineeringSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Stars, Plowhorses, Puzzles & Dogs matrix',
        type: ReportType.menuEngineering,
        section: ReportSection.menuAndCustomers,
      ),
      ReportCategory(
        id: 'customer_insights',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryCustomerInsightsTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Customers & Loyalty',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryCustomerInsightsSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Top repeat customers, spend & loyalty tiers',
        type: ReportType.customerInsights,
        section: ReportSection.menuAndCustomers,
      ),
      ReportCategory(
        id: 'inventory_stock',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryInventoryStockTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Inventory Stock',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryInventoryStockSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Stock levels, units, and reorder warnings',
        type: ReportType.inventoryStock,
        section: ReportSection.inventoryAndOperations,
      ),
      ReportCategory(
        id: 'purchases',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryPurchasesTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Purchase Summary',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryPurchasesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Procurement costs and volume trends',
        type: ReportType.purchases,
        section: ReportSection.inventoryAndOperations,
      ),
      ReportCategory(
        id: 'stock_adjustments',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryStockAdjustmentsTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Stock Adjustments',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryStockAdjustmentsSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Manual stock additions, reductions, and reasons',
        type: ReportType.stockAdjustments,
        section: ReportSection.inventoryAndOperations,
      ),
      ReportCategory(
        id: 'peak_hours',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryPeakHoursTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Peak Hours',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryPeakHoursSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Busiest hours for staffing & prep planning',
        type: ReportType.peakHours,
        section: ReportSection.inventoryAndOperations,
      ),
      ReportCategory(
        id: 'table_performance',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryTablePerformanceTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Table Performance',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryTablePerformanceSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Revenue, orders & avg check per table',
        type: ReportType.tablePerformance,
        section: ReportSection.inventoryAndOperations,
      ),
      ReportCategory(
        id: 'staff_summary',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryStaffSummaryTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Staff & Attendance',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryStaffSummarySubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Attendance rate, absences & base payroll',
        type: ReportType.staffSummary,
        section: ReportSection.inventoryAndOperations,
      ),
      ReportCategory(
        id: 'ai_demand_insights',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryAiInsightsTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Insights & Demand Forecasting',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryAiInsightsSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Predict rush hours, 7-day sales trends, stockouts & BCG menu matrix',
        type: ReportType.aiDemandInsights,
        section: ReportSection.forecastingAndInsights,
      ),
    ];
  }

  /// Resolves a [ReportCategory] for deep links or named routes.
  static ReportCategory resolveCategory(
    BuildContext context, {
    required ReportType type,
    String? itemName,
  }) {
    final trimmedItem = itemName?.trim();
    if (type == ReportType.menuItemSales &&
        trimmedItem != null &&
        trimmedItem.isNotEmpty) {
      return ReportCategory(
        id: 'item_sales_$trimmedItem',
        title:
            context.tr(
              shared.LocaleKeys.reportPageItemSalesTitle,
              track: shared.TrackConstants.reportPageTrack,
              params: {'name': trimmedItem},
            ) ??
            '$trimmedItem Sales',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageItemSalesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Detailed sales, quantity sold & profit trends',
        type: ReportType.menuItemSales,
        section: ReportSection.menuAndCustomers,
        filterItemName: trimmedItem,
      );
    }

    final categories = buildCategories(context);
    for (final cat in categories) {
      if (cat.type == type) return cat;
    }

    if (type == ReportType.dailySales) {
      return ReportCategory(
        id: 'daily_sales',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryDailySalesTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Daily Sales',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryDailySalesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Track day-by-day revenue and profit trends',
        type: ReportType.dailySales,
        section: ReportSection.salesAndRevenue,
      );
    }

    if (type == ReportType.monthlySales) {
      return ReportCategory(
        id: 'monthly_sales',
        title:
            context.tr(
              shared.LocaleKeys.reportPageCategoryMonthlySalesTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Monthly Sales',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageCategoryMonthlySalesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Compare performance across months',
        type: ReportType.monthlySales,
        section: ReportSection.salesAndRevenue,
      );
    }

    return categories.first;
  }
}
