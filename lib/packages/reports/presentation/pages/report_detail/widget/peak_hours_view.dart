import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/peak_hour_entry.dart';
import 'report_empty_view.dart';

class PeakHoursView extends StatelessWidget {
  const PeakHoursView({super.key, required this.entries});

  final List<PeakHourEntry> entries;

  String _formatHour(int hour) {
    final h = hour % 24;
    final suffix = h >= 12 ? 'PM' : 'AM';
    final display = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$display:00 $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.schedule_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyPeakHoursTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Peak Hours Data',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyPeakHoursSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No orders match the selected date range.',
      );
    }

    final maxOrders = entries.fold<int>(
      1,
      (max, e) => e.orderCount > max ? e.orderCount : max,
    );
    final busiest = entries.reduce(
      (a, b) => a.orderCount >= b.orderCount ? a : b,
    );

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          final busiestFormatted = _formatHour(busiest.hour);
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule_rounded, color: colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageBusiestHour,
                              track: shared.TrackConstants.reportPageTrack,
                              params: {'hour': busiestFormatted},
                            ) ??
                            'Busiest Hour: $busiestFormatted',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        context.tr(
                              shared.LocaleKeys.reportPageOrdersRevenuePair,
                              track: shared.TrackConstants.reportPageTrack,
                              params: {
                                'count': '${busiest.orderCount}',
                                'amount': busiest.totalRevenue.toStringAsFixed(
                                  2,
                                ),
                              },
                            ) ??
                            '${busiest.orderCount} orders · ₹${busiest.totalRevenue.toStringAsFixed(2)} revenue',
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
        final ratio = entry.orderCount / maxOrders;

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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatHour(entry.hour),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageOrdersRevenueShort,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {
                            'count': '${entry.orderCount}',
                            'amount': entry.totalRevenue.toStringAsFixed(2),
                          },
                        ) ??
                        '${entry.orderCount} orders · ₹${entry.totalRevenue.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
