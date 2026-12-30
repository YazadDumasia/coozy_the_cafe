import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/report_drill_down.dart';
import '../../../../utils/report_theme_colors.dart';
import 'drill_down_sales_sections.dart';
import 'drill_down_shared_widgets.dart';

class DrillDownOperationsSections extends StatelessWidget {
  const DrillDownOperationsSections({
    super.key,
    required this.result,
    required this.onDrillDeeper,
  });

  final ReportDrillDownResult result;
  final ValueChanged<ReportDrillDownQuery> onDrillDeeper;

  @override
  Widget build(BuildContext context) {
    final dateCtx = DrillDownDateContext.maybeOf(context);
    final startIso =
        dateCtx?.startIso ??
        core.DateUtil.startOfDay(
          DateTime.now().subtract(const Duration(days: 29)),
        ).toIso8601String();
    final endIso =
        dateCtx?.endIso ??
        core.DateUtil.endOfDay(DateTime.now()).toIso8601String();

    switch (result) {
      case CustomerDrillDownResult r:
        return _CustomerBody(
          result: r,
          onItemTap: (name) => onDrillDeeper(
            MenuItemDrillDownQuery(
              itemName: name,
              startIso: startIso,
              endIso: endIso,
            ),
          ),
        );
      case TableDrillDownResult r:
        return _TableBody(
          result: r,
          onItemTap: (name) => onDrillDeeper(
            MenuItemDrillDownQuery(
              itemName: name,
              startIso: startIso,
              endIso: endIso,
            ),
          ),
        );
      case StaffShiftDrillDownResult r:
        return _StaffShiftBody(result: r);
      case InventoryLedgerDrillDownResult r:
        return _InventoryLedgerBody(result: r);
      case ExpenditureDrillDownResult r:
        return _ExpenditureBody(result: r);
      default:
        return const SizedBox.shrink();
    }
  }
}

class _CustomerBody extends StatelessWidget {
  const _CustomerBody({required this.result, required this.onItemTap});

  final CustomerDrillDownResult result;
  final ValueChanged<String> onItemTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final tierColor = switch (result.loyaltyTier.toUpperCase()) {
      'VIP' => ReportThemeColors.accentPurple(context),
      'GOLD' => ReportThemeColors.warning(context),
      'SILVER' => ReportThemeColors.info(context),
      _ => scheme.primary,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DrillDownBadgeChip(label: result.loyaltyTier, color: tierColor),
            if (result.phoneNumber.trim().isNotEmpty)
              DrillDownBadgeChip(
                label: result.phoneNumber,
                color: scheme.secondary,
              ),
            if (result.lastVisitDate.trim().isNotEmpty)
              Text(
                drillDownTr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownLastVisit,
                  'Last visit: ${formatDrillDownTimestamp(result.lastVisitDate, dateOnly: true)}',
                  params: {
                    'date': formatDrillDownTimestamp(
                      result.lastVisitDate,
                      dateOnly: true,
                    ),
                  },
                ),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        DrillDownKpiStrip(
          metrics: [
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnTotalSpent,
                'Total Spent',
              ),
              value: core.CurrencyFormatter.format(value: result.periodSpent),
              subtitle:
                  '${countFormat.format(result.periodOrders)} · ${core.CurrencyFormatter.format(value: result.periodAvgOrder)} avg',
              accentColor: scheme.primary,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownAllTimeSpend,
                'All-Time Spend',
              ),
              value: core.CurrencyFormatter.format(value: result.allTimeSpent),
              subtitle:
                  '${countFormat.format(result.allTimeVisits)} ${drillDownTr(context, shared.LocaleKeys.reportPageDrillDownAllTimeVisits, 'All-Time Visits')}',
              accentColor: ReportThemeColors.info(context),
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownPointsBalance,
                'Points Balance',
              ),
              value: countFormat.format(result.pointsBalance),
              subtitle: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownLifetimeEarned,
                '${countFormat.format(result.lifetimeEarned)} earned',
                params: {'points': countFormat.format(result.lifetimeEarned)},
              ),
              accentColor: tierColor,
            ),
          ],
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownFavoriteItems,
            'Favorite Menu Items',
          ),
          icon: Icons.favorite_outline_rounded,
          accentColor: ReportThemeColors.accentTeal(context),
          child: DrillDownItemBreakdownList(
            items: result.favoriteItems,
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
            emptyMessage: drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownNoInvoices,
              'No matching invoices found in this period.',
            ),
          ),
        ),
        if (result.customerId > 0) ...[
          const SizedBox(height: 16),
          DrillDownSectionCard(
            title: drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownLoyaltyHistory,
              'Loyalty Points History (${countFormat.format(result.loyaltyHistory.length)})',
              params: {
                'count': countFormat.format(result.loyaltyHistory.length),
              },
            ),
            icon: Icons.stars_rounded,
            accentColor: tierColor,
            child: result.loyaltyHistory.isEmpty
                ? DrillDownEmptyNotice(
                    message: drillDownTr(
                      context,
                      shared.LocaleKeys.reportPageDrillDownNoLoyalty,
                      'No loyalty point transactions recorded.',
                    ),
                  )
                : ExpandableRecordSection(
                    totalCount: result.loyaltyHistory.length,
                    initialVisibleCount: 10,
                    itemBuilder: (context, index) {
                      final tx = result.loyaltyHistory[index];
                      final isPositive =
                          tx.transactionType.toUpperCase() != 'REDEEMED';
                      final ptsColor = isPositive
                          ? ReportThemeColors.positive(context)
                          : ReportThemeColors.warning(context);
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 2,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tx.transactionType,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    tx.notes.isNotEmpty
                                        ? '${formatDrillDownTimestamp(tx.createdDate)} · ${tx.notes}'
                                        : formatDrillDownTimestamp(
                                            tx.createdDate,
                                          ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${isPositive ? '+' : '-'}${countFormat.format(tx.points)}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: ptsColor,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ],
    );
  }
}

class _TableBody extends StatelessWidget {
  const _TableBody({required this.result, required this.onItemTap});

  final TableDrillDownResult result;
  final ValueChanged<String> onItemTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final countFormat = NumberFormat.decimalPattern();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DrillDownKpiStrip(
          metrics: [
            if (result.seatCount > 0)
              DrillDownMetricItem(
                label: drillDownTr(
                  context,
                  shared.LocaleKeys.reportPageColumnSeats,
                  'Seats',
                ),
                value: countFormat.format(result.seatCount),
                accentColor: scheme.secondary,
              ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnOrders,
                'Orders',
              ),
              value: countFormat.format(result.orderCount),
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
                shared.LocaleKeys.reportPageAvgOrderValue,
                'Avg Order Value',
              ),
              value: core.CurrencyFormatter.format(value: result.avgOrderValue),
              accentColor: ReportThemeColors.positive(context),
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
          icon: Icons.table_restaurant_rounded,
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

class _StaffShiftBody extends StatelessWidget {
  const _StaffShiftBody({required this.result});

  final StaffShiftDrillDownResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);
    final rate = result.attendanceRatePct;
    final rateColor = rate >= 85
        ? positiveColor
        : (rate >= 60 ? warningColor : scheme.error);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DrillDownBadgeChip(label: result.position, color: scheme.primary),
            if (result.workingHours.trim().isNotEmpty)
              DrillDownBadgeChip(
                label: drillDownTr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownWorkingHours,
                  'Shift: ${result.workingHours}',
                  params: {'hours': result.workingHours},
                ),
                color: ReportThemeColors.info(context),
              ),
            if (result.joiningDate.trim().isNotEmpty)
              Text(
                drillDownTr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownJoiningDate,
                  'Joined: ${formatDrillDownTimestamp(result.joiningDate, dateOnly: true)}',
                  params: {
                    'date': formatDrillDownTimestamp(
                      result.joiningDate,
                      dateOnly: true,
                    ),
                  },
                ),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        DrillDownKpiStrip(
          metrics: [
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnAttendancePct,
                'Attendance %',
              ),
              value: '${rate.toStringAsFixed(0)}%',
              subtitle:
                  '${countFormat.format(result.presentDays)}P · ${countFormat.format(result.halfDays)}H · ${countFormat.format(result.absentDays)}A',
              accentColor: rateColor,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownPresentStatus,
                'Present',
              ),
              value: countFormat.format(result.presentDays),
              accentColor: positiveColor,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownHalfDay,
                'Half Day',
              ),
              value: countFormat.format(result.halfDays),
              accentColor: warningColor,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageColumnBaseSalary,
                'Base Salary',
              ),
              value: core.CurrencyFormatter.format(value: result.monthlySalary),
              accentColor: scheme.primary,
            ),
          ],
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownAttendanceLogs,
            'Shift & Attendance Logs (${countFormat.format(result.attendanceLogs.length)})',
            params: {'count': countFormat.format(result.attendanceLogs.length)},
          ),
          icon: Icons.badge_rounded,
          child: result.attendanceLogs.isEmpty
              ? DrillDownEmptyNotice(
                  message: drillDownTr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownNoAttendanceLogs,
                    'No attendance records logged for this period.',
                  ),
                )
              : ExpandableRecordSection(
                  totalCount: result.attendanceLogs.length,
                  initialVisibleCount: 15,
                  itemBuilder: (context, index) {
                    final log = result.attendanceLogs[index];
                    final (
                      statusLabel,
                      badgeColor,
                    ) = switch (log.currentStatus) {
                      1 => (
                        drillDownTr(
                          context,
                          shared.LocaleKeys.reportPageDrillDownPresentStatus,
                          'Present',
                        ),
                        positiveColor,
                      ),
                      2 => (
                        drillDownTr(
                          context,
                          shared.LocaleKeys.reportPageDrillDownHalfDay,
                          'Half Day',
                        ),
                        warningColor,
                      ),
                      _ => (
                        drillDownTr(
                          context,
                          shared.LocaleKeys.reportPageDrillDownAbsentStatus,
                          'Absent',
                        ),
                        scheme.error,
                      ),
                    };
                    final checkInStr = log.checkIn.trim().isNotEmpty
                        ? formatDrillDownTimestamp(log.checkIn)
                        : '—';
                    final checkOutStr = log.checkOut.trim().isNotEmpty
                        ? formatDrillDownTimestamp(log.checkOut)
                        : '—';

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 2,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  formatDrillDownTimestamp(
                                    log.creationDate,
                                    dateOnly: true,
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  drillDownTr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .reportPageDrillDownCheckInOut,
                                    'In: $checkInStr · Out: $checkOutStr',
                                    params: {
                                      'checkIn': checkInStr,
                                      'checkOut': checkOutStr,
                                    },
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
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
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              DrillDownBadgeChip(
                                label: statusLabel,
                                color: badgeColor,
                              ),
                              if (log.workedDuration.trim().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  log.workedDuration,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        if (result.leaves.isNotEmpty) ...[
          const SizedBox(height: 16),
          DrillDownSectionCard(
            title: drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownLeavesTitle,
              'Leave Requests (${countFormat.format(result.leaves.length)})',
              params: {'count': countFormat.format(result.leaves.length)},
            ),
            icon: Icons.event_busy_rounded,
            accentColor: warningColor,
            child: Column(
              children: [
                for (int index = 0; index < result.leaves.length; index++) ...[
                  if (index > 0) const Divider(height: 1),
                  Builder(
                    builder: (context) {
                      final lv = result.leaves[index];
                      final (label, color) = switch (lv.currentStatus) {
                        1 => (
                          drillDownTr(
                            context,
                            shared.LocaleKeys.reportPageLeaveApproved,
                            'Approved',
                          ),
                          positiveColor,
                        ),
                        2 => (
                          drillDownTr(
                            context,
                            shared.LocaleKeys.reportPageLeaveRejected,
                            'Rejected',
                          ),
                          scheme.error,
                        ),
                        _ => (
                          drillDownTr(
                            context,
                            shared.LocaleKeys.reportPageLeavePending,
                            'Pending',
                          ),
                          warningColor,
                        ),
                      };
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${formatDrillDownTimestamp(lv.startDate, dateOnly: true)} → ${formatDrillDownTimestamp(lv.endDate, dateOnly: true)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (lv.reason.trim().isNotEmpty)
                                    Text(
                                      lv.reason,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            DrillDownBadgeChip(label: label, color: color),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _InventoryLedgerBody extends StatelessWidget {
  const _InventoryLedgerBody({required this.result});

  final InventoryLedgerDrillDownResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final qtyFmt = NumberFormat('#,##0.##');
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);

    final (statusLabel, statusColor) = result.isOutOfStock
        ? (
            drillDownTr(
              context,
              shared.LocaleKeys.reportPageDrillDownStockOut,
              'OUT OF STOCK',
            ),
            scheme.error,
          )
        : (result.isLowStock
              ? (
                  drillDownTr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownStockLow,
                    'LOW STOCK',
                  ),
                  warningColor,
                )
              : (
                  drillDownTr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownStockIn,
                    'IN STOCK',
                  ),
                  positiveColor,
                ));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            DrillDownBadgeChip(label: statusLabel, color: statusColor),
            if (result.preferredSupplier.trim().isNotEmpty)
              DrillDownBadgeChip(
                label: drillDownTr(
                  context,
                  shared.LocaleKeys.reportPageDrillDownPreferredSupplier,
                  'Supplier: ${result.preferredSupplier}',
                  params: {'supplier': result.preferredSupplier},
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
                shared.LocaleKeys.reportPageChartCurrentStock,
                'Current Stock',
              ),
              value:
                  '${qtyFmt.format(result.currentStock)} ${result.purchaseUnit}',
              subtitle:
                  '${drillDownTr(context, shared.LocaleKeys.reportPageDrillDownMinThreshold, 'Min Threshold')}: ${qtyFmt.format(result.minThreshold)}',
              accentColor: statusColor,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownTotalPurchased,
                'Total Purchased',
              ),
              value:
                  '${qtyFmt.format(result.totalPurchasedQty)} ${result.purchaseUnit}',
              subtitle: core.CurrencyFormatter.format(
                value: result.totalPurchasedCost,
              ),
              accentColor: scheme.primary,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownStockRestocked,
                'Added / Restocked',
              ),
              value: '+${qtyFmt.format(result.totalAddedQty)}',
              accentColor: positiveColor,
            ),
            DrillDownMetricItem(
              label: drillDownTr(
                context,
                shared.LocaleKeys.reportPageDrillDownStockRemoved,
                'Removed / Used',
              ),
              value: '-${qtyFmt.format(result.totalRemovedQty)}',
              subtitle:
                  '${drillDownTr(context, shared.LocaleKeys.reportPageDrillDownReorderQty, 'Reorder Qty')}: ${qtyFmt.format(result.reorderQuantity)}',
              accentColor: warningColor,
            ),
          ],
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownPurchasesHistory,
            'Purchase History (${countFormat.format(result.purchases.length)})',
            params: {'count': countFormat.format(result.purchases.length)},
          ),
          icon: Icons.shopping_bag_outlined,
          child: result.purchases.isEmpty
              ? DrillDownEmptyNotice(
                  message: drillDownTr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownNoPurchases,
                    'No purchase receipts logged in this period.',
                  ),
                )
              : ExpandableRecordSection(
                  totalCount: result.purchases.length,
                  initialVisibleCount: 12,
                  itemBuilder: (context, index) {
                    final p = result.purchases[index];
                    final priceStr = core.CurrencyFormatter.format(
                      value: p.unitPrice,
                    );
                    final costStr = core.CurrencyFormatter.format(
                      value: p.totalCost,
                    );
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 2,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  drillDownTr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .reportPageDrillDownQtyUnitAtPrice,
                                    '${qtyFmt.format(p.quantity)} ${p.purchaseUnit} @ $priceStr',
                                    params: {
                                      'qty': qtyFmt.format(p.quantity),
                                      'unit': p.purchaseUnit,
                                      'price': priceStr,
                                    },
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatDrillDownTimestamp(p.date),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            costStr,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownStockAdjustments,
            'Stock Adjustments (${countFormat.format(result.adjustments.length)})',
            params: {'count': countFormat.format(result.adjustments.length)},
          ),
          icon: Icons.tune_rounded,
          accentColor: warningColor,
          child: result.adjustments.isEmpty
              ? DrillDownEmptyNotice(
                  message: drillDownTr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownNoAdjustments,
                    'No manual stock adjustments logged in this period.',
                  ),
                )
              : ExpandableRecordSection(
                  totalCount: result.adjustments.length,
                  initialVisibleCount: 12,
                  itemBuilder: (context, index) {
                    final a = result.adjustments[index];
                    final adjColor = a.isAddition
                        ? positiveColor
                        : warningColor;
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 2,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  drillDownTr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .reportPageDrillDownStockChange,
                                    '${qtyFmt.format(a.previousStock)} → ${qtyFmt.format(a.newStock)}',
                                    params: {
                                      'prev': qtyFmt.format(a.previousStock),
                                      'next': qtyFmt.format(a.newStock),
                                    },
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  a.reason.trim().isNotEmpty
                                      ? '${formatDrillDownTimestamp(a.createdDate)} · ${a.reason}'
                                      : formatDrillDownTimestamp(a.createdDate),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          DrillDownBadgeChip(
                            label:
                                '${a.isAddition ? '+' : '-'}${qtyFmt.format(a.adjustedQty)}',
                            color: adjColor,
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

class _ExpenditureBody extends StatelessWidget {
  const _ExpenditureBody({required this.result});

  final ExpenditureDrillDownResult result;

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
                shared.LocaleKeys.reportPageColumnTransactions,
                'Transactions',
              ),
              value: countFormat.format(result.transactionCount),
              accentColor: scheme.primary,
            ),
            if (result.totalExpense > 0 || result.typeFilter != 'INCOME')
              DrillDownMetricItem(
                label: drillDownTr(
                  context,
                  shared.LocaleKeys.reportPagePnlOperatingExpenditure,
                  'Operating Expenditure',
                ),
                value: core.CurrencyFormatter.format(
                  value: result.totalExpense,
                ),
                accentColor: scheme.error,
              ),
            if (result.totalIncome > 0 || result.typeFilter == 'INCOME')
              DrillDownMetricItem(
                label: drillDownTr(
                  context,
                  shared.LocaleKeys.reportPagePnlOtherIncome,
                  'Other Income',
                ),
                value: core.CurrencyFormatter.format(value: result.totalIncome),
                accentColor: positiveColor,
              ),
          ],
        ),
        const SizedBox(height: 16),
        DrillDownSectionCard(
          title: drillDownTr(
            context,
            shared.LocaleKeys.reportPageDrillDownVouchersTitle,
            'Vouchers & Transactions (${countFormat.format(result.vouchers.length)})',
            params: {'count': countFormat.format(result.vouchers.length)},
          ),
          icon: Icons.account_balance_wallet_outlined,
          child: result.vouchers.isEmpty
              ? DrillDownEmptyNotice(
                  message: drillDownTr(
                    context,
                    shared.LocaleKeys.reportPageDrillDownNoVouchers,
                    'No expenditure vouchers found in this selection.',
                  ),
                )
              : ExpandableRecordSection(
                  totalCount: result.vouchers.length,
                  initialVisibleCount: 15,
                  itemBuilder: (context, index) {
                    final v = result.vouchers[index];
                    final vColor = v.isIncome ? positiveColor : scheme.error;
                    final details = [
                      formatDrillDownTimestamp(v.date),
                      if (v.partyName.trim().isNotEmpty) v.partyName.trim(),
                      if (v.paymentMethod.trim().isNotEmpty)
                        v.paymentMethod.trim(),
                    ].join(' · ');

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
                                Row(
                                  children: [
                                    DrillDownBadgeChip(
                                      label: v.type,
                                      color: vColor,
                                    ),
                                    if (v.referenceType.trim().isNotEmpty) ...[
                                      const SizedBox(width: 6),
                                      DrillDownBadgeChip(
                                        label: v.referenceType,
                                        color: scheme.secondary,
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  details,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                                if (v.notes.trim().isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    v.notes,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${v.isIncome ? '+' : '-'}${core.CurrencyFormatter.format(value: v.amount)}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: vColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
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
