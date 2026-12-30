import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../bloc/activity_timeline_cubit.dart';
import '../../widgets/activity_event_card.dart';
import '../../widgets/activity_event_detail_modal.dart';
import '../../widgets/activity_filter_bar.dart';
import '../../widgets/activity_kpi_strip.dart';
import '../../widgets/activity_person_directory.dart';
import '../../widgets/activity_selected_person_permissions_card.dart';
import '../../widgets/activity_timeline_empty_view.dart';
import '../../widgets/activity_ui_helpers.dart';
import 'activity_timeline_actions.dart';

class ActivityTimelinePage extends StatefulWidget {
  const ActivityTimelinePage({super.key});

  @override
  State<ActivityTimelinePage> createState() => _ActivityTimelinePageState();
}

class _ActivityTimelinePageState extends State<ActivityTimelinePage> {
  late final TextEditingController _searchController;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const t = shared.TrackConstants.activityTrackingPageTrack;

    return SafeArea(
      bottom: false,
      child: PrimaryScrollController(
        controller: _scrollController,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => ActivityTimelineActions.handleBack(context),
            ),
            title: BlocBuilder<ActivityTimelineCubit, ActivityTimelineState>(
              builder: (context, state) {
                final baseTitle =
                    context.tr(
                      shared.LocaleKeys.activityTrackingAppbarTitle,
                      track: t,
                    ) ??
                    'Activity Timeline';
                final subtitle =
                    state is ActivityTimelineLoaded &&
                        state.selectedPerson != null
                    ? state.selectedPerson!.displayName
                    : null;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      baseTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.appBarTheme.foregroundColor?.withValues(
                            alpha: 0.85,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            actions: [
              BlocBuilder<ActivityTimelineCubit, ActivityTimelineState>(
                builder: (context, state) {
                  if (state is! ActivityTimelineLoaded) {
                    return const SizedBox.shrink();
                  }
                  final isMobileWidth = shared.ResponsiveLayout.isMobile(
                    context,
                  );
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isMobileWidth)
                        IconButton(
                          tooltip:
                              context.tr(
                                shared.LocaleKeys.activityTrackingPickPersonBtn,
                                track: t,
                              ) ??
                              'Person',
                          onPressed: () =>
                              ActivityTimelineActions.openPersonPicker(
                                context,
                                state,
                              ),
                          icon: const Icon(Icons.people_outline_rounded),
                        ),
                      IconButton(
                        tooltip: 'Refresh',
                        onPressed: state.isRefreshing
                            ? null
                            : () => context
                                  .read<ActivityTimelineCubit>()
                                  .refresh(syncFromRemote: true),
                        icon: state.isRefreshing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
          body: BlocConsumer<ActivityTimelineCubit, ActivityTimelineState>(
            listener: (context, state) {
              if (state is ActivityTimelineLoaded &&
                  state.feedbackMessage != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(state.feedbackMessage!),
                    backgroundColor: state.feedbackIsError
                        ? colorScheme.error
                        : null,
                  ),
                );
                context.read<ActivityTimelineCubit>().clearFeedback();
              }
            },
            builder: (context, state) {
              if (state is ActivityTimelineInitial ||
                  state is ActivityTimelineLoading) {
                return const shared.LoadingPage(isEmbedded: true);
              }

              if (state is ActivityTimelineUnauthorized) {
                return shared.UnauthorizedPage(
                  showGoBackButton: true,
                  onGoBack: () => ActivityTimelineActions.handleBack(context),
                  title: context.tr(
                    shared.LocaleKeys.activityTrackingPermissionDeniedTitle,
                    track: t,
                  ),
                  subtitle: context.tr(
                    shared.LocaleKeys.activityTrackingPermissionDeniedSubtitle,
                    track: t,
                  ),
                );
              }

              if (state is ActivityTimelineError) {
                return shared.ErrorPage(
                  errorMsg: state.message,
                  onPressedRetryButton: () =>
                      context.read<ActivityTimelineCubit>().initialize(),
                );
              }

              final loaded = state as ActivityTimelineLoaded;

              return OrientationBuilder(
                builder: (context, orientation) {
                  final size = MediaQuery.sizeOf(context);
                  final isPhoneLandscape =
                      orientation == Orientation.landscape &&
                      size.height < 540 &&
                      size.width < 960;

                  if (isPhoneLandscape) {
                    return _buildSplitWorkspace(
                      context,
                      loaded,
                      sidebarWidth: 235,
                      compact: true,
                    );
                  }

                  return shared.ResponsiveLayout(
                    mobile: _buildMobilePortrait(context, loaded),
                    tablet: _buildSplitWorkspace(
                      context,
                      loaded,
                      sidebarWidth: 280,
                      compact: false,
                    ),
                    desktop: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1440),
                        child: _buildSplitWorkspace(
                          context,
                          loaded,
                          sidebarWidth: 325,
                          compact: false,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMobilePortrait(
    BuildContext context,
    ActivityTimelineLoaded loaded,
  ) {
    return Scrollbar(
      controller: _scrollController,
      child: RefreshIndicator(
        onRefresh: () =>
            context.read<ActivityTimelineCubit>().refresh(syncFromRemote: true),
        child: ListView(
          controller: _scrollController,
          padding: EdgeInsets.fromLTRB(
            14,
            12,
            14,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: [
            if (!loaded.actorContext.includeOwnerTier) ...[
              _ManagerTierNoticeBanner(),
              const SizedBox(height: 10),
            ],
            ActivityPersonHorizontalStrip(
              users: loaded.users,
              selectedPerson: loaded.selectedPerson,
              onSelectPerson: (person) =>
                  context.read<ActivityTimelineCubit>().selectPerson(person),
            ),
            const SizedBox(height: 12),
            ..._buildMainInspectorChildren(context, loaded, compactKpi: true),
          ],
        ),
      ),
    );
  }

  Widget _buildSplitWorkspace(
    BuildContext context,
    ActivityTimelineLoaded loaded, {
    required double sidebarWidth,
    required bool compact,
  }) {
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 10 : 16,
        compact ? 10 : 16,
        compact ? 10 : 16,
        compact ? 8 : 16,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: sidebarWidth,
            child: ActivityPersonDirectorySidebar(
              users: loaded.users,
              selectedPerson: loaded.selectedPerson,
              compact: compact,
              onSelectPerson: (person) =>
                  context.read<ActivityTimelineCubit>().selectPerson(person),
            ),
          ),
          SizedBox(width: compact ? 10 : 16),
          Expanded(
            child: Scrollbar(
              controller: _scrollController,
              child: RefreshIndicator(
                onRefresh: () => context.read<ActivityTimelineCubit>().refresh(
                  syncFromRemote: true,
                ),
                child: ListView(
                  controller: _scrollController,
                  padding: EdgeInsets.only(bottom: 24 + bottomPadding),
                  children: [
                    if (!loaded.actorContext.includeOwnerTier) ...[
                      _ManagerTierNoticeBanner(),
                      const SizedBox(height: 10),
                    ],
                    ..._buildMainInspectorChildren(
                      context,
                      loaded,
                      compactKpi: compact,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMainInspectorChildren(
    BuildContext context,
    ActivityTimelineLoaded loaded, {
    required bool compactKpi,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final cubit = context.read<ActivityTimelineCubit>();
    const t = shared.TrackConstants.activityTrackingPageTrack;

    return [
      // 1) Show selected person's Permissions summary FIRST
      if (loaded.selectedPerson != null) ...[
        ActivitySelectedPersonPermissionsCard(
          person: loaded.selectedPerson!,
          onManagePermissionsTap: () =>
              context.push(core.AppRoutePath.rbacManagementScreenRoute),
        ),
        const SizedBox(height: 14),
      ],

      // 2) History / Timeline section directly on top
      Row(
        children: [
          Icon(Icons.history_rounded, size: 18, color: colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            context.tr(
                  shared.LocaleKeys.activityTrackingHistoryTabTitle,
                  track: t,
                ) ??
                'History',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      ActivityKpiStrip(summary: loaded.kpiSummary, compact: compactKpi),
      const SizedBox(height: 12),
      ActivityFilterBar(
        filter: loaded.filter,
        searchController: _searchController,
        showDirectionSelector: loaded.selectedPerson != null,
        canDeleteLogs: loaded.actorContext.canDeleteLogs,
        onSearchChanged: cubit.setSearchQuery,
        onSearchClear: () {
          _searchController.clear();
          cubit.setSearchQuery('');
        },
        onDirectionChanged: cubit.setDirection,
        onOperationChanged: cubit.setOperationType,
        onModuleChanged: cubit.setModule,
        onDatePresetSelected: (preset) => cubit.setDatePreset(preset),
        onPickCustomDateRange: () =>
            ActivityTimelineActions.pickCustomDateRange(context, loaded),
        onClearFilters: () {
          _searchController.clear();
          cubit.clearFilters();
        },
        onPurgePressed: loaded.actorContext.canDeleteLogs
            ? () => ActivityTimelineActions.handlePurge(context, loaded)
            : null,
      ),
      const SizedBox(height: 14),
      if (loaded.logs.isEmpty)
        ActivityTimelineEmptyView(
          hasActiveFilters: loaded.filter.hasAnyFilter,
          onClearFilters: () {
            _searchController.clear();
            cubit.clearFilters();
          },
        )
      else ...[
        ..._buildDayGroupedCards(context, loaded),
        if (loaded.hasMore) ...[
          const SizedBox(height: 14),
          Center(
            child: OutlinedButton.icon(
              onPressed: loaded.isLoadingMore ? null : cubit.loadMore,
              icon: loaded.isLoadingMore
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.expand_more_rounded),
              label: Text(
                context.tr(
                      shared.LocaleKeys.activityTrackingLoadMore,
                      track: t,
                    ) ??
                    'Load More Events',
              ),
            ),
          ),
        ],
      ],
    ];
  }

  List<Widget> _buildDayGroupedCards(
    BuildContext context,
    ActivityTimelineLoaded loaded,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final widgets = <Widget>[];
    String? currentDayKey;

    for (final entry in loaded.logs) {
      if (entry.dayKey != currentDayKey) {
        currentDayKey = entry.dayKey;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: Row(
              children: [
                Text(
                  ActivityUiHelpers.formatDayHeader(
                    context,
                    entry.dayKey,
                    entry.createdAt,
                  ),
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Divider(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ActivityEventCard(
            entry: entry,
            canDeleteLogs: loaded.actorContext.canDeleteLogs,
            highlightedPersonUserId: loaded.filter.personUserId,
            highlightedPersonUsername: loaded.filter.personUsername,
            onTap: () => showActivityEventDetailModal(
              context,
              entry: entry,
              canDeleteLogs: loaded.actorContext.canDeleteLogs,
              onDeleteRequested: () =>
                  ActivityTimelineActions.handleDeleteEntry(context, entry),
            ),
            onDeleteTap: loaded.actorContext.canDeleteLogs
                ? () =>
                      ActivityTimelineActions.handleDeleteEntry(context, entry)
                : null,
          ),
        ),
      );
    }

    return widgets;
  }
}

class _ManagerTierNoticeBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.secondary.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.visibility_outlined,
            size: 18,
            color: colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr(
                    shared.LocaleKeys.activityTrackingManagerScopeNotice,
                    track: shared.TrackConstants.activityTrackingPageTrack,
                  ) ??
                  'Manager view: showing below-owner tier users and operations only.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSecondaryContainer,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
