import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/category_sales_entry.dart';
import 'report_empty_view.dart';

class CategorySalesView extends StatelessWidget {
  const CategorySalesView({
    super.key,
    required this.entries,
    this.onCategoryTap,
  });

  final List<CategorySalesEntry> entries;
  final ValueChanged<CategorySalesEntry>? onCategoryTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 24 ? bottomInset : 24.0;
    final scrollController = PrimaryScrollController.maybeOf(context);
    final countFormat = NumberFormat.decimalPattern();

    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.category_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyCategorySalesTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Category Sales Data',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyCategorySalesSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No menu item sales match the selected date range.',
      );
    }

    final totalQty = entries.fold<int>(0, (s, e) => s + e.quantitySold);
    final maxQty = entries.fold<int>(
      1,
      (max, e) => e.quantitySold > max ? e.quantitySold : max,
    );

    return Scrollbar(
      controller: scrollController,
      child: ListView.builder(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: true,
        itemCount: entries.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.category_rounded, color: colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.reportPageCategorySalesSummary,
                            track: shared.TrackConstants.reportPageTrack,
                            params: {
                              'qty': countFormat.format(totalQty),
                              'categories': countFormat.format(entries.length),
                            },
                          ) ??
                          '${countFormat.format(totalQty)} total items sold across ${countFormat.format(entries.length)} categories',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final entry = entries[index - 1];
          final sharePct = totalQty > 0
              ? (entry.quantitySold / totalQty) * 100
              : 0.0;
          final ratio = entry.quantitySold / maxQty;
          final revFormatted = core.CurrencyFormatter.format(
            value: entry.totalAmount,
          );
          final profitFormatted = core.CurrencyFormatter.format(
            value: entry.profit,
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: onCategoryTap != null ? () => onCategoryTap!(entry) : null,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.categoryName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          context.tr(
                                shared
                                    .LocaleKeys
                                    .reportPageCategorySalesSoldShare,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {
                                  'qty': countFormat.format(entry.quantitySold),
                                  'pct': sharePct.toStringAsFixed(1),
                                },
                              ) ??
                              '${countFormat.format(entry.quantitySold)} sold (${sharePct.toStringAsFixed(1)}%)',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (onCategoryTap != null) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        backgroundColor: colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageRevenueValue,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'amount': revFormatted},
                              ) ??
                              'Revenue: $revFormatted',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageProfitValue,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {'amount': profitFormatted},
                              ) ??
                              'Profit: $profitFormatted',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
