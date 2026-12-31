import 'package:material_ui/material_ui.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/menu_item.dart';
import '../../../widgets/menu_item_list/menu_item_list_item.dart';

class MenuItemListContentView extends StatelessWidget {
  final List<MenuItem> filteredItems;

  const MenuItemListContentView({super.key, required this.filteredItems});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final listPadding = EdgeInsets.fromLTRB(
      10,
      10,
      10,
      bottomInset > 16 ? bottomInset : 16,
    );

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
}
