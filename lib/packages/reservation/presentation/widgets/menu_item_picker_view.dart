import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../domain/entities/reservation_entity.dart';

class MenuItemPickerView extends StatefulWidget {
  final List<PreOrderedMenuItemEntity> selectedItems;
  final ValueChanged<List<PreOrderedMenuItemEntity>> onItemsChanged;

  const MenuItemPickerView({
    super.key,
    required this.selectedItems,
    required this.onItemsChanged,
  });

  static Future<void> showSearchDialog(
    BuildContext context, {
    required List<PreOrderedMenuItemEntity> selectedItems,
    required ValueChanged<List<PreOrderedMenuItemEntity>> onItemsChanged,
  }) async {
    final currentItemsNotifier = ValueNotifier<List<PreOrderedMenuItemEntity>>(
      List<PreOrderedMenuItemEntity>.from(selectedItems),
    );
    try {
      await showDialog(
        context: context,
        builder: (context) {
          return Dialog(
            insetPadding: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Container(
              width: 520,
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.searchMenuItemsTitle,
                                track:
                                    shared.TrackConstants.reservationPageTrack,
                              ) ??
                              'Search & Pre-order Menu Items',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child:
                        ValueListenableBuilder<List<PreOrderedMenuItemEntity>>(
                          valueListenable: currentItemsNotifier,
                          builder: (context, items, _) {
                            return MenuItemPickerView(
                              key: const ValueKey('dialog_menu_item_picker'),
                              selectedItems: items,
                              onItemsChanged: (updated) {
                                currentItemsNotifier.value = updated;
                                onItemsChanged(updated);
                              },
                            );
                          },
                        ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.commonDone,
                            track: shared.TrackConstants.commonTrack,
                          ) ??
                          'Done',
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } finally {
      currentItemsNotifier.dispose();
    }
  }

  @override
  State<MenuItemPickerView> createState() => _MenuItemPickerViewState();
}

class _MenuItemPickerViewState extends State<MenuItemPickerView> {
  final ValueNotifier<List<MenuItemWithVariations>> _allItemsNotifier =
      ValueNotifier([]);
  final ValueNotifier<List<MenuItemWithVariations>> _filteredItemsNotifier =
      ValueNotifier([]);
  final ValueNotifier<bool> _isLoadingNotifier = ValueNotifier(true);
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _listScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadMenuItems();
  }

  @override
  void dispose() {
    _allItemsNotifier.dispose();
    _filteredItemsNotifier.dispose();
    _isLoadingNotifier.dispose();
    _searchController.clear();
    _searchController.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMenuItems() async {
    try {
      final db = sl<CoozyDatabase>();
      final list = await db.menuItemsDao.getAllMenuItems() ?? [];
      if (mounted) {
        _allItemsNotifier.value = list;
        _filteredItemsNotifier.value = list;
        _isLoadingNotifier.value = false;
      }
    } catch (_) {
      if (mounted) {
        _isLoadingNotifier.value = false;
      }
    }
  }

  void _onSearch(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      _filteredItemsNotifier.value = _allItemsNotifier.value;
    } else {
      _filteredItemsNotifier.value = _allItemsNotifier.value.where((
        itemWithVar,
      ) {
        final item = itemWithVar.item;
        final name = item.name.toLowerCase();
        final desc = (item.description ?? '').toLowerCase();
        final code = (item.quantity ?? '').toLowerCase();
        final varMatch = itemWithVar.variations.any(
          (v) => (v.name ?? '').toLowerCase().contains(q),
        );
        return name.contains(q) ||
            desc.contains(q) ||
            code.contains(q) ||
            varMatch;
      }).toList();
    }
  }

  bool _isMultiVariant(MenuItemWithVariations itemWithVar) {
    final variations = itemWithVar.variations;
    if (variations.isEmpty) return false;
    if (variations.length > 1) return true;
    if (variations.any((v) => (v.name?.trim().isNotEmpty ?? false))) {
      return true;
    }
    return itemWithVar.item.isSimpleVariation == false;
  }

  String _formatPriceRange(MenuItemWithVariations itemWithVar) {
    final item = itemWithVar.item;
    final variations = itemWithVar.variations;
    if (!_isMultiVariant(itemWithVar)) {
      final p = variations.isNotEmpty
          ? (variations.first.sellingPrice ?? item.sellingPrice ?? 0.0)
          : (item.sellingPrice ?? 0.0);
      return CurrencyFormatter.format(value: p);
    }
    final prices = variations
        .map((v) => v.sellingPrice)
        .whereType<double>()
        .toList();
    if (prices.isEmpty) {
      return CurrencyFormatter.format(value: item.sellingPrice ?? 0.0);
    }
    prices.sort();
    if ((prices.last - prices.first).abs() < 0.01) {
      return CurrencyFormatter.format(value: prices.first);
    }
    return '${CurrencyFormatter.format(value: prices.first)} – ${CurrencyFormatter.format(value: prices.last)}';
  }

  List<PreOrderedMenuItemEntity> _applyQuantityDelta(
    List<PreOrderedMenuItemEntity> baseList,
    MenuItemWithVariations itemWithVar,
    MenuItemVariation? variation,
    int delta,
  ) {
    final item = itemWithVar.item;
    final currentList = List<PreOrderedMenuItemEntity>.from(baseList);
    final varId = variation?.id;
    final index = currentList.indexWhere(
      (e) => e.itemId == item.id && e.variationId == varId,
    );

    if (index >= 0) {
      final existing = currentList[index];
      final newQty = existing.quantity + delta;
      if (newQty <= 0) {
        currentList.removeAt(index);
      } else {
        currentList[index] = existing.copyWith(quantity: newQty);
      }
    } else if (delta > 0) {
      final unitLabel = [
        (variation?.quantity ?? item.quantity)?.trim() ?? '',
        (variation?.purchaseUnit ?? item.purchaseUnit)?.trim() ?? '',
      ].where((s) => s.isNotEmpty).join(' ');
      currentList.add(
        PreOrderedMenuItemEntity(
          itemId: item.id,
          itemName: item.name,
          variationId: varId,
          variationName: variation?.name,
          unitLabel: unitLabel.isEmpty ? null : unitLabel,
          quantity: 1,
          price: variation?.sellingPrice ?? item.sellingPrice ?? 0.0,
        ),
      );
    }
    return currentList;
  }

  void _handleSimpleIncrement(MenuItemWithVariations itemWithVar) {
    final singleVar = itemWithVar.variations.isNotEmpty
        ? itemWithVar.variations.first
        : null;
    final next = _applyQuantityDelta(
      widget.selectedItems,
      itemWithVar,
      singleVar,
      1,
    );
    widget.onItemsChanged(next);
  }

  void _handleSimpleDecrement(MenuItemWithVariations itemWithVar) {
    final existing = widget.selectedItems
        .where((e) => e.itemId == itemWithVar.item.id)
        .firstOrNull;
    final singleVar = itemWithVar.variations.isNotEmpty
        ? itemWithVar.variations.first
        : null;
    final targetVar = existing != null && existing.variationId == null
        ? null
        : singleVar;
    final next = _applyQuantityDelta(
      widget.selectedItems,
      itemWithVar,
      targetVar,
      -1,
    );
    widget.onItemsChanged(next);
  }

  void _handleVariationDelta(
    MenuItemWithVariations itemWithVar,
    MenuItemVariation variation,
    int delta,
  ) {
    final next = _applyQuantityDelta(
      widget.selectedItems,
      itemWithVar,
      variation,
      delta,
    );
    widget.onItemsChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isLoadingNotifier,
      builder: (context, isLoading, child) {
        if (isLoading) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final theme = Theme.of(context);
        final hintColor = theme.hintColor;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchController,
              builder: (context, searchVal, _) {
                return TextField(
                  controller: _searchController,
                  onChanged: _onSearch,
                  decoration: InputDecoration(
                    hintText:
                        context.tr(
                          shared.LocaleKeys.searchMenuItemHint,
                          track: shared.TrackConstants.reservationPageTrack,
                        ) ??
                        'Search menu items...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: searchVal.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              _onSearch('');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: ValueListenableBuilder<List<MenuItemWithVariations>>(
                  valueListenable: _filteredItemsNotifier,
                  builder: (context, filteredItems, child) {
                    if (_allItemsNotifier.value.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.restaurant_menu,
                                size: 36,
                                color: hintColor,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'No menu items available.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: hintColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (filteredItems.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.search_off,
                                size: 36,
                                color: hintColor,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'No matching menu items found.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: hintColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return Scrollbar(
                      controller: _listScrollController,
                      interactive: true,
                      child: ListView.builder(
                        controller: _listScrollController,
                        shrinkWrap: true,
                        addAutomaticKeepAlives: false,
                        addRepaintBoundaries: true,
                        itemCount: filteredItems.length,
                        itemBuilder: (context, index) {
                          final itemWithVar = filteredItems[index];
                          final item = itemWithVar.item;
                          final isMulti = _isMultiVariant(itemWithVar);
                          final qty = widget.selectedItems
                              .where((e) => e.itemId == item.id)
                              .fold(0, (sum, e) => sum + e.quantity);

                          if (isMulti) {
                            return Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: qty > 0
                                    ? theme.colorScheme.primaryContainer
                                          .withValues(alpha: 0.16)
                                    : theme.colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: qty > 0
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.outlineVariant
                                            .withValues(alpha: 0.6),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                            const SizedBox(height: 2),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 2,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  _formatPriceRange(
                                                    itemWithVar,
                                                  ),
                                                  style: theme
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        fontFeatures: const [
                                                          FontFeature.tabularFigures(),
                                                        ],
                                                      ),
                                                ),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 1,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: theme
                                                        .colorScheme
                                                        .secondaryContainer,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    context.tr(
                                                          shared
                                                              .LocaleKeys
                                                              .reservationVariantsCountBadge,
                                                          track: shared
                                                              .TrackConstants
                                                              .reservationPageTrack,
                                                          params: {
                                                            'count':
                                                                '${itemWithVar.variations.length}',
                                                          },
                                                        ) ??
                                                        '${itemWithVar.variations.length} variants',
                                                    style: theme
                                                        .textTheme
                                                        .labelSmall
                                                        ?.copyWith(
                                                          color: theme
                                                              .colorScheme
                                                              .onSecondaryContainer,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (qty > 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme
                                                .colorScheme
                                                .primaryContainer,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            'x $qty',
                                            style: theme.textTheme.labelMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: theme
                                                      .colorScheme
                                                      .onPrimaryContainer,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Divider(height: 1),
                                  const SizedBox(height: 6),
                                  for (final v in itemWithVar.variations) ...[
                                    Builder(
                                      builder: (context) {
                                        final vName =
                                            (v.name?.trim().isNotEmpty ?? false)
                                            ? v.name!.trim()
                                            : (context.tr(
                                                    shared
                                                        .LocaleKeys
                                                        .menuItemPageStandardPortion,
                                                    track: shared
                                                        .TrackConstants
                                                        .menuItemPageTrack,
                                                  ) ??
                                                  'Standard Portion');
                                        final portionLabel = [
                                          v.quantity?.trim() ?? '',
                                          v.purchaseUnit?.trim() ?? '',
                                        ].where((s) => s.isNotEmpty).join(' ');
                                        final price =
                                            v.sellingPrice ??
                                            item.sellingPrice ??
                                            0.0;
                                        final vQty =
                                            widget.selectedItems
                                                .where(
                                                  (e) =>
                                                      e.itemId == item.id &&
                                                      e.variationId == v.id,
                                                )
                                                .firstOrNull
                                                ?.quantity ??
                                            0;

                                        return Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 2,
                                          ),
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            onTap: () => _handleVariationDelta(
                                              itemWithVar,
                                              v,
                                              1,
                                            ),
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 4,
                                                  ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Wrap(
                                                      spacing: 6,
                                                      runSpacing: 2,
                                                      crossAxisAlignment:
                                                          WrapCrossAlignment
                                                              .center,
                                                      children: [
                                                        Text(
                                                          vName,
                                                          style: theme
                                                              .textTheme
                                                              .bodySmall
                                                              ?.copyWith(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                        ),
                                                        Text(
                                                          CurrencyFormatter.format(
                                                            value: price,
                                                          ),
                                                          style: theme
                                                              .textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                                color: theme
                                                                    .colorScheme
                                                                    .primary,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                fontFeatures:
                                                                    const [
                                                                      FontFeature.tabularFigures(),
                                                                    ],
                                                              ),
                                                        ),
                                                        if (portionLabel
                                                            .isNotEmpty)
                                                          Text(
                                                            '· $portionLabel',
                                                            style: theme
                                                                .textTheme
                                                                .labelSmall
                                                                ?.copyWith(
                                                                  color: theme
                                                                      .colorScheme
                                                                      .onSurfaceVariant,
                                                                ),
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      if (vQty > 0) ...[
                                                        IconButton(
                                                          icon: const Icon(
                                                            Icons
                                                                .remove_circle_outline,
                                                            size: 18,
                                                          ),
                                                          color: theme
                                                              .colorScheme
                                                              .error,
                                                          onPressed: () =>
                                                              _handleVariationDelta(
                                                                itemWithVar,
                                                                v,
                                                                -1,
                                                              ),
                                                          padding:
                                                              EdgeInsets.zero,
                                                          constraints:
                                                              const BoxConstraints(
                                                                minWidth: 28,
                                                                minHeight: 28,
                                                              ),
                                                        ),
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 6,
                                                              ),
                                                          child: Text(
                                                            '$vQty',
                                                            style: theme
                                                                .textTheme
                                                                .labelLarge
                                                                ?.copyWith(
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontFeatures:
                                                                      const [
                                                                        FontFeature.tabularFigures(),
                                                                      ],
                                                                ),
                                                          ),
                                                        ),
                                                      ],
                                                      IconButton(
                                                        icon: const Icon(
                                                          Icons
                                                              .add_circle_outline,
                                                          size: 18,
                                                        ),
                                                        color: theme
                                                            .colorScheme
                                                            .primary,
                                                        onPressed: () =>
                                                            _handleVariationDelta(
                                                              itemWithVar,
                                                              v,
                                                              1,
                                                            ),
                                                        padding:
                                                            EdgeInsets.zero,
                                                        constraints:
                                                            const BoxConstraints(
                                                              minWidth: 28,
                                                              minHeight: 28,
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
                                  ],
                                ],
                              ),
                            );
                          }

                          final singleVar = itemWithVar.variations.isNotEmpty
                              ? itemWithVar.variations.first
                              : null;
                          final simpleUnitLabel = [
                            (singleVar?.quantity ?? item.quantity)?.trim() ??
                                '',
                            (singleVar?.purchaseUnit ?? item.purchaseUnit)
                                    ?.trim() ??
                                '',
                          ].where((s) => s.isNotEmpty).join(' ');

                          return ListTile(
                            dense: true,
                            onTap: () => _handleSimpleIncrement(itemWithVar),
                            title: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Wrap(
                              spacing: 6,
                              runSpacing: 2,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  _formatPriceRange(itemWithVar),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                if (simpleUnitLabel.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme
                                          .colorScheme
                                          .surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      simpleUnitLabel,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (qty > 0) ...[
                                  IconButton(
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        _handleSimpleDecrement(itemWithVar),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Text(
                                      '$qty',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                                IconButton(
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      _handleSimpleIncrement(itemWithVar),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
            if (widget.selectedItems.isNotEmpty) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Items: ${widget.selectedItems.fold(0, (sum, i) => sum + i.quantity)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Pre-order Total: ${CurrencyFormatter.format(value: widget.selectedItems.fold(0.0, (sum, i) => sum + (i.price * i.quantity)))}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
