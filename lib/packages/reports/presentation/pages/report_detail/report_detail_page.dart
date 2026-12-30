import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../domain/entities/report_category.dart';
import '../../../domain/entities/report_drill_down.dart';
import '../../../domain/entities/sales_trend_entry.dart';
import '../../../domain/utils/report_date_utils.dart';
import '../../bloc/reports_cubit/reports_cubit.dart';
import '../../services/report_export_service.dart';
import 'report_detail_actions.dart';
import 'report_export_data_mapper.dart';
import 'widget/category_sales_view.dart';
import 'widget/customer_insights_view.dart';
import 'widget/date_range_filter_bar.dart';
import 'widget/discount_tax_view.dart';
import 'widget/expenditure_view.dart';
import 'widget/insights_dashboard_view.dart';
import 'widget/inventory_stock_view.dart';
import 'widget/menu_engineering_view.dart';
import 'widget/menu_item_sales_view.dart';
import 'widget/order_type_view.dart';
import 'widget/payment_mode_view.dart';
import 'widget/peak_hours_view.dart';
import 'widget/profit_loss_view.dart';
import 'widget/purchase_summary_view.dart';
import 'widget/report_data_table.dart';
import 'widget/report_empty_view.dart';
import 'widget/sales_dashboard_view.dart';
import 'widget/sales_period_format_selector.dart';
import 'widget/sales_trends_view.dart';
import 'widget/staff_attendance_view.dart';
import 'widget/stock_adjustments_view.dart';
import 'widget/table_performance_view.dart';
import 'widget/top_items_view.dart';

class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({
    super.key,
    required this.category,
    this.initialRange,
  });

  final ReportCategory category;
  final DateTimeRange? initialRange;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  DateTimeRange? _range;
  late final ValueNotifier<bool> _isTableViewNotifier;
  late final ScrollController _scrollController;
  ReportsState? _lastMappedState;
  DateTimeRange? _lastMappedRange;
  Locale? _lastMappedLocale;
  ReportExportRowData? _cachedExportData;

  @override
  void initState() {
    super.initState();
    _isTableViewNotifier = ValueNotifier<bool>(false);
    _scrollController = ScrollController();

    if (widget.category.type == ReportType.inventoryStock) {
      final now = DateTime.now();
      _range = widget.initialRange ?? DateTimeRange(start: now, end: now);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ReportsCubit>().loadReport(
          widget.category.type,
          _range!,
          itemName: widget.category.filterItemName,
        );
      });
    } else if (widget.initialRange != null) {
      _range = widget.initialRange;
    }
  }

  @override
  void dispose() {
    _isTableViewNotifier.dispose();
    _scrollController.dispose();
    _cachedExportData = null;
    _lastMappedState = null;
    super.dispose();
  }

  ReportExportRowData? _resolveExportData(
    BuildContext context,
    ReportsState state,
  ) {
    final locale = Localizations.maybeLocaleOf(context);
    if (identical(_lastMappedState, state) &&
        _lastMappedRange == _range &&
        _lastMappedLocale == locale) {
      return _cachedExportData;
    }
    _lastMappedState = state;
    _lastMappedRange = _range;
    _lastMappedLocale = locale;
    _cachedExportData = ReportExportDataMapper.fromState(
      context,
      state: state,
      category: widget.category,
      range: _range,
    );
    return _cachedExportData;
  }

  void _onRangeChanged(DateTimeRange range) {
    _range = range;
    context.read<ReportsCubit>().loadReport(
      widget.category.type,
      range,
      itemName: widget.category.filterItemName,
    );
  }

  void _refreshReport() {
    ReportDetailActions.refreshReport(
      context,
      category: widget.category,
      range: _range,
    );
  }

  (String, String) _isoBounds() {
    final cubit = context.read<ReportsCubit>();
    return (cubit.startIso, cubit.endIso);
  }

  void _openDrillDown(ReportDrillDownQuery query) {
    ReportDetailActions.openDrillDown(context, query: query, range: _range);
  }

  void _openSubReport(ReportType type, {String? itemName}) {
    ReportDetailActions.openReportType(
      context,
      type: type,
      itemName: itemName,
      range: _range,
    );
  }

  bool get _supportsPeriodSelector =>
      widget.category.type == ReportType.salesTrends ||
      widget.category.type == ReportType.purchases ||
      widget.category.type == ReportType.expenditure ||
      widget.category.type == ReportType.menuItemSales ||
      widget.category.type == ReportType.stockAdjustments;

  @override
  Widget build(BuildContext context) {
    final isDateFilterable = widget.category.type != ReportType.inventoryStock;

    return PrimaryScrollController(
      controller: _scrollController,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => ReportDetailActions.handleBack(context),
          ),
          title: Text(
            widget.category.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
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
                    HapticFeedback.selectionClick();
                    _isTableViewNotifier.value = !isTableView;
                  },
                );
              },
            ),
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
                      ? () => ReportDetailActions.exportReport(
                          context,
                          state: state,
                          category: widget.category,
                          range: _range,
                        )
                      : null,
                );
              },
            ),
            IconButton(
              tooltip:
                  context.tr(
                    shared.LocaleKeys.reportPageRefreshTooltip,
                    track: shared.TrackConstants.reportPageTrack,
                  ) ??
                  'Refresh Report',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _refreshReport,
            ),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (isDateFilterable)
                DateRangeFilterBar(
                  initialPreset: widget.category.type == ReportType.monthlySales
                      ? DateRangePreset.last6Months
                      : DateRangePreset.last30Days,
                  initialRange: widget.initialRange,
                  onRangeChanged: _onRangeChanged,
                ),
              if (_supportsPeriodSelector)
                BlocBuilder<ReportsCubit, ReportsState>(
                  builder: (context, state) {
                    final format = context
                        .read<ReportsCubit>()
                        .currentPeriodFormat;
                    return SalesPeriodFormatSelector(
                      selectedFormat: format,
                      onFormatChanged: (newFormat) {
                        HapticFeedback.selectionClick();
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
                    if (state is ReportsLoading || state is ReportsInitial) {
                      return const shared.LoadingPage(isEmbedded: true);
                    }
                    if (state is ReportsError) {
                      return shared.ErrorPage(
                        errorMsg: state.message,
                        onPressedRetryButton: _refreshReport,
                      );
                    }

                    return ValueListenableBuilder<bool>(
                      valueListenable: _isTableViewNotifier,
                      builder: (context, isTableView, _) {
                        if (isTableView) {
                          final exportData = _resolveExportData(context, state);
                          final hasAnyRows =
                              exportData != null &&
                              (exportData.rows.isNotEmpty ||
                                  exportData.extraSections.any(
                                    (s) => s.rows.isNotEmpty,
                                  ));
                          if (!hasAnyRows) {
                            return ReportEmptyView(onAction: _refreshReport);
                          }
                          final queries = exportData.drillDownQueries;
                          return ReportDataTable(
                            headers: exportData.headers,
                            rows: exportData.rows,
                            columnFormats: exportData.columnFormats,
                            primarySectionTitle:
                                widget.category.type ==
                                    ReportType.aiDemandInsights
                                ? (context.tr(
                                        shared
                                            .LocaleKeys
                                            .reportPageExportSectionForecasts,
                                        track: shared
                                            .TrackConstants
                                            .reportPageTrack,
                                      ) ??
                                      '7-Day Sales Forecast')
                                : null,
                            extraSections: exportData.extraSections,
                            onRowTap: queries == null
                                ? null
                                : (index) {
                                    if (index >= 0 && index < queries.length) {
                                      final query = queries[index];
                                      if (query != null) {
                                        _openDrillDown(query);
                                      }
                                    }
                                  },
                          );
                        }
                        return _buildChart(context, state);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() => ReportEmptyView(onAction: _refreshReport);

  Widget _buildChart(BuildContext context, ReportsState state) {
    final (startIso, endIso) = _isoBounds();

    void openPeriodDrillDown(
      String period,
      SalesPeriodFormat format, {
      String? startDate,
      String? endDate,
    }) {
      _openDrillDown(
        PeriodSalesDrillDownQuery(
          startIso: startIso,
          endIso: endIso,
          period: period,
          format: format,
          displayLabel: ReportDateUtils.formatPeriod(
            period: period,
            format: format,
            startDate: startDate,
            endDate: endDate,
          ),
        ),
      );
    }

    return switch (widget.category.type) {
      ReportType.salesTrends =>
        state is ReportsSalesTrendsLoaded
            ? SalesTrendsView(
                entries: state.entries,
                format: state.format,
                onEntryTap: (e) => openPeriodDrillDown(
                  e.period,
                  state.format,
                  startDate: e.startDate,
                  endDate: e.endDate,
                ),
              )
            : _buildEmptyState(),
      ReportType.dailySales =>
        state is ReportsSalesTrendsLoaded
            ? SalesTrendsView(
                entries: state.entries,
                format: state.format,
                onEntryTap: (e) => openPeriodDrillDown(
                  e.period,
                  state.format,
                  startDate: e.startDate,
                  endDate: e.endDate,
                ),
              )
            : (state is ReportsDailySalesLoaded
                  ? SalesTrendsView.fromDaily(
                      entries: state.entries,
                      onEntryTap: (e) => openPeriodDrillDown(
                        e.period,
                        SalesPeriodFormat.daily,
                      ),
                    )
                  : _buildEmptyState()),
      ReportType.monthlySales =>
        state is ReportsSalesTrendsLoaded
            ? SalesTrendsView(
                entries: state.entries,
                format: state.format,
                onEntryTap: (e) => openPeriodDrillDown(
                  e.period,
                  state.format,
                  startDate: e.startDate,
                  endDate: e.endDate,
                ),
              )
            : (state is ReportsMonthlySalesLoaded
                  ? SalesTrendsView.fromMonthly(
                      entries: state.entries,
                      onEntryTap: (e) => openPeriodDrillDown(
                        e.period,
                        SalesPeriodFormat.monthly,
                      ),
                    )
                  : _buildEmptyState()),
      ReportType.topSellingItems =>
        state is ReportsTopItemsLoaded
            ? TopItemsView(
                items: state.items,
                topByRevenue: state.topByRevenue,
                totalMenuQuantity: state.totalMenuQuantity,
                totalMenuRevenue: state.totalMenuRevenue,
                onItemTap: (item) => _openDrillDown(
                  MenuItemDrillDownQuery(
                    itemName: item.itemName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.menuItemSales =>
        state is ReportsMenuItemSalesLoaded
            ? MenuItemSalesView(
                entries: state.entries,
                format: state.format,
                onEntryTap: (entry) {
                  final hasItemFilter =
                      widget.category.filterItemName?.trim().isNotEmpty ??
                      false;
                  if (hasItemFilter) {
                    openPeriodDrillDown(
                      entry.period,
                      state.format,
                      startDate: entry.startDate,
                      endDate: entry.endDate,
                    );
                  } else {
                    _openDrillDown(
                      MenuItemDrillDownQuery(
                        itemName: entry.itemName,
                        startIso: startIso,
                        endIso: endIso,
                      ),
                    );
                  }
                },
              )
            : _buildEmptyState(),
      ReportType.paymentModes =>
        state is ReportsPaymentModesLoaded
            ? PaymentModeView(
                entries: state.entries,
                onEntryTap: (entry) => _openDrillDown(
                  PeriodSalesDrillDownQuery(
                    startIso: startIso,
                    endIso: endIso,
                    kind: PeriodDrillDownKind.paymentMode,
                    paymentMethod: entry.paymentMethodName,
                    displayLabel: entry.paymentMethodName,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.salesDashboard =>
        state is ReportsDashboardLoaded
            ? SalesDashboardView(
                dashboard: state.dashboard,
                trendEntries: state.trendEntries,
                topItems: state.topItems,
                paymentModes: state.paymentModes,
                onTapReport: _openSubReport,
                onTapTrendPeriod: (e) =>
                    openPeriodDrillDown(e.period, SalesPeriodFormat.daily),
                onTapTopItem: (item) => _openDrillDown(
                  MenuItemDrillDownQuery(
                    itemName: item.itemName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
                onTapPaymentMode: (entry) => _openDrillDown(
                  PeriodSalesDrillDownQuery(
                    startIso: startIso,
                    endIso: endIso,
                    kind: PeriodDrillDownKind.paymentMode,
                    paymentMethod: entry.paymentMethodName,
                    displayLabel: entry.paymentMethodName,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.inventoryStock =>
        state is ReportsInventoryStockLoaded
            ? InventoryStockView(
                entries: state.entries,
                onEntryTap: (entry) => _openDrillDown(
                  InventoryLedgerDrillDownQuery(
                    inventoryId: entry.id,
                    itemName: entry.name,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.purchases =>
        state is ReportsPurchasesLoaded
            ? PurchaseSummaryView(
                entries: state.entries,
                format: state.format,
                onEntryTap: (entry) => _openDrillDown(
                  InventoryLedgerDrillDownQuery(
                    itemName: entry.itemName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.expenditure =>
        state is ReportsExpenditureLoaded
            ? ExpenditureView(
                entries: state.entries,
                format: state.format,
                onSliceTap: (categoryName, type) => _openDrillDown(
                  ExpenditureDrillDownQuery(
                    categoryName: categoryName,
                    type: type,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.stockAdjustments =>
        state is ReportsStockAdjustmentsLoaded
            ? StockAdjustmentsView(
                entries: state.entries,
                format: state.format,
                onItemTap: (inventoryId, itemName) => _openDrillDown(
                  InventoryLedgerDrillDownQuery(
                    inventoryId: inventoryId,
                    itemName: itemName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.aiDemandInsights =>
        state is ReportsAiInsightsLoaded
            ? InsightsDashboardView(
                insights: state.insights,
                onNavigateReport: _openSubReport,
                onTapMenuItem: (itemName) => _openDrillDown(
                  MenuItemDrillDownQuery(
                    itemName: itemName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
                onTapInventoryItem: (itemName) => _openDrillDown(
                  InventoryLedgerDrillDownQuery(
                    itemName: itemName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
                onTapPeakHour: (hour) => _openDrillDown(
                  PeriodSalesDrillDownQuery(
                    startIso: startIso,
                    endIso: endIso,
                    kind: PeriodDrillDownKind.peakHour,
                    hour: hour,
                    displayLabel: '${hour.toString().padLeft(2, '0')}:00',
                  ),
                ),
                onAskAiAssistant: (prompt) =>
                    ReportDetailActions.openAiAssistant(
                      context,
                      initialPrompt: prompt,
                    ),
                onOpenStockAlerts: () => ReportDetailActions.openAppRoute(
                  context,
                  core.AppRoutePath.stockAlertsScreenRoute,
                ),
                onOpenPurchases: () => ReportDetailActions.openAppRoute(
                  context,
                  core.AppRoutePath.purchaseListScreenRoute,
                ),
                onOpenCombos: () => ReportDetailActions.openAppRoute(
                  context,
                  core.AppRoutePath.combosScreenRoute,
                ),
                onOpenReservations: () => ReportDetailActions.openAppRoute(
                  context,
                  core.AppRoutePath.reservationListScreenRoute,
                ),
              )
            : _buildEmptyState(),
      ReportType.profitAndLoss =>
        state is ReportsProfitLossLoaded
            ? ProfitLossView(
                summary: state.summary,
                trendEntries: state.trendEntries,
                expenditureEntries: state.expenditureEntries,
                onTapSection: _openSubReport,
                onTapInvoicesOverview: () => _openDrillDown(
                  PeriodSalesDrillDownQuery(
                    startIso: startIso,
                    endIso: endIso,
                    displayLabel: widget.category.title,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.menuEngineering =>
        state is ReportsMenuEngineeringLoaded
            ? MenuEngineeringView(
                entries: state.entries,
                onItemTap: (entry) => _openDrillDown(
                  MenuItemDrillDownQuery(
                    itemName: entry.itemName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.peakHours =>
        state is ReportsPeakHoursLoaded
            ? PeakHoursView(
                entries: state.entries,
                onHourTap: (entry) => _openDrillDown(
                  PeriodSalesDrillDownQuery(
                    startIso: startIso,
                    endIso: endIso,
                    kind: PeriodDrillDownKind.peakHour,
                    hour: entry.hour,
                    displayLabel: '${entry.hour.toString().padLeft(2, '0')}:00',
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.categorySales =>
        state is ReportsCategorySalesLoaded
            ? CategorySalesView(
                entries: state.entries,
                onCategoryTap: (entry) => _openDrillDown(
                  CategoryDrillDownQuery(
                    categoryName: entry.categoryName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.orderTypes =>
        state is ReportsOrderTypesLoaded
            ? OrderTypeView(
                entries: state.entries,
                onOrderTypeTap: (entry) => _openDrillDown(
                  OrderChannelDrillDownQuery(
                    orderType: entry.orderType,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.customerInsights =>
        state is ReportsCustomerInsightsLoaded
            ? CustomerInsightsView(
                entries: state.entries,
                onCustomerTap: (entry) => _openDrillDown(
                  CustomerDrillDownQuery(
                    customerId: entry.customerId,
                    customerName: entry.customerName,
                    phoneNumber: entry.phoneNumber,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.tablePerformance =>
        state is ReportsTablePerformanceLoaded
            ? TablePerformanceView(
                entries: state.entries,
                onTableTap: (entry) => _openDrillDown(
                  TableDrillDownQuery(
                    tableName: entry.tableName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
      ReportType.discountAndTax =>
        state is ReportsDiscountTaxLoaded
            ? DiscountTaxView(
                entries: state.entries,
                onPeriodTap: (entry) =>
                    openPeriodDrillDown(entry.period, SalesPeriodFormat.daily),
              )
            : _buildEmptyState(),
      ReportType.staffSummary =>
        state is ReportsStaffAttendanceLoaded
            ? StaffAttendanceView(
                entries: state.entries,
                onStaffTap: (entry) => _openDrillDown(
                  StaffShiftDrillDownQuery(
                    employeeId: entry.employeeId,
                    employeeName: entry.employeeName,
                    startIso: startIso,
                    endIso: endIso,
                  ),
                ),
              )
            : _buildEmptyState(),
    };
  }
}
