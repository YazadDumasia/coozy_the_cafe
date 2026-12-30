import 'dart:async';

import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

import '../../bloc/walk_in_waitlist_cubit.dart';
import '../../../domain/entities/walk_in_waitlist_models.dart';
import 'walk_in_waitlist_actions.dart';
import 'widget/waitlist_empty_view.dart';
import 'widget/waitlist_entry_card.dart';
import 'widget/waitlist_seat_menu_toggle.dart';
import 'widget/walk_in_waitlist_app_bar_actions.dart';

class WalkInWaitlistPage extends StatefulWidget {
  /// Whether to render a standalone [AppBar] and top safe area.
  ///
  /// Keep `false` when embedded inside the Home tab bar.
  final bool showAppBar;

  const WalkInWaitlistPage({super.key, this.showAppBar = false});

  @override
  State<WalkInWaitlistPage> createState() => _WalkInWaitlistPageState();
}

class _WalkInWaitlistPageState extends State<WalkInWaitlistPage> {
  late final ScrollController _scrollController;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final ValueNotifier<DateTime> _nowNotifier;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    final initialState = context.read<WalkInWaitlistCubit>().state;
    _searchController = TextEditingController(
      text: initialState is WalkInWaitlistLoaded
          ? initialState.searchQuery
          : '',
    );
    _searchFocusNode = FocusNode();
    _nowNotifier = ValueNotifier<DateTime>(DateTime.now());
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        _nowNotifier.value = DateTime.now();
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _nowNotifier.dispose();
    _scrollController.dispose();
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final scaffold = Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: widget.showAppBar
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => WalkInWaitlistActions.handleBack(context),
              ),
              title: Text(
                context.tr(
                      shared.LocaleKeys.walkInWaitlistAppbarTitle,
                      track: shared.TrackConstants.walkInWaitlistPageTrack,
                    ) ??
                    'Walk-In Waitlist',
              ),
              actions: const [WalkInWaitlistAppBarActions()],
            )
          : null,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => WalkInWaitlistActions.onAddGuest(context),
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(
          context.tr(
                shared.LocaleKeys.walkInWaitlistAddBtn,
                track: shared.TrackConstants.walkInWaitlistPageTrack,
              ) ??
              'Add Guest',
        ),
      ),
      body: BlocConsumer<WalkInWaitlistCubit, WalkInWaitlistState>(
        listener: (context, state) {
          if (state is WalkInWaitlistLoaded && state.snackMessage != null) {
            if (state.isErrorSnack) {
              shared.SnackBarUtils.showError(
                context,
                message: state.snackMessage!,
              );
            } else {
              shared.SnackBarUtils.showInfo(
                context,
                message: state.snackMessage!,
              );
            }
            context.read<WalkInWaitlistCubit>().clearSnack();
          }
        },
        builder: (context, state) {
          if (state is WalkInWaitlistInitial ||
              state is WalkInWaitlistLoading) {
            return const shared.LoadingPage(isEmbedded: true);
          }

          if (state is WalkInWaitlistError) {
            return shared.ErrorPage(
              errorMsg: state.message,
              onPressedRetryButton: () =>
                  context.read<WalkInWaitlistCubit>().startWatching(),
            );
          }

          if (state is! WalkInWaitlistLoaded) {
            return const SizedBox.shrink();
          }

          final filtered = state.filteredEntries;
          final hasActiveFilters =
              state.statusFilter != WaitlistStatusFilter.waiting ||
              state.searchQuery.trim().isNotEmpty;

          return Column(
            children: [
              // Header summary + search + status filters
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
                      color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1400),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  _SummaryPill(
                                    icon: Icons.groups,
                                    label:
                                        context.tr(
                                          shared
                                              .LocaleKeys
                                              .walkInWaitlistTotalGuestsWaiting,
                                          track: shared
                                              .TrackConstants
                                              .walkInWaitlistPageTrack,
                                          params: {
                                            'count':
                                                '${state.totalWaitingGuests}',
                                          },
                                        ) ??
                                        '${state.totalWaitingGuests} guests waiting',
                                    backgroundColor:
                                        colorScheme.primaryContainer,
                                    foregroundColor:
                                        colorScheme.onPrimaryContainer,
                                  ),
                                  _SummaryPill(
                                    icon: Icons.table_restaurant,
                                    label:
                                        context.tr(
                                          shared
                                              .LocaleKeys
                                              .walkInWaitlistOpenTablesCount,
                                          track: shared
                                              .TrackConstants
                                              .walkInWaitlistPageTrack,
                                          params: {
                                            'count':
                                                '${state.vacantTables.length}',
                                          },
                                        ) ??
                                        '${state.vacantTables.length} Open Tables',
                                    backgroundColor:
                                        state.vacantTables.isNotEmpty
                                        ? colorScheme.secondaryContainer
                                        : colorScheme.errorContainer,
                                    foregroundColor:
                                        state.vacantTables.isNotEmpty
                                        ? colorScheme.onSecondaryContainer
                                        : colorScheme.onErrorContainer,
                                  ),
                                ],
                              ),
                              WaitlistSeatMenuToggle(
                                enabled: state.navigateToMenuOnSeat,
                                onChanged: (enabled) => context
                                    .read<WalkInWaitlistCubit>()
                                    .setNavigateToMenuOnSeat(enabled),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (isMobile) ...[
                          _buildSearchField(context, colorScheme),
                          const SizedBox(height: 10),
                          _buildStatusFilterChips(context, state),
                        ] else
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: _buildSearchField(context, colorScheme),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 3,
                                child: _buildStatusFilterChips(context, state),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // Main Waitlist Body
              Expanded(
                child: filtered.isEmpty
                    ? WaitlistEmptyView(
                        hasActiveFilters: hasActiveFilters,
                        onClearFilters: () {
                          _searchController.clear();
                          context.read<WalkInWaitlistCubit>().clearFilters();
                        },
                        onAddGuest: () =>
                            WalkInWaitlistActions.onAddGuest(context),
                      )
                    : ValueListenableBuilder<DateTime>(
                        valueListenable: _nowNotifier,
                        builder: (context, now, _) {
                          return LayoutBuilder(
                            builder: (context, constraints) {
                              int crossAxisCount = 1;
                              if (constraints.maxWidth >= 1200) {
                                crossAxisCount = 3;
                              } else if (constraints.maxWidth >= 650) {
                                crossAxisCount = 2;
                              }
                              final bottomPadding =
                                  88.0 +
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
                                      itemBuilder: (context, index) {
                                        final entry = filtered[index];
                                        return WaitlistEntryCard(
                                          entry: entry,
                                          queuePosition: state.queuePositionOf(
                                            entry,
                                          ),
                                          now: now,
                                          navigateToMenuOnSeat:
                                              state.navigateToMenuOnSeat,
                                          onSeatGuests: () =>
                                              WalkInWaitlistActions.onSeatGuests(
                                                context,
                                                entry: entry,
                                                tables: state.tables,
                                                navigateToMenuOnSeat:
                                                    state.navigateToMenuOnSeat,
                                              ),
                                          onNotifyGuest: () => context
                                              .read<WalkInWaitlistCubit>()
                                              .markStatus(
                                                entryId: entry.id,
                                                status: WaitlistEntryStatus
                                                    .notified,
                                              ),
                                          onEditGuest: () =>
                                              WalkInWaitlistActions.onEditGuest(
                                                context,
                                                entry,
                                              ),
                                          onMarkNoShow: () => context
                                              .read<WalkInWaitlistCubit>()
                                              .markStatus(
                                                entryId: entry.id,
                                                status:
                                                    WaitlistEntryStatus.noShow,
                                              ),
                                          onCancelGuest: () =>
                                              WalkInWaitlistActions.onCancelEntry(
                                                context,
                                                entry,
                                              ),
                                          onOpenMenu: () =>
                                              WalkInWaitlistActions.onOpenMenuForSeatedEntry(
                                                context,
                                                entry: entry,
                                                tables: state.tables,
                                              ),
                                          onChangeTable: () =>
                                              WalkInWaitlistActions.onSeatGuests(
                                                context,
                                                entry: entry,
                                                tables: state.tables,
                                                navigateToMenuOnSeat: false,
                                                isReassign: true,
                                              ),
                                          onCompleteSeated: () =>
                                              WalkInWaitlistActions.onCompleteSeatedEntry(
                                                context,
                                                entry,
                                              ),
                                          onReturnToWaitlist: () => context
                                              .read<WalkInWaitlistCubit>()
                                              .markStatus(
                                                entryId: entry.id,
                                                status:
                                                    WaitlistEntryStatus.waiting,
                                              ),
                                          onCallGuest:
                                              (entry.phoneNumber != null &&
                                                  entry.phoneNumber!
                                                      .trim()
                                                      .isNotEmpty)
                                              ? () =>
                                                    WalkInWaitlistActions.onCallGuest(
                                                      context,
                                                      phoneNumber:
                                                          entry.phoneNumber!,
                                                    )
                                              : null,
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );

    final page = PrimaryScrollController(
      controller: _scrollController,
      child: scaffold,
    );

    if (!widget.showAppBar) {
      return page;
    }

    return SafeArea(bottom: false, child: page);
  }

  Widget _buildSearchField(BuildContext context, ColorScheme colorScheme) {
    return TextField(
      controller: _searchController,
      focusNode: _searchFocusNode,
      autocorrect: false,
      onChanged: (val) =>
          context.read<WalkInWaitlistCubit>().setSearchQuery(val),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _searchController,
          builder: (context, value, _) {
            if (value.text.isEmpty) {
              return const SizedBox.shrink();
            }
            return IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: () {
                _searchController.clear();
                context.read<WalkInWaitlistCubit>().setSearchQuery('');
              },
            );
          },
        ),
        hintText:
            context.tr(
              shared.LocaleKeys.walkInWaitlistSearchHint,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Search guest name or phone...',
        filled: true,
        fillColor: colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
    );
  }

  Widget _buildStatusFilterChips(
    BuildContext context,
    WalkInWaitlistLoaded state,
  ) {
    void selectFilter(WaitlistStatusFilter filter) {
      HapticFeedback.selectionClick();
      context.read<WalkInWaitlistCubit>().setStatusFilter(filter);
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            label: Text(
              context.tr(
                    shared.LocaleKeys.walkInWaitlistFilterActive,
                    track: shared.TrackConstants.walkInWaitlistPageTrack,
                    params: {'count': '${state.waitingEntries.length}'},
                  ) ??
                  'Waiting (${state.waitingEntries.length})',
            ),
            selected: state.statusFilter == WaitlistStatusFilter.waiting,
            onSelected: (_) => selectFilter(WaitlistStatusFilter.waiting),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(
              context.tr(
                    shared.LocaleKeys.walkInWaitlistFilterSeated,
                    track: shared.TrackConstants.walkInWaitlistPageTrack,
                    params: {'count': '${state.seatedEntries.length}'},
                  ) ??
                  'Seated (${state.seatedEntries.length})',
            ),
            selected: state.statusFilter == WaitlistStatusFilter.seated,
            onSelected: (_) => selectFilter(WaitlistStatusFilter.seated),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(
              context.tr(
                    shared.LocaleKeys.walkInWaitlistFilterHistory,
                    track: shared.TrackConstants.walkInWaitlistPageTrack,
                    params: {'count': '${state.historyEntries.length}'},
                  ) ??
                  'History (${state.historyEntries.length})',
            ),
            selected: state.statusFilter == WaitlistStatusFilter.history,
            onSelected: (_) => selectFilter(WaitlistStatusFilter.history),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: Text(
              context.tr(
                    shared.LocaleKeys.walkInWaitlistFilterAll,
                    track: shared.TrackConstants.walkInWaitlistPageTrack,
                    params: {'count': '${state.allEntries.length}'},
                  ) ??
                  'All (${state.allEntries.length})',
            ),
            selected: state.statusFilter == WaitlistStatusFilter.all,
            onSelected: (_) => selectFilter(WaitlistStatusFilter.all),
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  const _SummaryPill({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foregroundColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}
