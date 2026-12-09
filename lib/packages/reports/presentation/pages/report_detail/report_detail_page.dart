import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../bloc/reports_cubit/reports_cubit.dart';
import '../../../domain/entities/report_category.dart';
import '../../../domain/utils/report_date_utils.dart';
import '../../services/report_export_service.dart';
import 'widget/date_range_filter_bar.dart';
import 'widget/sales_line_chart.dart';
import 'widget/monthly_bar_chart.dart';
import 'widget/top_items_bar_chart.dart';
import 'widget/payment_mode_pie_chart.dart';
import 'widget/dashboard_kpi_card.dart';
import 'widget/inventory_stock_bar_chart.dart';
import 'widget/purchase_summary_bar_chart.dart';
import 'widget/expenditure_summary_pie_chart.dart';
import 'widget/menu_item_sales_bar_chart.dart';
import 'widget/stock_adjustments_bar_chart.dart';
import 'widget/sales_period_format_selector.dart';
import 'widget/sales_trends_chart.dart';
import 'widget/report_data_table.dart';
import 'widget/insights_dashboard_view.dart';
import 'widget/profit_loss_view.dart';
import 'widget/menu_engineering_view.dart';
import 'widget/peak_hours_view.dart';
import 'widget/category_sales_view.dart';
import 'widget/order_type_view.dart';
import 'widget/customer_insights_view.dart';
import 'widget/table_performance_view.dart';
import 'widget/discount_tax_view.dart';
import 'widget/staff_attendance_view.dart';
import 'widget/report_empty_view.dart';

class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({super.key, required this.category});
  final ReportCategory category;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  DateTimeRange? _range;
  late final ValueNotifier<bool> _isTableViewNotifier;

  @override
  void initState() {
    super.initState();
    _isTableViewNotifier = ValueNotifier<bool>(false);
    if (widget.category.type == ReportType.inventoryStock) {
      final now = DateTime.now();
      _range = DateTimeRange(start: now, end: now);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<ReportsCubit>().loadReport(
          widget.category.type,
          _range!,
          itemName: widget.category.filterItemName,
        );
      });
    }
  }

  @override
  void dispose() {
    _isTableViewNotifier.dispose();
    super.dispose();
  }

  void _onRangeChanged(DateTimeRange range) {
    _range = range;
    context.read<ReportsCubit>().loadReport(
      widget.category.type,
      range,
      itemName: widget.category.filterItemName,
    );
  }

  String? _formatDateRangeStr(BuildContext context) {
    if (_range == null) return null;
    final s = _range!.start.toIso8601String().substring(0, 10);
    final e = _range!.end.toIso8601String().substring(0, 10);
    return context.tr(
          shared.LocaleKeys.reportPageDateRangeTo,
          track: shared.TrackConstants.reportPageTrack,
          params: {'start': s, 'end': e},
        ) ??
        '$s to $e';
  }

  ReportExportRowData? _extractExportData(
    ReportsState state,
    BuildContext context,
  ) {
    final rangeStr = _formatDateRangeStr(context);
    final title = widget.category.title;

    if (state is ReportsSalesTrendsLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnPeriod,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Period',
        context.tr(
              shared.LocaleKeys.reportPageColumnInvoices,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Invoices',
        context.tr(
              shared.LocaleKeys.reportPageColumnTotalSales,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Gross Sales',
        context.tr(
              shared.LocaleKeys.reportPageColumnNetSales,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Net Sales',
        context.tr(
              shared.LocaleKeys.reportPageColumnTax,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Tax',
        context.tr(
              shared.LocaleKeys.reportPageTotalDiscount,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Discount',
        context.tr(
              shared.LocaleKeys.reportPageColumnCost,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Cost',
        context.tr(
              shared.LocaleKeys.reportPageColumnProfit,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Profit',
        context.tr(
              shared.LocaleKeys.reportPageColumnMargin,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Margin %',
      ];
      final rows = state.entries.map((e) {
        return [
          ReportDateUtils.formatPeriod(
            period: e.period,
            format: state.format,
            startDate: e.startDate,
            endDate: e.endDate,
          ),
          e.totalInvoices,
          e.totalSales,
          e.netTotal,
          e.totalTax,
          e.totalDiscount,
          e.totalCost,
          e.totalProfit,
          e.profitPercentage != null
              ? '${e.profitPercentage!.toStringAsFixed(1)}%'
              : '—',
        ];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsDailySalesLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnDate,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Date',
        context.tr(
              shared.LocaleKeys.reportPageColumnInvoices,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Invoices',
        context.tr(
              shared.LocaleKeys.reportPageColumnTotalSales,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Gross Sales',
        context.tr(
              shared.LocaleKeys.reportPageColumnTax,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Tax',
        context.tr(
              shared.LocaleKeys.reportPageTotalDiscount,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Discount',
        context.tr(
              shared.LocaleKeys.reportPageColumnNetSales,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Net Sales',
        context.tr(
              shared.LocaleKeys.reportPageColumnCost,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Cost',
        context.tr(
              shared.LocaleKeys.reportPageColumnProfit,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Profit',
        context.tr(
              shared.LocaleKeys.reportPageColumnMargin,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Margin %',
      ];
      final rows = state.entries.map((e) {
        return [
          e.saleDate,
          e.totalInvoices,
          e.totalSales,
          e.totalTax,
          e.totalDiscount,
          e.netTotal,
          e.dailyCost,
          e.dailyProfit,
          e.profitPercentage != null
              ? '${e.profitPercentage!.toStringAsFixed(1)}%'
              : '—',
        ];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsMonthlySalesLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnMonth,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Month',
        context.tr(
              shared.LocaleKeys.reportPageColumnInvoices,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Invoices',
        context.tr(
              shared.LocaleKeys.reportPageColumnTotalSales,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Gross Sales',
        context.tr(
              shared.LocaleKeys.reportPageColumnTax,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Tax',
        context.tr(
              shared.LocaleKeys.reportPageTotalDiscount,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Discount',
        context.tr(
              shared.LocaleKeys.reportPageColumnNetSales,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Net Sales',
        context.tr(
              shared.LocaleKeys.reportPageColumnCost,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Cost',
        context.tr(
              shared.LocaleKeys.reportPageColumnProfit,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Profit',
        context.tr(
              shared.LocaleKeys.reportPageColumnMargin,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Margin %',
      ];
      final rows = state.entries.map((e) {
        return [
          e.saleMonth,
          e.totalInvoices,
          e.totalSales,
          e.totalTax,
          e.totalDiscount,
          e.netTotal,
          e.monthlyCost,
          e.monthlyProfit,
          e.profitPercentage != null
              ? '${e.profitPercentage!.toStringAsFixed(1)}%'
              : '—',
        ];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsTopItemsLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnItemName,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Item Name',
        context.tr(
              shared.LocaleKeys.reportPageColumnQuantity,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Qty Sold',
        context.tr(
              shared.LocaleKeys.reportPageColumnAmount,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Revenue',
        context.tr(
              shared.LocaleKeys.reportPageColumnCost,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Cost',
        context.tr(
              shared.LocaleKeys.reportPageColumnProfit,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Profit',
      ];
      final rows = state.items.map((e) {
        return [
          e.itemName,
          e.totalQuantity,
          e.totalRevenue,
          e.totalCost,
          e.profit,
        ];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsMenuItemSalesLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnItemName,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Item Name',
        context.tr(
              shared.LocaleKeys.reportPageColumnPeriod,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Period',
        context.tr(
              shared.LocaleKeys.reportPageColumnQuantity,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Qty Sold',
        context.tr(
              shared.LocaleKeys.reportPageColumnAmount,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Total Amount',
        context.tr(
              shared.LocaleKeys.reportPageColumnCost,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Total Cost',
        context.tr(
              shared.LocaleKeys.reportPageColumnProfit,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Profit',
        context.tr(
              shared.LocaleKeys.reportPageColumnMargin,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Margin %',
      ];
      final rows = state.entries.map((e) {
        return [
          e.itemName,
          ReportDateUtils.formatPeriod(
            period: e.period,
            format: state.format,
            startDate: e.startDate,
            endDate: e.endDate,
          ),
          e.quantitySold,
          e.totalAmount,
          e.totalCost,
          e.totalProfit,
          e.profitPercentage != null
              ? '${e.profitPercentage!.toStringAsFixed(1)}%'
              : '—',
        ];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsPaymentModesLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnPaymentMethod,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Payment Method',
        context.tr(
              shared.LocaleKeys.reportPageColumnTransactions,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Transactions',
        context.tr(
              shared.LocaleKeys.reportPageColumnAmount,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Total Amount',
      ];
      final rows = state.entries.map((e) {
        return [e.paymentMethodName, e.transactionCount, e.totalAmount];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsDashboardLoaded) {
      final d = state.dashboard;
      final headers = [
        context.tr(
              shared.LocaleKeys.commonDescription,
              track: shared.TrackConstants.commonTrack,
            ) ??
            'Metric',
        context.tr(
              shared.LocaleKeys.reportPageColumnAmount,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Value',
      ];
      final rows = [
        [
          context.tr(
                shared.LocaleKeys.reportPageTotalInvoices,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Total Invoices',
          d.totalInvoices,
        ],
        [
          context.tr(
                shared.LocaleKeys.reportPageGrossSales,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Gross Sales',
          d.totalSales,
        ],
        [
          context.tr(
                shared.LocaleKeys.reportPageTotalTax,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Total Tax',
          d.totalTax,
        ],
        [
          context.tr(
                shared.LocaleKeys.reportPageTotalDiscount,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Total Discount',
          d.totalDiscount,
        ],
        [
          context.tr(
                shared.LocaleKeys.reportPageNetTotal,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Net Total',
          d.netTotal,
        ],
        [
          context.tr(
                shared.LocaleKeys.reportPageAvgOrderValue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Average Order Value',
          d.averageOrderValue,
        ],
        [
          context.tr(
                shared.LocaleKeys.reportPageTotalCost,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Total Cost',
          d.totalCost,
        ],
        [
          context.tr(
                shared.LocaleKeys.reportPageTotalProfit,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Total Profit',
          d.totalProfit,
        ],
        [
          context.tr(
                shared.LocaleKeys.reportPageProfitMarginPctLabel,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Profit Margin %',
          d.profitPercentage != null
              ? '${d.profitPercentage!.toStringAsFixed(1)}%'
              : '—',
        ],
      ];
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsInventoryStockLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnItemName,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Item Name',
        context.tr(
              shared.LocaleKeys.reportPageColumnStock,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Current Stock',
        context.tr(
              shared.LocaleKeys.reportPageColumnUnit,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Unit',
      ];
      final rows = state.entries.map((e) {
        return [e.name, e.currentStock, e.purchaseUnit];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr:
            context.tr(
              shared.LocaleKeys.reportPageCurrentStatus,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Current Status',
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsPurchasesLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnPeriod,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Period',
        context.tr(
              shared.LocaleKeys.reportPageColumnItemName,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Item Name',
        context.tr(
              shared.LocaleKeys.reportPageColumnUnit,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Unit',
        context.tr(
              shared.LocaleKeys.reportPageColumnQuantity,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Qty Bought',
        context.tr(
              shared.LocaleKeys.reportPageColumnCost,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Total Cost',
      ];
      final rows = state.entries.map((e) {
        return [
          ReportDateUtils.formatPeriod(
            period: e.period,
            format: state.format,
            startDate: e.startDate,
            endDate: e.endDate,
          ),
          e.itemName,
          e.purchaseUnit,
          e.totalQty,
          e.totalCost,
        ];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsExpenditureLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnPeriod,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Period',
        context.tr(
              shared.LocaleKeys.reportPageColumnType,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Type',
        context.tr(
              shared.LocaleKeys.reportPageColumnCategory,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Category',
        context.tr(
              shared.LocaleKeys.reportPageColumnTransactions,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Transactions',
        context.tr(
              shared.LocaleKeys.reportPageColumnAmount,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Total Amount',
      ];
      final rows = state.entries.map((e) {
        return [
          ReportDateUtils.formatPeriod(
            period: e.period,
            format: state.format,
            startDate: e.startDate,
            endDate: e.endDate,
          ),
          e.type,
          e.categoryName,
          e.transactionCount,
          e.totalAmount,
        ];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsStockAdjustmentsLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnPeriod,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Period',
        context.tr(
              shared.LocaleKeys.reportPageColumnItemName,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Item Name',
        context.tr(
              shared.LocaleKeys.reportPageColumnAdjustmentType,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Adjustment Type',
        context.tr(
              shared.LocaleKeys.reportPageColumnAdjustedQty,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Adjusted Qty',
        context.tr(
              shared.LocaleKeys.reportPageColumnPreviousStock,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Previous Stock',
        context.tr(
              shared.LocaleKeys.reportPageColumnNewStock,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'New Stock',
        context.tr(
              shared.LocaleKeys.reportPageColumnReason,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Reason',
      ];
      final rows = state.entries.map((e) {
        return [
          ReportDateUtils.formatPeriod(
            period: e.period,
            format: state.format,
            startDate: e.startDate,
            endDate: e.endDate,
          ),
          e.inventoryName,
          e.adjustmentType.toUpperCase(),
          e.adjustedQty,
          e.previousStock,
          e.newStock,
          e.reason,
        ];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsAiInsightsLoaded) {
      final headers = [
        context.tr(
              shared.LocaleKeys.reportPageColumnForecastDate,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Forecast Date',
        context.tr(
              shared.LocaleKeys.reportPageColumnProjectedSales,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Projected Sales',
        context.tr(
              shared.LocaleKeys.reportPageColumnProjectedOrders,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Projected Orders',
        context.tr(
              shared.LocaleKeys.reportPageColumnLowerBound80,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Lower Bound (80%)',
        context.tr(
              shared.LocaleKeys.reportPageColumnUpperBound80,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Upper Bound (80%)',
      ];
      final rows = state.insights.salesForecasts.map((f) {
        return [
          f.dateIso,
          f.predictedSales,
          f.predictedOrders,
          f.lowerBound,
          f.upperBound,
        ];
      }).toList();
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
      );
    }

    if (state is ReportsProfitLossLoaded) {
      final s = state.summary;
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: [
          context.tr(
                shared.LocaleKeys.reportPageColumnMetric,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Metric',
          context.tr(
                shared.LocaleKeys.reportPageColumnAmount,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Amount',
        ],
        rows: [
          [
            context.tr(
                  shared.LocaleKeys.reportPageTotalInvoices,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Total Invoices',
            s.totalInvoices,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPagePnlGrossSales,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Gross Sales',
            s.grossSales,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPagePnlDiscounts,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Discounts',
            -s.totalDiscount,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPagePnlTaxesCollected,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Tax Collected',
            s.totalTax,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPagePnlNetRevenue,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Net Revenue',
            s.netRevenue,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPagePnlCogs,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Cost of Goods Sold (COGS)',
            -s.totalCogs,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPagePnlGrossProfit,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Gross Profit',
            s.grossProfit,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPagePnlOtherIncome,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Other Income',
            s.otherIncome,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPagePnlOperatingExpenditure,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Operating Expenditure',
            -s.totalExpenditure,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPagePnlPurchasesOutflow,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Inventory Purchases',
            s.totalPurchases,
          ],
          [
            context.tr(
                  shared.LocaleKeys.reportPageNetProfit,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Net Profit',
            s.netProfit,
          ],
        ],
      );
    }

    if (state is ReportsMenuEngineeringLoaded) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: [
          context.tr(
                shared.LocaleKeys.reportPageColumnItemName,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Item Name',
          context.tr(
                shared.LocaleKeys.reportPageColumnQuadrant,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Quadrant',
          context.tr(
                shared.LocaleKeys.reportPageChartQtySold,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Qty Sold',
          context.tr(
                shared.LocaleKeys.reportPageChartRevenue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Revenue',
          context.tr(
                shared.LocaleKeys.reportPageColumnCost,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Cost',
          context.tr(
                shared.LocaleKeys.reportPageColumnProfit,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Profit',
          context.tr(
                shared.LocaleKeys.reportPageColumnMargin,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Margin %',
        ],
        rows: state.entries
            .map(
              (e) => [
                e.itemName,
                e.quadrant.name.toUpperCase(),
                e.quantitySold,
                e.revenue,
                e.cost,
                e.profit,
                '${e.profitMarginPct.toStringAsFixed(1)}%',
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsPeakHoursLoaded) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: [
          context.tr(
                shared.LocaleKeys.reportPageColumnHour,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Hour',
          context.tr(
                shared.LocaleKeys.reportPageColumnOrders,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Orders',
          context.tr(
                shared.LocaleKeys.reportPageChartRevenue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Revenue',
          context.tr(
                shared.LocaleKeys.reportPageAvgOrderValue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Avg Order Value',
        ],
        rows: state.entries
            .map(
              (e) => [
                '${e.hour.toString().padLeft(2, '0')}:00',
                e.orderCount,
                e.totalRevenue,
                e.averageOrderValue,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsCategorySalesLoaded) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: [
          context.tr(
                shared.LocaleKeys.reportPageColumnCategory,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Category',
          context.tr(
                shared.LocaleKeys.reportPageColumnItemsSold,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Items Sold',
          context.tr(
                shared.LocaleKeys.reportPageChartRevenue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Revenue',
          context.tr(
                shared.LocaleKeys.reportPageColumnCost,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Cost',
          context.tr(
                shared.LocaleKeys.reportPageColumnProfit,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Profit',
        ],
        rows: state.entries
            .map(
              (e) => [
                e.categoryName,
                e.quantitySold,
                e.totalAmount,
                e.totalCost,
                e.profit,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsOrderTypesLoaded) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: [
          context.tr(
                shared.LocaleKeys.reportPageColumnOrderChannel,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Order Channel',
          context.tr(
                shared.LocaleKeys.reportPageColumnCompleted,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Completed',
          context.tr(
                shared.LocaleKeys.reportPageColumnCanceled,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Canceled',
          context.tr(
                shared.LocaleKeys.reportPageChartRevenue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Revenue',
          context.tr(
                shared.LocaleKeys.reportPageColumnCanceledValue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Canceled Value',
          context.tr(
                shared.LocaleKeys.reportPageColumnAvgTicket,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Avg Ticket',
        ],
        rows: state.entries
            .map(
              (e) => [
                e.orderType,
                e.completedOrders,
                e.canceledOrders,
                e.totalRevenue,
                e.canceledAmount,
                e.averageOrderValue,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsCustomerInsightsLoaded) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: [
          context.tr(
                shared.LocaleKeys.reportPageColumnCustomer,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Customer',
          context.tr(
                shared.LocaleKeys.reportPageColumnPhone,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Phone',
          context.tr(
                shared.LocaleKeys.reportPageColumnLoyaltyTier,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Loyalty Tier',
          context.tr(
                shared.LocaleKeys.reportPageColumnOrders,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Orders',
          context.tr(
                shared.LocaleKeys.reportPageColumnTotalSpent,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Total Spent',
          context.tr(
                shared.LocaleKeys.reportPageAvgOrderValue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Avg Order',
          context.tr(
                shared.LocaleKeys.reportPageColumnPoints,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Points',
        ],
        rows: state.entries
            .map(
              (e) => [
                e.customerName,
                e.phoneNumber,
                e.loyaltyTier,
                e.orderCount,
                e.totalSpent,
                e.avgOrderValue,
                e.pointsBalance,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsTablePerformanceLoaded) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: [
          context.tr(
                shared.LocaleKeys.reportPageColumnTable,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Table',
          context.tr(
                shared.LocaleKeys.reportPageColumnSeats,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Seats',
          context.tr(
                shared.LocaleKeys.reportPageColumnOrders,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Orders',
          context.tr(
                shared.LocaleKeys.reportPageChartRevenue,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Revenue',
          context.tr(
                shared.LocaleKeys.reportPageColumnAvgCheck,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Avg Check',
        ],
        rows: state.entries
            .map(
              (e) => [
                e.tableName,
                e.seatCount,
                e.orderCount,
                e.totalRevenue,
                e.avgOrderValue,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsDiscountTaxLoaded) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: [
          context.tr(
                shared.LocaleKeys.reportPageColumnDate,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Date',
          context.tr(
                shared.LocaleKeys.reportPageColumnInvoices,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Invoices',
          context.tr(
                shared.LocaleKeys.reportPageGrossSales,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Gross Sales',
          context.tr(
                shared.LocaleKeys.reportPageTotalDiscount,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Discount',
          context.tr(
                shared.LocaleKeys.reportPageColumnDiscountPct,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Discount %',
          context.tr(
                shared.LocaleKeys.reportPageColumnTaxableAmount,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Taxable Amount',
          context.tr(
                shared.LocaleKeys.reportPagePnlTaxesCollected,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Tax Collected',
          context.tr(
                shared.LocaleKeys.reportPageNetTotal,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Net Total',
        ],
        rows: state.entries
            .map(
              (e) => [
                e.period,
                e.invoiceCount,
                e.grossSales,
                e.totalDiscount,
                '${e.discountRatePct.toStringAsFixed(1)}%',
                e.taxableAmount,
                e.totalTax,
                e.netTotal,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsStaffAttendanceLoaded) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: [
          context.tr(
                shared.LocaleKeys.reportPageColumnStaffName,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Staff Name',
          context.tr(
                shared.LocaleKeys.reportPageColumnPosition,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Position',
          context.tr(
                shared.LocaleKeys.reportPageColumnPresent,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Present',
          context.tr(
                shared.LocaleKeys.reportPageColumnHalfDay,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Half Day',
          context.tr(
                shared.LocaleKeys.reportPageColumnAbsent,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Absent',
          context.tr(
                shared.LocaleKeys.reportPageColumnAttendancePct,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Attendance %',
          context.tr(
                shared.LocaleKeys.reportPageColumnBaseSalary,
                track: shared.TrackConstants.reportPageTrack,
              ) ??
              'Base Salary',
        ],
        rows: state.entries
            .map(
              (e) => [
                e.employeeName,
                e.position,
                e.presentDays,
                e.halfDays,
                e.absentDays,
                '${e.attendanceRatePct.toStringAsFixed(1)}%',
                e.monthlySalary,
              ],
            )
            .toList(),
      );
    }

    return null;
  }

  void _showExportModal(BuildContext context, ReportsState state) {
    final exportData = _extractExportData(state, context);
    if (exportData == null || exportData.rows.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
                  shared.LocaleKeys.reportPageEmptyData,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'No data found for the selected range',
          ),
        ),
      );
      return;
    }

    final scheme = Theme.of(context).colorScheme;
    final safeName =
        '${widget.category.id}_report_${DateTime.now().millisecondsSinceEpoch}';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.reportPageExportButton,
                          track: shared.TrackConstants.reportPageTrack,
                        ) ??
                        'Export Report',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.picture_as_pdf_rounded,
                      color: Colors.red,
                    ),
                  ),
                  title: Text(
                    context.tr(
                          shared.LocaleKeys.reportPageExportAsPdf,
                          track: shared.TrackConstants.reportPageTrack,
                        ) ??
                        'Export as PDF',
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final result = await ReportExportService.exportToPdf(
                      exportData,
                      baseFilename: safeName,
                    );
                    _handleExportResult(result);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.table_chart_rounded,
                      color: Colors.green,
                    ),
                  ),
                  title: Text(
                    context.tr(
                          shared.LocaleKeys.reportPageExportAsExcel,
                          track: shared.TrackConstants.reportPageTrack,
                        ) ??
                        'Export as Excel (.xlsx)',
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final result = await ReportExportService.exportToExcel(
                      exportData,
                      baseFilename: safeName,
                    );
                    _handleExportResult(result);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.file_present_rounded,
                      color: scheme.primary,
                    ),
                  ),
                  title: Text(
                    context.tr(
                          shared.LocaleKeys.reportPageExportAsCsv,
                          track: shared.TrackConstants.reportPageTrack,
                        ) ??
                        'Export as CSV',
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final result = await ReportExportService.exportToCsv(
                      exportData,
                      baseFilename: safeName,
                    );
                    _handleExportResult(result);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleExportResult(shared.PdfSaveResult result) {
    if (!mounted) return;
    if (result.isSuccess) {
      final successMsg =
          context.tr(
            shared.LocaleKeys.reportPageExportSuccess,
            track: shared.TrackConstants.reportPageTrack,
            params: {'filename': result.filePath ?? 'Report'},
          ) ??
          'Report exported successfully';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMsg), backgroundColor: Colors.green),
      );
    } else {
      final errorMsg =
          context.tr(
            shared.LocaleKeys.reportPageExportFailed,
            track: shared.TrackConstants.reportPageTrack,
            params: {'error': result.errorMessage ?? 'Unknown error'},
          ) ??
          'Export failed: ${result.errorMessage}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDateFilterable = widget.category.type != ReportType.inventoryStock;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.category.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          // Table / Chart view toggle
          ValueListenableBuilder<bool>(
            valueListenable: _isTableViewNotifier,
            builder: (context, isTableView, _) {
              return IconButton(
                tooltip: isTableView
                    ? (context.tr(
                            shared.LocaleKeys.reportPageToggleChart,
                            track: shared.TrackConstants.reportPageTrack,
                          ) ??
                          'View Chart')
                    : (context.tr(
                            shared.LocaleKeys.reportPageToggleTable,
                            track: shared.TrackConstants.reportPageTrack,
                          ) ??
                          'View Table'),
                icon: Icon(
                  isTableView
                      ? Icons.bar_chart_rounded
                      : Icons.table_rows_rounded,
                ),
                onPressed: () {
                  _isTableViewNotifier.value = !isTableView;
                },
              );
            },
          ),
          // Export button
          BlocBuilder<ReportsCubit, ReportsState>(
            builder: (context, state) {
              final isExportable =
                  state is! ReportsLoading &&
                  state is! ReportsError &&
                  state is! ReportsInitial;
              return IconButton(
                tooltip:
                    context.tr(
                      shared.LocaleKeys.reportPageExportButton,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Export',
                icon: const Icon(Icons.download_rounded),
                onPressed: isExportable
                    ? () => _showExportModal(context, state)
                    : null,
              );
            },
          ),
          // Refresh
          IconButton(
            tooltip:
                context.tr(
                  shared.LocaleKeys.reportPageRefreshTooltip,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Refresh Report',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              if (_range != null) {
                context.read<ReportsCubit>().loadReport(
                  widget.category.type,
                  _range!,
                  itemName: widget.category.filterItemName,
                );
              } else {
                context.read<ReportsCubit>().refresh(widget.category.type);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (isDateFilterable)
            DateRangeFilterBar(
              initialPreset: widget.category.type == ReportType.monthlySales
                  ? DateRangePreset.last6Months
                  : DateRangePreset.last30Days,
              onRangeChanged: _onRangeChanged,
            )
          else
            const SizedBox.shrink(),
          if (widget.category.type == ReportType.salesTrends ||
              widget.category.type == ReportType.purchases ||
              widget.category.type == ReportType.expenditure ||
              widget.category.type == ReportType.menuItemSales ||
              widget.category.type == ReportType.stockAdjustments)
            BlocBuilder<ReportsCubit, ReportsState>(
              builder: (context, state) {
                final format = context.read<ReportsCubit>().currentPeriodFormat;
                return SalesPeriodFormatSelector(
                  selectedFormat: format,
                  onFormatChanged: (newFormat) {
                    context.read<ReportsCubit>().changeSalesPeriodFormat(
                      newFormat,
                    );
                  },
                );
              },
            ),
          Expanded(
            child: BlocBuilder<ReportsCubit, ReportsState>(
              builder: (context, state) {
                if (state is ReportsLoading) {
                  return const shared.LoadingPage();
                }
                if (state is ReportsError) {
                  return shared.ErrorPage(
                    errorMsg: state.message,
                    onPressedRetryButton: () {
                      if (_range != null) {
                        context.read<ReportsCubit>().loadReport(
                          widget.category.type,
                          _range!,
                          itemName: widget.category.filterItemName,
                        );
                      } else {
                        context.read<ReportsCubit>().refresh(
                          widget.category.type,
                        );
                      }
                    },
                  );
                }

                return ValueListenableBuilder<bool>(
                  valueListenable: _isTableViewNotifier,
                  builder: (context, isTableView, _) {
                    if (isTableView) {
                      final exportData = _extractExportData(state, context);
                      if (exportData == null || exportData.rows.isEmpty) {
                        return ReportEmptyView(
                          onAction: () => _refreshReport(),
                        );
                      }
                      return ReportDataTable(
                        headers: exportData.headers,
                        rows: exportData.rows,
                      );
                    }
                    return _buildChart(context, state, scheme);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _refreshReport() {
    if (_range != null) {
      context.read<ReportsCubit>().loadReport(
        widget.category.type,
        _range!,
        itemName: widget.category.filterItemName,
      );
    } else {
      context.read<ReportsCubit>().refresh(widget.category.type);
    }
  }

  Widget _buildEmptyState() {
    return ReportEmptyView(onAction: () => _refreshReport());
  }

  Widget _buildChart(
    BuildContext context,
    ReportsState state,
    ColorScheme scheme,
  ) {
    return switch (widget.category.type) {
      ReportType.salesTrends =>
        state is ReportsSalesTrendsLoaded
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: SalesTrendsChart(
                  entries: state.entries,
                  format: state.format,
                ),
              )
            : _buildEmptyState(),
      ReportType.dailySales =>
        state is ReportsSalesTrendsLoaded
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: SalesTrendsChart(
                  entries: state.entries,
                  format: state.format,
                ),
              )
            : (state is ReportsDailySalesLoaded
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: SalesLineChart(entries: state.entries),
                    )
                  : _buildEmptyState()),
      ReportType.monthlySales =>
        state is ReportsSalesTrendsLoaded
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: SalesTrendsChart(
                  entries: state.entries,
                  format: state.format,
                ),
              )
            : (state is ReportsMonthlySalesLoaded
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: MonthlyBarChart(entries: state.entries),
                    )
                  : _buildEmptyState()),
      ReportType.topSellingItems =>
        state is ReportsTopItemsLoaded
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: TopItemsBarChart(items: state.items),
              )
            : _buildEmptyState(),
      ReportType.menuItemSales =>
        state is ReportsMenuItemSalesLoaded
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: MenuItemSalesBarChart(
                  entries: state.entries,
                  format: state.format,
                ),
              )
            : _buildEmptyState(),
      ReportType.paymentModes =>
        state is ReportsPaymentModesLoaded
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: PaymentModePieChart(entries: state.entries),
              )
            : _buildEmptyState(),
      ReportType.salesDashboard =>
        state is ReportsDashboardLoaded
            ? (state.dashboard.totalInvoices == 0 &&
                      state.dashboard.totalSales == 0)
                  ? _buildEmptyState()
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: DashboardKpiCard(dashboard: state.dashboard),
                    )
            : _buildEmptyState(),
      ReportType.inventoryStock =>
        state is ReportsInventoryStockLoaded
            ? (state.entries.isEmpty
                  ? _buildEmptyState()
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: InventoryStockBarChart(entries: state.entries),
                    ))
            : _buildEmptyState(),
      ReportType.purchases =>
        state is ReportsPurchasesLoaded
            ? (state.entries.isEmpty
                  ? _buildEmptyState()
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: PurchaseSummaryBarChart(entries: state.entries),
                    ))
            : _buildEmptyState(),
      ReportType.expenditure =>
        state is ReportsExpenditureLoaded
            ? (state.entries.isEmpty
                  ? _buildEmptyState()
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: ExpenditureSummaryPieChart(entries: state.entries),
                    ))
            : _buildEmptyState(),
      ReportType.stockAdjustments =>
        state is ReportsStockAdjustmentsLoaded
            ? (state.entries.isEmpty
                  ? _buildEmptyState()
                  : Padding(
                      padding: const EdgeInsets.all(16),
                      child: StockAdjustmentsBarChart(entries: state.entries),
                    ))
            : _buildEmptyState(),
      ReportType.aiDemandInsights =>
        state is ReportsAiInsightsLoaded
            ? InsightsDashboardView(insights: state.insights)
            : _buildEmptyState(),
      ReportType.profitAndLoss =>
        state is ReportsProfitLossLoaded
            ? ProfitLossView(summary: state.summary)
            : _buildEmptyState(),
      ReportType.menuEngineering =>
        state is ReportsMenuEngineeringLoaded
            ? MenuEngineeringView(entries: state.entries)
            : _buildEmptyState(),
      ReportType.peakHours =>
        state is ReportsPeakHoursLoaded
            ? PeakHoursView(entries: state.entries)
            : _buildEmptyState(),
      ReportType.categorySales =>
        state is ReportsCategorySalesLoaded
            ? CategorySalesView(entries: state.entries)
            : _buildEmptyState(),
      ReportType.orderTypes =>
        state is ReportsOrderTypesLoaded
            ? OrderTypeView(entries: state.entries)
            : _buildEmptyState(),
      ReportType.customerInsights =>
        state is ReportsCustomerInsightsLoaded
            ? CustomerInsightsView(entries: state.entries)
            : _buildEmptyState(),
      ReportType.tablePerformance =>
        state is ReportsTablePerformanceLoaded
            ? TablePerformanceView(entries: state.entries)
            : _buildEmptyState(),
      ReportType.discountAndTax =>
        state is ReportsDiscountTaxLoaded
            ? DiscountTaxView(entries: state.entries)
            : _buildEmptyState(),
      ReportType.staffSummary =>
        state is ReportsStaffAttendanceLoaded
            ? StaffAttendanceView(entries: state.entries)
            : _buildEmptyState(),
    };
  }
}
