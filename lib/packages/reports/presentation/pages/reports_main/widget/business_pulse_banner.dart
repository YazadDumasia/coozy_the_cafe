import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/business_overview.dart';

class BusinessPulseBanner extends StatelessWidget {
  const BusinessPulseBanner({
    super.key,
    required this.overview,
    this.onStockAlertTap,
  });

  final BusinessOverview overview;
  final VoidCallback? onStockAlertTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final pulseTitle =
        context.tr(
          shared.LocaleKeys.reportPageBusinessPulseTitle,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        "Today's Business Pulse";

    final revenueLabel =
        context.tr(
          shared.LocaleKeys.reportPageRevenueToday,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        'Revenue Today';

    final ordersLabel =
        context.tr(
          shared.LocaleKeys.reportPageOrdersToday,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        'Orders Today';

    final aovLabel =
        context.tr(
          shared.LocaleKeys.reportPageAvgOrderValue,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        'Avg Order Value';

    final netProfitLabel =
        context.tr(
          shared.LocaleKeys.reportPageNetProfit,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        'Net Profit';

    final stockAlertsLabel =
        context.tr(
          shared.LocaleKeys.reportPageLowStockAlerts,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        'Stock Alerts';

    final totalAlerts = overview.outOfStockCount + overview.lowStockCount;

    final cards = [
      _KpiTile(
        label: revenueLabel,
        value: '₹${overview.todayRevenue.toStringAsFixed(2)}',
        changePct: overview.revenueChangePct,
        icon: Icons.attach_money_rounded,
        accentColor: colorScheme.primary,
      ),
      _KpiTile(
        label: ordersLabel,
        value: '${overview.todayOrders}',
        changePct: overview.ordersChangePct,
        icon: Icons.receipt_long_rounded,
        accentColor: colorScheme.secondary,
      ),
      _KpiTile(
        label: aovLabel,
        value: '₹${overview.todayAov.toStringAsFixed(2)}',
        changePct: overview.aovChangePct,
        icon: Icons.shopping_bag_outlined,
        accentColor: colorScheme.tertiary,
      ),
      _KpiTile(
        label: netProfitLabel,
        value: '₹${overview.todayNetProfit.toStringAsFixed(2)}',
        subtitle: overview.todayNetMarginPct != null
            ? (context.tr(
                    shared.LocaleKeys.reportPageMarginBadge,
                    track: shared.TrackConstants.reportPageTrack,
                    params: {
                      'pct': overview.todayNetMarginPct!.toStringAsFixed(1),
                    },
                  ) ??
                  '${overview.todayNetMarginPct!.toStringAsFixed(1)}% margin')
            : null,
        icon: Icons.account_balance_wallet_outlined,
        accentColor: overview.todayNetProfit >= 0
            ? Colors.green
            : colorScheme.error,
      ),
      _KpiTile(
        label: stockAlertsLabel,
        value: '$totalAlerts',
        subtitle: totalAlerts > 0
            ? (context.tr(
                    shared.LocaleKeys.reportPageStockAlertSummary,
                    track: shared.TrackConstants.reportPageTrack,
                    params: {
                      'out': '${overview.outOfStockCount}',
                      'low': '${overview.lowStockCount}',
                    },
                  ) ??
                  '${overview.outOfStockCount} out · ${overview.lowStockCount} low')
            : (context.tr(
                    shared.LocaleKeys.reportPageAllStocked,
                    track: shared.TrackConstants.reportPageTrack,
                  ) ??
                  'All stocked'),
        icon: Icons.inventory_2_outlined,
        accentColor: totalAlerts > 0 ? colorScheme.error : Colors.green,
        onTap: onStockAlertTap,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          pulseTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        if (isMobile)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: cards
                  .map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: SizedBox(width: 170, child: c),
                    ),
                  )
                  .toList(),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final count = constraints.maxWidth >= 1000 ? 5 : 3;
              final itemWidth =
                  (constraints.maxWidth - (12 * (count - 1))) / count;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: cards
                    .map((c) => SizedBox(width: itemWidth, child: c))
                    .toList(),
              );
            },
          ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    this.changePct,
    this.subtitle,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
  final double? changePct;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: accentColor),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            if (changePct != null)
              _TrendBadge(changePct: changePct!)
            else if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TrendBadge extends StatelessWidget {
  const _TrendBadge({required this.changePct});

  final double changePct;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPositive = changePct >= 0;
    final color = isPositive ? Colors.green : theme.colorScheme.error;
    final vsYesterday =
        context.tr(
          shared.LocaleKeys.reportPageVsYesterday,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        'vs yesterday';

    return Row(
      children: [
        Icon(
          isPositive
              ? Icons.arrow_upward_rounded
              : Icons.arrow_downward_rounded,
          size: 13,
          color: color,
        ),
        const SizedBox(width: 2),
        Expanded(
          child: Text(
            '${changePct.abs().toStringAsFixed(1)}% $vsYesterday',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
