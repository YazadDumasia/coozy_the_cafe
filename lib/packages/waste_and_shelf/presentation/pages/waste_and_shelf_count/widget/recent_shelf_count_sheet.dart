import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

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
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        20 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (MediaQuery.sizeOf(context).width <= 600) ...[
            Row(
              children: [
                Icon(Icons.history, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.inventoryShelfRecentTitle,
                          track: shared.TrackConstants.inventoryPageTrack,
                        ) ??
                        'Recent Shelf Count Adjustments',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(height: 1),
          ],
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.65,
            ),
            child: Scrollbar(
              interactive: true,
              child: ListView.separated(
                shrinkWrap: true,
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
                  final rawName = log.inventoryName?.trim();
                  final itemName =
                      (rawName != null &&
                          rawName.isNotEmpty &&
                          rawName != 'null')
                      ? rawName
                      : (context.tr(
                              shared.LocaleKeys.commonUnknown,
                              track: shared.TrackConstants.commonTrack,
                            ) ??
                            'Unknown');
                  final rawReason = log.reason?.trim();
                  final hasReason =
                      rawReason != null &&
                      rawReason.isNotEmpty &&
                      rawReason != 'null';

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                itemName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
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
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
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
                                        shared
                                            .LocaleKeys
                                            .inventoryWasteStockChangeLine,
                                        track: shared
                                            .TrackConstants
                                            .inventoryPageTrack,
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
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (hasReason)
                              Text(
                                rawReason,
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
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
