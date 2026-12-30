import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../domain/entities/report_drill_down.dart';
import '../../services/report_export_service.dart';
import 'report_export_data_mapper.dart';

class ReportDrillDownExportMapper {
  ReportDrillDownExportMapper._();

  static String _tr(
    BuildContext context,
    String key,
    String fallback, {
    Map<String, String>? params,
  }) =>
      context.tr(
        key,
        track: shared.TrackConstants.reportPageTrack,
        params: params,
      ) ??
      fallback;

  static String _fmtTs(String raw) {
    if (raw.trim().isEmpty) return '—';
    return core.DateUtil.localFormat(raw, core.DateUtil.dateFormat3) ?? raw;
  }

  static ReportExportRowData map(
    BuildContext context, {
    required ReportDrillDownResult result,
    required DateTimeRange? range,
  }) {
    final rangeStr = ReportExportDataMapper.formatDateRange(context, range);
    final dateRangePrefix = _tr(
      context,
      shared.LocaleKeys.reportPageExportDateRangePrefix,
      'Date Range: ',
      params: {'range': ''},
    ).split(':').first.trim();
    final periodPrefix = _tr(
      context,
      shared.LocaleKeys.reportPageExportPeriodPrefix,
      'Period: ',
      params: {'period': ''},
    ).split(':').first.trim();
    final generatedPrefix = _tr(
      context,
      shared.LocaleKeys.reportPageExportGeneratedAt,
      'Generated: ',
      params: {'timestamp': ''},
    ).split(':').first.trim();

    ReportExportRowData build({
      required String title,
      required List<String> headers,
      required List<List<dynamic>> rows,
      List<ReportColumnFormat>? columnFormats,
      List<ReportExportSection> extraSections = const [],
    }) {
      return ReportExportRowData(
        reportTitle: title,
        dateRangeStr: rangeStr,
        headers: headers,
        rows: rows,
        columnFormats: columnFormats,
        extraSections: extraSections,
        dateRangePrefix: dateRangePrefix,
        periodPrefix: periodPrefix,
        generatedPrefix: generatedPrefix,
      );
    }

    List<String> itemHeaders() => [
      _tr(context, shared.LocaleKeys.reportPageColumnItemName, 'Item Name'),
      _tr(context, shared.LocaleKeys.reportPageChartQtySold, 'Qty Sold'),
      _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
      _tr(context, shared.LocaleKeys.reportPageColumnCost, 'Cost'),
      _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
      _tr(context, shared.LocaleKeys.reportPageColumnMargin, 'Margin %'),
    ];

    const itemFormats = [
      ReportColumnFormat.text,
      ReportColumnFormat.count,
      ReportColumnFormat.currency,
      ReportColumnFormat.currency,
      ReportColumnFormat.currency,
      ReportColumnFormat.percent,
    ];

    List<List<dynamic>> mapItemRows(List<DrillDownItemBreakdown> items) => items
        .map(
          (i) => [
            i.itemName,
            i.quantitySold,
            i.totalRevenue,
            i.totalCost,
            i.totalProfit,
            i.profitMarginPct,
          ],
        )
        .toList();

    List<String> invoiceHeaders({bool includeTender = false}) => [
      _tr(
        context,
        shared.LocaleKeys.reportPageDrillDownColBillHash,
        'Invoice #',
      ),
      _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
      _tr(context, shared.LocaleKeys.reportPageColumnCustomer, 'Customer'),
      _tr(
        context,
        shared.LocaleKeys.reportPageColumnOrderChannel,
        'Order Type',
      ),
      _tr(context, shared.LocaleKeys.reportPageDrillDownColPayment, 'Payment'),
      if (includeTender)
        _tr(
          context,
          shared.LocaleKeys.reportPageDrillDownColTenderAmt,
          'Tender Amount',
        ),
      _tr(context, shared.LocaleKeys.reportPageColumnNetSales, 'Net Sales'),
      _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
    ];

    List<ReportColumnFormat> invoiceFormats({bool includeTender = false}) => [
      ReportColumnFormat.text,
      ReportColumnFormat.text,
      ReportColumnFormat.text,
      ReportColumnFormat.text,
      ReportColumnFormat.text,
      if (includeTender) ReportColumnFormat.currency,
      ReportColumnFormat.currency,
      ReportColumnFormat.currency,
    ];

    List<List<dynamic>> mapInvoiceRows(
      List<DrillDownInvoiceRecord> invoices, {
      bool includeTender = false,
    }) => invoices
        .map(
          (inv) => [
            inv.invoiceHashId,
            _fmtTs(inv.createdDate),
            inv.customerName,
            inv.orderType,
            inv.paymentMethodName,
            if (includeTender) inv.tenderAmount ?? inv.netAmount,
            inv.netAmount,
            inv.profit,
          ],
        )
        .toList();

    List<String> orderHeaders() => [
      _tr(
        context,
        shared.LocaleKeys.reportPageDrillDownColOrderHash,
        'Order #',
      ),
      _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
      _tr(context, shared.LocaleKeys.reportPageColumnTable, 'Table'),
      _tr(context, shared.LocaleKeys.reportPageColumnCustomer, 'Customer'),
      _tr(context, shared.LocaleKeys.reportPageDrillDownColStatus, 'Status'),
      _tr(context, shared.LocaleKeys.reportPageChartQtySold, 'Items'),
      _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Total'),
    ];

    const orderFormats = [
      ReportColumnFormat.text,
      ReportColumnFormat.text,
      ReportColumnFormat.text,
      ReportColumnFormat.text,
      ReportColumnFormat.text,
      ReportColumnFormat.count,
      ReportColumnFormat.currency,
    ];

    List<List<dynamic>> mapOrderRows(List<DrillDownOrderRecord> orders) =>
        orders
            .map(
              (o) => [
                o.orderHashId,
                _fmtTs(o.creationDate),
                o.tableName,
                o.customerName,
                o.isCanceled
                    ? _tr(
                        context,
                        shared.LocaleKeys.reportPageOrderStatusCanceled,
                        'Canceled',
                      )
                    : o.status,
                o.itemCount,
                o.grandTotal,
              ],
            )
            .toList();

    switch (result) {
      case CategoryDrillDownResult():
        return build(
          title: result.categoryName,
          headers: itemHeaders(),
          columnFormats: itemFormats,
          rows: mapItemRows(result.items),
        );

      case MenuItemDrillDownResult():
        return build(
          title: result.itemName,
          headers: [
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColBillHash,
              'Invoice #',
            ),
            _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
            _tr(
              context,
              shared.LocaleKeys.reportPageColumnCustomer,
              'Customer',
            ),
            _tr(
              context,
              shared.LocaleKeys.reportPageColumnOrderChannel,
              'Order Type',
            ),
            _tr(context, shared.LocaleKeys.reportPageChartQtySold, 'Qty'),
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColUnitPrice,
              'Unit Price',
            ),
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColUnitCost,
              'Unit Cost',
            ),
            _tr(context, shared.LocaleKeys.reportPageChartRevenue, 'Revenue'),
            _tr(context, shared.LocaleKeys.reportPageColumnProfit, 'Profit'),
          ],
          columnFormats: const [
            ReportColumnFormat.text,
            ReportColumnFormat.text,
            ReportColumnFormat.text,
            ReportColumnFormat.text,
            ReportColumnFormat.count,
            ReportColumnFormat.currency,
            ReportColumnFormat.currency,
            ReportColumnFormat.currency,
            ReportColumnFormat.currency,
          ],
          rows: result.recentLines
              .map(
                (l) => [
                  l.invoiceHashId,
                  _fmtTs(l.createdDate),
                  l.customerName,
                  l.orderType,
                  l.quantity,
                  l.sellingPrice,
                  l.unitCost,
                  l.totalPrice,
                  l.lineProfit,
                ],
              )
              .toList(),
        );

      case PeriodSalesDrillDownResult():
        final hasPayment = result.kind == PeriodDrillDownKind.paymentMode;
        return build(
          title: result.filterLabel.isNotEmpty
              ? result.filterLabel
              : _tr(
                  context,
                  shared.LocaleKeys.reportPageColumnInvoices,
                  'Invoices',
                ),
          headers: invoiceHeaders(includeTender: hasPayment),
          columnFormats: invoiceFormats(includeTender: hasPayment),
          rows: mapInvoiceRows(result.invoices, includeTender: hasPayment),
          extraSections: [
            if (result.topItems.isNotEmpty)
              ReportExportSection(
                title: _tr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownTopItems,
                  'Top Selling Items',
                ),
                headers: itemHeaders(),
                columnFormats: itemFormats,
                rows: mapItemRows(result.topItems),
              ),
          ],
        );

      case OrderChannelDrillDownResult():
        return build(
          title: result.orderType,
          headers: orderHeaders(),
          columnFormats: orderFormats,
          rows: mapOrderRows(result.orders),
          extraSections: [
            if (result.topItems.isNotEmpty)
              ReportExportSection(
                title: _tr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownTopItems,
                  'Top Selling Items',
                ),
                headers: itemHeaders(),
                columnFormats: itemFormats,
                rows: mapItemRows(result.topItems),
              ),
          ],
        );

      case CustomerDrillDownResult():
        return build(
          title: result.customerName,
          headers: invoiceHeaders(),
          columnFormats: invoiceFormats(),
          rows: mapInvoiceRows(result.invoices),
          extraSections: [
            if (result.favoriteItems.isNotEmpty)
              ReportExportSection(
                title: _tr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownFavoriteItems,
                  'Favorite Menu Items',
                ),
                headers: itemHeaders(),
                columnFormats: itemFormats,
                rows: mapItemRows(result.favoriteItems),
              ),
            if (result.loyaltyHistory.isNotEmpty)
              ReportExportSection(
                title: _tr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownLoyaltyHistory,
                  'Loyalty Points History (${result.loyaltyHistory.length})',
                  params: {'count': '${result.loyaltyHistory.length}'},
                ),
                headers: [
                  _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
                  _tr(context, shared.LocaleKeys.reportPageColumnType, 'Type'),
                  _tr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownColPoints,
                    'Points',
                  ),
                  _tr(
                    context,
                    shared.LocaleKeys.reportPageColumnAmount,
                    'Amount',
                  ),
                  _tr(
                    context,
                    shared.LocaleKeys.reportPageColumnReason,
                    'Reason / Notes',
                  ),
                ],
                columnFormats: const [
                  ReportColumnFormat.text,
                  ReportColumnFormat.text,
                  ReportColumnFormat.count,
                  ReportColumnFormat.currency,
                  ReportColumnFormat.text,
                ],
                rows: result.loyaltyHistory
                    .map(
                      (l) => [
                        _fmtTs(l.createdDate),
                        l.transactionType,
                        l.points,
                        l.billAmount,
                        l.notes,
                      ],
                    )
                    .toList(),
              ),
          ],
        );

      case TableDrillDownResult():
        return build(
          title: result.tableName,
          headers: orderHeaders(),
          columnFormats: orderFormats,
          rows: mapOrderRows(result.orders),
          extraSections: [
            if (result.topItems.isNotEmpty)
              ReportExportSection(
                title: _tr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownTopItems,
                  'Top Selling Items',
                ),
                headers: itemHeaders(),
                columnFormats: itemFormats,
                rows: mapItemRows(result.topItems),
              ),
          ],
        );

      case StaffShiftDrillDownResult():
        return build(
          title: result.employeeName,
          headers: [
            _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColStatus,
              'Status',
            ),
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColCheckIn,
              'Check In',
            ),
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColCheckOut,
              'Check Out',
            ),
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColDuration,
              'Duration',
            ),
          ],
          columnFormats: const [
            ReportColumnFormat.text,
            ReportColumnFormat.text,
            ReportColumnFormat.text,
            ReportColumnFormat.text,
            ReportColumnFormat.text,
          ],
          rows: result.attendanceLogs.map((l) {
            final status = switch (l.currentStatus) {
              1 => _tr(
                context,
                shared.LocaleKeys.reportPageDrillDownPresentStatus,
                'Present',
              ),
              2 => _tr(
                context,
                shared.LocaleKeys.reportPageDrillDownHalfDay,
                'Half Day',
              ),
              _ => _tr(
                context,
                shared.LocaleKeys.reportPageDrillDownAbsentStatus,
                'Absent',
              ),
            };
            return [
              _fmtTs(l.creationDate),
              status,
              l.checkIn,
              l.checkOut,
              l.workedDuration,
            ];
          }).toList(),
        );

      case InventoryLedgerDrillDownResult():
        return build(
          title: result.itemName,
          headers: [
            _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
            _tr(
              context,
              shared.LocaleKeys.reportPageColumnQuantity,
              'Qty Purchased',
            ),
            _tr(context, shared.LocaleKeys.reportPageColumnUnit, 'Unit'),
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColUnitPrice,
              'Unit Price',
            ),
            _tr(context, shared.LocaleKeys.reportPageTotalCost, 'Total Cost'),
          ],
          columnFormats: const [
            ReportColumnFormat.text,
            ReportColumnFormat.decimal,
            ReportColumnFormat.text,
            ReportColumnFormat.currency,
            ReportColumnFormat.currency,
          ],
          rows: result.purchases
              .map(
                (p) => [
                  _fmtTs(p.date),
                  p.quantity,
                  p.purchaseUnit,
                  p.unitPrice,
                  p.totalCost,
                ],
              )
              .toList(),
          extraSections: [
            if (result.adjustments.isNotEmpty)
              ReportExportSection(
                title: _tr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownStockAdjustments,
                  'Stock Adjustments (${result.adjustments.length})',
                  params: {'count': '${result.adjustments.length}'},
                ),
                headers: [
                  _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
                  _tr(context, shared.LocaleKeys.reportPageColumnType, 'Type'),
                  _tr(
                    context,
                    shared.LocaleKeys.reportPageColumnAdjustedQty,
                    'Adjusted Qty',
                  ),
                  _tr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownColPrevStock,
                    'Prev Stock',
                  ),
                  _tr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownColNewStock,
                    'New Stock',
                  ),
                  _tr(
                    context,
                    shared.LocaleKeys.reportPageColumnReason,
                    'Reason / Notes',
                  ),
                ],
                columnFormats: const [
                  ReportColumnFormat.text,
                  ReportColumnFormat.text,
                  ReportColumnFormat.decimal,
                  ReportColumnFormat.decimal,
                  ReportColumnFormat.decimal,
                  ReportColumnFormat.text,
                ],
                rows: result.adjustments
                    .map(
                      (a) => [
                        _fmtTs(a.createdDate),
                        a.adjustmentType,
                        a.adjustedQty,
                        a.previousStock,
                        a.newStock,
                        a.reason,
                      ],
                    )
                    .toList(),
              ),
          ],
        );

      case ExpenditureDrillDownResult():
        return build(
          title: result.categoryName,
          headers: [
            _tr(context, shared.LocaleKeys.reportPageColumnDate, 'Date'),
            _tr(context, shared.LocaleKeys.reportPageColumnType, 'Type'),
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColParty,
              'Party / Vendor',
            ),
            _tr(
              context,
              shared.LocaleKeys.reportPageDrillDownColPayment,
              'Payment',
            ),
            _tr(context, shared.LocaleKeys.reportPageColumnAmount, 'Amount'),
            _tr(
              context,
              shared.LocaleKeys.reportPageColumnReason,
              'Reason / Notes',
            ),
          ],
          columnFormats: const [
            ReportColumnFormat.text,
            ReportColumnFormat.text,
            ReportColumnFormat.text,
            ReportColumnFormat.text,
            ReportColumnFormat.currency,
            ReportColumnFormat.text,
          ],
          rows: result.vouchers
              .map(
                (v) => [
                  _fmtTs(v.date),
                  v.type,
                  v.partyName,
                  v.paymentMethod,
                  v.amount,
                  v.notes,
                ],
              )
              .toList(),
        );
    }
  }
}
