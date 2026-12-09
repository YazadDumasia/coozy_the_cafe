import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';
import 'package:coozy_the_cafe/packages/inventory/domain/entities/stock_adjustment.dart';

import '../waste_and_shelf_count_actions.dart';
import 'waste_shelf_count_empty_view.dart';

class RecentShelfCountSheet extends StatelessWidget {
  final List<StockAdjustment> logs;
  final List<InventoryItem> items;

  const RecentShelfCountSheet({
    super.key,
    required this.logs,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (logs.isEmpty) {
      return WasteShelfCountEmptyView(
        icon: Icons.fact_check_outlined,
        title:
            context.tr(
              shared.LocaleKeys.inventoryShelfRecentEmptyTitle,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'No Shelf Counts Recorded Yet',
        subtitle:
            context.tr(
              shared.LocaleKeys.inventoryShelfRecentEmptySubtitle,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Physical shelf counts that adjust stock will appear here with their shift notes.',
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: true,
        itemCount: logs.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final log = logs[index];
          final isAdd = log.adjustmentType == 'add';
          final prevStr = WasteAndShelfCountActions.formatQty(
            log.previousStock ?? 0,
          );
          final nextStr = WasteAndShelfCountActions.formatQty(
            log.newStock ?? 0,
          );
          final deltaStr = WasteAndShelfCountActions.formatQty(
            log.adjustedQty ?? 0,
          );
          final unit = WasteAndShelfCountActions.resolveItemUnit(
            items,
            log.inventoryId,
          );
          final dateStr = WasteAndShelfCountActions.formatDateTime(
            log.createdDate,
          );

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      log.inventoryName ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ).inExpandedRow(),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (isAdd
                                    ? scheme.tertiaryContainer
                                    : scheme.errorContainer)
                                .withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${isAdd ? '+' : '-'}$deltaStr $unit'.trim(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isAdd
                              ? scheme.onTertiaryContainer
                              : scheme.onErrorContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      (context.tr(
                                shared.LocaleKeys.inventoryWasteStockChangeLine,
                                track: shared.TrackConstants.inventoryPageTrack,
                                params: {
                                  'prev': prevStr,
                                  'next': nextStr,
                                  'unit': unit,
                                },
                              ) ??
                              '$prevStr -> $nextStr $unit')
                          .trim(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if ((log.reason ?? '').isNotEmpty)
                      Text(
                        log.reason!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    if (dateStr.isNotEmpty)
                      Text(
                        dateStr,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
