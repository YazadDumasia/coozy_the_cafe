import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/src/database_dao/menu_items_dao.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

class MenuItemPickerTile extends StatelessWidget {
  final MenuItemWithVariations itemWithVariations;
  final int quantityInCart;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const MenuItemPickerTile({
    super.key,
    required this.itemWithVariations,
    required this.quantityInCart,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    const EdgeInsets cardMargin = EdgeInsets.symmetric(
      horizontal: 4.0,
      vertical: 4.0,
    );
    const EdgeInsets cardPadding = EdgeInsets.symmetric(
      horizontal: 14.0,
      vertical: 12.0,
    );
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final item = itemWithVariations.item;
    final variations = itemWithVariations.variations;
    final isMultiVariation = variations.isNotEmpty;

    final basePrice = isMultiVariation
        ? (variations.first.sellingPrice ?? 0.0)
        : (item.sellingPrice ?? 0.0);
    final formattedPrice = core.CurrencyFormatter.format(value: basePrice);
    final priceDisplay = isMultiVariation ? '$formattedPrice+' : formattedPrice;

    final isSelected = quantityInCart > 0;
    final isSimple = item.isSimpleVariation == true || variations.isEmpty;
    final soldOutVarCount = isSimple
        ? 0
        : variations.where((v) => v.isTodayAvailable == false).length;
    final isSoldOut =
        (item.isTodayAvailable == false) ||
        (!isSimple && soldOutVarCount == variations.length);
    final hasPartialSoldOut = !isSoldOut && !isSimple && soldOutVarCount > 0;

    final cardBorderColor = isSoldOut
        ? theme.colorScheme.error.withValues(alpha: 0.45)
        : (isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant);

    return Card(
      elevation: isSoldOut ? 0 : (isSelected ? 2 : 1),
      margin: cardMargin,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: cardBorderColor, width: isSelected ? 1.5 : 1.0),
      ),
      color: isSoldOut
          ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
          : theme.colorScheme.surface,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: isSoldOut
            ? () {
                shared.SnackBarUtils.showWarning(
                  context,
                  message:
                      context.tr(
                        shared.LocaleKeys.soldOutBoardWaiterBlockedMsg,
                        track: shared.TrackConstants.soldOutBoardPageTrack,
                        params: {'name': item.name},
                      ) ??
                      '${item.name} is currently Sold Out today',
                );
              }
            : onAdd,
        onLongPress: quantityInCart > 0 ? onRemove : null,
        child: Padding(
          padding: cardPadding,
          child: Row(
            children: [
              // Left: Name & Price
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration: isSoldOut
                            ? TextDecoration.lineThrough
                            : null,
                        color: isSoldOut
                            ? theme.colorScheme.onSurfaceVariant
                            : theme.colorScheme.onSurface,
                      ),
                    ).inExpandedRow(),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          priceDisplay,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (isSoldOut)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              context.tr(
                                    shared.LocaleKeys.soldOutBoardSoldOutBadge,
                                    track: shared
                                        .TrackConstants
                                        .soldOutBoardPageTrack,
                                  ) ??
                                  'Sold Out',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                          )
                        else if (hasPartialSoldOut)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.tertiaryContainer,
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
                                      'soldOut': '$soldOutVarCount',
                                      'total': '${variations.length}',
                                    },
                                  ) ??
                                  '$soldOutVarCount/${variations.length} sold out',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onTertiaryContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              // Right: Quantity Controls (x 0 or - [1] +)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (quantityInCart > 0) ...[
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      color: theme.colorScheme.error,
                      iconSize: 24,
                      visualDensity: VisualDensity.compact,
                      onPressed: onRemove,
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'x $quantityInCart',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onPrimaryContainer,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    if (!isSoldOut)
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        color: theme.colorScheme.primary,
                        iconSize: 24,
                        visualDensity: VisualDensity.compact,
                        onPressed: onAdd,
                      ),
                  ] else ...[
                    if (!isSoldOut)
                      Text(
                        'x 0',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      )
                    else
                      Icon(
                        Icons.block,
                        size: 20,
                        color: theme.colorScheme.error.withValues(alpha: 0.7),
                      ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
