import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:coozy_the_cafe/packages/inventory/domain/entities/inventory_item.dart';

import '../../../../domain/entities/waste_and_shelf_count_models.dart';
import '../../../bloc/waste_shelf_count_cubit/waste_shelf_count_cubit.dart';
import '../waste_and_shelf_count_actions.dart';
import 'recent_shelf_count_sheet.dart';
import 'waste_shelf_count_empty_view.dart';

class ShelfCountTab extends StatefulWidget {
  final WasteShelfCountLoaded state;

  const ShelfCountTab({super.key, required this.state});

  @override
  State<ShelfCountTab> createState() => _ShelfCountTabState();
}

class _ShelfCountTabState extends State<ShelfCountTab> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _sessionNoteController = TextEditingController();
  final FocusNode _sessionNoteFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  final Map<int, TextEditingController> _qtyControllers = {};
  final Map<int, FocusNode> _qtyFocusNodes = {};

  @override
  void dispose() {
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _sessionNoteController.clear();
    _sessionNoteController.dispose();
    _sessionNoteFocusNode.dispose();
    _scrollController.dispose();
    for (final c in _qtyControllers.values) {
      c.dispose();
    }
    for (final f in _qtyFocusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(int id, double? draftValue) {
    final existing = _qtyControllers[id];
    if (existing != null) {
      final focus = _qtyFocusNodes[id];
      final isFocused = focus?.hasFocus ?? false;
      if (!isFocused) {
        final targetText = draftValue == null
            ? ''
            : WasteAndShelfCountActions.formatQty(draftValue);
        if (existing.text != targetText) {
          existing.text = targetText;
        }
      }
      return existing;
    }
    final ctrl = TextEditingController(
      text: draftValue == null
          ? ''
          : WasteAndShelfCountActions.formatQty(draftValue),
    );
    _qtyControllers[id] = ctrl;
    _qtyFocusNodes[id] = FocusNode();
    return ctrl;
  }

  FocusNode _focusNodeFor(int id) {
    return _qtyFocusNodes.putIfAbsent(id, () => FocusNode());
  }

  Future<void> _submitBatch(BuildContext context) async {
    final cubit = context.read<WasteShelfCountCubit>();
    final note = _sessionNoteController.text.trim();
    final result = await cubit.submitShelfCount(
      note: note.isEmpty ? null : note,
    );
    if (!context.mounted) return;
    if (result != null) {
      _sessionNoteController.clear();
      for (final c in _qtyControllers.values) {
        c.clear();
      }
      final msg = result.adjustedCount == 0
          ? (context.tr(
                  shared.LocaleKeys.inventoryShelfAppliedNoVariance,
                  track: shared.TrackConstants.inventoryPageTrack,
                  params: {'unchanged': '${result.unchangedCount}'},
                ) ??
                'All ${result.unchangedCount} counted ingredients already matched expected stock.')
          : (context.tr(
                  shared.LocaleKeys.inventoryShelfAppliedSuccess,
                  track: shared.TrackConstants.inventoryPageTrack,
                  params: {
                    'adjusted': '${result.adjustedCount}',
                    'unchanged': '${result.unchangedCount}',
                  },
                ) ??
                'Updated ${result.adjustedCount} ingredients from shelf count (${result.unchangedCount} matched).');
      shared.SnackBarUtils.showSuccess(context, message: msg);
    } else if (cubit.state is WasteShelfCountLoaded) {
      final err = (cubit.state as WasteShelfCountLoaded).actionError;
      if (err != null && err.isNotEmpty) {
        shared.SnackBarUtils.showError(context, message: err);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (state.items.isEmpty) {
      return WasteShelfCountEmptyView(
        icon: Icons.inventory_2_outlined,
        title:
            context.tr(
              shared.LocaleKeys.inventoryWasteNoItemsTitle,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'No Inventory Items Available',
        subtitle:
            context.tr(
              shared.LocaleKeys.inventoryWasteNoItemsSubtitle,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Add ingredients to your inventory first before logging waste or running a shelf count.',
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final summary = state.draftSummary;
    final filteredItems = state.filteredShelfItems;
    final isMobile = shared.ResponsiveLayout.isMobile(context);
    final isDesktop = shared.ResponsiveLayout.isDesktop(context);

    final searchField = TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      autocorrect: false,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _searchFocusNode.unfocus(),
      onChanged: (val) =>
          context.read<WasteShelfCountCubit>().setSearchQuery(val),
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: const Icon(Icons.search),
        hintText:
            context.tr(
              shared.LocaleKeys.inventoryShelfSearchHint,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Search ingredients to count...',
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchController,
          builder: (context, val, _) {
            if (val.text.isEmpty) return const SizedBox.shrink();
            return IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _searchController.clear();
                context.read<WasteShelfCountCubit>().setSearchQuery('');
              },
            );
          },
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    final diffChip = FilterChip(
      selected: state.onlyDiscrepancies,
      label: Text(
        context.tr(
              shared.LocaleKeys.inventoryShelfOnlyDiffFilter,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Changes Only',
      ),
      onSelected: (_) =>
          context.read<WasteShelfCountCubit>().toggleOnlyDiscrepancies(),
    );

    final headerControls = Padding(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 12 : 16,
        12,
        isMobile ? 12 : 16,
        8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 380) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField,
                    const SizedBox(height: 8),
                    Align(alignment: Alignment.centerLeft, child: diffChip),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: searchField),
                  const SizedBox(width: 8),
                  diffChip,
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Chip(
                label: Text(
                  context.tr(
                        shared.LocaleKeys.inventoryShelfCountedProgress,
                        track: shared.TrackConstants.inventoryPageTrack,
                        params: {
                          'counted': NumberFormat.decimalPattern().format(
                            summary.countedItems,
                          ),
                          'total': NumberFormat.decimalPattern().format(
                            summary.totalItems,
                          ),
                        },
                      ) ??
                      '${NumberFormat.decimalPattern().format(summary.countedItems)} / ${NumberFormat.decimalPattern().format(summary.totalItems)} Counted',
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (summary.discrepancyItems > 0)
                Chip(
                  backgroundColor: scheme.errorContainer.withValues(alpha: 0.6),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.inventoryShelfChangesCount,
                          track: shared.TrackConstants.inventoryPageTrack,
                          params: {
                            'count': NumberFormat.decimalPattern().format(
                              summary.discrepancyItems,
                            ),
                          },
                        ) ??
                        '${NumberFormat.decimalPattern().format(summary.discrepancyItems)} Changes',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onErrorContainer,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: state.isSubmitting
                    ? null
                    : () => context
                          .read<WasteShelfCountCubit>()
                          .prefillAllExpected(),
                icon: const Icon(Icons.done_all, size: 16),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.inventoryShelfMatchRemainingBtn,
                        track: shared.TrackConstants.inventoryPageTrack,
                      ) ??
                      'Mark Uncounted as Match',
                ),
              ),
              ActionChip(
                avatar: const Icon(Icons.history, size: 16),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.inventoryShelfHistoryBtn,
                        track: shared.TrackConstants.inventoryPageTrack,
                        params: {
                          'count': NumberFormat.decimalPattern().format(
                            state.recentShelfCountLogs.length,
                          ),
                        },
                      ) ??
                      'History (${NumberFormat.decimalPattern().format(state.recentShelfCountLogs.length)})',
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  shared.showResponsiveModal<void>(
                    context: context,
                    title:
                        context.tr(
                          shared.LocaleKeys.inventoryShelfRecentTitle,
                          track: shared.TrackConstants.inventoryPageTrack,
                        ) ??
                        'Recent Shelf Count Adjustments',
                    child: RecentShelfCountSheet(
                      logs: state.recentShelfCountLogs,
                      items: state.items,
                    ),
                  );
                },
              ),
              if (summary.countedItems > 0)
                TextButton(
                  onPressed: state.isSubmitting
                      ? null
                      : () {
                          context
                              .read<WasteShelfCountCubit>()
                              .clearDraftCounts();
                          for (final c in _qtyControllers.values) {
                            c.clear();
                          }
                        },
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.inventoryShelfClearDraftBtn,
                          track: shared.TrackConstants.inventoryPageTrack,
                        ) ??
                        'Clear',
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    final desktopRowCount = (filteredItems.length + 1) ~/ 2;

    return Column(
      children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: PrimaryScrollController(
                controller: _scrollController,
                child: Scrollbar(
                  controller: _scrollController,
                  interactive: true,
                  child: CustomScrollView(
                    controller: _scrollController,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(child: headerControls),
                      if (filteredItems.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: WasteShelfCountEmptyView(
                            icon: Icons.search_off_rounded,
                            title:
                                context.tr(
                                  shared.LocaleKeys.inventoryShelfEmptyTitle,
                                  track:
                                      shared.TrackConstants.inventoryPageTrack,
                                ) ??
                                'No Matching Ingredients',
                            subtitle:
                                context.tr(
                                  shared.LocaleKeys.inventoryShelfEmptySubtitle,
                                  track:
                                      shared.TrackConstants.inventoryPageTrack,
                                ) ??
                                'No active inventory items match your search or filter.',
                          ),
                        )
                      else
                        SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isMobile ? 12 : 16,
                            vertical: 4,
                          ),
                          sliver: SliverList.builder(
                            addAutomaticKeepAlives: false,
                            addRepaintBoundaries: true,
                            itemCount: isDesktop
                                ? desktopRowCount
                                : filteredItems.length,
                            itemBuilder: (context, index) {
                              if (!isDesktop) {
                                return _buildItemCountCard(
                                  context,
                                  filteredItems[index],
                                  state,
                                );
                              }
                              final firstIdx = index * 2;
                              final secondIdx = firstIdx + 1;
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildItemCountCard(
                                      context,
                                      filteredItems[firstIdx],
                                      state,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: secondIdx < filteredItems.length
                                        ? _buildItemCountCard(
                                            context,
                                            filteredItems[secondIdx],
                                            state,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        _buildBottomBar(context, state, summary),
      ],
    );
  }

  Widget _buildItemCountCard(
    BuildContext context,
    InventoryItem item,
    WasteShelfCountLoaded state,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final id = item.id;
    if (id == null) return const SizedBox.shrink();

    final expected = item.currentStock ?? 0.0;
    final unit = item.purchaseUnit ?? '';
    final entered = state.countedByItemId[id];
    final controller = _controllerFor(id, entered);
    final focusNode = _focusNodeFor(id);

    double? variance;
    if (entered != null) {
      variance = WasteAndShelfCountCalculator.calculateVariance(
        expectedStock: expected,
        countedStock: entered,
      );
    }

    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final qtyField = TextField(
      controller: controller,
      focusNode: focusNode,
      textInputAction: TextInputAction.done,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      style: theme.textTheme.bodyMedium?.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        labelText:
            context.tr(
              shared.LocaleKeys.inventoryShelfCountedInputLabel,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Counted',
        suffixText: unit,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onChanged: (raw) {
        final trimmed = raw.trim();
        if (trimmed.isEmpty) {
          context.read<WasteShelfCountCubit>().setCountForItem(id, null);
          return;
        }
        final parsed = double.tryParse(trimmed);
        if (parsed != null) {
          context.read<WasteShelfCountCubit>().setCountForItem(id, parsed);
        }
      },
    );

    final controls = Row(
      mainAxisSize: isMobile ? MainAxisSize.max : MainAxisSize.min,
      children: [
        isMobile
            ? Expanded(child: qtyField)
            : SizedBox(width: 140, child: qtyField),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: state.isSubmitting
              ? null
              : () {
                  controller.text = WasteAndShelfCountActions.formatQty(
                    expected,
                  );
                  context.read<WasteShelfCountCubit>().matchExpectedForItem(
                    item,
                  );
                },
          child: Text(
            context.tr(
                  shared.LocaleKeys.inventoryShelfMatchBtn,
                  track: shared.TrackConstants.inventoryPageTrack,
                ) ??
                'Match',
          ),
        ),
      ],
    );

    final headerInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ).inExpandedRow(),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              context.tr(
                    shared.LocaleKeys.inventoryShelfExpectedLabel,
                    track: shared.TrackConstants.inventoryPageTrack,
                    params: {
                      'qty': WasteAndShelfCountActions.formatQty(expected),
                      'unit': unit,
                    },
                  ) ??
                  'Expected: ${WasteAndShelfCountActions.formatQty(expected)} $unit',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (variance != null) _buildVarianceBadge(context, variance, unit),
          ],
        ),
      ],
    );

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: variance != null && variance != 0
              ? scheme.primary.withValues(alpha: 0.6)
              : scheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [headerInfo, const SizedBox(height: 10), controls],
              )
            : Row(
                children: [
                  Expanded(child: headerInfo),
                  const SizedBox(width: 12),
                  controls,
                ],
              ),
      ),
    );
  }

  Widget _buildVarianceBadge(
    BuildContext context,
    double variance,
    String unit,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (variance == 0.0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: scheme.primaryContainer.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          context.tr(
                shared.LocaleKeys.inventoryShelfVarianceMatch,
                track: shared.TrackConstants.inventoryPageTrack,
              ) ??
              'Matches',
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final isPositive = variance > 0;
    final absStr = WasteAndShelfCountActions.formatQty(variance.abs());
    final label = isPositive
        ? (context.tr(
                shared.LocaleKeys.inventoryShelfVariancePlus,
                track: shared.TrackConstants.inventoryPageTrack,
                params: {'qty': '$absStr $unit'.trim()},
              ) ??
              '+$absStr $unit extra')
        : (context.tr(
                shared.LocaleKeys.inventoryShelfVarianceMinus,
                track: shared.TrackConstants.inventoryPageTrack,
                params: {'qty': '$absStr $unit'.trim()},
              ) ??
              '-$absStr $unit missing');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: (isPositive ? scheme.tertiaryContainer : scheme.errorContainer)
            .withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: isPositive
              ? scheme.onTertiaryContainer
              : scheme.onErrorContainer,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    WasteShelfCountLoaded state,
    ShelfCountDraftSummary summary,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final submitBtn = FilledButton.icon(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
      onPressed: (state.isSubmitting || summary.countedItems == 0)
          ? null
          : () => _submitBatch(context),
      icon: state.isSubmitting
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: scheme.onPrimary,
              ),
            )
          : const Icon(Icons.fact_check_outlined),
      label: Text(
        summary.discrepancyItems > 0
            ? (context.tr(
                    shared.LocaleKeys.inventoryShelfApplyBtn,
                    track: shared.TrackConstants.inventoryPageTrack,
                    params: {'count': '${summary.discrepancyItems}'},
                  ) ??
                  'Apply Shelf Count (${summary.discrepancyItems})')
            : (context.tr(
                    shared.LocaleKeys.inventoryShelfNoChangesApplyBtn,
                    track: shared.TrackConstants.inventoryPageTrack,
                  ) ??
                  'Save Count (0 Changes)'),
      ),
    );

    final noteField = TextField(
      controller: _sessionNoteController,
      focusNode: _sessionNoteFocusNode,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _sessionNoteFocusNode.unfocus(),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        labelText:
            context.tr(
              shared.LocaleKeys.inventoryShelfSessionNoteLabel,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'Count Session Note (Optional)',
        hintText:
            context.tr(
              shared.LocaleKeys.inventoryShelfSessionNoteHint,
              track: shared.TrackConstants.inventoryPageTrack,
            ) ??
            'e.g., Closing shift check',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );

    return Container(
      padding: EdgeInsets.fromLTRB(
        isMobile ? 12 : 14,
        isMobile ? 12 : 14,
        isMobile ? 12 : 14,
        (isMobile ? 12 : 14) + MediaQuery.viewPaddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: isMobile
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [noteField, const SizedBox(height: 10), submitBtn],
                )
              : Row(
                  children: [
                    Expanded(child: noteField),
                    const SizedBox(width: 12),
                    submitBtn,
                  ],
                ),
        ),
      ),
    );
  }
}
