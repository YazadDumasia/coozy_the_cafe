import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/menu_item.dart';
import '../../../widgets/menu_item_list/menu_item_list_item.dart';
import '../menu_item_list_screen_actions.dart';

class MenuItemListContentView extends StatelessWidget {
  final List<MenuItem> filteredItems;
  final bool isReorderMode;

  const MenuItemListContentView({
    super.key,
    required this.filteredItems,
    this.isReorderMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final listPadding = EdgeInsets.fromLTRB(
      10,
      10,
      10,
      bottomInset > 16 ? bottomInset : 16,
    );

    if (isReorderMode) {
      return _buildReorderView(context, listPadding);
    }

    return shared.ResponsiveLayout(
      mobile: SlidableAutoCloseBehavior(
        child: Scrollbar(
          interactive: true,
          child: ListView.separated(
            padding: listPadding,
            itemCount: filteredItems.length,
            addRepaintBoundaries: true,
            addAutomaticKeepAlives: false,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = filteredItems[index];
              return MenuItemListItem(
                key: ValueKey('mobile_item_${item.id ?? index}'),
                item: item,
                index: index,
                totalLength: filteredItems.length,
              );
            },
          ),
        ),
      ),
      tablet: SlidableAutoCloseBehavior(
        child: Scrollbar(
          interactive: true,
          child: MasonryGridView.count(
            padding: listPadding,
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            itemCount: filteredItems.length,
            addRepaintBoundaries: true,
            addAutomaticKeepAlives: false,
            itemBuilder: (context, index) {
              final item = filteredItems[index];
              return MenuItemListItem(
                key: ValueKey('tablet_item_${item.id ?? index}'),
                item: item,
                index: index,
                totalLength: filteredItems.length,
              );
            },
          ),
        ),
      ),
      desktop: SlidableAutoCloseBehavior(
        child: Scrollbar(
          interactive: true,
          child: MasonryGridView.builder(
            padding: listPadding,
            gridDelegate: const SliverSimpleGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 450,
            ),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            itemCount: filteredItems.length,
            addRepaintBoundaries: true,
            addAutomaticKeepAlives: false,
            itemBuilder: (context, index) {
              final item = filteredItems[index];
              return MenuItemListItem(
                key: ValueKey('desktop_item_${item.id ?? index}'),
                item: item,
                index: index,
                totalLength: filteredItems.length,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildReorderView(BuildContext context, EdgeInsets listPadding) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDesktop = shared.ResponsiveLayout.isDesktop(context);
    final isTablet = shared.ResponsiveLayout.isTablet(context);
    final maxWidth = isDesktop
        ? 840.0
        : (isTablet ? 760.0 : double.infinity);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.secondary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.swap_vert_rounded,
                    size: 20,
                    color: colorScheme.secondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.menuItemPageReorderModeHint,
                            track: shared.TrackConstants.menuItemPageTrack,
                          ) ??
                          'Drag items to change their display order in the menu item picker.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Scrollbar(
                interactive: true,
                child: ReorderableListView.builder(
                  padding: listPadding,
                  itemCount: filteredItems.length,
                  buildDefaultDragHandles: false,
                  onReorderItem: (oldIndex, newIndex) {
                    MenuItemListScreenActions.handleReorderMenuItems(
                      context,
                      scopedItems: filteredItems,
                      oldIndex: oldIndex,
                      newIndex: newIndex,
                    );
                  },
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
                            child: MenuItemListItem(
                              item: filteredItems[index],
                              index: index,
                              totalLength: filteredItems.length,
                              isReorderMode: true,
                            ),
                          ),
                        );
                      },
                    );
                  },
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    return Container(
                      key: ValueKey('reorder_item_${item.id ?? index}'),
                      margin: const EdgeInsets.only(bottom: 8),
                      child: MenuItemListItem(
                        item: item,
                        index: index,
                        totalLength: filteredItems.length,
                        isReorderMode: true,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
