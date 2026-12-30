import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/business_overview.dart';
import '../../../utils/report_theme_colors.dart';

class BusinessPulseBanner extends StatelessWidget {
  const BusinessPulseBanner({
    super.key,
    required this.overview,
    this.onRevenueTap,
    this.onOrdersTap,
    this.onAovTap,
    this.onNetProfitTap,
    this.onStockAlertTap,
  });

  final BusinessOverview overview;
  final VoidCallback? onRevenueTap;
  final VoidCallback? onOrdersTap;
  final VoidCallback? onAovTap;
  final VoidCallback? onNetProfitTap;
  final VoidCallback? onStockAlertTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);
    final countFormat = NumberFormat.decimalPattern();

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

    final positiveColor = ReportThemeColors.positive(context);
    final totalAlerts = overview.outOfStockCount + overview.lowStockCount;

    final cards = [
      _KpiTile(
        label: revenueLabel,
        value: core.CurrencyFormatter.format(value: overview.todayRevenue),
        changePct: overview.revenueChangePct,
        onTap: onRevenueTap,
        isPrimary: true,
      ),
      _KpiTile(
        label: ordersLabel,
        value: countFormat.format(overview.todayOrders),
        changePct: overview.ordersChangePct,
        onTap: onOrdersTap,
      ),
      _KpiTile(
        label: aovLabel,
        value: core.CurrencyFormatter.format(value: overview.todayAov),
        changePct: overview.aovChangePct,
        onTap: onAovTap,
      ),
      _KpiTile(
        label: netProfitLabel,
        value: core.CurrencyFormatter.format(value: overview.todayNetProfit),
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
        onTap: onNetProfitTap,
      ),
      _KpiTile(
        label: stockAlertsLabel,
        value: countFormat.format(totalAlerts),
        subtitle: totalAlerts > 0
            ? (context.tr(
                    shared.LocaleKeys.reportPageStockAlertSummary,
                    track: shared.TrackConstants.reportPageTrack,
                    params: {
                      'out': countFormat.format(overview.outOfStockCount),
                      'low': countFormat.format(overview.lowStockCount),
                    },
                  ) ??
                  '${overview.outOfStockCount} out, ${overview.lowStockCount} low')
            : (context.tr(
                    shared.LocaleKeys.reportPageAllStocked,
                    track: shared.TrackConstants.reportPageTrack,
                  ) ??
                  'All stocked'),
        valueColor: totalAlerts > 0 ? colorScheme.error : positiveColor,
        onTap: onStockAlertTap,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            pulseTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (isMobile)
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: cards.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, index) =>
                  SizedBox(width: 176, child: cards[index]),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LayoutBuilder(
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
          ),
      ],
    );
  }
}

class BusinessPulseSkeleton extends StatelessWidget {
  const BusinessPulseSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final pulseTitle =
        context.tr(
          shared.LocaleKeys.reportPageBusinessPulseTitle,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        "Today's Business Pulse";

    Widget tile() => Container(
      height: 112,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            height: 16,
            width: 88,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Container(
            height: 24,
            width: 120,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Container(
            height: 16,
            width: 80,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            pulseTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (isMobile)
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 5,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, _) => SizedBox(width: 176, child: tile()),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final count = constraints.maxWidth >= 1000 ? 5 : 3;
                final itemWidth =
                    (constraints.maxWidth - (12 * (count - 1))) / count;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: List.generate(
                    5,
                    (_) => SizedBox(width: itemWidth, child: tile()),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class BusinessPulseErrorBanner extends StatelessWidget {
  const BusinessPulseErrorBanner({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title =
        context.tr(
          shared.LocaleKeys.reportPagePulseLoadFailed,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        "Couldn't load today's business pulse";
    final retryLabel =
        context.tr(
          shared.LocaleKeys.commonRetry,
          track: shared.TrackConstants.errorMsgTrack,
        ) ??
        'Retry';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: scheme.errorContainer.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: scheme.error.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: scheme.error),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (message.isNotEmpty)
                    Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    this.valueColor,
    this.isPrimary = false,
    this.changePct,
    this.subtitle,
    this.onTap,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool isPrimary;
  final double? changePct;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isPrimary
                ? colorScheme.primary.withValues(alpha: 0.5)
                : colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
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
                if (onTap != null) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (isPrimary
                          ? theme.textTheme.headlineSmall
                          : theme.textTheme.titleLarge)
                      ?.copyWith(
                        color: valueColor ?? colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              )
            else
              const SizedBox(height: 16),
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
    final color = isPositive
        ? ReportThemeColors.positive(context)
        : theme.colorScheme.error;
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
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
