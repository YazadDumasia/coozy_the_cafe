import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/table_performance_entry.dart';
import 'report_empty_view.dart';

class TablePerformanceView extends StatelessWidget {
  const TablePerformanceView({super.key, required this.entries});

  final List<TablePerformanceEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.table_restaurant_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyTablePerfTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Table Data',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyTablePerfSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No table orders match the selected date range.',
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final maxRevenue = entries.fold<double>(
      1.0,
      (max, e) => e.totalRevenue > max ? e.totalRevenue : max,
    );
    final topTable = entries.first;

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
                Icon(
                  Icons.table_restaurant_rounded,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageTableTopTable,
                              track: shared.TrackConstants.reportPageTrack,
                              params: {'name': topTable.tableName},
                            ) ??
                            'Top Table: ${topTable.tableName}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageOrdersRevenuePair,
                              track: shared.TrackConstants.reportPageTrack,
                              params: {
                                'count': '${topTable.orderCount}',
                                'amount': topTable.totalRevenue.toStringAsFixed(
                                  2,
                                ),
                              },
                            ) ??
                            '${topTable.orderCount} orders · ₹${topTable.totalRevenue.toStringAsFixed(2)} revenue',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        final entry = entries[index - 1];
        final ratio = (entry.totalRevenue / maxRevenue).clamp(0.0, 1.0);
        final displayName = entry.seatCount > 0
            ? (context.tr(
                    shared.LocaleKeys.reportPageTableNameSeats,
                    track: shared.TrackConstants.reportPageTrack,
                    params: {
                      'name': entry.tableName,
                      'seats': '${entry.seatCount}',
                    },
                  ) ??
                  '${entry.tableName} (${entry.seatCount} seats)')
            : entry.tableName;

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
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '₹${entry.totalRevenue.toStringAsFixed(2)}',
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
                          shared.LocaleKeys.reportPageCustomerOrdersCount,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {'count': '${entry.orderCount}'},
                        ) ??
                        'Orders: ${entry.orderCount}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageTableAvgCheck,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {
                            'amount': entry.avgOrderValue.toStringAsFixed(2),
                          },
                        ) ??
                        'Avg Check: ₹${entry.avgOrderValue.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall,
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
