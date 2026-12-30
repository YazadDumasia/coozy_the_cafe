import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/report_drill_down.dart';
import '../../../../utils/report_theme_colors.dart';
import 'drill_down_shared_widgets.dart';

class DrillDownSalesSections extends StatelessWidget {
  const DrillDownSalesSections({
    super.key,
    required this.result,
    required this.onDrillDeeper,
    required this.onOpenMenuItemHistory,
  });

  final ReportDrillDownResult result;
  final ValueChanged<ReportDrillDownQuery> onDrillDeeper;
  final ValueChanged<String> onOpenMenuItemHistory;

  @override
  Widget build(BuildContext context) {
    final startIso = _currentStartIso(context);
    final endIso = _currentEndIso(context);

    switch (result) {
      case CategoryDrillDownResult r:
        return _CategoryBody(
          result: r,
          onItemTap: (name) => onDrillDeeper(
            MenuItemDrillDownQuery(
              itemName: name,
              startIso: startIso,
              endIso: endIso,
            ),
          ),
        );
      case MenuItemDrillDownResult r:
        return _MenuItemBody(
          result: r,
          onOpenMenuItemHistory: () => onOpenMenuItemHistory(r.itemName),
        );
      case PeriodSalesDrillDownResult r:
        return _PeriodSalesBody(
          result: r,
          onItemTap: (name) => onDrillDeeper(
            MenuItemDrillDownQuery(
              itemName: name,
              startIso: startIso,
              endIso: endIso,
            ),
          ),
        );
      case OrderChannelDrillDownResult r:
        return _OrderChannelBody(
          result: r,
          onItemTap: (name) => onDrillDeeper(
            MenuItemDrillDownQuery(
              itemName: name,
              startIso: startIso,
              endIso: endIso,
            ),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  static String _currentStartIso(BuildContext context) =>
      DrillDownDateContext.maybeOf(context)?.startIso ??
      core.DateUtil.startOfDay(
        DateTime.now().subtract(const Duration(days: 29)),
      ).toIso8601String();

  static String _currentEndIso(BuildContext context) =>
      DrillDownDateContext.maybeOf(context)?.endIso ??
      core.DateUtil.endOfDay(DateTime.now()).toIso8601String();
}

class DrillDownDateContext extends InheritedWidget {
  const DrillDownDateContext({
    super.key,
    required this.startIso,
    required this.endIso,
    required super.child,
  });

  final String startIso;
  final String endIso;

  static DrillDownDateContext? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DrillDownDateContext>();

  @override
  bool updateShouldNotify(covariant DrillDownDateContext oldWidget) =>
      startIso != oldWidget.startIso || endIso != oldWidget.endIso;
}

class _CategoryBody extends StatelessWidget {
  const _CategoryBody({required this.result, required this.onItemTap});

  final CategoryDrillDownResult result;
  final ValueChanged<String> onItemTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DrillDownKpiStrip(
          metrics: [
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageChartQtySold,
                'Qty Sold',
              ),
              value: countFormat.format(result.totalQuantity),
              subtitle:
                  '${countFormat.format(result.items.length)} ${drillDownTr(context, shared.LocaleKeys.reportPageDrillDownDistinctItems, 'Distinct Items')}',
              accentColor: scheme.primary,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageChartRevenue,
                'Revenue',
              ),
              value: core.CurrencyFormatter.format(value: result.totalRevenue),
              accentColor: ReportThemeColors.info(context),
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnCost,
                'Cost',
              ),
              value: core.CurrencyFormatter.format(value: result.totalCost),
              accentColor: scheme.onSurface,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnProfit,
                'Profit',
              ),
              value: core.CurrencyFormatter.format(value: result.totalProfit),
              subtitle: '${result.profitMarginPct.toStringAsFixed(1)}%',
              accentColor: result.totalProfit >= 0
                  ? positiveColor
                  : scheme.error,
            ),
          ],
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownItemsInCategory,
            'Menu Items in Category (${countFormat.format(result.items.length)})',
            params: {'count': countFormat.format(result.items.length)},
          ),
          icon: Icons.restaurant_menu_rounded,
          child: DrillDownItemBreakdownList(
            items: result.items,
            emptyMessage: drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownNoItems,
              'No matching menu items found.',
            ),
            onItemTap: onItemTap,
          ),
        ),
      ],
    );
  }
}

class _MenuItemBody extends StatelessWidget {
  const _MenuItemBody({
    required this.result,
    required this.onOpenMenuItemHistory,
  });

  final MenuItemDrillDownResult result;
  final VoidCallback onOpenMenuItemHistory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DrillDownBadgeChip(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownCategoryTag,
                'Category: ${result.categoryName}',
                params: {'name': result.categoryName},
              ),
              color: scheme.primary,
            ),
            DrillDownBadgeChip(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownBillsCount,
                '${countFormat.format(result.invoiceCount)} bills',
                params: {'count': countFormat.format(result.invoiceCount)},
              ),
              color: ReportThemeColors.info(context),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DrillDownKpiStrip(
          metrics: [
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageChartQtySold,
                'Qty Sold',
              ),
              value: countFormat.format(result.totalQuantity),
              accentColor: scheme.primary,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageChartRevenue,
                'Revenue',
              ),
              value: core.CurrencyFormatter.format(value: result.totalRevenue),
              subtitle:
                  '${drillDownTr(context, shared.LocaleKeys.reportPageDrillDownAvgUnitPrice, 'Avg Selling Price')}: ${core.CurrencyFormatter.format(value: result.avgSellingPrice)}',
              accentColor: ReportThemeColors.info(context),
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnCost,
                'Cost',
              ),
              value: core.CurrencyFormatter.format(value: result.totalCost),
              subtitle:
                  '${drillDownTr(context, shared.LocaleKeys.reportPageDrillDownAvgUnitCost, 'Avg Unit Cost')}: ${core.CurrencyFormatter.format(value: result.avgUnitCost)}',
              accentColor: scheme.onSurface,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnProfit,
                'Profit',
              ),
              value: core.CurrencyFormatter.format(value: result.totalProfit),
              subtitle: '${result.profitMarginPct.toStringAsFixed(1)}%',
              accentColor: result.totalProfit >= 0
                  ? positiveColor
                  : scheme.error,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: onOpenMenuItemHistory,
            icon: const Icon(Icons.show_chart_rounded),
            label: Text(
              drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownOpenFullHistory,
                'Open Historical Sales Chart',
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownItemLinesTitle,
            'Recent Bill Line Items (${countFormat.format(result.recentLines.length)})',
            params: {'count': countFormat.format(result.recentLines.length)},
          ),
          icon: Icons.receipt_long_rounded,
          child: result.recentLines.isEmpty
              ? DrillDownEmptyNotice(
                  message: drillDownTr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownNoInvoices,
                    'No matching invoices found in this period.',
                  ),
                )
              : ExpandableRecordSection(
                  totalCount: result.recentLines.length,
                  initialVisibleCount: 15,
                  itemBuilder: (context, index) {
                    final line = result.recentLines[index];
                    final lineRev = core.CurrencyFormatter.format(
                      value: line.totalPrice,
                    );
                    final lineProfit = core.CurrencyFormatter.format(
                      value: line.lineProfit,
                    );
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 2,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '#${line.invoiceHashId} · ${line.customerName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${formatDrillDownTimestamp(line.createdDate)} · ${line.orderType} · x${countFormat.format(line.quantity)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                lineRev,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.primary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              Text(
                                drillDownTr(
                                  context,
                                  shared.LocaleKeys.reportPageProfitValue,
                                  'Profit: $lineProfit',
                                  params: {'amount': lineProfit},
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: line.lineProfit >= 0
                                      ? positiveColor
                                      : scheme.error,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _PeriodSalesBody extends StatelessWidget {
  const _PeriodSalesBody({required this.result, required this.onItemTap});

  final PeriodSalesDrillDownResult result;
  final ValueChanged<String> onItemTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DrillDownKpiStrip(
          metrics: [
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnInvoices,
                'Invoices',
              ),
              value: countFormat.format(result.totalInvoices),
              accentColor: scheme.primary,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnNetSales,
                'Net Sales',
              ),
              value: core.CurrencyFormatter.format(value: result.netTotal),
              subtitle:
                  '${drillDownTr(context, shared.LocaleKeys.reportPagePnlGrossSales, 'Gross')}: ${core.CurrencyFormatter.format(value: result.grossSales)}',
              accentColor: ReportThemeColors.info(context),
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnTax,
                'Tax',
              ),
              value: core.CurrencyFormatter.format(value: result.totalTax),
              subtitle:
                  '${drillDownTr(context, shared.LocaleKeys.reportPageTotalDiscount, 'Discount')}: ${core.CurrencyFormatter.format(value: result.totalDiscount)}',
              accentColor: ReportThemeColors.warning(context),
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnProfit,
                'Profit',
              ),
              value: core.CurrencyFormatter.format(value: result.totalProfit),
              subtitle: '${result.profitMarginPct.toStringAsFixed(1)}%',
              accentColor: result.totalProfit >= 0
                  ? positiveColor
                  : scheme.error,
            ),
          ],
        ),
        if (result.paymentSplits.isNotEmpty) ...[
          const SizedBox(height: 16),
          DrillDownSectionCard(
            title: drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownPaymentSplits,
              'Payment Method Splits',
            ),
            icon: Icons.payments_outlined,
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: result.paymentSplits.map((p) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.45,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.paymentMethodName,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${core.CurrencyFormatter.format(value: p.totalAmount)} · ${countFormat.format(p.transactionCount)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownTopItems,
            'Top Selling Items',
          ),
          icon: Icons.local_cafe_rounded,
          accentColor: ReportThemeColors.accentTeal(context),
          child: DrillDownItemBreakdownList(
            items: result.topItems,
            emptyMessage: drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownNoItems,
              'No matching menu items found.',
            ),
            onItemTap: onItemTap,
          ),
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownInvoicesTitle,
            'Invoices (${countFormat.format(result.invoices.length)})',
            params: {'count': countFormat.format(result.invoices.length)},
          ),
          icon: Icons.receipt_long_rounded,
          child: DrillDownInvoiceList(
            invoices: result.invoices,
            showTenderAmount: result.kind == PeriodDrillDownKind.paymentMode,
            emptyMessage: drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownNoInvoices,
              'No matching invoices found in this period.',
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderChannelBody extends StatelessWidget {
  const _OrderChannelBody({required this.result, required this.onItemTap});

  final OrderChannelDrillDownResult result;
  final ValueChanged<String> onItemTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DrillDownKpiStrip(
          metrics: [
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageOrderCompletedOrders,
                'Completed Orders',
              ),
              value: countFormat.format(result.completedOrders),
              accentColor: positiveColor,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageOrderChannelRevenue,
                'Channel Revenue',
              ),
              value: core.CurrencyFormatter.format(value: result.totalRevenue),
              accentColor: scheme.primary,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageAvgOrderValue,
                'Avg Order Value',
              ),
              value: core.CurrencyFormatter.format(value: result.avgOrderValue),
              accentColor: ReportThemeColors.info(context),
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageOrderCanceledOrders,
                'Canceled Orders',
              ),
              value: countFormat.format(result.canceledOrders),
              subtitle: core.CurrencyFormatter.format(
                value: result.canceledAmount,
              ),
              accentColor: result.canceledOrders > 0
                  ? scheme.error
                  : scheme.onSurfaceVariant,
            ),
          ],
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownTopItems,
            'Top Selling Items',
          ),
          icon: Icons.restaurant_menu_rounded,
          accentColor: ReportThemeColors.accentTeal(context),
          child: DrillDownItemBreakdownList(
            items: result.topItems,
            emptyMessage: drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownNoItems,
              'No matching menu items found.',
            ),
            onItemTap: onItemTap,
          ),
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownOrdersTitle,
            'Orders (${countFormat.format(result.orders.length)})',
            params: {'count': countFormat.format(result.orders.length)},
          ),
          icon: Icons.storefront_rounded,
          child: DrillDownOrderList(
            orders: result.orders,
            emptyMessage: drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownNoOrders,
              'No matching orders found in this period.',
            ),
          ),
        ),
      ],
    );
  }
}
