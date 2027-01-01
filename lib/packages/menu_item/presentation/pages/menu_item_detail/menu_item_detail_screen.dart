import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/menu_category/presentation/bloc/menu_category_full_list_cubit/menu_category_full_list_cubit.dart';
import 'package:coozy_the_cafe/packages/menu_subcategory/presentation/bloc/menu_subcategory_bloc.dart';

import '../../../domain/entities/menu_item.dart';
import '../../bloc/menu_item_bloc.dart';
import 'menu_item_detail_actions.dart';
import 'widget/menu_item_detail_header_card.dart';
import 'widget/menu_item_detail_metadata_card.dart';
import 'widget/menu_item_detail_pricing_card.dart';
import 'widget/menu_item_sales_action_card.dart';

class MenuItemDetailScreen extends StatefulWidget {
  final int itemId;

  const MenuItemDetailScreen({super.key, required this.itemId});

  @override
  State<MenuItemDetailScreen> createState() => _MenuItemDetailScreenState();
}

class _MenuItemDetailScreenState extends State<MenuItemDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  MenuItemBloc? _menuItemBloc;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<MenuItemBloc>();
    _menuItemBloc = bloc;
    if (!bloc.isClosed && bloc.state is MenuItemInitial) {
      bloc.add(LoadMenuItems());
    } else if (!bloc.isClosed &&
        bloc.state is MenuItemLoaded &&
        (bloc.state as MenuItemLoaded).isVariationReorderAllowed) {
      bloc.add(const ToggleMenuItemVariationReorderMode(isAllowed: false));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _menuItemBloc ??= context.read<MenuItemBloc>();
  }

  @override
  void dispose() {
    final bloc = _menuItemBloc;
    if (bloc != null &&
        !bloc.isClosed &&
        bloc.state is MenuItemLoaded &&
        (bloc.state as MenuItemLoaded).isVariationReorderAllowed) {
      bloc.add(const ToggleMenuItemVariationReorderMode(isAllowed: false));
    }
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OrientationBuilder(
      builder: (context, orientation) {
        final isLandscape = orientation == Orientation.landscape;
        final isShortLandscape = isLandscape && context.safeHeight < 500;

        return BlocBuilder<MenuItemBloc, MenuItemState>(
          builder: (context, state) {
            switch (state) {
              case MenuItemInitial():
              case MenuItemLoading():
                return const Scaffold(body: shared.LoadingPage());
              case MenuItemError():
                return Scaffold(
                  appBar: AppBar(toolbarHeight: isShortLandscape ? 48 : null),
                  body: shared.ErrorPage(
                    onPressedRetryButton: () {
                      final bloc = context.read<MenuItemBloc>();
                      if (!bloc.isClosed) {
                        bloc.add(LoadMenuItems());
                      }
                    },
                  ),
                );
              case MenuItemLoaded():
                final item = state.items.cast<MenuItem?>().firstWhere(
                  (element) => element?.id == widget.itemId,
                  orElse: () => null,
                );

                if (item == null) {
                  return Scaffold(
                    appBar: AppBar(
                      toolbarHeight: isShortLandscape ? 48 : null,
                      title: Text(
                        context.tr(
                              shared.LocaleKeys.homeDrawerMenuItemLabel,
                              track: shared.TrackConstants.homePageTrack,
                            ) ??
                            'Menu Item',
                      ),
                    ),
                    body: Center(
                      child: Text(
                        context.tr(
                              shared.LocaleKeys.commonNoDataFoundMsg,
                              track: shared.TrackConstants.commonTrack,
                            ) ??
                            'Menu item not found.',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  );
                }

                return _buildDetailContent(
                  context,
                  item,
                  isVariationReorderAllowed: state.isVariationReorderAllowed,
                  isLandscape: isLandscape,
                  isShortLandscape: isShortLandscape,
                );
            }
          },
        );
      },
    );
  }

  Widget _buildDetailContent(
    BuildContext context,
    MenuItem item, {
    required bool isVariationReorderAllowed,
    required bool isLandscape,
    required bool isShortLandscape,
  }) {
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

    final hasDescription =
        item.description != null && item.description!.trim().isNotEmpty;

    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final horizontalPadding = shared.ResponsiveLayout.isDesktop(context)
        ? 24.0
        : isLandscape
        ? 20.0
        : 16.0;

    final headerCard = MenuItemDetailHeaderCard(
      item: item,
      categoryName: categoryName,
      subcategoryName: subcategoryName,
    );
    final metadataCard = hasDescription
        ? MenuItemDetailMetadataCard(item: item)
        : null;
    final pricingCard = MenuItemDetailPricingCard(
      item: item,
      isReorderMode: isVariationReorderAllowed,
    );
    final salesCard = MenuItemSalesActionCard(item: item);

    final summaryColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        headerCard,
        if (metadataCard != null) ...[const SizedBox(height: 16), metadataCard],
        const SizedBox(height: 16),
        salesCard,
      ],
    );

    final stackedColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        headerCard,
        if (metadataCard != null) ...[const SizedBox(height: 16), metadataCard],
        const SizedBox(height: 16),
        pricingCard,
        const SizedBox(height: 16),
        salesCard,
        const SizedBox(height: 8),
      ],
    );

    return PrimaryScrollController(
      controller: _scrollController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShortLandscape ? 48 : null,
          title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip:
                  context.tr(
                    shared.LocaleKeys.commonEdit,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'Edit',
              onPressed: () =>
                  MenuItemDetailActions.handleEditMenuItem(context, item),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip:
                  context.tr(
                    shared.LocaleKeys.commonDelete,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'Delete',
              onPressed: () =>
                  MenuItemDetailActions.handleDeleteMenuItem(context, item),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: Scrollbar(
            controller: _scrollController,
            interactive: true,
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                isShortLandscape ? 12.0 : 20.0,
                horizontalPadding,
                24.0 + bottomInset,
              ),
              child: Center(
                child: shared.ResponsiveLayout(
                  mobile: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: stackedColumn,
                  ),
                  tablet: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isLandscape ? 1100 : 760,
                    ),
                    child: isLandscape
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 5, child: summaryColumn),
                              const SizedBox(width: 20),
                              Expanded(flex: 6, child: pricingCard),
                            ],
                          )
                        : stackedColumn,
                  ),
                  desktop: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 5, child: summaryColumn),
                        const SizedBox(width: 24),
                        Expanded(flex: 6, child: pricingCard),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
