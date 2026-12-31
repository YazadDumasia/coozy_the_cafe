import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item.dart';
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item_variation.dart';

import '../../../../../shared/coozy_shared.dart' as shared;
import '../../../../domain/entities/combo_item.dart';
import '../../../../domain/usecases/combo_usecases.dart';

import 'package:coozy_the_cafe/packages/menu_item/presentation/widgets/menu_item_duration_formatter.dart';

class MenuItemSearchSelector extends StatefulWidget {
  final SearchMenuItemsForComboUseCase searchUseCase;
  final GetMenuItemsCountForComboUseCase countUseCase;
  final List<ComboItem> selectedItems;
  final Function(MenuItem item, MenuItemVariation? variation) onItemSelected;
  final void Function(MenuItem item, MenuItemVariation? variation)?
  onItemDecremented;

  const MenuItemSearchSelector({
    super.key,
    required this.searchUseCase,
    required this.countUseCase,
    this.selectedItems = const [],
    required this.onItemSelected,
    this.onItemDecremented,
  });

  @override
  State<MenuItemSearchSelector> createState() => _MenuItemSearchSelectorState();
}

class _MenuItemSearchSelectorState extends State<MenuItemSearchSelector> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounceTimer;

  final ValueNotifier<List<MenuItem>> _itemsNotifier =
      ValueNotifier<List<MenuItem>>([]);
  final ValueNotifier<bool> _isLoadingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<int> _currentPageNotifier = ValueNotifier<int>(1);
  final ValueNotifier<int> _totalCountNotifier = ValueNotifier<int>(0);
  final int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _fetchMenuItems();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    _itemsNotifier.dispose();
    _isLoadingNotifier.dispose();
    _currentPageNotifier.dispose();
    _totalCountNotifier.dispose();
    super.dispose();
  }

  Future<void> _fetchMenuItems() async {
    final query = _searchController.text.trim();
    final page = _currentPageNotifier.value;
    final offset = (page - 1) * _pageSize;

    PlatformUtils.debugLog(
      MenuItemSearchSelector,
      '_fetchMenuItems: query="$query", page=$page, pageSize=$_pageSize, offset=$offset',
    );

    _isLoadingNotifier.value = true;

    final countRes = await widget.countUseCase(searchQuery: query);
    countRes.fold(
      (failure) {
        PlatformUtils.debugLog(
          MenuItemSearchSelector,
          '_fetchMenuItems: count error: ${failure.message}',
        );
        _totalCountNotifier.value = 0;
      },
      (count) {
        PlatformUtils.debugLog(
          MenuItemSearchSelector,
          '_fetchMenuItems: total items count=$count',
        );
        _totalCountNotifier.value = count;
      },
    );

    final res = await widget.searchUseCase(
      searchQuery: query,
      limit: _pageSize,
      offset: offset,
    );

    if (mounted) {
      res.fold(
        (failure) {
          PlatformUtils.debugLog(
            MenuItemSearchSelector,
            '_fetchMenuItems: search error: ${failure.message}',
          );
          _itemsNotifier.value = [];
          _isLoadingNotifier.value = false;
        },
        (items) {
          PlatformUtils.debugLog(
            MenuItemSearchSelector,
            '_fetchMenuItems: retrieved ${items.length} items successfully',
          );
          _itemsNotifier.value = items;
          _isLoadingNotifier.value = false;
        },
      );
    }
  }

  void _onSearchChanged(String val) {
    PlatformUtils.debugLog(
      MenuItemSearchSelector,
      '_onSearchChanged: typed "$val", scheduling 300ms debounce',
    );
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _currentPageNotifier.value = 1;
      _fetchMenuItems();
    });
  }

  int _totalPages(int totalCount) => (totalCount / _pageSize).ceil();

  bool _isMultiVariant(MenuItem item) {
    final variations = item.variations;
    if (variations.isEmpty) return false;
    if (variations.length > 1) return true;
    if (variations.any((v) => (v.name?.trim().isNotEmpty ?? false))) {
      return true;
    }
    return item.isSimpleVariation == false;
  }

  String _formatPriceRange(MenuItem item) {
    final variations = item.variations;
    if (!_isMultiVariant(item)) {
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

  int _getTotalItemSelectedQty(int? menuItemId) {
    if (menuItemId == null) return 0;
    return widget.selectedItems
        .where((e) => e.menuItemId == menuItemId)
        .fold(0, (sum, e) => sum + e.quantity);
  }

  int _getVariationSelectedQty(int? menuItemId, int? variationId) {
    if (menuItemId == null) return 0;
    return widget.selectedItems
        .where(
          (e) => e.menuItemId == menuItemId && e.variationId == variationId,
        )
        .fold(0, (sum, e) => sum + e.quantity);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, searchVal, _) {
              return TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                textInputAction: TextInputAction.search,
                autocorrect: false,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText:
                      context.tr(
                        shared.LocaleKeys.comboFormDialogSearchMenuHint,
                        track: shared.TrackConstants.comboPageTrack,
                      ) ??
                      'Search menu items by name...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: searchVal.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  isDense: true,
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ValueListenableBuilder<bool>(
              valueListenable: _isLoadingNotifier,
              builder: (context, isLoading, _) {
                if (isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                return ValueListenableBuilder<List<MenuItem>>(
                  valueListenable: _itemsNotifier,
                  builder: (context, items, _) {
                    if (items.isEmpty) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.max,
                        children: [
                          Icon(
                            shared.MenuSearchIcons.fillOrderAddBtn,
                            color: Theme.of(context).colorScheme.primary,
                            size: 90,
                          ),
                          Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .comboFormDialogSearchMenuEmpty,
                                  track: shared.TrackConstants.comboPageTrack,
                                ) ??
                                'No menu items found.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ).inExpandedRow(
                            crossAxisAlignment: .center,
                            mainAxisAlignment: .center,
                          ),
                        ],
                      );
                    }

                    return Scrollbar(
                      controller: _scrollController,
                      interactive: true,
                      child: ListView.separated(
                        controller: _scrollController,
                        itemCount: items.length,
                        addRepaintBoundaries: true,
                        addAutomaticKeepAlives: false,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          if (_isMultiVariant(item)) {
                            return _buildMultiVariationCard(
                              context,
                              item,
                              theme,
                              colorScheme,
                            );
                          }
                          return _buildSimpleItemTile(
                            context,
                            item,
                            theme,
                            colorScheme,
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<int>(
            valueListenable: _totalCountNotifier,
            builder: (context, totalCount, _) {
              final totalPages = _totalPages(totalCount);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.tr(
                          shared.LocaleKeys.comboFormDialogSearchTotalCount,
                          track: shared.TrackConstants.comboPageTrack,
                          params: {'count': totalCount.toString()},
                        ) ??
                        'Total: $totalCount items',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: _currentPageNotifier,
                    builder: (context, currentPage, _) {
                      return Row(
                        children: [
                          IconButton(
                            iconSize: 20,
                            icon: const Icon(Icons.chevron_left_rounded),
                            onPressed: currentPage > 1
                                ? () {
                                    _currentPageNotifier.value =
                                        currentPage - 1;
                                    _fetchMenuItems();
                                  }
                                : null,
                          ),
                          Text(
                            '$currentPage / ${totalPages > 0 ? totalPages : 1}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          IconButton(
                            iconSize: 20,
                            icon: const Icon(Icons.chevron_right_rounded),
                            onPressed: currentPage < totalPages
                                ? () {
                                    _currentPageNotifier.value =
                                        currentPage + 1;
                                    _fetchMenuItems();
                                  }
                                : null,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleItemTile(
    BuildContext context,
    MenuItem item,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final singleVar = item.variations.isNotEmpty ? item.variations.first : null;
    final simpleUnitLabel = [
      (singleVar?.quantity ?? item.quantity)?.trim() ?? '',
      (singleVar?.purchaseUnit ?? item.purchaseUnit)?.trim() ?? '',
    ].where((s) => s.isNotEmpty).join(' ');
    final qty = _getVariationSelectedQty(item.id, singleVar?.id);

    return Material(
      color: qty > 0
          ? colorScheme.primaryContainer.withValues(alpha: 0.16)
          : colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: qty > 0
              ? colorScheme.primary
              : colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => widget.onItemSelected(item, singleVar),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _formatPriceRange(item),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (simpleUnitLabel.isNotEmpty)
                          _buildChip(
                            simpleUnitLabel,
                            bg: colorScheme.surfaceContainerHighest,
                            fg: colorScheme.onSurfaceVariant,
                            theme: theme,
                          ),
                        if (hasMenuItemDuration(
                          minutes: item.duration,
                          seconds: item.durationSeconds,
                        ))
                          _buildDurationChip(
                            context,
                            minutes: item.duration,
                            seconds: item.durationSeconds,
                            theme: theme,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildQtyControls(
                qty: qty,
                onIncrement: () => widget.onItemSelected(item, singleVar),
                onDecrement: widget.onItemDecremented != null
                    ? () => widget.onItemDecremented!(item, singleVar)
                    : null,
                theme: theme,
                colorScheme: colorScheme,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMultiVariationCard(
    BuildContext context,
    MenuItem item,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final totalQty = _getTotalItemSelectedQty(item.id);
    return Container(
      decoration: BoxDecoration(
        color: totalQty > 0
            ? colorScheme.primaryContainer.withValues(alpha: 0.14)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: totalQty > 0
              ? colorScheme.primary
              : colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _formatPriceRange(item),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        _buildChip(
                          context.tr(
                                shared.LocaleKeys.variantsCountBadge,
                                track: shared.TrackConstants.tablePageTrack,
                                params: {'count': '${item.variations.length}'},
                              ) ??
                              '${item.variations.length} variants',
                          bg: colorScheme.secondaryContainer,
                          fg: colorScheme.onSecondaryContainer,
                          theme: theme,
                          bold: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (totalQty > 0)
                _buildChip(
                  'x $totalQty',
                  bg: colorScheme.primaryContainer,
                  fg: colorScheme.onPrimaryContainer,
                  theme: theme,
                  bold: true,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(
            height: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < item.variations.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Builder(
              builder: (context) {
                final v = item.variations[i];
                final vName = (v.name?.trim().isNotEmpty ?? false)
                    ? v.name!.trim()
                    : (context.tr(
                            shared
                                .LocaleKeys
                                .comboFormDialogVariationFallbackName,
                            track: shared.TrackConstants.comboPageTrack,
                          ) ??
                          'Variation');
                final portionLabel = [
                  v.quantity?.trim() ?? '',
                  v.purchaseUnit?.trim() ?? '',
                ].where((s) => s.isNotEmpty).join(' ');
                final vDur = v.duration ?? item.duration;
                final vDurSec =
                    (v.duration != null || v.durationSeconds != null)
                    ? v.durationSeconds
                    : item.durationSeconds;
                final price = v.sellingPrice ?? item.sellingPrice ?? 0.0;
                final vQty = _getVariationSelectedQty(item.id, v.id);

                return Material(
                  color: vQty > 0
                      ? colorScheme.primaryContainer.withValues(alpha: 0.22)
                      : colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: vQty > 0
                          ? colorScheme.primary.withValues(alpha: 0.8)
                          : colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => widget.onItemSelected(item, v),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  vName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      CurrencyFormatter.format(value: price),
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.primary,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                    if (portionLabel.isNotEmpty)
                                      _buildChip(
                                        portionLabel,
                                        bg: colorScheme.surfaceContainerHighest,
                                        fg: colorScheme.onSurfaceVariant,
                                        theme: theme,
                                      ),
                                    if (hasMenuItemDuration(
                                      minutes: vDur,
                                      seconds: vDurSec,
                                    ))
                                      _buildDurationChip(
                                        context,
                                        minutes: vDur,
                                        seconds: vDurSec,
                                        theme: theme,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildQtyControls(
                            qty: vQty,
                            onIncrement: () => widget.onItemSelected(item, v),
                            onDecrement: widget.onItemDecremented != null
                                ? () => widget.onItemDecremented!(item, v)
                                : null,
                            theme: theme,
                            colorScheme: colorScheme,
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

  Widget _buildChip(
    String label, {
    required Color bg,
    required Color fg,
    required ThemeData theme,
    bool bold = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: bold ? FontWeight.w600 : null,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _buildDurationChip(
    BuildContext context, {
    int? minutes,
    int? seconds,
    required ThemeData theme,
  }) {
    final label = formatMenuItemDurationLabel(
      context,
      minutes: minutes,
      seconds: seconds,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.timer_outlined,
          size: 12,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildQtyControls({
    required int qty,
    required VoidCallback onIncrement,
    VoidCallback? onDecrement,
    required ThemeData theme,
    required ColorScheme colorScheme,
  }) {
    if (qty > 0 && onDecrement != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.remove_circle_outline, size: 20),
            color: colorScheme.error,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            onPressed: onDecrement,
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'x $qty',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onPrimaryContainer,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 20),
            color: colorScheme.primary,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            onPressed: onIncrement,
          ),
        ],
      );
    }

    return IconButton.filledTonal(
      icon: const Icon(Icons.add, size: 18),
      visualDensity: VisualDensity.compact,
      onPressed: onIncrement,
    );
  }
}
