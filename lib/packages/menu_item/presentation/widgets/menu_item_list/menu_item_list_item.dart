import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item.dart';
import 'package:coozy_the_cafe/packages/menu_item/domain/entities/menu_item_variation.dart';
import 'package:coozy_the_cafe/packages/menu_category/presentation/bloc/menu_category_full_list_cubit/menu_category_full_list_cubit.dart';
import 'package:coozy_the_cafe/packages/menu_subcategory/presentation/bloc/menu_subcategory_bloc.dart';
import 'package:coozy_the_cafe/packages/menu_item/presentation/bloc/menu_item_bloc.dart';

import '../../pages/menu_item_list/menu_item_list_screen_actions.dart';
import '../menu_item_duration_formatter.dart';

import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/navigation/app_routes.dart';

class MenuItemListItem extends StatelessWidget {
  final MenuItem item;
  final int index;
  final int totalLength;
  final bool isReorderMode;

  const MenuItemListItem({
    super.key,
    required this.item,
    required this.index,
    required this.totalLength,
    this.isReorderMode = false,
  });

  @override
  Widget build(BuildContext context) {
    String? categoryName;
    String? subcategoryName;

    final catState = context.watch<MenuCategoryFullListCubit>().state;
    if (catState is MenuCategoryFullListLoadedState) {
      final categories =
          context.read<MenuCategoryFullListCubit>().categoryList ?? [];
      for (final c in categories) {
        if (c.id == item.categoryId) {
          categoryName = c.name;
          break;
        }
      }
    }

    final subState = context.watch<MenuSubcategoryBloc>().state;
    if (subState is MenuSubcategoryLoaded) {
      for (final s in subState.subcategories) {
        if (s.id == item.subcategoryId) {
          subcategoryName = s.name;
          break;
        }
      }
    }

    final theme = Theme.of(context);
    final bool isMasterAvailable = item.isTodayAvailable ?? true;
    final hasMultipleOrNamed =
        item.variations.length > 1 ||
        item.variations.any((v) => (v.name?.trim().isNotEmpty ?? false));
    final bool isSimple = hasMultipleOrNamed
        ? false
        : (item.isSimpleVariation ?? true);

    final String priceSummary = _formatPriceSummary(item);
    final String? durationSummary =
        hasMenuItemDuration(
          minutes: item.duration,
          seconds: item.durationSeconds,
        )
        ? formatMenuItemDurationLabel(
            context,
            minutes: item.duration,
            seconds: item.durationSeconds,
          )
        : null;
    final String? simpleUnitSummary = isSimple ? _formatSimpleUnit(item) : null;

    final bool isTabletOrDesktop =
        shared.ResponsiveLayout.isTablet(context) ||
        shared.ResponsiveLayout.isDesktop(context);

    if (isReorderMode) {
      return Padding(
        padding: isTabletOrDesktop
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          elevation: 1.5,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: theme.colorScheme.outlineVariant.withAlpha(80),
              width: 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                _buildFoodTypeIndicator(item.foodType),
                const SizedBox(width: 10),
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
                          fontWeight: FontWeight.bold,
                        ),
                      ).inExpandedRow(),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            priceSummary,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isSimple
                                  ? theme.colorScheme.surfaceContainerHighest
                                  : theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isSimple
                                  ? (simpleUnitSummary ??
                                        (context.tr(
                                              shared.LocaleKeys.simpleVariation,
                                              track: shared
                                                  .TrackConstants
                                                  .menuItemPageTrack,
                                            ) ??
                                            'Simple'))
                                  : (context.tr(
                                          shared
                                              .LocaleKeys
                                              .menuItemPageVariationsCountShort,
                                          track: shared
                                              .TrackConstants
                                              .menuItemPageTrack,
                                          params: {
                                            'count':
                                                '${item.variations.length}',
                                          },
                                        ) ??
                                        '${item.variations.length} variants'),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isSimple
                                    ? theme.colorScheme.onSurfaceVariant
                                    : theme.colorScheme.onSecondaryContainer,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          if (item.sortOrderIndex != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer
                                    .withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '#${item.sortOrderIndex! + 1}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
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
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.drag_handle,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: isTabletOrDesktop
          ? EdgeInsets.zero
          : EdgeInsets.only(
              left: 16,
              right: 16,
              top: index == 0 ? 8 : 4,
              bottom: index == totalLength - 1 ? 16 : 4,
            ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Slidable(
          key: ValueKey('item_${item.id}'),
          endActionPane: ActionPane(
            motion: const DrawerMotion(),
            children: [
              SlidableAction(
                onPressed: (context) =>
                    MenuItemListScreenActions.handleEditMenuItem(context, item),
                backgroundColor: Colors.lightBlueAccent,
                foregroundColor: Colors.white,
                icon: Icons.edit,
                label:
                    context.tr(
                      shared.LocaleKeys.commonEdit,
                      track: shared.TrackConstants.commonTrack,
                    ) ??
                    'Edit',
              ),
              SlidableAction(
                onPressed: (context) =>
                    MenuItemListScreenActions.handleDeleteMenuItem(
                      context,
                      item,
                    ),
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                icon: Icons.delete,
                label:
                    context.tr(
                      shared.LocaleKeys.commonDelete,
                      track: shared.TrackConstants.commonTrack,
                    ) ??
                    'Delete',
              ),
            ],
          ),
          child: Card(
            elevation: 1.5,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: theme.colorScheme.outlineVariant.withAlpha(80),
                width: 1,
              ),
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 2,
              ),
              childrenPadding: EdgeInsets.zero,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              collapsedShape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              title: Row(
                children: [
                  _buildFoodTypeIndicator(item.foodType),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.info_outline, size: 20),
                    tooltip:
                        context.tr(
                          shared.LocaleKeys.commonInfo,
                          track: shared.TrackConstants.commonTrack,
                        ) ??
                        'Details',
                    onPressed: () async {
                      if (item.id != null) {
                        await context.push(
                          AppRoutePath.menuItemDetailRoute(item.id!),
                        );
                        if (context.mounted) {
                          final bloc = context.read<MenuItemBloc>();
                          if (!bloc.isClosed) {
                            bloc.add(const LoadMenuItems(isSilent: true));
                          }
                        }
                      }
                    },
                  ),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildCategoryBreadcrumb(
                      context,
                      categoryName,
                      subcategoryName,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          priceSummary,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isSimple
                                ? theme.colorScheme.surfaceContainerHighest
                                : theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isSimple
                                ? (simpleUnitSummary ??
                                      (context.tr(
                                            shared.LocaleKeys.simpleVariation,
                                            track: shared
                                                .TrackConstants
                                                .menuItemPageTrack,
                                          ) ??
                                          'Simple'))
                                : (context.tr(
                                        shared
                                            .LocaleKeys
                                            .menuItemPageVariationsCountShort,
                                        track: shared
                                            .TrackConstants
                                            .menuItemPageTrack,
                                        params: {
                                          'count': '${item.variations.length}',
                                        },
                                      ) ??
                                      '${item.variations.length} variants'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: isSimple
                                  ? theme.colorScheme.onSurfaceVariant
                                  : theme.colorScheme.onSecondaryContainer,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (durationSummary != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 11,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  durationSummary,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (!isSimple && item.variations.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: item.variations.map((v) {
                          final vAvailable =
                              isMasterAvailable && (v.isTodayAvailable ?? true);
                          final vTitle = (v.name?.trim().isNotEmpty ?? false)
                              ? v.name!.trim()
                              : _formatVariationPortion(context, v);
                          final vPrice = v.sellingPrice != null
                              ? core.CurrencyFormatter.format(
                                  value: v.sellingPrice!,
                                )
                              : null;
                          final chipLabel = vPrice != null
                              ? '$vTitle · $vPrice'
                              : vTitle;

                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: vAvailable
                                  ? theme.colorScheme.surfaceContainerLow
                                  : theme.colorScheme.errorContainer.withValues(
                                      alpha: 0.45,
                                    ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: vAvailable
                                    ? theme.colorScheme.outlineVariant
                                          .withValues(alpha: 0.6)
                                    : theme.colorScheme.error.withValues(
                                        alpha: 0.45,
                                      ),
                              ),
                            ),
                            child: Text(
                              chipLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                decoration: vAvailable
                                    ? null
                                    : TextDecoration.lineThrough,
                                color: vAvailable
                                    ? theme.colorScheme.onSurface
                                    : theme.colorScheme.onErrorContainer,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            context.tr(
                                  shared.LocaleKeys.menuItemPageTypes,
                                  track:
                                      shared.TrackConstants.menuItemPageTrack,
                                  params: {
                                    "foodType":
                                        item.foodType ??
                                        context.tr(
                                          shared.LocaleKeys.commonUnknown,
                                          track:
                                              shared.TrackConstants.commonTrack,
                                        ) ??
                                        'Unknown',
                                  },
                                ) ??
                                'Type: ${item.foodType ?? 'Unknown'}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              isMasterAvailable
                                  ? (context.tr(
                                          shared
                                              .LocaleKeys
                                              .menuItemPageAvailable,
                                          track: shared
                                              .TrackConstants
                                              .menuItemPageTrack,
                                        ) ??
                                        'Available')
                                  : (context.tr(
                                          shared.LocaleKeys.unavailable,
                                          track: shared
                                              .TrackConstants
                                              .menuItemPageTrack,
                                        ) ??
                                        'Unavailable'),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isMasterAvailable
                                    ? Colors.green.shade700
                                    : Colors.red.shade700,
                              ),
                            ),
                            const SizedBox(width: 4),
                            SizedBox(
                              height: 24,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Switch.adaptive(
                                  value: isMasterAvailable,
                                  onChanged: (bool newVal) {
                                    final updatedVariations = item.variations
                                        .map((v) {
                                          return v.copyWith(
                                            isTodayAvailable: newVal,
                                          );
                                        })
                                        .toList();
                                    final updatedItem = item.copyWith(
                                      isTodayAvailable: newVal,
                                      variations: updatedVariations,
                                    );
                                    context.read<MenuItemBloc>().add(
                                      UpdateMenuItem(updatedItem),
                                    );
                                  },
                                  thumbIcon:
                                      WidgetStateProperty.resolveWith<Icon>((
                                        states,
                                      ) {
                                        if (states.contains(
                                          WidgetState.selected,
                                        )) {
                                          return const Icon(
                                            Icons.check,
                                            color: Colors.green,
                                          );
                                        }
                                        return const Icon(
                                          Icons.close,
                                          color: Colors.red,
                                        );
                                      }),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              children: [
                _buildVariationsSection(context, item.variations, isSimple),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFoodTypeIndicator(String? foodType) {
    final ft = (foodType ?? '').toLowerCase();
    Color color;
    IconData? iconData;
    if (ft.contains('non') || ft.contains('meat') || ft.contains('chicken')) {
      color = Colors.red.shade700;
    } else if (ft.contains('egg')) {
      color = Colors.amber.shade800;
    } else if (ft.contains('vegan')) {
      color = Colors.teal.shade700;
      iconData = Icons.eco;
    } else {
      color = Colors.green.shade700;
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: iconData != null
          ? Icon(iconData, size: 10, color: color)
          : Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
    );
  }

  Widget _buildCategoryBreadcrumb(
    BuildContext context,
    String? categoryName,
    String? subcategoryName,
  ) {
    if (categoryName == null || categoryName.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withAlpha(isDark ? 80 : 160),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.category_outlined,
            size: 12,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              categoryName,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onPrimaryContainer,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (subcategoryName != null && subcategoryName.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '›',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onPrimaryContainer.withAlpha(180),
                ),
              ),
            ),
            Flexible(
              child: Text(
                subcategoryName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onPrimaryContainer.withAlpha(220),
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVariationsSection(
    BuildContext context,
    List<MenuItemVariation> variations,
    bool isSimple,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 12, top: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withAlpha(
          isDark ? 100 : 180,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withAlpha(100),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.tune_rounded,
                size: 14,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                context.tr(
                      shared.LocaleKeys.menuItemPageVariationsCount,
                      track: shared.TrackConstants.menuItemPageTrack,
                      params: {'count': '${variations.length}'},
                    ) ??
                    'Variations (${variations.length})',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                  letterSpacing: 0.3,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (variations.isEmpty)
            Text(
              context.tr(
                    shared.LocaleKeys.menuItemPageNoVariationsDefined,
                    track: shared.TrackConstants.menuItemPageTrack,
                  ) ??
                  'No variations defined',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.hintColor,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            Column(
              children: variations.map((v) {
                final nameStr = v.name?.trim() ?? '';
                final qtyStr = v.quantity?.trim() ?? '';
                final unitStr = v.purchaseUnit?.trim() ?? '';
                final portionLabel = [
                  qtyStr,
                  unitStr,
                ].where((s) => s.isNotEmpty).join(' ');
                final displayTitle = nameStr.isNotEmpty
                    ? (portionLabel.isNotEmpty
                          ? '$nameStr ($portionLabel)'
                          : nameStr)
                    : (portionLabel.isNotEmpty
                          ? portionLabel
                          : (context.tr(
                                  shared.LocaleKeys.menuItemPageStandardPortion,
                                  track:
                                      shared.TrackConstants.menuItemPageTrack,
                                ) ??
                                'Standard Portion'));
                final priceLabel = v.sellingPrice != null
                    ? core.CurrencyFormatter.format(value: v.sellingPrice!)
                    : null;
                final costLabel = v.costPrice != null
                    ? core.CurrencyFormatter.format(value: v.costPrice!)
                    : null;
                final isAvailable = v.isTodayAvailable ?? true;

                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(10),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.secondaryContainer.withAlpha(
                            120,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.restaurant_menu_rounded,
                          size: 14,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayTitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (costLabel != null)
                              Text(
                                '${context.tr(shared.LocaleKeys.menuItemPageCostLabel, track: shared.TrackConstants.menuItemPageTrack) ?? 'Cost'}: $costLabel',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (priceLabel != null) ...[
                        Text(
                          priceLabel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (!isSimple)
                        SizedBox(
                          height: 24,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Switch.adaptive(
                              value: isAvailable,
                              onChanged: (bool newVal) {
                                final updatedVariations = variations.map((
                                  varItem,
                                ) {
                                  final isMatch =
                                      (varItem.id != null &&
                                          varItem.id == v.id) ||
                                      (varItem.hashId != null &&
                                          varItem.hashId == v.hashId) ||
                                      (varItem == v);
                                  if (isMatch) {
                                    return varItem.copyWith(
                                      isTodayAvailable: newVal,
                                    );
                                  }
                                  return varItem;
                                }).toList();

                                final anyAvailable = updatedVariations.any(
                                  (varItem) => varItem.isTodayAvailable ?? true,
                                );

                                final updatedItem = item.copyWith(
                                  isTodayAvailable: anyAvailable,
                                  variations: updatedVariations,
                                );
                                context.read<MenuItemBloc>().add(
                                  UpdateMenuItem(updatedItem),
                                );
                              },
                              thumbIcon: WidgetStateProperty.resolveWith<Icon>((
                                states,
                              ) {
                                if (states.contains(WidgetState.selected)) {
                                  return const Icon(
                                    Icons.check,
                                    color: Colors.green,
                                  );
                                }
                                return const Icon(
                                  Icons.close,
                                  color: Colors.red,
                                );
                              }),
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isAvailable
                                ? Colors.green.withAlpha(30)
                                : Colors.red.withAlpha(30),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: isAvailable
                                  ? Colors.green.shade400
                                  : Colors.red.shade400,
                              width: 0.5,
                            ),
                          ),
                          child: Text(
                            isAvailable
                                ? (context.tr(
                                        shared.LocaleKeys.menuItemPageAvailable,
                                        track: shared
                                            .TrackConstants
                                            .menuItemPageTrack,
                                      ) ??
                                      'Available')
                                : (context.tr(
                                        shared.LocaleKeys.unavailable,
                                        track: shared
                                            .TrackConstants
                                            .menuItemPageTrack,
                                      ) ??
                                      'Unavailable'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isAvailable
                                  ? Colors.green.shade800
                                  : Colors.red.shade800,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  String _formatPriceSummary(MenuItem item) {
    final prices = item.variations
        .map((v) => v.sellingPrice)
        .whereType<double>()
        .toList();
    if (prices.isEmpty) {
      return core.CurrencyFormatter.format(value: item.sellingPrice ?? 0.0);
    }
    prices.sort();
    final minPrice = prices.first;
    final maxPrice = prices.last;
    if ((maxPrice - minPrice).abs() < 0.01) {
      return core.CurrencyFormatter.format(value: minPrice);
    }
    return '${core.CurrencyFormatter.format(value: minPrice)} – ${core.CurrencyFormatter.format(value: maxPrice)}';
  }

  String? _formatSimpleUnit(MenuItem item) {
    final v = item.variations.isNotEmpty ? item.variations.first : null;
    final qty = (v?.quantity?.trim().isNotEmpty ?? false)
        ? v!.quantity!.trim()
        : (item.quantity?.trim() ?? '');
    final unit = (v?.purchaseUnit?.trim().isNotEmpty ?? false)
        ? v!.purchaseUnit!.trim()
        : (item.purchaseUnit?.trim() ?? '');
    final combined = [qty, unit].where((s) => s.isNotEmpty).join(' ');
    return combined.isEmpty ? null : combined;
  }

  String _formatVariationPortion(BuildContext context, MenuItemVariation v) {
    final qty = v.quantity?.trim() ?? '';
    final unit = v.purchaseUnit?.trim() ?? '';
    final combined = [qty, unit].where((s) => s.isNotEmpty).join(' ');
    if (combined.isNotEmpty) return combined;
    return context.tr(
          shared.LocaleKeys.menuItemPageStandardPortion,
          track: shared.TrackConstants.menuItemPageTrack,
        ) ??
        'Standard Portion';
  }
}
