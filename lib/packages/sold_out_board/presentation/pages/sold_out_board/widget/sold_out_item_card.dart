import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

import '../../../../domain/entities/sold_out_board_models.dart';

class SoldOutItemCard extends StatelessWidget {
  final SoldOutMenuItemEntity item;
  final bool isBusy;
  final ValueChanged<bool> onToggleItemAvailability;
  final void Function(SoldOutVariationEntity variation, bool makeAvailable)
  onToggleVariationAvailability;

  const SoldOutItemCard({
    super.key,
    required this.item,
    required this.isBusy,
    required this.onToggleItemAvailability,
    required this.onToggleVariationAvailability,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSoldOut = item.isSoldOut;
    final hasPartial = item.hasPartialSoldOut;

    final borderColor = isSoldOut
        ? colorScheme.error.withValues(alpha: 0.7)
        : (hasPartial
              ? colorScheme.tertiary.withValues(alpha: 0.7)
              : colorScheme.outlineVariant);

    final statusLabel = isSoldOut
        ? (context.tr(
                shared.LocaleKeys.soldOutBoardSoldOutBadge,
                track: shared.TrackConstants.soldOutBoardPageTrack,
              ) ??
              'Sold Out')
        : (context.tr(
                shared.LocaleKeys.soldOutBoardAvailableBadge,
                track: shared.TrackConstants.soldOutBoardPageTrack,
              ) ??
              'Available');

    return Card(
      elevation: isSoldOut ? 0 : 1,
      color: isSoldOut
          ? colorScheme.errorContainer.withValues(alpha: 0.22)
          : colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor, width: isSoldOut ? 1.5 : 1.0),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isBusy ? null : () => onToggleItemAvailability(isSoldOut),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                decoration: isSoldOut
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: isSoldOut
                                    ? colorScheme.onSurfaceVariant
                                    : colorScheme.onSurface,
                              ),
                            ).inExpandedRow(),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (item.categoryName.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.categoryName,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            Text(
                              core.CurrencyFormatter.format(
                                value: item.sellingPrice,
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.primary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isSoldOut
                                    ? colorScheme.errorContainer
                                    : colorScheme.primaryContainer.withValues(
                                        alpha: 0.65,
                                      ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                statusLabel,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isSoldOut
                                      ? colorScheme.onErrorContainer
                                      : colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                            if (hasPartial)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.tertiaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .soldOutBoardPartialVariationsLabel,
                                        track: shared
                                            .TrackConstants
                                            .soldOutBoardPageTrack,
                                        params: {
                                          'soldOut':
                                              '${item.soldOutVariationCount}',
                                          'total': '${item.variations.length}',
                                        },
                                      ) ??
                                      '${item.soldOutVariationCount}/${item.variations.length} sold out',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onTertiaryContainer,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Quick Sold Out switch: ON (highlighted error color) means Sold Out!
                  // Or keep crystal-clear dual-label column with Switch:
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch.adaptive(
                        value: isSoldOut,
                        activeTrackColor: colorScheme.error,
                        activeThumbColor: colorScheme.onError,
                        onChanged: isBusy
                            ? null
                            : (markedSoldOut) =>
                                  onToggleItemAvailability(!markedSoldOut),
                      ),
                      Text(
                        context.tr(
                              shared.LocaleKeys.soldOutBoardSoldOutBadge,
                              track:
                                  shared.TrackConstants.soldOutBoardPageTrack,
                            ) ??
                            'Sold Out',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isSoldOut
                              ? colorScheme.error
                              : colorScheme.onSurfaceVariant,
                          fontWeight: isSoldOut
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              if (item.hasMultipleVariations) ...[
                const SizedBox(height: 10),
                Divider(
                  height: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(
                        shared.LocaleKeys.soldOutBoardVariationsSection,
                        track: shared.TrackConstants.soldOutBoardPageTrack,
                      ) ??
                      'Variations',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: item.variations.map((v) {
                    final vSoldOut = v.isSoldOut || !item.isTodayAvailable;
                    return FilterChip(
                      selected: vSoldOut,
                      showCheckmark: false,
                      selectedColor: colorScheme.errorContainer,
                      avatar: Icon(
                        vSoldOut ? Icons.block : Icons.check_circle_outline,
                        size: 16,
                        color: vSoldOut
                            ? colorScheme.error
                            : colorScheme.primary,
                      ),
                      label: Text(
                        '${v.name} (${core.CurrencyFormatter.format(value: v.sellingPrice)})',
                        style: theme.textTheme.labelMedium?.copyWith(
                          decoration: vSoldOut
                              ? TextDecoration.lineThrough
                              : null,
                          color: vSoldOut
                              ? colorScheme.onErrorContainer
                              : colorScheme.onSurface,
                        ),
                      ),
                      onSelected: isBusy
                          ? null
                          : (markSoldOut) =>
                                onToggleVariationAvailability(v, !markSoldOut),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
