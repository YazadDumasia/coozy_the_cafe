import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart'
    show MenuItemVariation;
import 'package:coozy_the_cafe/packages/database/src/database_dao/menu_items_dao.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

class MenuItemPickerTile extends StatelessWidget {
  final MenuItemWithVariations itemWithVariations;
  final int quantityInCart;
  final int Function(int? variationId)? getVariationQuantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  final ValueChanged<MenuItemVariation>? onAddVariation;
  final ValueChanged<MenuItemVariation>? onRemoveVariation;

  const MenuItemPickerTile({
    super.key,
    required this.itemWithVariations,
    required this.quantityInCart,
    this.getVariationQuantity,
    required this.onAdd,
    required this.onRemove,
    this.onAddVariation,
    this.onRemoveVariation,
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

    final item = itemWithVariations.item;
    final variations = itemWithVariations.variations;
    final hasMultipleOrNamed =
        variations.length > 1 ||
        variations.any((v) => (v.name?.trim().isNotEmpty ?? false));
    final isSimple = hasMultipleOrNamed
        ? false
        : (item.isSimpleVariation ?? true);
    final isMultiVariation = !isSimple && variations.isNotEmpty;

    final String priceDisplay;
    if (isMultiVariation) {
      final availPrices = variations
          .where((v) => v.isTodayAvailable != false)
          .map((v) => v.sellingPrice)
          .whereType<double>()
          .toList();
      final pricesToUse = availPrices.isNotEmpty
          ? availPrices
          : variations.map((v) => v.sellingPrice).whereType<double>().toList();
      if (pricesToUse.isEmpty) {
        priceDisplay = core.CurrencyFormatter.format(
          value: item.sellingPrice ?? 0.0,
        );
      } else {
        pricesToUse.sort();
        final minPrice = pricesToUse.first;
        final maxPrice = pricesToUse.last;
        priceDisplay = (maxPrice - minPrice).abs() < 0.01
            ? core.CurrencyFormatter.format(value: minPrice)
            : '${core.CurrencyFormatter.format(value: minPrice)} – ${core.CurrencyFormatter.format(value: maxPrice)}';
      }
    } else {
      final basePrice = variations.isNotEmpty
          ? (variations.first.sellingPrice ?? item.sellingPrice ?? 0.0)
          : (item.sellingPrice ?? 0.0);
      priceDisplay = core.CurrencyFormatter.format(value: basePrice);
    }

    final isSelected = quantityInCart > 0;
    final soldOutVarCount = isSimple
        ? 0
        : variations.where((v) => v.isTodayAvailable == false).length;
    final isSoldOut =
        (item.isTodayAvailable == false) ||
        (!isSimple &&
            variations.isNotEmpty &&
            soldOutVarCount == variations.length);
    final hasPartialSoldOut = !isSoldOut && !isSimple && soldOutVarCount > 0;

    final simpleUnitLabel = !isMultiVariation
        ? [
            (variations.isNotEmpty ? variations.first.quantity : item.quantity)
                    ?.trim() ??
                '',
            (variations.isNotEmpty
                        ? variations.first.purchaseUnit
                        : item.purchaseUnit)
                    ?.trim() ??
                '',
          ].where((s) => s.isNotEmpty).join(' ')
        : '';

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
      child: isMultiVariation
          ? _buildMultiVariationCard(
              context,
              theme: theme,
              cardPadding: cardPadding,
              priceDisplay: priceDisplay,
              isSoldOut: isSoldOut,
              hasPartialSoldOut: hasPartialSoldOut,
              soldOutVarCount: soldOutVarCount,
            )
          : _buildSimpleItemCard(
              context,
              theme: theme,
              cardPadding: cardPadding,
              priceDisplay: priceDisplay,
              simpleUnitLabel: simpleUnitLabel,
              isSoldOut: isSoldOut,
            ),
    );
  }

  void _showSoldOutWarning(BuildContext context, String label) {
    shared.SnackBarUtils.showWarning(
      context,
      message:
          context.tr(
            shared.LocaleKeys.soldOutBoardWaiterBlockedMsg,
            track: shared.TrackConstants.soldOutBoardPageTrack,
            params: {'name': label},
          ) ??
          '$label is currently Sold Out today',
    );
  }

  Widget _buildSimpleItemCard(
    BuildContext context, {
    required ThemeData theme,
    required EdgeInsets cardPadding,
    required String priceDisplay,
    required String simpleUnitLabel,
    required bool isSoldOut,
  }) {
    final item = itemWithVariations.item;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: isSoldOut ? () => _showSoldOutWarning(context, item.name) : onAdd,
      onLongPress: quantityInCart > 0 ? onRemove : null,
      child: Padding(
        padding: cardPadding,
        child: Row(
          children: [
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
                      decoration: isSoldOut ? TextDecoration.lineThrough : null,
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
                      if (simpleUnitLabel.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            simpleUnitLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      if (isSoldOut) _buildSoldOutBadge(context, theme),
                    ],
                  ),
                ],
              ),
            ),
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
                  _buildCountPill(theme, quantityInCart),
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
    );
  }

  Widget _buildMultiVariationCard(
    BuildContext context, {
    required ThemeData theme,
    required EdgeInsets cardPadding,
    required String priceDisplay,
    required bool isSoldOut,
    required bool hasPartialSoldOut,
    required int soldOutVarCount,
  }) {
    final item = itemWithVariations.item;
    final variations = itemWithVariations.variations;
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        cardPadding.left,
        cardPadding.top,
        cardPadding.right,
        10.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.onSurface,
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
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            context.tr(
                                  shared.LocaleKeys.variantsCountBadge,
                                  track: shared.TrackConstants.tablePageTrack,
                                  params: {'count': '${variations.length}'},
                                ) ??
                                '${variations.length} variants',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSecondaryContainer,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (isSoldOut)
                          _buildSoldOutBadge(context, theme)
                        else if (hasPartialSoldOut)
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
                                      'soldOut': '$soldOutVarCount',
                                      'total': '${variations.length}',
                                    },
                                  ) ??
                                  '$soldOutVarCount/${variations.length} sold out',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onTertiaryContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (quantityInCart > 0)
                _buildCountPill(theme, quantityInCart)
              else if (!isSoldOut)
                Text(
                  'x 0',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                )
              else
                Icon(
                  Icons.block,
                  size: 20,
                  color: colorScheme.error.withValues(alpha: 0.7),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(
            height: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < variations.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _InlineVariationRow(
              variation: variations[i],
              fallbackItemPrice: item.sellingPrice ?? 0.0,
              parentSoldOut: isSoldOut,
              quantityInCart: getVariationQuantity?.call(variations[i].id) ?? 0,
              onAdd: () {
                final v = variations[i];
                final vSoldOut = isSoldOut || (v.isTodayAvailable == false);
                if (vSoldOut) {
                  final vLabel = (v.name?.trim().isNotEmpty ?? false)
                      ? '${v.name!.trim()} (${item.name})'
                      : item.name;
                  _showSoldOutWarning(context, vLabel);
                  return;
                }
                onAddVariation?.call(v);
              },
              onRemove: () => onRemoveVariation?.call(variations[i]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSoldOutBadge(BuildContext context, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        context.tr(
              shared.LocaleKeys.soldOutBoardSoldOutBadge,
              track: shared.TrackConstants.soldOutBoardPageTrack,
            ) ??
            'Sold Out',
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
    );
  }

  Widget _buildCountPill(ThemeData theme, int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'x $count',
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.onPrimaryContainer,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _InlineVariationRow extends StatelessWidget {
  final MenuItemVariation variation;
  final double fallbackItemPrice;
  final bool parentSoldOut;
  final int quantityInCart;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _InlineVariationRow({
    required this.variation,
    required this.fallbackItemPrice,
    required this.parentSoldOut,
    required this.quantityInCart,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSoldOut = parentSoldOut || (variation.isTodayAvailable == false);
    final price = variation.sellingPrice ?? fallbackItemPrice;
    final formattedPrice = core.CurrencyFormatter.format(value: price);
    final vName = (variation.name?.trim().isNotEmpty ?? false)
        ? variation.name!.trim()
        : (context.tr(
                shared.LocaleKeys.menuItemPageStandardPortion,
                track: shared.TrackConstants.menuItemPageTrack,
              ) ??
              'Standard Portion');
    final portionLabel = [
      variation.quantity?.trim() ?? '',
      variation.purchaseUnit?.trim() ?? '',
    ].where((s) => s.isNotEmpty).join(' ');

    return Material(
      color: isSoldOut
          ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.4)
          : (quantityInCart > 0
                ? colorScheme.primaryContainer.withValues(alpha: 0.24)
                : colorScheme.surfaceContainerLow),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSoldOut
              ? colorScheme.error.withValues(alpha: 0.35)
              : (quantityInCart > 0
                    ? colorScheme.primary.withValues(alpha: 0.85)
                    : colorScheme.outlineVariant.withValues(alpha: 0.65)),
          width: quantityInCart > 0 ? 1.2 : 0.9,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onAdd,
        onLongPress: quantityInCart > 0 ? onRemove : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          vName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            decoration: isSoldOut
                                ? TextDecoration.lineThrough
                                : null,
                            color: isSoldOut
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.onSurface,
                          ),
                        ),
                        if (isSoldOut)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(4),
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
                                color: colorScheme.onErrorContainer,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          formattedPrice,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isSoldOut
                                ? colorScheme.onSurfaceVariant
                                : colorScheme.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (portionLabel.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              portionLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (quantityInCart > 0) ...[
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  color: colorScheme.error,
                  iconSize: 21,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  onPressed: onRemove,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'x $quantityInCart',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimaryContainer,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (!isSoldOut)
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    color: colorScheme.primary,
                    iconSize: 21,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: onAdd,
                  ),
              ] else if (!isSoldOut) ...[
                FilledButton.tonalIcon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add, size: 15),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.menuItemPageAddEditMenuItemAdd,
                          track: shared.TrackConstants.menuItemPageTrack,
                        ) ??
                        'Add',
                  ),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                ),
              ] else
                Icon(
                  Icons.block,
                  size: 18,
                  color: colorScheme.error.withValues(alpha: 0.7),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
