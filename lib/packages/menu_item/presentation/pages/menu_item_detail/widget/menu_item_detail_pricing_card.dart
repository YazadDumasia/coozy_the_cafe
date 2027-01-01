import 'dart:async';
import 'dart:ui';

import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item.dart';
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item_variation.dart';
import 'package:coozy_the_cafe/packages/menu_item/presentation/bloc/menu_item_bloc.dart';

class MenuItemDetailPricingCard extends StatelessWidget {
  final MenuItem item;
  final bool isReorderMode;

  const MenuItemDetailPricingCard({
    super.key,
    required this.item,
    this.isReorderMode = false,
  });

  Future<void> _handleReorderVariations(
    BuildContext context,
    int oldIndex,
    int newIndex,
  ) async {
    final bloc = context.read<MenuItemBloc>();
    if (bloc.isClosed) return;

    final completer = Completer<void>();
    String? errorMsg;

    shared.DialogUtils.showLoadingDialog(context);
    bloc.add(
      ReorderMenuItemVariations(
        item: item,
        oldIndex: oldIndex,
        newIndex: newIndex,
        onSuccess: () {
          if (!completer.isCompleted) completer.complete();
        },
        onError: (err) {
          errorMsg = err;
          if (!completer.isCompleted) completer.complete();
        },
      ),
    );
    await completer.future;

    if (context.mounted &&
        Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }

    if (errorMsg != null && context.mounted) {
      shared.SnackBarUtils.showError(
        context,
        message:
            context.tr(
              shared.LocaleKeys.menuItemPageReorderFailedMsg,
              track: shared.TrackConstants.menuItemPageTrack,
            ) ??
            'Failed to save the new order. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final variations = item.variations;
    final hasMultipleOrNamed =
        variations.length > 1 ||
        variations.any((v) => (v.name?.trim().isNotEmpty ?? false));
    final isSimple = hasMultipleOrNamed
        ? false
        : (item.isSimpleVariation ?? true);
    final bool canReorderVariations = !isSimple && variations.length > 1;
    final bool showReorderList = canReorderVariations && isReorderMode;

    return Card(
      elevation: 1.5,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.payments_outlined,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isSimple
                              ? (context.tr(
                                      shared
                                          .LocaleKeys
                                          .menuItemPagePricingAndDetails,
                                      track: shared
                                          .TrackConstants
                                          .menuItemPageTrack,
                                    ) ??
                                    'Pricing & Details')
                              : (context.tr(
                                      shared
                                          .LocaleKeys
                                          .menuItemPageVariationsAndPricing,
                                      track: shared
                                          .TrackConstants
                                          .menuItemPageTrack,
                                    ) ??
                                    'Variations & Pricing'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (canReorderVariations) ...[
                      IconButton(
                        icon: Icon(
                          isReorderMode ? Icons.close : Icons.sort,
                          size: 20,
                        ),
                        visualDensity: VisualDensity.compact,
                        tooltip: isReorderMode
                            ? (context.tr(
                                    shared
                                        .LocaleKeys
                                        .menuItemPageExitVariationReorderTooltip,
                                    track:
                                        shared.TrackConstants.menuItemPageTrack,
                                  ) ??
                                  'Done reordering variations')
                            : (context.tr(
                                    shared
                                        .LocaleKeys
                                        .menuItemPageReorderVariationsTooltip,
                                    track:
                                        shared.TrackConstants.menuItemPageTrack,
                                  ) ??
                                  'Reorder subvariants'),
                        onPressed: () {
                          context.read<MenuItemBloc>().add(
                            const ToggleMenuItemVariationReorderMode(),
                          );
                        },
                      ),
                      const SizedBox(width: 4),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isSimple
                            ? (context.tr(
                                    shared.LocaleKeys.simpleVariation,
                                    track:
                                        shared.TrackConstants.menuItemPageTrack,
                                  ) ??
                                  'Simple')
                            : (context.tr(
                                    shared.LocaleKeys.multiVariation,
                                    track:
                                        shared.TrackConstants.menuItemPageTrack,
                                  ) ??
                                  'Multi-Variation'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (showReorderList) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colorScheme.secondary.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.swap_vert_rounded,
                      size: 18,
                      color: colorScheme.secondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.tr(
                              shared
                                  .LocaleKeys
                                  .menuItemPageReorderVariationsHint,
                              track: shared.TrackConstants.menuItemPageTrack,
                            ) ??
                            'Drag subvariants to change their preview & picker order.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (variations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  context.tr(
                        shared.LocaleKeys.commonNoDataFoundMsg,
                        track: shared.TrackConstants.commonTrack,
                      ) ??
                      'No variations available.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else if (showReorderList)
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: variations.length,
                onReorderItem: (oldIndex, newIndex) =>
                    _handleReorderVariations(context, oldIndex, newIndex),
                proxyDecorator: (child, index, animation) {
                  return AnimatedBuilder(
                    animation: animation,
                    builder: (context, _) {
                      final animValue = Curves.easeInOut.transform(
                        animation.value,
                      );
                      final scale = lerpDouble(1, 1.02, animValue)!;
                      return Transform.scale(
                        scale: scale,
                        child: Material(
                          elevation: animValue * 6.0,
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          child: _buildVariationTile(
                            context,
                            variations[index],
                            isSimple,
                            index: index,
                            isReorderMode: true,
                          ),
                        ),
                      );
                    },
                  );
                },
                itemBuilder: (context, index) {
                  final v = variations[index];
                  return Container(
                    key: ValueKey('detail_var_${v.id ?? v.hashId ?? index}'),
                    margin: EdgeInsets.only(
                      bottom: index == variations.length - 1 ? 0 : 10,
                    ),
                    child: _buildVariationTile(
                      context,
                      v,
                      isSimple,
                      index: index,
                      isReorderMode: true,
                    ),
                  );
                },
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: variations.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  return _buildVariationTile(
                    context,
                    variations[index],
                    isSimple,
                    index: index,
                    isReorderMode: false,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildVariationTile(
    BuildContext context,
    MenuItemVariation v,
    bool isSimple, {
    required int index,
    required bool isReorderMode,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isAvailable = v.isTodayAvailable ?? true;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isAvailable
              ? colorScheme.outlineVariant.withValues(alpha: 0.6)
              : colorScheme.error.withValues(alpha: 0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  (!isSimple && (v.name?.trim().isNotEmpty ?? false))
                      ? v.name!
                      : (context.tr(
                              shared
                                  .LocaleKeys
                                  .menuItemPageVariationDetailsLabel,
                              track: shared.TrackConstants.menuItemPageTrack,
                            ) ??
                            'Variation Details'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              if (isReorderMode)
                Tooltip(
                  message:
                      context.tr(
                        shared.LocaleKeys.menuItemPageReorderDragHandleTooltip,
                        track: shared.TrackConstants.menuItemPageTrack,
                      ) ??
                      'Drag to reorder',
                  child: ReorderableDragStartListener(
                    index: index,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.grab,
                      child: Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(
                            alpha: 0.5,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.drag_handle,
                          color: colorScheme.onSurfaceVariant,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isAvailable
                          ? (context.tr(
                                  shared.LocaleKeys.menuItemPageAvailable,
                                  track:
                                      shared.TrackConstants.menuItemPageTrack,
                                ) ??
                                'Available')
                          : (context.tr(
                                  shared.LocaleKeys.unavailable,
                                  track:
                                      shared.TrackConstants.menuItemPageTrack,
                                ) ??
                                'Unavailable'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isAvailable
                            ? colorScheme.primary
                            : colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      height: 24,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Switch.adaptive(
                          value: isAvailable,
                          thumbIcon: WidgetStateProperty.resolveWith<Icon?>((
                            states,
                          ) {
                            if (states.contains(WidgetState.selected)) {
                              return const Icon(
                                Icons.check,
                                color: Colors.green,
                              );
                            }
                            return Icon(Icons.close, color: colorScheme.error);
                          }),
                          onChanged: (bool newVal) {
                            final updatedVariations = item.variations.map((
                              vItem,
                            ) {
                              if ((vItem.id != null && vItem.id == v.id) ||
                                  (vItem.hashId != null &&
                                      vItem.hashId == v.hashId) ||
                                  (vItem.name == v.name)) {
                                return vItem.copyWith(isTodayAvailable: newVal);
                              }
                              return vItem;
                            }).toList();

                            final bool anyAvailable = updatedVariations.any(
                              (vItem) => vItem.isTodayAvailable == true,
                            );

                            final updatedItem = item.copyWith(
                              isTodayAvailable: anyAvailable,
                              variations: updatedVariations,
                            );

                            context.read<MenuItemBloc>().add(
                              UpdateMenuItem(updatedItem),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildTileDetail(
                  context,
                  label:
                      context.tr(
                        shared
                            .LocaleKeys
                            .menuItemPageAddEditMenuItemSellingPrice,
                        track: shared.TrackConstants.menuItemPageTrack,
                      ) ??
                      'Selling Price',
                  value: v.sellingPrice != null
                      ? core.CurrencyFormatter.format(value: v.sellingPrice!)
                      : 'N/A',
                  valueColor: colorScheme.primary,
                  isBold: true,
                ),
              ),
              Expanded(
                child: _buildTileDetail(
                  context,
                  label:
                      context.tr(
                        shared.LocaleKeys.menuItemPageAddEditMenuItemCostPrice,
                        track: shared.TrackConstants.menuItemPageTrack,
                      ) ??
                      'Cost Price',
                  value: v.costPrice != null
                      ? core.CurrencyFormatter.format(value: v.costPrice!)
                      : 'N/A',
                  valueColor: colorScheme.secondary,
                ),
              ),
              Expanded(
                child: _buildTileDetail(
                  context,
                  label:
                      context.tr(
                        shared.LocaleKeys.menuItemPageStockLabel,
                        track: shared.TrackConstants.menuItemPageTrack,
                      ) ??
                      'Stock',
                  value: v.stockQuantity != null ? '${v.stockQuantity}' : 'N/A',
                  valueColor: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          if ((v.quantity?.trim().isNotEmpty ?? false) ||
              (v.purchaseUnit?.trim().isNotEmpty ?? false) ||
              v.sortOrderIndex != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if ((v.quantity?.trim().isNotEmpty ?? false) ||
                    (v.purchaseUnit?.trim().isNotEmpty ?? false))
                  Expanded(
                    child: _buildTileDetail(
                      context,
                      label:
                          context.tr(
                            shared.LocaleKeys.menuItemPagePortionUnitLabel,
                            track: shared.TrackConstants.menuItemPageTrack,
                          ) ??
                          'Portion / Unit',
                      value: '${v.quantity ?? ''} ${v.purchaseUnit ?? ''}'
                          .trim(),
                    ),
                  ),
                if (v.sortOrderIndex != null)
                  Expanded(
                    child: _buildTileDetail(
                      context,
                      label:
                          context.tr(
                            shared.LocaleKeys.menuItemPageSortIndexLabel,
                            track: shared.TrackConstants.menuItemPageTrack,
                          ) ??
                          'Sort Index',
                      value: '#${v.sortOrderIndex}',
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTileDetail(
    BuildContext context, {
    required String label,
    required String value,
    Color? valueColor,
    bool isBold = false,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value.isEmpty ? 'N/A' : value,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: valueColor ?? theme.colorScheme.onSurface,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
