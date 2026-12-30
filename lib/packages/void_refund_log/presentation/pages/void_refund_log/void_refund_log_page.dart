import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:intl/intl.dart';

import '../../bloc/void_refund_log_cubit.dart';
import '../../../domain/entities/void_refund_log_models.dart';
import 'void_refund_log_actions.dart';
import 'widget/void_refund_empty_view.dart';
import 'widget/void_refund_log_card.dart';
import 'widget/void_refund_summary_bar.dart';

class VoidRefundLogPage extends StatefulWidget {
  const VoidRefundLogPage({super.key});

  @override
  State<VoidRefundLogPage> createState() => _VoidRefundLogPageState();
}

class _VoidRefundLogPageState extends State<VoidRefundLogPage> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _filterLabel(BuildContext context, VoidRefundEventType type) {
    switch (type) {
      case VoidRefundEventType.all:
        return context.tr(
              shared.LocaleKeys.voidRefundLogFilterAll,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'All';
      case VoidRefundEventType.itemVoid:
        return context.tr(
              shared.LocaleKeys.voidRefundLogFilterItemVoid,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Removed Items';
      case VoidRefundEventType.orderCancel:
        return context.tr(
              shared.LocaleKeys.voidRefundLogFilterOrderCancel,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Cancelled Orders';
      case VoidRefundEventType.invoiceVoid:
        return context.tr(
              shared.LocaleKeys.voidRefundLogFilterInvoiceVoid,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Voided Bills';
      case VoidRefundEventType.refund:
        return context.tr(
              shared.LocaleKeys.voidRefundLogFilterRefund,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Refunds';
      case VoidRefundEventType.invoiceEdit:
        return context.tr(
              shared.LocaleKeys.voidRefundLogFilterInvoiceEdit,
              track: shared.TrackConstants.voidRefundLogPageTrack,
            ) ??
            'Bill Edits';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    return SafeArea(
      bottom: false,
      child: PrimaryScrollController(
        controller: _scrollController,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => VoidRefundLogActions.handleBack(context),
            ),
            title: Text(
              context.tr(
                    shared.LocaleKeys.voidRefundLogAppbarTitle,
                    track: shared.TrackConstants.voidRefundLogPageTrack,
                  ) ??
                  'Void & Refund Log',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              BlocBuilder<VoidRefundLogCubit, VoidRefundLogState>(
                builder: (context, state) {
                  final hasDateRange =
                      state is VoidRefundLogLoaded && state.dateRange != null;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip:
                            context.tr(
                              shared.LocaleKeys.voidRefundLogDateRangeFilter,
                              track:
                                  shared.TrackConstants.voidRefundLogPageTrack,
                            ) ??
                            'Filter by Date',
                        icon: Badge(
                          isLabelVisible: hasDateRange,
                          child: const Icon(Icons.date_range_outlined),
                        ),
                        onPressed: () =>
                            VoidRefundLogActions.pickDateRange(context),
                      ),
                      if (hasDateRange)
                        IconButton(
                          tooltip:
                              context.tr(
                                shared.LocaleKeys.voidRefundLogClearDate,
                                track: shared
                                    .TrackConstants
                                    .voidRefundLogPageTrack,
                              ) ??
                              'Clear Date',
                          icon: const Icon(Icons.event_busy_outlined),
                          onPressed: () => context
                              .read<VoidRefundLogCubit>()
                              .setDateRange(null),
                        ),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        tooltip:
                            context.tr(
                              shared.LocaleKeys.commonRefresh,
                              track: shared.TrackConstants.commonTrack,
                            ) ??
                            'Refresh',
                        onPressed: () =>
                            context.read<VoidRefundLogCubit>().startWatching(),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          body: BlocBuilder<VoidRefundLogCubit, VoidRefundLogState>(
            builder: (context, state) {
              if (state is VoidRefundLogInitial ||
                  state is VoidRefundLogLoading) {
                return const shared.LoadingPage();
              }

              if (state is VoidRefundLogError) {
                return shared.ErrorPage(
                  errorMsg: state.message,
                  onPressedRetryButton: () =>
                      context.read<VoidRefundLogCubit>().startWatching(),
                );
              }

              if (state is! VoidRefundLogLoaded) {
                return const SizedBox.shrink();
              }

              final filtered = state.filteredLogs;
              final hasActiveFilters =
                  state.selectedType != VoidRefundEventType.all ||
                  state.searchQuery.trim().isNotEmpty ||
                  state.dateRange != null;

              return Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 12 : 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      border: Border(
                        bottom: BorderSide(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1400),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            VoidRefundSummaryBar(summary: state.summary),
                            const SizedBox(height: 12),
                            if (state.dateRange != null) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Chip(
                                  avatar: const Icon(
                                    Icons.calendar_today,
                                    size: 16,
                                  ),
                                  label: Text(
                                    '${core.DateUtil.formatReadable(state.dateRange!.start)} - ${core.DateUtil.formatReadable(state.dateRange!.end)}',
                                  ),
                                  onDeleted: () => context
                                      .read<VoidRefundLogCubit>()
                                      .setDateRange(null),
                                ),
                              ),
                            ],
                            TextField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              autocorrect: false,
                              onSubmitted: (_) => _searchFocusNode.unfocus(),
                              onChanged: (val) => context
                                  .read<VoidRefundLogCubit>()
                                  .setSearchQuery(val),
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                isDense: true,
                                prefixIcon: const Icon(Icons.search, size: 20),
                                suffixIcon:
                                    ValueListenableBuilder<TextEditingValue>(
                                      valueListenable: _searchController,
                                      builder: (context, val, _) {
                                        if (val.text.isEmpty) {
                                          return const SizedBox.shrink();
                                        }
                                        return IconButton(
                                          icon: const Icon(
                                            Icons.close,
                                            size: 18,
                                          ),
                                          onPressed: () {
                                            _searchController.clear();
                                            context
                                                .read<VoidRefundLogCubit>()
                                                .setSearchQuery('');
                                          },
                                        );
                                      },
                                    ),
                                hintText:
                                    context.tr(
                                      shared.LocaleKeys.voidRefundLogSearchHint,
                                      track: shared
                                          .TrackConstants
                                          .voidRefundLogPageTrack,
                                    ) ??
                                    'Search reason, dish, table, or notes...',
                                filled: true,
                                fillColor: colorScheme.surface,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: VoidRefundEventType.values.map((
                                  type,
                                ) {
                                  final count = NumberFormat.decimalPattern()
                                      .format(state.countForType(type));
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Builder(
                                      builder: (chipCtx) => FilterChip(
                                        label: Text(
                                          '${_filterLabel(context, type)} ($count)',
                                          style: const TextStyle(
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        selected: state.selectedType == type,
                                        onSelected: (_) {
                                          Scrollable.ensureVisible(
                                            chipCtx,
                                            alignment: 0.5,
                                            duration: const Duration(
                                              milliseconds: 250,
                                            ),
                                          );
                                          context
                                              .read<VoidRefundLogCubit>()
                                              .setEventTypeFilter(type);
                                        },
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Expanded(
                    child: filtered.isEmpty
                        ? VoidRefundEmptyView(
                            hasActiveFilters: hasActiveFilters,
                            onClearFilters: () {
                              _searchController.clear();
                              context.read<VoidRefundLogCubit>().clearFilters();
                            },
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              int crossAxisCount = 1;
                              if (constraints.maxWidth >= 1200) {
                                crossAxisCount = 3;
                              } else if (constraints.maxWidth >= 550) {
                                crossAxisCount = 2;
                              }
                              final bottomPadding =
                                  14.0 +
                                  MediaQuery.viewPaddingOf(context).bottom;
                              return Align(
                                alignment: Alignment.topCenter,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 1400,
                                  ),
                                  child: Scrollbar(
                                    controller: _scrollController,
                                    interactive: true,
                                    child: MasonryGridView.builder(
                                      controller: _scrollController,
                                      keyboardDismissBehavior:
                                          ScrollViewKeyboardDismissBehavior
                                              .onDrag,
                                      padding: EdgeInsets.fromLTRB(
                                        14,
                                        14,
                                        14,
                                        bottomPadding,
                                      ),
                                      gridDelegate:
                                          SliverSimpleGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: crossAxisCount,
                                          ),
                                      mainAxisSpacing: 10,
                                      crossAxisSpacing: 10,
                                      addAutomaticKeepAlives: false,
                                      addRepaintBoundaries: true,
                                      itemCount: filtered.length,
                                      itemBuilder: (context, index) =>
                                          VoidRefundLogCard(
                                            entry: filtered[index],
                                          ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
