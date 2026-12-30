import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;

import 'table_screen_actions.dart';
import '../../widgets/table_list/table_empty_view.dart';
import '../../widgets/table_list/table_grid_item.dart';
import '../../widgets/table_list/table_list_item.dart';

import 'package:reorderable_grid_view/reorderable_grid_view.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'package:coozy_the_cafe/packages/table_management/domain/entities/table_info.dart';
import 'package:coozy_the_cafe/packages/table_management/presentation/cubit/table_cubit.dart';

class TableScreen extends StatefulWidget {
  const TableScreen({super.key});

  @override
  State<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends State<TableScreen>
    with TickerProviderStateMixin {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TableCubit>().loadTables();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: PopScope(
        canPop: true,
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          appBar: AppBar(
            title: Text(
              context.tr(
                    shared.LocaleKeys.tableInfoAppBarTitle,
                    track: shared.TrackConstants.tablePageTrack,
                  ) ??
                  'Table Info',
            ),
            actions: <Widget>[
              IconButton(
                onPressed: () =>
                    context.push(core.AppRoutePath.walkInWaitlistScreenRoute),
                icon: const Icon(Icons.groups_outlined),
                tooltip:
                    context.tr(
                      shared.LocaleKeys.walkInWaitlistTooltip,
                      track: shared.TrackConstants.walkInWaitlistPageTrack,
                    ) ??
                    'Walk-In Waitlist',
              ),
              BlocBuilder<TableCubit, TableState>(
                builder: (context, state) {
                  if (state is TableLoaded) {
                    return IconButton(
                      onPressed: () async =>
                          TableScreenActions.onToggleView(context, state),
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        child: state.isGridView
                            ? Icon(Icons.list, key: ValueKey('list'))
                            : Icon(Icons.grid_view, key: ValueKey('grid')),
                      ),
                      tooltip: state.isGridView
                          ? (context.tr(
                                  shared.LocaleKeys.commonListViewTooltip,
                                  track: shared.TrackConstants.commonTrack,
                                ) ??
                                'Switch to List View')
                          : (context.tr(
                                  shared.LocaleKeys.commonGridViewTooltip,
                                  track: shared.TrackConstants.commonTrack,
                                ) ??
                                'Switch to Grid View'),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              BlocBuilder<TableCubit, TableState>(
                builder: (context, state) {
                  if (state is TableLoaded && !state.isGridView) {
                    if (state.isReorderAllowed == false) {
                      return IconButton(
                        onPressed: () async =>
                            TableScreenActions.onToggleReorder(context),
                        icon: Icon(Icons.sort),
                        tooltip:
                            context.tr(
                              shared
                                  .LocaleKeys
                                  .enableReorderIconTableIconTooltipText,
                              track: shared.TrackConstants.tablePageTrack,
                            ) ??
                            'Switch to reorder list view',
                      );
                    } else {
                      return IconButton(
                        onPressed: () async =>
                            TableScreenActions.onToggleReorder(context),
                        icon: Icon(Icons.close),
                        tooltip:
                            context.tr(
                              shared
                                  .LocaleKeys
                                  .disableReorderIconTableIconTooltipText,
                              track: shared.TrackConstants.tablePageTrack,
                            ) ??
                            'Please switch off reorder list feature',
                      );
                    }
                  }
                  return const SizedBox.shrink();
                },
              ),
              BlocBuilder<TableCubit, TableState>(
                builder: (context, state) {
                  if (state is TableLoaded && state.tables.isNotEmpty) {
                    return IconButton(
                      onPressed: () async {
                        TableScreenActions.printAllTableQrCards(
                          context,
                          state.tables,
                          prebuiltPdfBytes: state.prebuiltPdfBytes,
                          prebuiltColumnsPdfBytes:
                              state.prebuiltColumnsPdfBytes,
                        );
                      },
                      icon: const Icon(Icons.qr_code_rounded),
                      tooltip:
                          context.tr(
                            shared.LocaleKeys.printTableQrCardsTooltip,
                            track: shared.TrackConstants.tablePageTrack,
                          ) ??
                          'Print Table QR Cards PDF',
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
              IconButton(
                onPressed: () async {
                  TableScreenActions.openQrScanner(context);
                },
                icon: const Icon(Icons.qr_code_scanner_rounded),
                tooltip:
                    context.tr(
                      shared.LocaleKeys.scanTableQrTooltip,
                      track: shared.TrackConstants.tablePageTrack,
                    ) ??
                    'Scan Table QR Code',
              ),
              BlocBuilder<TableCubit, TableState>(
                builder: (context, state) {
                  if (state is TableLoaded) {
                    return IconButton(
                      onPressed: () async {
                        TableScreenActions.addNewTableInfo(context);
                      },
                      icon: Icon(Icons.add),
                      tooltip:
                          context.tr(
                            shared.LocaleKeys.addTableIconTooltipText,
                            track: shared.TrackConstants.tablePageTrack,
                          ) ??
                          'Add a new Table',
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
          body: BlocConsumer<TableCubit, TableState>(
            listener: (context, state) {
              if (state is TableError) {
                shared.DialogUtils.showAutoDismissDialog(
                  context: context,
                  title:
                      context.tr(
                        shared.LocaleKeys.commonError,
                        track: shared.TrackConstants.commonTrack,
                      ) ??
                      'Error',
                  descriptions: state.message,
                  titleIcon: const Icon(
                    Icons.error,
                    color: Colors.red,
                    size: 50,
                  ),
                );
              }
            },
            builder: (context, state) {
              if (state is TableInitial || state is TableLoading) {
                return const shared.LoadingPage();
              } else if (state is TableLoaded) {
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  child: state.isGridView
                      ? buildGridView(state.tables, context)
                      : buildListView(state.tables, state.isReorderAllowed),
                );
              } else if (state is TableError) {
                return shared.ErrorPage(
                  onPressedRetryButton: () async =>
                      TableScreenActions.onRetry(context),
                );
              } else {
                return Container();
              }
            },
          ),
        ),
      ),
    );
  }

  Widget buildGridView(List<TableInfo>? list, BuildContext context) {
    if (list == null || list.isEmpty) {
      return TableEmptyView(
        onAddNewTable: () => TableScreenActions.addNewTableInfo(context),
      );
    }
    return shared.ResponsiveLayout(
      mobile: _buildGridViewWidget(list, 2),
      tablet: _buildGridViewWidget(list, 4),
      desktop: _buildGridViewWidget(list, 6),
    );
  }

  Widget _buildGridViewWidget(List<TableInfo> list, int crossAxisCount) {
    return ReorderableGridView.builder(
      key: UniqueKey(),
      itemCount: list.length,
      padding: EdgeInsets.fromLTRB(10, 10, 10, 10),
      itemBuilder: (context, index) => buildGridItem(list[index], index, list),
      shrinkWrap: true,
      physics: const ClampingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,

      onReorder: (oldIndex, newIndex) async =>
          TableScreenActions.onReorder(context, oldIndex, newIndex),
      placeholderBuilder: (dragIndex, dropIndex, dragWidget) {
        return Container(
          key: UniqueKey(),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.tertiary),
            borderRadius: BorderRadius.circular(5.0),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5.0),
            child: const shared.FrostedGlassWidget(child: SizedBox()),
          ),
        );
      },
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        mainAxisExtent: 270,
      ),
    );
  }

  Widget buildGridItem(TableInfo model, int index, List<TableInfo>? list) {
    return TableGridItem(
      key: ValueKey(model.id), // Assign a unique key here
      model: model,
      index: index,
    );
  }

  Widget buildListView(List<TableInfo>? list, bool isReorderAllowedListView) {
    if (list == null || list.isEmpty) {
      return TableEmptyView(
        onAddNewTable: () => TableScreenActions.addNewTableInfo(context),
      );
    }
    return shared.ResponsiveLayout(
      mobile: _buildListViewWidget(list, isReorderAllowedListView),
      tablet: _buildListViewWidget(list, isReorderAllowedListView),
      desktop: _buildListViewWidget(list, isReorderAllowedListView),
    );
  }

  Widget _buildListViewWidget(
    List<TableInfo> list,
    bool isReorderAllowedListView,
  ) {
    final listWidget = ReorderableListView.builder(
      key: UniqueKey(),
      itemCount: list.length,
      buildDefaultDragHandles: isReorderAllowedListView,
      padding: EdgeInsets.fromLTRB(10, 10, 10, 10),
      shrinkWrap: true,
      itemBuilder: (context, index) =>
          buildListItem(list[index], index, list, isReorderAllowedListView),
      onReorderItem: (oldIndex, newIndex) async =>
          TableScreenActions.onReorder(context, oldIndex, newIndex),
      proxyDecorator: (child, index, animation) {
        return AnimatedBuilder(
          key: UniqueKey(),
          animation: animation,
          builder: (BuildContext context, Widget? child) {
            final double animValue = Curves.easeInOut.transform(
              animation.value,
            );
            final double scale = lerpDouble(1, 1.02, animValue)!;
            return Transform.scale(
              scale: scale,
              child: buildListItem(
                list[index],
                index,
                list,
                isReorderAllowedListView,
              ),
            );
          },
          child: child,
        );
      },
    );
    return listWidget;
  }

  Widget buildListItem(
    TableInfo model,
    int index,
    List<TableInfo>? list,
    bool isReorderAllowedListView,
  ) {
    return TableListItem(
      key: ValueKey(model.id),
      model: model,
      index: index,
      isReorderAllowedListView: isReorderAllowedListView,
    );
  }
}
