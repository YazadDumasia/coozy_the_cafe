import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:async';

import 'package:coozy_the_cafe/packages/inventory/presentation/bloc/inventory_picker_bloc/inventory_picker_bloc.dart';

import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'inventory_picker_page_actions.dart';
import 'widget/inventory_picker_empty_view.dart';
import '../../widgets/inventory_picker/inventory_picker_list_item.dart';

class InventoryPickerPage extends StatefulWidget {
  const InventoryPickerPage({super.key});

  @override
  State<InventoryPickerPage> createState() => _InventoryPickerPageState();
}

class _InventoryPickerPageState extends State<InventoryPickerPage> {
  final _scrollController = ScrollController();
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _scrollController.addListener(
      () => InventoryPickerPageActions.onScroll(context, _scrollController),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        InventoryPickerPageActions.onSearchChanged(context, query);
      }
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    InventoryPickerPageActions.onSearchChanged(context, '');
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: PrimaryScrollController(
        controller: _scrollController,
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          appBar: AppBar(
            title: Text(
              context.tr(
                    shared.LocaleKeys.inventoryPickerPageAppbar,
                    track: shared.TrackConstants.inventoryPageTrack,
                  ) ??
                  'Inventory Picker',
            ),
          ),
          body: _buildBody(context),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return BlocBuilder<InventoryPickerBloc, InventoryPickerState>(
      builder: (context, state) {
        if (!state.hasLoadedInitial && state.isLoading && state.items.isEmpty) {
          return const shared.LoadingPage();
        }

        if (!state.hasAnyItems && state.searchQuery.trim().isEmpty) {
          if (state.errorMessage != null) {
            return shared.ErrorPage(
              errorMsg: state.errorMessage,
              onPressedRetryButton: () {
                context.read<InventoryPickerBloc>().add(
                  const LoadInventoryPickerItems(isRefresh: true),
                );
              },
            );
          }
          return const InventoryPickerEmptyView();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                autocorrect: false,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _searchFocusNode.unfocus(),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _searchController,
                    builder: (context, value, _) {
                      if (value.text.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip:
                            context.tr(
                              shared.LocaleKeys.commonClear,
                              track: shared.TrackConstants.commonTrack,
                            ) ??
                            'Clear',
                        onPressed: _clearSearch,
                      );
                    },
                  ),
                  hintText:
                      context.tr(
                        shared.LocaleKeys.inventoryListPageSearchHint,
                        track: shared.TrackConstants.inventoryPageTrack,
                      ) ??
                      'Search inventory...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onChanged: _onSearchChanged,
              ),
            ),
            Expanded(
              child: state.items.isEmpty
                  ? (state.isLoading
                        ? const shared.LoadingPage()
                        : state.errorMessage != null
                        ? shared.ErrorPage(
                            errorMsg: state.errorMessage,
                            onPressedRetryButton: () {
                              context.read<InventoryPickerBloc>().add(
                                LoadInventoryPickerItems(
                                  isRefresh: true,
                                  searchQuery: _searchController.text,
                                ),
                              );
                            },
                          )
                        : InventoryPickerEmptyView(
                            hasSearchQuery: state.searchQuery.trim().isNotEmpty,
                            onClearSearch: _clearSearch,
                          ))
                  : Scrollbar(
                      controller: _scrollController,
                      child: ListView.builder(
                        controller: _scrollController,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.only(
                          bottom: bottomPadding > 16 ? bottomPadding : 16,
                        ),
                        addAutomaticKeepAlives: false,
                        addRepaintBoundaries: true,
                        itemCount: state.hasReachedMax
                            ? state.items.length
                            : state.items.length + 1,
                        itemBuilder: (BuildContext context, int index) {
                          if (index >= state.items.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }
                          final item = state.items[index];
                          return InventoryPickerListItem(item: item);
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}
