import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/waste_shelf_count_cubit/waste_shelf_count_cubit.dart';
import 'widget/shelf_count_tab.dart';
import 'widget/waste_log_tab.dart';

class WasteAndShelfCountPage extends StatefulWidget {
  final int initialTabIndex;
  final int? initialInventoryId;

  const WasteAndShelfCountPage({
    super.key,
    this.initialTabIndex = 0,
    this.initialInventoryId,
  });

  @override
  State<WasteAndShelfCountPage> createState() => _WasteAndShelfCountPageState();
}

class _WasteAndShelfCountPageState extends State<WasteAndShelfCountPage> {
  late final ValueNotifier<int> _tabIndexNotifier;

  @override
  void initState() {
    super.initState();
    _tabIndexNotifier = ValueNotifier<int>(widget.initialTabIndex);
  }

  @override
  void dispose() {
    _tabIndexNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            context.tr(
                  shared.LocaleKeys.inventoryWasteCountTitle,
                  track: shared.TrackConstants.inventoryPageTrack,
                ) ??
                'Waste & Shelf Count',
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip:
                  context.tr(
                    shared.LocaleKeys.commonRefresh,
                    track: shared.TrackConstants.commonTrack,
                  ) ??
                  'Refresh',
              onPressed: () {
                context.read<WasteShelfCountCubit>().loadData(
                  initialSelectedInventoryId: widget.initialInventoryId,
                );
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: ValueListenableBuilder<int>(
                valueListenable: _tabIndexNotifier,
                builder: (context, selectedTab, _) {
                  return SegmentedButton<int>(
                    segments: [
                      ButtonSegment<int>(
                        value: 0,
                        icon: const Icon(Icons.delete_sweep_outlined),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.inventoryWasteTabLabel,
                                track: shared.TrackConstants.inventoryPageTrack,
                              ) ??
                              'Log Food Waste',
                        ),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        icon: const Icon(Icons.fact_check_outlined),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.inventoryShelfCountTabLabel,
                                track: shared.TrackConstants.inventoryPageTrack,
                              ) ??
                              'Quick Shelf Count',
                        ),
                      ),
                    ],
                    selected: {selectedTab},
                    onSelectionChanged: (selection) {
                      _tabIndexNotifier.value = selection.first;
                    },
                  );
                },
              ),
            ),
            Expanded(
              child: BlocBuilder<WasteShelfCountCubit, WasteShelfCountState>(
                builder: (context, state) {
                  if (state is WasteShelfCountInitial ||
                      state is WasteShelfCountLoading) {
                    return const shared.LoadingPage();
                  }
                  if (state is WasteShelfCountError) {
                    return shared.ErrorPage(
                      errorMsg: state.message,
                      onPressedRetryButton: () {
                        context.read<WasteShelfCountCubit>().loadData(
                          initialSelectedInventoryId: widget.initialInventoryId,
                        );
                      },
                    );
                  }
                  if (state is WasteShelfCountLoaded) {
                    return ValueListenableBuilder<int>(
                      valueListenable: _tabIndexNotifier,
                      builder: (context, selectedTab, _) {
                        return selectedTab == 0
                            ? WasteLogTab(state: state)
                            : ShelfCountTab(state: state);
                      },
                    );
                  }
                  return const shared.LoadingPage();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
