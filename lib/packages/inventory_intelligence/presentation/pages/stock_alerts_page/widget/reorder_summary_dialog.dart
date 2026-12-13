import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/inventory_intelligence/domain/entities/auto_reorder_suggestion.dart';

class ReorderSummaryDialog extends StatelessWidget {
  final List<AutoReorderSuggestion> suggestions;
  final VoidCallback onConfirmReorder;

  const ReorderSummaryDialog({
    super.key,
    required this.suggestions,
    required this.onConfirmReorder,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final showCompactHeader = MediaQuery.sizeOf(context).width <= 650;
    final qtyFmt = NumberFormat('#,##0.##');
    final bottomPadding = 20.0 + MediaQuery.viewPaddingOf(context).bottom;

    final totalEstimatedCost = suggestions.fold<double>(
      0.0,
      (sum, item) => sum + item.estimatedTotalCost,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        showCompactHeader ? 8 : 20,
        24,
        bottomPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.shopping_cart_checkout_rounded,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showCompactHeader)
                      Text(
                        context.tr(
                              shared.LocaleKeys.stockAlertsReorderDialogTitle,
                              track: shared.TrackConstants.stockAlertsPageTrack,
                            ) ??
                            '1-Click Auto-Reorder',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    Text(
                      context.tr(
                            shared.LocaleKeys.stockAlertsReorderDialogSubtitle,
                            track: shared.TrackConstants.stockAlertsPageTrack,
                          ) ??
                          'Creates draft purchase order entries in purchase inventory',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),

          // Suggestion List bounded so it works safely inside showResponsiveModal
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.45,
            ),
            child: Scrollbar(
              interactive: true,
              child: ListView.separated(
                shrinkWrap: true,
                addAutomaticKeepAlives: false,
                addRepaintBoundaries: true,
                itemCount: suggestions.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = suggestions[index];
                  final rawUnit = item.purchaseUnit?.trim();
                  final unitText =
                      rawUnit != null &&
                          rawUnit.isNotEmpty &&
                          rawUnit != 'null'
                      ? rawUnit
                      : '';
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.inventoryName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                context.tr(
                                      shared
                                          .LocaleKeys
                                          .stockAlertsReorderDialogItemStats,
                                      track: shared
                                          .TrackConstants
                                          .stockAlertsPageTrack,
                                      params: {
                                        'current': qtyFmt.format(
                                          item.currentStock,
                                        ),
                                        'min': qtyFmt.format(item.minThreshold),
                                      },
                                    ) ??
                                    'Current: ${qtyFmt.format(item.currentStock)} | Min: ${qtyFmt.format(item.minThreshold)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '+${qtyFmt.format(item.suggestedReorderQty)} $unitText'
                                .trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: Text(
                            CurrencyFormatter.format(
                              value: item.estimatedTotalCost,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 8),

          // Total Cost Summary
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.tr(
                        shared.LocaleKeys.stockAlertsReorderDialogTotalLabel,
                        track: shared.TrackConstants.stockAlertsPageTrack,
                        params: {'count': '${suggestions.length}'},
                      ) ??
                      'Total Est. Cost (${suggestions.length} items):',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                CurrencyFormatter.format(value: totalEstimatedCost),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Action buttons
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.commonCancel,
                          track: shared.TrackConstants.commonTrack,
                        ) ??
                        'Cancel',
                  ),
                ),
                FilledButton.icon(
                  onPressed: () {
                    onConfirmReorder();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 18,
                  ),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.stockAlertsReorderConfirmBtn,
                          track: shared.TrackConstants.stockAlertsPageTrack,
                        ) ??
                        'Confirm & Create Purchases',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
