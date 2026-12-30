import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../domain/entities/demand_insights.dart';
import '../../../domain/entities/menu_engineering_entry.dart';
import '../../../domain/entities/report_category.dart';
import '../../../domain/entities/report_drill_down.dart';
import '../../../domain/entities/sales_trend_entry.dart';
import '../../../domain/utils/report_date_utils.dart';
import '../../bloc/reports_cubit/reports_cubit.dart';
import '../../services/report_export_service.dart';

class ReportExportDataMapper {
  ReportExportDataMapper._();

  static String? formatDateRange(BuildContext context, DateTimeRange? range) {
    if (range == null) return null;
    final startStr =
        core.DateUtil.localFormatDateTime(
          range.start,
          core.DateUtil.dateFormat10,
        ) ??
        core.DateUtil.formatDateLabel(range.start);
    final endStr =
        core.DateUtil.localFormatDateTime(
          range.end,
          core.DateUtil.dateFormat10,
        ) ??
        core.DateUtil.formatDateLabel(range.end);
    return context.tr(
          shared.LocaleKeys.reportPageDateRangeTo,
          track: shared.TrackConstants.reportPageTrack,
          params: {'start': startStr, 'end': endStr},
        ) ??
        '$startStr to $endStr';
  }

  static String _tr(
    BuildContext context,
    String key,
    String fallback, {
    Map<String, String>? params,
    String? track,
  }) =>
      context.tr(
        key,
        track: track ?? shared.TrackConstants.reportPageTrack,
        params: params,
      ) ??
      fallback;

  static ReportExportRowData? fromState(
    BuildContext context, {
    required ReportsState state,
    required ReportCategory category,
    required DateTimeRange? range,
  }) {
    final rangeStr = formatDateRange(context, range);
    final effectiveRange =
        range ??
        DateTimeRange(
          start: core.DateUtil.startOfDay(
            DateTime.now().subtract(const Duration(days: 29)),
          ),
          end: core.DateUtil.endOfDay(DateTime.now()),
        );
    final startIso = core.DateUtil.startOfDay(effectiveRange.start)
        .toIso8601String();
    final endIso = core.DateUtil.endOfDay(effectiveRange.end).toIso8601String();
    final title = category.title;
    final dateRangePrefix = _tr(
      context,
      shared.LocaleKeys.reportPageExportDateRangePrefix,
      'Date Range: ${rangeStr ?? ''}',
      params: {'range': rangeStr ?? ''},
    ).split(':').first.trim();
    final periodPrefix = _tr(
      context,
      shared.LocaleKeys.reportPageExportPeriodPrefix,
      'Period: ${rangeStr ?? ''}',
      params: {'period': rangeStr ?? ''},
    ).split(':').first.trim();
    final generatedPrefix = _tr(
      context,
      shared.LocaleKeys.reportPageExportGeneratedAt,
      'Generated: ',
      params: {'timestamp': ''},
    ).split(':').first.trim();

    ReportExportRowData build({
      required List<String> headers,
      required List<List<dynamic>> rows,
      List<ReportColumnFormat>? columnFormats,
      List<ReportExportSection> extraSections = const [],
      List<ReportDrillDownQuery?>? drillDownQueries,
      String? overrideDateRangeStr,
    }) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: overrideDateRangeStr ?? rangeStr,
        headers: headers,
        rows: rows,
        columnFormats: columnFormats,
        extraSections: extraSections,
        drillDownQueries: drillDownQueries,
        dateRangePrefix: dateRangePrefix,
        periodPrefix: periodPrefix,
        generatedPrefix: generatedPrefix,
      );
    }

    if (state is ReportsSalesTrendsLoaded) {
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnPeriod, 'Period'),
          _tr(context, shared.LocaleKeys.reportPageColumnInvoices, 'Invoices'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnTotalSales,
            'Gross Sales',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnNetSales, 'Net Sales'),
          _tr(context, shared.LocaleKeys.reportPageColumnTax, 'Tax'),
          _tr(context, shared.LocaleKeys.reportPageTotalDiscount, 'Discount'),
          _tr(context, shared.LocaleKeys.reportPageColumnCost, 'Cost'),
          _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
          _tr(context, shared.LocaleKeys.reportPageColumnMargin, 'Margin %'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.percent,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => PeriodSalesDrillDownQuery(
                startIso: startIso,
                endIso: endIso,
                period: e.period,
                format: state.format,
                displayLabel: ReportDateUtils.formatPeriod(
                  period: e.period,
                  format: state.format,
                  startDate: e.startDate,
                  endDate: e.endDate,
                ),
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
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
                e.profitPercentage,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsDailySalesLoaded) {
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
          _tr(context, shared.LocaleKeys.reportPageColumnInvoices, 'Invoices'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnTotalSales,
            'Gross Sales',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnTax, 'Tax'),
          _tr(context, shared.LocaleKeys.reportPageTotalDiscount, 'Discount'),
          _tr(context, shared.LocaleKeys.reportPageColumnNetSales, 'Net Sales'),
          _tr(context, shared.LocaleKeys.reportPageColumnCost, 'Cost'),
          _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
          _tr(context, shared.LocaleKeys.reportPageColumnMargin, 'Margin %'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.percent,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => PeriodSalesDrillDownQuery(
                startIso: startIso,
                endIso: endIso,
                period: e.saleDate,
                format: SalesPeriodFormat.daily,
                displayLabel: ReportDateUtils.formatPeriod(
                  period: e.saleDate,
                  format: SalesPeriodFormat.daily,
                ),
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
                ReportDateUtils.formatPeriod(
                  period: e.saleDate,
                  format: state.entries.isNotEmpty
                      ? SalesPeriodFormat.daily
                      : SalesPeriodFormat.daily,
                ),
                e.totalInvoices,
                e.totalSales,
                e.totalTax,
                e.totalDiscount,
                e.netTotal,
                e.dailyCost,
                e.dailyProfit,
                e.profitPercentage,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsMonthlySalesLoaded) {
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnMonth, 'Month'),
          _tr(context, shared.LocaleKeys.reportPageColumnInvoices, 'Invoices'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnTotalSales,
            'Gross Sales',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnTax, 'Tax'),
          _tr(context, shared.LocaleKeys.reportPageTotalDiscount, 'Discount'),
          _tr(context, shared.LocaleKeys.reportPageColumnNetSales, 'Net Sales'),
          _tr(context, shared.LocaleKeys.reportPageColumnCost, 'Cost'),
          _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
          _tr(context, shared.LocaleKeys.reportPageColumnMargin, 'Margin %'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.percent,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => PeriodSalesDrillDownQuery(
                startIso: startIso,
                endIso: endIso,
                period: e.saleMonth,
                format: SalesPeriodFormat.monthly,
                displayLabel: ReportDateUtils.formatPeriod(
                  period: e.saleMonth,
                  format: SalesPeriodFormat.monthly,
                ),
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
                ReportDateUtils.formatPeriod(
                  period: e.saleMonth,
                  format: SalesPeriodFormat.monthly,
                ),
                e.totalInvoices,
                e.totalSales,
                e.totalTax,
                e.totalDiscount,
                e.netTotal,
                e.monthlyCost,
                e.monthlyProfit,
                e.profitPercentage,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsTopItemsLoaded) {
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnItemName, 'Item Name'),
          _tr(context, shared.LocaleKeys.reportPageColumnQuantity, 'Qty Sold'),
          _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
          _tr(context, shared.LocaleKeys.reportPageColumnCost, 'Cost'),
          _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.items
            .map(
              (e) => MenuItemDrillDownQuery(
                itemName: e.itemName,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
        rows: state.items
            .map(
              (e) => [
                e.itemName,
                e.totalQuantity,
                e.totalRevenue,
                e.totalCost,
                e.profit,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsMenuItemSalesLoaded) {
      final hasItemFilter =
          category.filterItemName != null &&
          category.filterItemName!.trim().isNotEmpty;
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnItemName, 'Item Name'),
          _tr(context, shared.LocaleKeys.reportPageColumnPeriod, 'Period'),
          _tr(context, shared.LocaleKeys.reportPageColumnQuantity, 'Qty Sold'),
          _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
          _tr(context, shared.LocaleKeys.reportPageColumnCost, 'Cost'),
          _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
          _tr(context, shared.LocaleKeys.reportPageColumnMargin, 'Margin %'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.percent,
        ],
        drillDownQueries: state.entries
            .map<ReportDrillDownQuery>(
              (e) => hasItemFilter
                  ? PeriodSalesDrillDownQuery(
                      startIso: startIso,
                      endIso: endIso,
                      period: e.period,
                      format: state.format,
                      displayLabel: ReportDateUtils.formatPeriod(
                        period: e.period,
                        format: state.format,
                        startDate: e.startDate,
                        endDate: e.endDate,
                      ),
                    )
                  : MenuItemDrillDownQuery(
                      itemName: e.itemName,
                      startIso: startIso,
                      endIso: endIso,
                    ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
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
                e.profitPercentage,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsPaymentModesLoaded) {
      return build(
        headers: [
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnPaymentMethod,
            'Payment Method',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnTransactions,
            'Transactions',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnAmount, 'Amount'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => PeriodSalesDrillDownQuery(
                startIso: startIso,
                endIso: endIso,
                kind: PeriodDrillDownKind.paymentMode,
                paymentMethod: e.paymentMethodName,
                displayLabel: e.paymentMethodName,
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [e.paymentMethodName, e.transactionCount, e.totalAmount],
            )
            .toList(),
      );
    }

    if (state is ReportsDashboardLoaded) {
      final d = state.dashboard;
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnMetric, 'Metric'),
          _tr(context, shared.LocaleKeys.reportPageColumnAmount, 'Value'),
        ],
        columnFormats: const [ReportColumnFormat.text, ReportColumnFormat.text],
        rows: [
          [
            _tr(
              context,
              shared.LocaleKeys.reportPageTotalInvoices,
              'Total Invoices',
            ),
            ReportExportService.formatCellValue(
              d.totalInvoices,
              format: ReportColumnFormat.count,
            ),
          ],
          [
            _tr(context, shared.LocaleKeys.reportPageGrossSales, 'Gross Sales'),
            ReportExportService.formatCellValue(
              d.totalSales,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(context, shared.LocaleKeys.reportPageTotalTax, 'Total Tax'),
            ReportExportService.formatCellValue(
              d.totalTax,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPageTotalDiscount,
              'Total Discount',
            ),
            ReportExportService.formatCellValue(
              d.totalDiscount,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(context, shared.LocaleKeys.reportPageNetTotal, 'Net Total'),
            ReportExportService.formatCellValue(
              d.netTotal,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPageAvgOrderValue,
              'Average Order Value',
            ),
            ReportExportService.formatCellValue(
              d.averageOrderValue,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(context, shared.LocaleKeys.reportPageTotalCost, 'Total Cost'),
            ReportExportService.formatCellValue(
              d.totalCost,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPageTotalProfit,
              'Total Profit',
            ),
            ReportExportService.formatCellValue(
              d.totalProfit,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPageProfitMarginPctLabel,
              'Profit Margin %',
            ),
            ReportExportService.formatCellValue(
              d.profitPercentage,
              format: ReportColumnFormat.percent,
            ),
          ],
        ],
      );
    }

    if (state is ReportsInventoryStockLoaded) {
      return build(
        overrideDateRangeStr: _tr(
          context,
          shared.LocaleKeys.reportPageCurrentStatus,
          'Current Status',
        ),
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnItemName, 'Item Name'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnStock,
            'Current Stock',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnUnit, 'Unit'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.decimal,
          ReportColumnFormat.text,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => InventoryLedgerDrillDownQuery(
                inventoryId: e.id,
                itemName: e.name,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
        rows: state.entries
            .map((e) => [e.name, e.currentStock, e.purchaseUnit])
            .toList(),
      );
    }

    if (state is ReportsPurchasesLoaded) {
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnPeriod, 'Period'),
          _tr(context, shared.LocaleKeys.reportPageColumnItemName, 'Item Name'),
          _tr(context, shared.LocaleKeys.reportPageColumnUnit, 'Unit'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnQuantity,
            'Qty Bought',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnCost, 'Total Cost'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.decimal,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => InventoryLedgerDrillDownQuery(
                itemName: e.itemName,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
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
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsExpenditureLoaded) {
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnPeriod, 'Period'),
          _tr(context, shared.LocaleKeys.reportPageColumnType, 'Type'),
          _tr(context, shared.LocaleKeys.reportPageColumnCategory, 'Category'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnTransactions,
            'Transactions',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnAmount, 'Amount'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => ExpenditureDrillDownQuery(
                categoryName: e.categoryName,
                type: e.type,
                period: e.period,
                format: state.format,
                periodLabel: ReportDateUtils.formatPeriod(
                  period: e.period,
                  format: state.format,
                  startDate: e.startDate,
                  endDate: e.endDate,
                ),
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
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
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsStockAdjustmentsLoaded) {
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnPeriod, 'Period'),
          _tr(context, shared.LocaleKeys.reportPageColumnItemName, 'Item Name'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnAdjustmentType,
            'Adjustment Type',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnAdjustedQty,
            'Adjusted Qty',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnPreviousStock,
            'Previous Stock',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnNewStock, 'New Stock'),
          _tr(context, shared.LocaleKeys.reportPageColumnReason, 'Reason'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.decimal,
          ReportColumnFormat.decimal,
          ReportColumnFormat.decimal,
          ReportColumnFormat.text,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => InventoryLedgerDrillDownQuery(
                inventoryId: e.inventoryId,
                itemName: e.inventoryName,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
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
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsAiInsightsLoaded) {
      final yesStr = _tr(context, shared.LocaleKeys.reportPageYes, 'Yes');
      final noStr = _tr(context, shared.LocaleKeys.reportPageNo, 'No');

      return build(
        headers: [
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnForecastDate,
            'Forecast Date',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnProjectedSales,
            'Projected Sales',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnProjectedOrders,
            'Projected Orders',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnLowerBound80,
            'Lower Bound (80%)',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnUpperBound80,
            'Upper Bound (80%)',
          ),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.currency,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
        ],
        rows: state.insights.salesForecasts
            .map(
              (f) => [
                ReportDateUtils.formatPeriod(
                  period: f.dateIso,
                  format: SalesPeriodFormat.daily,
                ),
                f.predictedSales,
                f.predictedOrders,
                f.lowerBound,
                f.upperBound,
              ],
            )
            .toList(),
        extraSections: [
          ReportExportSection(
            title: _tr(
              context,
              shared.LocaleKeys.reportPageExportSectionPeakHours,
              'Hourly Rush Demand',
            ),
            headers: [
              _tr(context, shared.LocaleKeys.reportPageColumnHour, 'Hour'),
              _tr(context, shared.LocaleKeys.reportPageColumnOrders, 'Orders'),
              _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnIsPeak,
                'Peak Hour',
              ),
            ],
            columnFormats: const [
              ReportColumnFormat.text,
              ReportColumnFormat.count,
              ReportColumnFormat.currency,
              ReportColumnFormat.text,
            ],
            rows: state.insights.hourlyDemands
                .where((h) => h.orderCount > 0)
                .map(
                  (h) => [
                    h.timeLabel,
                    h.orderCount,
                    h.totalSales,
                    h.isPeakHour ? yesStr : noStr,
                  ],
                )
                .toList(),
          ),
          ReportExportSection(
            title: _tr(
              context,
              shared.LocaleKeys.reportPageExportSectionStockBurn,
              'Inventory Burn Rate & Runout',
            ),
            headers: [
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnItemName,
                'Item Name',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnStock,
                'Current Stock',
              ),
              _tr(context, shared.LocaleKeys.reportPageColumnUnit, 'Unit'),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnBurnRatePerDay,
                'Daily Burn Rate',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnEstDaysLeft,
                'Est. Days Left',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnUrgentReorder,
                'Urgent Reorder',
              ),
            ],
            columnFormats: const [
              ReportColumnFormat.text,
              ReportColumnFormat.decimal,
              ReportColumnFormat.text,
              ReportColumnFormat.decimal,
              ReportColumnFormat.decimal,
              ReportColumnFormat.text,
            ],
            rows: state.insights.depletionForecasts
                .map(
                  (d) => [
                    d.inventoryName,
                    d.currentStock,
                    d.unit,
                    d.dailyConsumptionRate,
                    d.estimatedDaysRemaining > 90
                        ? _tr(
                            context,
                            shared.LocaleKeys.reportPageAiAmpleStock,
                            'Ample Stock',
                          )
                        : d.estimatedDaysRemaining,
                    d.isUrgentReorder ? yesStr : noStr,
                  ],
                )
                .toList(),
          ),
          ReportExportSection(
            title: _tr(
              context,
              shared.LocaleKeys.reportPageExportSectionDishPrep,
              'Dish Prep Forecast',
            ),
            headers: [
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnItemName,
                'Item Name',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnTomorrowUnits,
                'Tomorrow Units',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnSevenDayUnits,
                '7-Day Units',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnDailyAvg,
                'Daily Avg',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnMargin,
                'Margin %',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnQuadrant,
                'Quadrant',
              ),
            ],
            columnFormats: const [
              ReportColumnFormat.text,
              ReportColumnFormat.count,
              ReportColumnFormat.count,
              ReportColumnFormat.decimal,
              ReportColumnFormat.percent,
              ReportColumnFormat.text,
            ],
            rows: state.insights.dishForecasts
                .map(
                  (d) => [
                    d.itemName,
                    d.tomorrowPredictedUnits,
                    d.sevenDayPredictedUnits,
                    d.recentDailyAverage,
                    d.marginPercentage,
                    _menuEngineeringLabel(context, d.category),
                  ],
                )
                .toList(),
          ),
          ReportExportSection(
            title: _tr(
              context,
              shared.LocaleKeys.reportPageExportSectionReorderPlan,
              'Smart Reorder Plan',
            ),
            headers: [
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnItemName,
                'Item Name',
              ),
              _tr(context, shared.LocaleKeys.reportPageColumnStatus, 'Status'),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnStock,
                'Current Stock',
              ),
              _tr(context, shared.LocaleKeys.reportPageColumnUnit, 'Unit'),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnSuggestedReorder,
                'Suggested Order',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnEstCost,
                'Est. Cost',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnSupplier,
                'Supplier',
              ),
            ],
            columnFormats: const [
              ReportColumnFormat.text,
              ReportColumnFormat.text,
              ReportColumnFormat.decimal,
              ReportColumnFormat.text,
              ReportColumnFormat.decimal,
              ReportColumnFormat.currency,
              ReportColumnFormat.text,
            ],
            rows: state.insights.reorderRecommendations
                .map(
                  (r) => [
                    r.inventoryName,
                    _reorderUrgencyLabel(context, r.urgency),
                    r.currentStock,
                    r.unit,
                    r.suggestedReorderQty,
                    r.estimatedTotalCost,
                    r.preferredSupplier.isEmpty ? '—' : r.preferredSupplier,
                  ],
                )
                .toList(),
          ),
          ReportExportSection(
            title: _tr(
              context,
              shared.LocaleKeys.reportPageExportSectionMenuMatrix,
              'Menu Engineering (BCG Matrix)',
            ),
            headers: [
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnItemName,
                'Item Name',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnQuadrant,
                'Quadrant',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageChartQtySold,
                'Qty Sold',
              ),
              _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnUnitMargin,
                'Unit Margin',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnMargin,
                'Margin %',
              ),
            ],
            columnFormats: const [
              ReportColumnFormat.text,
              ReportColumnFormat.text,
              ReportColumnFormat.count,
              ReportColumnFormat.currency,
              ReportColumnFormat.currency,
              ReportColumnFormat.percent,
            ],
            rows: state.insights.menuMatrixItems
                .map(
                  (m) => [
                    m.name,
                    _menuEngineeringLabel(context, m.category),
                    m.totalQuantitySold,
                    m.totalRevenue,
                    m.unitMargin,
                    m.marginPercentage,
                  ],
                )
                .toList(),
          ),
          ReportExportSection(
            title: _tr(
              context,
              shared.LocaleKeys.reportPageExportSectionCombos,
              'Combo Opportunities',
            ),
            headers: [
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnItemPair,
                'Dish Pair',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnCoOrders,
                'Co-Orders',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnSupportPct,
                'Affinity %',
              ),
              _tr(
                context,
                shared.LocaleKeys.reportPageColumnCombinedPrice,
                'Combined Price',
              ),
              _tr(context, shared.LocaleKeys.reportPageColumnStatus, 'Status'),
            ],
            columnFormats: const [
              ReportColumnFormat.text,
              ReportColumnFormat.count,
              ReportColumnFormat.percent,
              ReportColumnFormat.currency,
              ReportColumnFormat.text,
            ],
            rows: state.insights.comboOpportunities
                .map(
                  (c) => [
                    '${c.itemAName} + ${c.itemBName}',
                    c.coOrderCount,
                    c.supportPct,
                    c.combinedUnitPrice,
                    c.alreadyInCombo
                        ? _tr(
                            context,
                            shared.LocaleKeys.reportPageAiComboActiveBadge,
                            'Active Combo',
                          )
                        : _tr(
                            context,
                            shared.LocaleKeys.reportPageAiComboIdeaBadge,
                            'Combo Idea',
                          ),
                  ],
                )
                .toList(),
          ),
        ],
      );
    }

    if (state is ReportsProfitLossLoaded) {
      final s = state.summary;
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnMetric, 'Metric'),
          _tr(context, shared.LocaleKeys.reportPageColumnAmount, 'Amount'),
        ],
        columnFormats: const [ReportColumnFormat.text, ReportColumnFormat.text],
        rows: [
          [
            _tr(
              context,
              shared.LocaleKeys.reportPageTotalInvoices,
              'Total Invoices',
            ),
            ReportExportService.formatCellValue(
              s.totalInvoices,
              format: ReportColumnFormat.count,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPagePnlGrossSales,
              'Gross Sales',
            ),
            ReportExportService.formatCellValue(
              s.grossSales,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(context, shared.LocaleKeys.reportPagePnlDiscounts, 'Discounts'),
            ReportExportService.formatCellValue(
              -s.totalDiscount,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPagePnlTaxesCollected,
              'Taxes Collected',
            ),
            ReportExportService.formatCellValue(
              s.totalTax,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPagePnlNetRevenue,
              'Net Revenue',
            ),
            ReportExportService.formatCellValue(
              s.netRevenue,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPagePnlCogs,
              'Cost of Goods Sold (COGS)',
            ),
            ReportExportService.formatCellValue(
              -s.totalCogs,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPagePnlGrossProfit,
              'Gross Profit',
            ),
            ReportExportService.formatCellValue(
              s.grossProfit,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPagePnlOtherIncome,
              'Other Income',
            ),
            ReportExportService.formatCellValue(
              s.otherIncome,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPagePnlOperatingExpenditure,
              'Operating Expenditure',
            ),
            ReportExportService.formatCellValue(
              -s.totalExpenditure,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(
              context,
              shared.LocaleKeys.reportPagePnlPurchasesOutflow,
              'Inventory Purchases',
            ),
            ReportExportService.formatCellValue(
              s.totalPurchases,
              format: ReportColumnFormat.currency,
            ),
          ],
          [
            _tr(context, shared.LocaleKeys.reportPageNetProfit, 'Net Profit'),
            ReportExportService.formatCellValue(
              s.netProfit,
              format: ReportColumnFormat.currency,
            ),
          ],
        ],
      );
    }

    if (state is ReportsMenuEngineeringLoaded) {
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnItemName, 'Item Name'),
          _tr(context, shared.LocaleKeys.reportPageColumnQuadrant, 'Quadrant'),
          _tr(context, shared.LocaleKeys.reportPageChartQtySold, 'Qty Sold'),
          _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
          _tr(context, shared.LocaleKeys.reportPageColumnCost, 'Cost'),
          _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
          _tr(context, shared.LocaleKeys.reportPageColumnMargin, 'Margin %'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.percent,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => MenuItemDrillDownQuery(
                itemName: e.itemName,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
                e.itemName,
                _menuQuadrantLabel(context, e.quadrant),
                e.quantitySold,
                e.revenue,
                e.cost,
                e.profit,
                e.profitMarginPct,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsPeakHoursLoaded) {
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnHour, 'Hour'),
          _tr(context, shared.LocaleKeys.reportPageColumnOrders, 'Orders'),
          _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
          _tr(
            context,
            shared.LocaleKeys.reportPageAvgOrderValue,
            'Avg Order Value',
          ),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => PeriodSalesDrillDownQuery(
                startIso: startIso,
                endIso: endIso,
                kind: PeriodDrillDownKind.peakHour,
                hour: e.hour,
                displayLabel: '${e.hour.toString().padLeft(2, '0')}:00',
              ),
            )
            .toList(),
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
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnCategory, 'Category'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnItemsSold,
            'Items Sold',
          ),
          _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
          _tr(context, shared.LocaleKeys.reportPageColumnCost, 'Cost'),
          _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => CategoryDrillDownQuery(
                categoryName: e.categoryName,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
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
      return build(
        headers: [
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnOrderChannel,
            'Order Channel',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnCompleted,
            'Completed',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnCanceled, 'Canceled'),
          _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnCanceledValue,
            'Canceled Value',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnAvgTicket,
            'Avg Ticket',
          ),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => OrderChannelDrillDownQuery(
                orderType: e.orderType,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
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
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnCustomer, 'Customer'),
          _tr(context, shared.LocaleKeys.reportPageColumnPhone, 'Phone'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnLoyaltyTier,
            'Loyalty Tier',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnOrders, 'Orders'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnTotalSpent,
            'Total Spent',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageAvgOrderValue,
            'Avg Order Value',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnPoints, 'Points'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.count,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => CustomerDrillDownQuery(
                customerId: e.customerId,
                customerName: e.customerName,
                phoneNumber: e.phoneNumber,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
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
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnTable, 'Table'),
          _tr(context, shared.LocaleKeys.reportPageColumnSeats, 'Seats'),
          _tr(context, shared.LocaleKeys.reportPageColumnOrders, 'Orders'),
          _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
          _tr(context, shared.LocaleKeys.reportPageColumnAvgCheck, 'Avg Check'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => TableDrillDownQuery(
                tableName: e.tableName,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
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
      return build(
        headers: [
          _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
          _tr(context, shared.LocaleKeys.reportPageColumnInvoices, 'Invoices'),
          _tr(context, shared.LocaleKeys.reportPageGrossSales, 'Gross Sales'),
          _tr(context, shared.LocaleKeys.reportPageTotalDiscount, 'Discount'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnDiscountPct,
            'Discount %',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnTaxableAmount,
            'Taxable Amount',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPagePnlTaxesCollected,
            'Taxes Collected',
          ),
          _tr(context, shared.LocaleKeys.reportPageNetTotal, 'Net Total'),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.percent,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => PeriodSalesDrillDownQuery(
                startIso: startIso,
                endIso: endIso,
                period: e.period,
                format: SalesPeriodFormat.daily,
                displayLabel: ReportDateUtils.formatPeriod(
                  period: e.period,
                  format: SalesPeriodFormat.daily,
                ),
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
                ReportDateUtils.formatPeriod(
                  period: e.period,
                  format: SalesPeriodFormat.daily,
                ),
                e.invoiceCount,
                e.grossSales,
                e.totalDiscount,
                e.discountRatePct,
                e.taxableAmount,
                e.totalTax,
                e.netTotal,
              ],
            )
            .toList(),
      );
    }

    if (state is ReportsStaffAttendanceLoaded) {
      return build(
        headers: [
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnStaffName,
            'Staff Name',
          ),
          _tr(context, shared.LocaleKeys.reportPageColumnPosition, 'Position'),
          _tr(context, shared.LocaleKeys.reportPageColumnPresent, 'Present'),
          _tr(context, shared.LocaleKeys.reportPageColumnHalfDay, 'Half Day'),
          _tr(context, shared.LocaleKeys.reportPageColumnAbsent, 'Absent'),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnAttendancePct,
            'Attendance %',
          ),
          _tr(
            context,
            shared.LocaleKeys.reportPageColumnBaseSalary,
            'Base Salary',
          ),
        ],
        columnFormats: const [
          ReportColumnFormat.text,
          ReportColumnFormat.text,
          ReportColumnFormat.count,
          ReportColumnFormat.count,
          ReportColumnFormat.count,
          ReportColumnFormat.percent,
          ReportColumnFormat.currency,
        ],
        drillDownQueries: state.entries
            .map(
              (e) => StaffShiftDrillDownQuery(
                employeeId: e.employeeId,
                employeeName: e.employeeName,
                startIso: startIso,
                endIso: endIso,
              ),
            )
            .toList(),
        rows: state.entries
            .map(
              (e) => [
                e.employeeName,
                e.position,
                e.presentDays,
                e.halfDays,
                e.absentDays,
                e.attendanceRatePct,
                e.monthlySalary,
              ],
            )
            .toList(),
      );
    }

    return null;
  }

  static String _menuQuadrantLabel(
    BuildContext context,
    MenuQuadrant quadrant,
  ) => switch (quadrant) {
    MenuQuadrant.star => _tr(
      context,
      shared.LocaleKeys.reportPageMenuStarLabel,
      'Star',
    ),
    MenuQuadrant.plowhorse => _tr(
      context,
      shared.LocaleKeys.reportPageMenuPlowhorseLabel,
      'Plowhorse',
    ),
    MenuQuadrant.puzzle => _tr(
      context,
      shared.LocaleKeys.reportPageMenuPuzzleLabel,
      'Puzzle',
    ),
    MenuQuadrant.dog => _tr(
      context,
      shared.LocaleKeys.reportPageMenuDogLabel,
      'Dog',
    ),
  };

  static String _reorderUrgencyLabel(
    BuildContext context,
    ReorderUrgency urgency,
  ) => switch (urgency) {
    ReorderUrgency.critical => _tr(
      context,
      shared.LocaleKeys.reportPageAiReorderUrgencyCritical,
      'Critical',
    ),
    ReorderUrgency.soon => _tr(
      context,
      shared.LocaleKeys.reportPageAiReorderUrgencySoon,
      'Soon',
    ),
    ReorderUrgency.watch => _tr(
      context,
      shared.LocaleKeys.reportPageAiReorderUrgencyWatch,
      'Watch',
    ),
  };

  static String _menuEngineeringLabel(
    BuildContext context,
    MenuEngineeringCategory category,
  ) => switch (category) {
    MenuEngineeringCategory.star => _tr(
      context,
      shared.LocaleKeys.reportPageMenuStarLabel,
      'Star',
    ),
    MenuEngineeringCategory.plowhorse => _tr(
      context,
      shared.LocaleKeys.reportPageAiWorkhorseLabel,
      'Workhorse',
    ),
    MenuEngineeringCategory.puzzle => _tr(
      context,
      shared.LocaleKeys.reportPageAiHiddenGemLabel,
      'Hidden Gem',
    ),
    MenuEngineeringCategory.dog => _tr(
      context,
      shared.LocaleKeys.reportPageAiUnderperformerLabel,
      'Underperformer',
    ),
  };
}
