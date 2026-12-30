import 'package:material_ui/material_ui.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/report_drill_down.dart';
import '../../../../utils/report_theme_colors.dart';

String drillDownTr(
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

String formatDrillDownTimestamp(String raw, {bool dateOnly = false}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed == 'null') return '—';
  final fmt = dateOnly ? core.DateUtil.dateFormat10 : core.DateUtil.dateFormat3;
  return core.DateUtil.localFormat(trimmed, fmt) ?? trimmed;
}

class DrillDownMetricItem {
  const DrillDownMetricItem({
    required this.label,
    required this.value,
    this.subtitle,
    this.accentColor,
  });

  final String label;
  final String value;
  final String? subtitle;
  final Color? accentColor;
}

class DrillDownKpiStrip extends StatelessWidget {
  const DrillDownKpiStrip({super.key, required this.metrics});

  final List<DrillDownMetricItem> metrics;

  @override
  Widget build(BuildContext context) {
    final isDesktop = shared.ResponsiveLayout.isDesktop(context);
    final isTablet = shared.ResponsiveLayout.isTablet(context);
    final cols = isDesktop
        ? (metrics.length >= 4 ? 4 : metrics.length)
        : (isTablet ? 3 : 2);

    return AlignedGridView.count(
      crossAxisCount: cols.clamp(1, 4),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      itemBuilder: (context, index) {
        final m = metrics[index];
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final accent = m.accentColor ?? scheme.primary;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                m.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: accent,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (m.subtitle != null && m.subtitle!.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  m.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class DrillDownBadgeChip extends StatelessWidget {
  const DrillDownBadgeChip({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class DrillDownSectionCard extends StatelessWidget {
  const DrillDownSectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.accentColor,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Color? accentColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = accentColor ?? scheme.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class DrillDownEmptyNotice extends StatelessWidget {
  const DrillDownEmptyNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        message,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class ExpandableRecordSection extends StatefulWidget {
  const ExpandableRecordSection({
    super.key,
    required this.totalCount,
    required this.initialVisibleCount,
    required this.itemBuilder,
  });

  final int totalCount;
  final int initialVisibleCount;
  final Widget Function(BuildContext context, int index) itemBuilder;

  @override
  State<ExpandableRecordSection> createState() =>
      _ExpandableRecordSectionState();
}

class _ExpandableRecordSectionState extends State<ExpandableRecordSection> {
  static const int _pageSize = 20;

  late final ValueNotifier<bool> _showAllNotifier;
  late final ValueNotifier<int> _pageIndexNotifier;

  @override
  void initState() {
    super.initState();
    _showAllNotifier = ValueNotifier<bool>(false);
    _pageIndexNotifier = ValueNotifier<int>(0);
  }

  @override
  void didUpdateWidget(covariant ExpandableRecordSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.totalCount != widget.totalCount ||
        oldWidget.initialVisibleCount != widget.initialVisibleCount) {
      _pageIndexNotifier.value = 0;
    }
  }

  @override
  void dispose() {
    _showAllNotifier.dispose();
    _pageIndexNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();

    return ValueListenableBuilder<bool>(
      valueListenable: _showAllNotifier,
      builder: (context, showAll, _) {
        return ValueListenableBuilder<int>(
          valueListenable: _pageIndexNotifier,
          builder: (context, pageIndex, _) {
            final int start;
            final int end;
            final int totalPages;
            final int safePage;

            if (!showAll) {
              start = 0;
              end = widget.totalCount <= widget.initialVisibleCount
                  ? widget.totalCount
                  : widget.initialVisibleCount;
              totalPages = 1;
              safePage = 0;
            } else {
              totalPages = (widget.totalCount / _pageSize).ceil().clamp(
                1,
                999999,
              );
              safePage = pageIndex.clamp(0, totalPages - 1);
              start = safePage * _pageSize;
              end = (start + _pageSize).clamp(0, widget.totalCount);
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = start; i < end; i++) ...[
                  if (i > start) const Divider(height: 1),
                  widget.itemBuilder(context, i),
                ],
                if (!showAll &&
                    widget.totalCount > widget.initialVisibleCount) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          drillDownTr(
                            context,
                            shared.LocaleKeys.reportPageDrillDownShowingRecent,
                            'Showing latest ${countFormat.format(end)} of ${countFormat.format(widget.totalCount)}',
                            params: {
                              'shown': countFormat.format(end),
                              'total': countFormat.format(widget.totalCount),
                            },
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          _pageIndexNotifier.value = 0;
                          _showAllNotifier.value = true;
                        },
                        child: Text(
                          drillDownTr(
                            context,
                            shared.LocaleKeys.reportPageDrillDownViewAllFilter,
                            'All (${countFormat.format(widget.totalCount)})',
                            params: {
                              'count': countFormat.format(widget.totalCount),
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (showAll && widget.totalCount > _pageSize) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        drillDownTr(
                          context,
                          shared.LocaleKeys.reportPageTableShowingRange,
                          'Showing ${countFormat.format(start + 1)}-${countFormat.format(end)} of ${countFormat.format(widget.totalCount)}',
                          params: {
                            'start': countFormat.format(start + 1),
                            'end': countFormat.format(end),
                            'total': countFormat.format(widget.totalCount),
                          },
                        ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: drillDownTr(
                              context,
                              shared.LocaleKeys.reportPageTablePrevPage,
                              'Previous page',
                            ),
                            onPressed: safePage > 0
                                ? () => _pageIndexNotifier.value = safePage - 1
                                : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              '${countFormat.format(safePage + 1)} / ${countFormat.format(totalPages)}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: drillDownTr(
                              context,
                              shared.LocaleKeys.reportPageTableNextPage,
                              'Next page',
                            ),
                            onPressed: safePage + 1 < totalPages
                                ? () => _pageIndexNotifier.value = safePage + 1
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class DrillDownItemBreakdownList extends StatelessWidget {
  const DrillDownItemBreakdownList({
    super.key,
    required this.items,
    required this.emptyMessage,
    this.onItemTap,
  });

  final List<DrillDownItemBreakdown> items;
  final String emptyMessage;
  final ValueChanged<String>? onItemTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return DrillDownEmptyNotice(message: emptyMessage);
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);

    return ExpandableRecordSection(
      totalCount: items.length,
      initialVisibleCount: 12,
      itemBuilder: (context, index) {
        final item = items[index];
        final rev = core.CurrencyFormatter.format(value: item.totalRevenue);
        final profit = core.CurrencyFormatter.format(value: item.totalProfit);
        final marginColor = item.profitMarginPct >= 40
            ? positiveColor
            : (item.profitMarginPct >= 15
                  ? ReportThemeColors.warning(context)
                  : scheme.error);

        return InkWell(
          onTap: onItemTap != null ? () => onItemTap!(item.itemName) : null,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.itemName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 12,
                        runSpacing: 2,
                        children: [
                          Text(
                            drillDownTr(
                              context,
                              shared.LocaleKeys.reportPageMenuSoldQty,
                              'Sold: ${countFormat.format(item.quantitySold)}',
                              params: {
                                'qty': countFormat.format(item.quantitySold),
                              },
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            drillDownTr(
                              context,
                              shared.LocaleKeys.reportPageProfitValue,
                              'Profit: $profit',
                              params: {'amount': profit},
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: marginColor,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      rev,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      '${item.profitMarginPct.toStringAsFixed(1)}%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: marginColor,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                if (onItemTap != null) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class DrillDownInvoiceList extends StatelessWidget {
  const DrillDownInvoiceList({
    super.key,
    required this.invoices,
    required this.emptyMessage,
    this.showTenderAmount = false,
  });

  final List<DrillDownInvoiceRecord> invoices;
  final String emptyMessage;
  final bool showTenderAmount;

  @override
  Widget build(BuildContext context) {
    if (invoices.isEmpty) {
      return DrillDownEmptyNotice(message: emptyMessage);
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);

    return ExpandableRecordSection(
      totalCount: invoices.length,
      initialVisibleCount: 15,
      itemBuilder: (context, index) {
        final inv = invoices[index];
        final amountVal = showTenderAmount && inv.tenderAmount != null
            ? inv.tenderAmount!
            : inv.netAmount;
        final amountStr = core.CurrencyFormatter.format(value: amountVal);
        final profitStr = core.CurrencyFormatter.format(value: inv.profit);
        final profitColor = inv.profit >= 0 ? positiveColor : scheme.error;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '#${inv.invoiceHashId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (inv.paymentMethodName.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          DrillDownBadgeChip(
                            label: inv.paymentMethodName,
                            color: ReportThemeColors.info(context),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${inv.customerName} · ${inv.orderType}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        Text(
                          formatDrillDownTimestamp(inv.createdDate),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (inv.itemCount > 0)
                          Text(
                            drillDownTr(
                              context,
                              shared.LocaleKeys.reportPageAiItemsCount,
                              '${countFormat.format(inv.itemCount)} Items',
                              params: {
                                'count': countFormat.format(inv.itemCount),
                              },
                            ),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        if (inv.discountAmount > 0)
                          Text(
                            '-${core.CurrencyFormatter.format(value: inv.discountAmount)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.error,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amountStr,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (!showTenderAmount)
                    Text(
                      drillDownTr(
                        context,
                        shared.LocaleKeys.reportPageProfitValue,
                        'Profit: $profitStr',
                        params: {'amount': profitStr},
                      ),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: profitColor,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class DrillDownOrderList extends StatelessWidget {
  const DrillDownOrderList({
    super.key,
    required this.orders,
    required this.emptyMessage,
  });

  final List<DrillDownOrderRecord> orders;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return DrillDownEmptyNotice(message: emptyMessage);
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final positiveColor = ReportThemeColors.positive(context);

    return ExpandableRecordSection(
      totalCount: orders.length,
      initialVisibleCount: 15,
      itemBuilder: (context, index) {
        final o = orders[index];
        final totalStr = core.CurrencyFormatter.format(value: o.grandTotal);
        final statusLabel = o.isCanceled
            ? drillDownTr(
                context,
                shared.LocaleKeys.reportPageOrderStatusCanceled,
                'Canceled',
              )
            : (o.status.isNotEmpty ? o.status : o.orderType);
        final badgeColor = o.isCanceled ? scheme.error : positiveColor;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '#${o.orderHashId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DrillDownBadgeChip(
                          label: statusLabel,
                          color: badgeColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${o.customerName} · ${o.tableName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        Text(
                          formatDrillDownTimestamp(o.creationDate),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          drillDownTr(
                            context,
                            shared.LocaleKeys.reportPageAiItemsCount,
                            '${countFormat.format(o.itemCount)} Items',
                            params: {'count': countFormat.format(o.itemCount)},
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                totalStr,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: o.isCanceled ? scheme.error : scheme.primary,
                  decoration: o.isCanceled ? TextDecoration.lineThrough : null,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
