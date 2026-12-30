import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/invoice_management/invoice_management.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../cubit/today_invoices_cubit.dart';
import 'today_invoices_actions.dart';
import 'widget/today_date_navigator_header.dart';
import 'widget/today_invoice_card.dart';
import 'widget/today_invoices_empty_view.dart';
import 'widget/today_invoices_skeleton.dart';

class _TodayDaySection {
  const _TodayDaySection({required this.dayKey, required this.items});

  final String dayKey;
  final List<InvoiceEntity> items;
}

class TodayInvoicesPage extends StatefulWidget {
  const TodayInvoicesPage({super.key});

  @override
  State<TodayInvoicesPage> createState() => _TodayInvoicesPageState();
}

class _TodayInvoicesPageState extends State<TodayInvoicesPage>
    with AutomaticKeepAliveClientMixin {
  late final ScrollController _scrollController;
  final Map<int, ({GlobalKey key, String dayKey})> _itemKeys = {};
  final GlobalKey _viewportKey = GlobalKey();
  int _lastResolvedPageSize = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<TodayInvoicesCubit>();
      final pageSize = _resolvePageSize(context);
      _lastResolvedPageSize = pageSize;
      if (cubit.state is TodayInvoicesInitial) {
        cubit.loadInitial(pageSize: pageSize);
      } else {
        cubit.updatePageSize(pageSize);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pageSize = _resolvePageSize(context);
    if (_lastResolvedPageSize != 0 && pageSize != _lastResolvedPageSize) {
      _lastResolvedPageSize = pageSize;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<TodayInvoicesCubit>().updatePageSize(pageSize);
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  int _resolveColumns(BuildContext context) {
    if (shared.ResponsiveLayout.isDesktop(context)) return 3;
    if (shared.ResponsiveLayout.isTablet(context)) return 2;
    return 1;
  }

  int _resolvePageSize(BuildContext context) {
    if (shared.ResponsiveLayout.isDesktop(context)) return 20;
    if (shared.ResponsiveLayout.isTablet(context)) return 15;
    return 10;
  }

  void _onScroll() {
    if (!_scrollController.hasClients || !mounted) return;
    final cubit = context.read<TodayInvoicesCubit>();
    final state = cubit.state;
    if (state is! TodayInvoicesLoaded) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 280) {
      cubit.loadMore();
    }

    // Track which mounted row sits directly beneath the pinned header so tall
    // days whose top divider has scrolled off-screen never snap back to Today.
    final viewportBox =
        _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (viewportBox == null) return;
    final isRolledOver =
        state.activeHeadingDayKey.compareTo(state.anchorDayKey) < 0;
    final headerOffset =
        TodayDateNavigatorHeaderDelegate.baseHeight +
        (isRolledOver
            ? TodayDateNavigatorHeaderDelegate.rolloverExtraHeight
            : 0.0);
    final thresholdY = viewportBox.localToGlobal(Offset.zero).dy + headerOffset;

    String? bestDay;
    double? bestDistance;
    for (final entry in _itemKeys.values) {
      final ctx = entry.key.currentContext;
      final box = ctx?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) continue;
      final topY = box.localToGlobal(Offset.zero).dy;
      final bottomY = topY + box.size.height;
      if (bottomY > thresholdY) {
        final distance = (topY - thresholdY).abs();
        if (bestDistance == null || distance < bestDistance) {
          bestDistance = distance;
          bestDay = entry.dayKey;
        }
      }
    }
    if (bestDay != null) {
      cubit.updateActiveHeadingDay(bestDay);
    }
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  List<_TodayDaySection> _groupByDay(List<InvoiceEntity> invoices) {
    final sections = <_TodayDaySection>[];
    for (final invoice in invoices) {
      final key = (invoice.dayKey != null && invoice.dayKey!.isNotEmpty)
          ? invoice.dayKey!
          : (InvoiceDateKeys.dayKeyFromIso(invoice.createdDate) ?? '');
      if (sections.isEmpty || sections.last.dayKey != key) {
        sections.add(_TodayDaySection(dayKey: key, items: [invoice]));
      } else {
        sections.last.items.add(invoice);
      }
    }
    return sections;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final columns = _resolveColumns(context);
    final todayKey = InvoiceDateKeys.toLocalDayKey(DateTime.now());
    final bottomInset = math.max(
      16.0,
      MediaQuery.viewPaddingOf(context).bottom,
    );

    return SafeArea(
      bottom: false,
      child: BlocBuilder<TodayInvoicesCubit, TodayInvoicesState>(
        builder: (context, state) {
          if (state is TodayInvoicesUnauthorized) {
            return const shared.UnauthorizedPage(showGoBackButton: false);
          }

          if (state is TodayInvoicesError) {
            return shared.ErrorPage(
              errorMsg: state.message,
              onPressedRetryButton: () =>
                  context.read<TodayInvoicesCubit>().refreshManual(),
            );
          }

          final cubit = context.read<TodayInvoicesCubit>();
          final anchorDayKey = switch (state) {
            TodayInvoicesLoaded s => s.anchorDayKey,
            TodayInvoicesLoading s => s.anchorDayKey,
            _ => todayKey,
          };
          final activeHeadingDayKey = switch (state) {
            TodayInvoicesLoaded s => s.activeHeadingDayKey,
            _ => anchorDayKey,
          };
          final isTodayAnchor = anchorDayKey == todayKey;
          final isRolledOver =
              state is TodayInvoicesLoaded &&
              activeHeadingDayKey.compareTo(anchorDayKey) < 0;
          final activeSummary = state is TodayInvoicesLoaded
              ? state.summaryFor(activeHeadingDayKey)
              : null;

          final List<_TodayDaySection> sections = state is TodayInvoicesLoaded
              ? _groupByDay(state.invoices)
              : const [];

          // Keep item GlobalKeys scoped strictly to currently loaded invoices.
          final activeItemIds = <int>{};
          for (final section in sections) {
            for (final invoice in section.items) {
              activeItemIds.add(invoice.id);
              final existing = _itemKeys[invoice.id];
              _itemKeys[invoice.id] = (
                key: existing?.key ?? GlobalKey(),
                dayKey: section.dayKey,
              );
            }
          }
          _itemKeys.removeWhere((id, _) => !activeItemIds.contains(id));

          return PrimaryScrollController(
            controller: _scrollController,
            child: Scrollbar(
              controller: _scrollController,
              child: RefreshIndicator(
                onRefresh: cubit.refreshManual,
                child: CustomScrollView(
                  key: _viewportKey,
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: TodayDateNavigatorHeaderDelegate(
                        anchorDayKey: anchorDayKey,
                        activeHeadingDayKey: activeHeadingDayKey,
                        isTodayAnchor: isTodayAnchor,
                        activeSummary: activeSummary,
                        isRolledOver: isRolledOver,
                        onPrevDay: () {
                          _scrollToTop();
                          cubit.stepDay(-1);
                        },
                        onNextDay: () {
                          _scrollToTop();
                          cubit.stepDay(1);
                        },
                        onPickDate: () => TodayInvoicesActions.pickAnchorDate(
                          context,
                          currentDayKey: anchorDayKey,
                        ),
                        onBackToAnchor: () {
                          cubit.updateActiveHeadingDay(anchorDayKey);
                          _scrollToTop();
                        },
                      ),
                    ),
                    if (state is TodayInvoicesInitial ||
                        state is TodayInvoicesLoading)
                      TodayInvoicesSkeletonSliver(columns: columns)
                    else if (state is TodayInvoicesLoaded &&
                        state.isAnchorDayEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: TodayInvoicesEmptyView(
                          anchorDayKey: anchorDayKey,
                          isTodayAnchor: isTodayAnchor,
                          onViewPreviousDay: () => cubit.stepDay(-1),
                          onJumpToToday: () => cubit.selectAnchorDay(todayKey),
                        ),
                      )
                    else if (state is TodayInvoicesLoaded) ...[
                      for (var sIdx = 0; sIdx < sections.length; sIdx++)
                        ..._buildDaySectionSlivers(
                          context,
                          section: sections[sIdx],
                          isFirstSection: sIdx == 0,
                          columns: columns,
                          summary: state.summaryFor(sections[sIdx].dayKey),
                          expandedSplitIds: state.expandedSplitInvoiceIds,
                          onToggleSplit: cubit.toggleSplitExpanded,
                        ),
                      if (state.isFetchingMore)
                        TodayInvoicesSkeletonSliver(
                          columns: columns,
                          isFooter: true,
                        )
                      else if (!state.hasMore && state.invoices.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Center(
                              child: Text(
                                context.tr(
                                      shared.LocaleKeys.todayTabAllLoaded,
                                      track:
                                          shared.TrackConstants.homePageTrack,
                                      params: {
                                        'count': '${state.invoices.length}',
                                      },
                                    ) ??
                                    'All ${state.invoices.length} invoices loaded',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                            ),
                          ),
                        ),
                    ],
                    SliverToBoxAdapter(child: SizedBox(height: bottomInset)),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildDaySectionSlivers(
    BuildContext context, {
    required _TodayDaySection section,
    required bool isFirstSection,
    required int columns,
    required DailyInvoiceSummaryEntity? summary,
    required Set<int> expandedSplitIds,
    required ValueChanged<int> onToggleSplit,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final dayHeading = formatTodayTabDayHeading(context, section.dayKey);
    final receivedStr = summary != null
        ? core.CurrencyFormatter.format(value: summary.receivedTotal)
        : '';

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, isFirstSection ? 10 : 14, 12, 6),
          child: isFirstSection
              ? const SizedBox.shrink()
              : Row(
                  children: [
                    Expanded(child: Divider(color: colorScheme.outlineVariant)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          receivedStr.isNotEmpty
                              ? '$dayHeading · $receivedStr'
                              : dayHeading,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSecondaryContainer,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: colorScheme.outlineVariant)),
                  ],
                ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        sliver: SliverMasonryGrid(
          gridDelegate: SliverSimpleGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
          ),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final invoice = section.items[index];
              final itemKey = _itemKeys[invoice.id]?.key;
              return KeyedSubtree(
                key: itemKey,
                child: TodayInvoiceCard(
                  invoice: invoice,
                  isSplitExpanded: expandedSplitIds.contains(invoice.id),
                  onTap: () =>
                      TodayInvoicesActions.onInvoiceTapped(context, invoice),
                  onToggleSplit: () => onToggleSplit(invoice.id),
                ),
              );
            },
            childCount: section.items.length,
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: true,
          ),
        ),
      ),
    ];
  }
}
