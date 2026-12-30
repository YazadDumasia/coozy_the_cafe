import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/report_category.dart';
import '../../../../domain/entities/sales_dashboard.dart';
import '../../../utils/report_theme_colors.dart';

class DashboardKpiCard extends StatelessWidget {
  const DashboardKpiCard({
    super.key,
    required this.dashboard,
    this.onTapReport,
  });

  final SalesDashboard dashboard;
  final ValueChanged<ReportType>? onTapReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isPositive = dashboard.totalProfit >= 0;
    final profitColor = isPositive
        ? ReportThemeColors.positive(context)
        : scheme.error;

    final profitPercentageStr = dashboard.profitPercentage != null
        ? '${dashboard.profitPercentage!.toStringAsFixed(1)}%'
        : '—';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTapReport != null
              ? () => onTapReport!(ReportType.profitAndLoss)
              : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                              shared.LocaleKeys.reportPageNetTotal,
                              track: shared.TrackConstants.reportPageTrack,
                            ) ??
                            'Net Total',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: profitColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPositive
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            color: profitColor,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            profitPercentageStr,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: profitColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onTapReport != null) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _fmtCurrency(dashboard.netTotal),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${context.tr(shared.LocaleKeys.reportPageTotalProfit, track: shared.TrackConstants.reportPageTrack) ?? 'Total Profit'}: ${_fmtCurrency(dashboard.totalProfit)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: profitColor,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        shared.ResponsiveLayout(
          mobile: _buildKpiGrid(context, scheme, 2),
          tablet: _buildKpiGrid(context, scheme, 3),
          desktop: _buildKpiGrid(context, scheme, 6),
        ),
      ],
    );
  }

  Widget _buildKpiGrid(
    BuildContext context,
    ColorScheme scheme,
    int crossAxisCount,
  ) {
    final profitPercentageStr = dashboard.profitPercentage != null
        ? '${dashboard.profitPercentage!.toStringAsFixed(1)}%'
        : '—';
    final countFormat = NumberFormat.decimalPattern();

    final tiles = [
      _KpiTile(
        label:
            context.tr(
              shared.LocaleKeys.reportPageTotalInvoices,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Total Invoices',
        value: countFormat.format(dashboard.totalInvoices),
        onTap: onTapReport != null
            ? () => onTapReport!(ReportType.dailySales)
            : null,
      ),
      _KpiTile(
        label:
            context.tr(
              shared.LocaleKeys.reportPageGrossSales,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Gross Sales',
        value: _fmtCurrency(dashboard.totalSales),
        onTap: onTapReport != null
            ? () => onTapReport!(ReportType.salesTrends)
            : null,
      ),
      _KpiTile(
        label:
            context.tr(
              shared.LocaleKeys.reportPageAvgOrderValue,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Avg Order Value',
        value: _fmtCurrency(dashboard.averageOrderValue),
        onTap: onTapReport != null
            ? () => onTapReport!(ReportType.orderTypes)
            : null,
      ),
      _KpiTile(
        label:
            context.tr(
              shared.LocaleKeys.reportPageProfitMargin,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Profit Margin',
        value: profitPercentageStr,
        onTap: onTapReport != null
            ? () => onTapReport!(ReportType.profitAndLoss)
            : null,
      ),
      _KpiTile(
        label:
            context.tr(
              shared.LocaleKeys.reportPageTotalTax,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Total Tax',
        value: _fmtCurrency(dashboard.totalTax),
        onTap: onTapReport != null
            ? () => onTapReport!(ReportType.discountAndTax)
            : null,
      ),
      _KpiTile(
        label:
            context.tr(
              shared.LocaleKeys.reportPageTotalDiscount,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Total Discount',
        value: _fmtCurrency(dashboard.totalDiscount),
        onTap: onTapReport != null
            ? () => onTapReport!(ReportType.discountAndTax)
            : null,
      ),
    ];

    return AlignedGridView.count(
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiles.length,
      itemBuilder: (_, index) => tiles[index],
    );
  }

  static String _fmtCurrency(double v) {
    if (v.abs() >= 100000) {
      return NumberFormat.compactCurrency(
        symbol: core.CurrencyFormatter.activeSymbol,
      ).format(v);
    }
    return core.CurrencyFormatter.format(value: v);
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      color: scheme.surfaceContainerLow,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
