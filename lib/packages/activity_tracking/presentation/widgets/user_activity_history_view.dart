import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/activity_tracking_models.dart';
import '../bloc/activity_timeline_cubit.dart';
import 'activity_delete_confirm_dialog.dart';
import 'activity_event_card.dart';
import 'activity_event_detail_modal.dart';
import 'activity_filter_bar.dart';
import 'activity_kpi_strip.dart';
import 'activity_selected_person_permissions_card.dart';
import 'activity_timeline_empty_view.dart';
import 'activity_ui_helpers.dart';

/// Embeddable user audit timeline for RBAC User Detail / Edit screens.
///
/// Always displays the selected person's Permissions summary FIRST at the top,
/// followed by their chronological AM/PM history and filters.
class UserActivityHistoryView extends StatefulWidget {
  const UserActivityHistoryView({
    super.key,
    required this.personUserId,
    required this.personUsername,
    required this.personAuthorityTier,
    this.onManagePermissionsTap,
    this.onOpenFullTimelineTap,
  });

  final int personUserId;
  final String personUsername;
  final int personAuthorityTier;
  final VoidCallback? onManagePermissionsTap;
  final VoidCallback? onOpenFullTimelineTap;

  @override
  State<UserActivityHistoryView> createState() =>
      _UserActivityHistoryViewState();
}

class _UserActivityHistoryViewState extends State<UserActivityHistoryView> {
  ActivityTimelineCubit? _cubit;
  late final TextEditingController _searchController;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    if (core.sl.isRegistered<ActivityTimelineCubit>()) {
      _cubit = core.sl<ActivityTimelineCubit>()
        ..initialize(
          initialPersonUserId: widget.personUserId,
          initialPersonUsername: widget.personUsername,
          lockedPersonAuthorityTier: widget.personAuthorityTier,
          isEmbedded: true,
        );
    }
  }

  @override
  void didUpdateWidget(covariant UserActivityHistoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.personUserId != widget.personUserId ||
        oldWidget.personUsername != widget.personUsername ||
        oldWidget.personAuthorityTier != widget.personAuthorityTier) {
      _searchController.clear();
      _cubit?.setLockedPerson(
        personUserId: widget.personUserId,
        personUsername: widget.personUsername,
        personAuthorityTier: widget.personAuthorityTier,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _cubit?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const t = shared.TrackConstants.activityTrackingPageTrack;
    final cubit = _cubit;
    if (cubit == null) {
      return ActivityTimelineEmptyView(hasActiveFilters: false);
    }

    return BlocProvider<ActivityTimelineCubit>.value(
      value: cubit,
      child: BlocConsumer<ActivityTimelineCubit, ActivityTimelineState>(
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
            cubit.clearFeedback();
          }
        },
        builder: (context, state) {
          if (state is ActivityTimelineInitial ||
              state is ActivityTimelineLoading) {
            return const shared.LoadingPage(isEmbedded: true);
          }

          if (state is ActivityTimelineUnauthorized) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 44,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        state.isOwnerTierLockedForManager
                            ? (context.tr(
                                    shared
                                        .LocaleKeys
                                        .activityTrackingOwnerLockedTitle,
                                    track: t,
                                  ) ??
                                  'Owner-Tier History Restricted')
                            : (context.tr(
                                    shared
                                        .LocaleKeys
                                        .activityTrackingPermissionDeniedTitle,
                                    track: t,
                                  ) ??
                                  'Activity Access Restricted'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        state.isOwnerTierLockedForManager
                            ? (context.tr(
                                    shared
                                        .LocaleKeys
                                        .activityTrackingOwnerLockedSubtitle,
                                    track: t,
                                  ) ??
                                  'Manager tier cannot inspect Owner or Admin account audit trails.')
                            : (context.tr(
                                    shared
                                        .LocaleKeys
                                        .activityTrackingPermissionDeniedSubtitle,
                                    track: t,
                                  ) ??
                                  'Only Owner, Superuser, Admin, or Manager accounts can access team activity history.'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          if (state is ActivityTimelineError) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 42,
                      color: colorScheme.error,
                    ),
                    const SizedBox(height: 10),
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => cubit.refresh(syncFromRemote: true),
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(
                        context.tr(
                              shared.LocaleKeys.activityTrackingRetryBtn,
                              track: t,
                            ) ??
                            'Retry',
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final loaded = state as ActivityTimelineLoaded;

          return Scrollbar(
            controller: _scrollController,
            child: RefreshIndicator(
              onRefresh: () => cubit.refresh(syncFromRemote: true),
              child: ListView(
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  14,
                  14,
                  14,
                  shared.BottomPadding.of(context, minimum: 20),
                ),
                children: [
                  if (loaded.selectedPerson != null) ...[
                    ActivitySelectedPersonPermissionsCard(
                      person: loaded.selectedPerson!,
                      onManagePermissionsTap: widget.onManagePermissionsTap,
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr(
                                shared
                                    .LocaleKeys
                                    .activityTrackingHistoryTabTitle,
                                track: t,
                              ) ??
                              'History',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (widget.onOpenFullTimelineTap != null)
                        TextButton.icon(
                          onPressed: widget.onOpenFullTimelineTap,
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .activityTrackingViewAllHistoryBtn,
                                  track: t,
                                ) ??
                                'Full Timeline',
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ActivityKpiStrip(summary: loaded.kpiSummary, compact: true),
                  const SizedBox(height: 12),
                  ActivityFilterBar(
                    filter: loaded.filter,
                    searchController: _searchController,
                    showDirectionSelector: true,
                    canDeleteLogs: loaded.actorContext.canDeleteLogs,
                    onSearchChanged: cubit.setSearchQuery,
                    onSearchClear: () {
                      _searchController.clear();
                      cubit.setSearchQuery('');
                    },
                    onDirectionChanged: cubit.setDirection,
                    onOperationChanged: cubit.setOperationType,
                    onModuleChanged: cubit.setModule,
                    onDatePresetSelected: (preset) =>
                        cubit.setDatePreset(preset),
                    onPickCustomDateRange: () =>
                        _pickCustomRange(context, loaded),
                    onClearFilters: () {
                      _searchController.clear();
                      cubit.clearFilters();
                    },
                    onPurgePressed: loaded.actorContext.canDeleteLogs
                        ? () => _handlePurge(context, loaded)
                        : null,
                  ),
                  const SizedBox(height: 12),
                  if (loaded.logs.isEmpty)
                    ActivityTimelineEmptyView(
                      hasActiveFilters:
                          loaded.filter.operationType !=
                              ActivityOperationType.all ||
                          loaded.filter.module != ActivityModule.all ||
                          loaded.filter.direction !=
                              ActivityHistoryDirection.all ||
                          loaded.filter.datePreset != ActivityDatePreset.all ||
                          (loaded.filter.searchQuery?.isNotEmpty ?? false),
                      onClearFilters: () {
                        _searchController.clear();
                        cubit.clearFilters();
                      },
                    )
                  else ...[
                    ..._buildGroupedDayWidgets(context, loaded),
                    if (loaded.hasMore) ...[
                      const SizedBox(height: 12),
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: loaded.isLoadingMore
                              ? null
                              : cubit.loadMore,
                          icon: loaded.isLoadingMore
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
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
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildGroupedDayWidgets(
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
                    color: colorScheme.outlineVariant.withValues(alpha: 0.6),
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
              onDeleteRequested: () => _handleDeleteEntry(context, entry),
            ),
            onDeleteTap: loaded.actorContext.canDeleteLogs
                ? () => _handleDeleteEntry(context, entry)
                : null,
          ),
        ),
      );
    }

    return widgets;
  }

  Future<void> _pickCustomRange(
    BuildContext context,
    ActivityTimelineLoaded loaded,
  ) async {
    final now = DateTime.now();
    final initialStart = loaded.filter.fromDayKey != null
        ? DateTime.tryParse(loaded.filter.fromDayKey!)
        : null;
    final initialEnd = loaded.filter.toDayKey != null
        ? DateTime.tryParse(loaded.filter.toDayKey!)
        : null;

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: (initialStart != null && initialEnd != null)
          ? DateTimeRange(start: initialStart, end: initialEnd)
          : DateTimeRange(
              start: now.subtract(const Duration(days: 7)),
              end: now,
            ),
    );
    final cubit = _cubit;
    if (picked != null && cubit != null) {
      await cubit.setDatePreset(ActivityDatePreset.custom, customRange: picked);
    }
  }

  Future<void> _handleDeleteEntry(
    BuildContext context,
    UserActivityLogEntity entry,
  ) async {
    final cubit = _cubit;
    if (cubit == null) return;
    final confirmed = await showDeleteActivityConfirmDialog(
      context,
      entry: entry,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await cubit.deleteEntry(entry);
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.tr(
                  shared.LocaleKeys.activityTrackingDeleteSuccess,
                  track: shared.TrackConstants.activityTrackingPageTrack,
                ) ??
                'Activity log entry deleted.',
          ),
        ),
      );
    }
  }

  Future<void> _handlePurge(
    BuildContext context,
    ActivityTimelineLoaded loaded,
  ) async {
    final cubit = _cubit;
    if (cubit == null) return;
    final selection = await showPurgeActivityConfirmDialog(
      context,
      activeFromDayKey: loaded.filter.fromDayKey,
      activeToDayKey: loaded.filter.toDayKey,
    );
    if (selection == null || !context.mounted) return;
    final count = await cubit.purgeByScope(
      beforeDayKey: selection.beforeDayKey,
      fromDayKey: selection.fromDayKey,
      toDayKey: selection.toDayKey,
      confirmAll: selection.confirmAll,
    );
    if (count != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${context.tr(shared.LocaleKeys.activityTrackingPurgeSuccess, track: shared.TrackConstants.activityTrackingPageTrack) ?? 'Purged activity log entries.'} ($count)',
          ),
        ),
      );
    }
  }
}
