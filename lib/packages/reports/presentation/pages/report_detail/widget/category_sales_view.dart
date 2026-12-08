import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/category_sales_entry.dart';
import 'report_empty_view.dart';

class CategorySalesView extends StatelessWidget {
  const CategorySalesView({super.key, required this.entries});

  final List<CategorySalesEntry> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
                            'qty': '$totalQty',
                            'categories': '${entries.length}',
                          },
                        ) ??
                        '$totalQty total items sold across ${entries.length} categories',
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

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageCategorySalesSoldShare,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {
                            'qty': '${entry.quantitySold}',
                            'pct': sharePct.toStringAsFixed(1),
                          },
                        ) ??
                        '${entry.quantitySold} sold (${sharePct.toStringAsFixed(1)}%)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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
                          params: {
                            'amount': entry.totalAmount.toStringAsFixed(2),
                          },
                        ) ??
                        'Revenue: ₹${entry.totalAmount.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageProfitValue,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {'amount': entry.profit.toStringAsFixed(2)},
                        ) ??
                        'Profit: ₹${entry.profit.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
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
