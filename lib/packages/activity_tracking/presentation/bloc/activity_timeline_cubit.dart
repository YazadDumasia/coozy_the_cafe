import 'dart:async';
import 'dart:math' as math;

import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/activity_tracking_models.dart';
import '../../domain/usecases/activity_usecases.dart';

part 'activity_timeline_state.dart';

class ActivityTimelineCubit extends Cubit<ActivityTimelineState> {
  ActivityTimelineCubit({
    required this.watchTickerUseCase,
    required this.resolveActorUseCase,
    required this.getSelectableUsersUseCase,
    required this.getLogsPageUseCase,
    required this.deleteActivityLogUseCase,
    required this.purgeActivityLogsUseCase,
  }) : super(const ActivityTimelineInitial());

  static const int pageSize = 50;

  final WatchActivityTickerUseCase watchTickerUseCase;
  final ResolveActivityActorUseCase resolveActorUseCase;
  final GetSelectableActivityUsersUseCase getSelectableUsersUseCase;
  final GetActivityLogsPageUseCase getLogsPageUseCase;
  final DeleteActivityLogUseCase deleteActivityLogUseCase;
  final PurgeActivityLogsUseCase purgeActivityLogsUseCase;

  StreamSubscription<int>? _tickerSub;
  int? _lastTickerValue;
  Timer? _searchDebounce;
  bool _isEmbedded = false;
  int? _lockedPersonAuthorityTier;

  Future<void> initialize({
    int? initialPersonUserId,
    String? initialPersonUsername,
    int? lockedPersonAuthorityTier,
    bool isEmbedded = false,
  }) async {
    _isEmbedded = isEmbedded;
    _lockedPersonAuthorityTier = lockedPersonAuthorityTier;

    emit(const ActivityTimelineLoading());

    final initialFilter = ActivityFilter(
      personUserId: initialPersonUserId,
      personUsername: initialPersonUsername,
    );
    await _loadInitialWithFilter(initialFilter, syncFromRemote: true);
    _startWatchingTicker();
  }

  Future<void> setLockedPerson({
    required int personUserId,
    required String personUsername,
    required int personAuthorityTier,
  }) async {
    _isEmbedded = true;
    _lockedPersonAuthorityTier = personAuthorityTier;
    final current = state;
    final preservedFilter = current is ActivityTimelineLoaded
        ? current.filter.copyWith(
            personUserId: personUserId,
            personUsername: personUsername,
          )
        : ActivityFilter(
            personUserId: personUserId,
            personUsername: personUsername,
          );
    if (current is! ActivityTimelineLoaded) {
      emit(const ActivityTimelineLoading());
    }
    await _loadInitialWithFilter(preservedFilter, syncFromRemote: false);
  }

  Future<void> _loadInitialWithFilter(
    ActivityFilter filter, {
    required bool syncFromRemote,
  }) async {
    final actorResult = await resolveActorUseCase(const core.NoParams());
    if (isClosed) return;
    await actorResult.fold(
      (failure) async {
        if (!isClosed) emit(ActivityTimelineError(failure.message));
      },
      (actor) async {
        if (isClosed) return;
        if (!actor.canViewActivity) {
          emit(const ActivityTimelineUnauthorized());
          return;
        }
        if (_isEmbedded &&
            !actor.includeOwnerTier &&
            _lockedPersonAuthorityTier != null &&
            _lockedPersonAuthorityTier! <= 1) {
          emit(
            const ActivityTimelineUnauthorized(
              isOwnerTierLockedForManager: true,
            ),
          );
          return;
        }

        final usersResult = await getSelectableUsersUseCase(actor);
        if (isClosed) return;
        final users = usersResult.getOrElse(() => const []);
        final resolvedSelected = _findSelectedPerson(users, filter);
        final normalizedFilter = resolvedSelected != null
            ? filter.copyWith(
                personUserId: resolvedSelected.userId,
                personUsername: resolvedSelected.username,
              )
            : filter;

        final pageResult = await getLogsPageUseCase(
          GetActivityLogsPageParams(
            filter: normalizedFilter,
            limit: pageSize,
            offset: 0,
            syncFromRemote: syncFromRemote,
          ),
        );
        if (isClosed) return;

        pageResult.fold(
          (failure) {
            if (isClosed) return;
            if (failure is core.PermissionFailure) {
              emit(const ActivityTimelineUnauthorized());
            } else {
              emit(ActivityTimelineError(failure.message));
            }
          },
          (page) {
            if (isClosed) return;
            emit(
              ActivityTimelineLoaded(
                actorContext: page.actorContext,
                users: users,
                selectedPerson: resolvedSelected,
                logs: page.items,
                kpiSummary: page.kpiSummary,
                filter: normalizedFilter,
                hasMore: page.hasMore,
                isEmbedded: _isEmbedded,
              ),
            );
          },
        );
      },
    );
  }

  void _startWatchingTicker() {
    _tickerSub?.cancel();
    _tickerSub = watchTickerUseCase().listen((ticker) {
      if (_lastTickerValue == null) {
        _lastTickerValue = ticker;
        return;
      }
      if (_lastTickerValue == ticker) return;
      _lastTickerValue = ticker;

      final current = state;
      if (current is ActivityTimelineLoaded && !current.isMutatingDelete) {
        unawaited(_reloadInPlace(syncFromRemote: false));
      }
    });
  }

  Future<void> refresh({bool syncFromRemote = true}) async {
    final current = state;
    if (current is! ActivityTimelineLoaded) {
      await _loadInitialWithFilter(
        const ActivityFilter(),
        syncFromRemote: syncFromRemote,
      );
      return;
    }
    emit(current.copyWith(isRefreshing: true, clearFeedback: true));
    await _reloadInPlace(syncFromRemote: syncFromRemote);
  }

  Future<void> _reloadInPlace({
    ActivityFilter? overrideFilter,
    bool syncFromRemote = false,
    bool keepLoadedCount = false,
  }) async {
    final current = state;
    if (current is! ActivityTimelineLoaded) return;

    final nextFilter = overrideFilter ?? current.filter;
    final actorResult = await resolveActorUseCase(const core.NoParams());
    if (isClosed) return;
    final actor = actorResult.fold((_) => current.actorContext, (a) => a);
    if (!actor.canViewActivity) {
      if (!isClosed) emit(const ActivityTimelineUnauthorized());
      return;
    }

    final usersResult = await getSelectableUsersUseCase(actor);
    if (isClosed) return;
    final users = usersResult.getOrElse(() => current.users);
    final selectedPerson = _findSelectedPerson(users, nextFilter);
    final normalizedFilter = selectedPerson != null
        ? nextFilter.copyWith(
            personUserId: selectedPerson.userId,
            personUsername: selectedPerson.username,
          )
        : nextFilter;

    final fetchLimit = keepLoadedCount
        ? math.max(pageSize, current.logs.length)
        : pageSize;

    final result = await getLogsPageUseCase(
      GetActivityLogsPageParams(
        filter: normalizedFilter,
        limit: fetchLimit,
        offset: 0,
        syncFromRemote: syncFromRemote,
      ),
    );
    if (isClosed) return;

    result.fold(
      (failure) {
        if (isClosed) return;
        final latest = state;
        if (latest is ActivityTimelineLoaded) {
          emit(
            latest.copyWith(
              isRefreshing: false,
              isLoadingMore: false,
              feedbackMessage: failure.message,
              feedbackIsError: true,
            ),
          );
        }
      },
      (page) {
        if (isClosed) return;
        final latest = state;
        if (latest is ActivityTimelineLoaded) {
          emit(
            latest.copyWith(
              actorContext: page.actorContext,
              users: users,
              selectedPerson: selectedPerson,
              clearSelectedPerson: selectedPerson == null,
              logs: page.items,
              kpiSummary: page.kpiSummary,
              filter: normalizedFilter,
              hasMore: page.hasMore,
              isRefreshing: false,
              isLoadingMore: false,
            ),
          );
        }
      },
    );
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! ActivityTimelineLoaded ||
        !current.hasMore ||
        current.isLoadingMore ||
        current.isRefreshing) {
      return;
    }
    emit(current.copyWith(isLoadingMore: true, clearFeedback: true));

    final result = await getLogsPageUseCase(
      GetActivityLogsPageParams(
        filter: current.filter,
        limit: pageSize,
        offset: current.logs.length,
        syncFromRemote: false,
      ),
    );
    if (isClosed) return;

    result.fold(
      (failure) {
        final latest = state;
        if (latest is ActivityTimelineLoaded) {
          emit(
            latest.copyWith(
              isLoadingMore: false,
              feedbackMessage: failure.message,
              feedbackIsError: true,
            ),
          );
        }
      },
      (page) {
        final latest = state;
        if (latest is ActivityTimelineLoaded) {
          final seen = latest.logs.map((e) => e.hashId).toSet();
          final merged = [
            ...latest.logs,
            ...page.items.where((item) => !seen.contains(item.hashId)),
          ];
          emit(
            latest.copyWith(
              logs: merged,
              kpiSummary: page.kpiSummary,
              hasMore: page.hasMore,
              isLoadingMore: false,
            ),
          );
        }
      },
    );
  }

  Future<void> selectPerson(ActivityUserProfileSummary? person) async {
    final current = state;
    if (current is! ActivityTimelineLoaded || _isEmbedded) return;
    final nextFilter = person == null
        ? current.filter.copyWith(
            clearPerson: true,
            direction: ActivityHistoryDirection.all,
          )
        : current.filter.copyWith(
            personUserId: person.userId,
            personUsername: person.username,
          );
    emit(
      current.copyWith(
        selectedPerson: person,
        clearSelectedPerson: person == null,
        filter: nextFilter,
        isRefreshing: true,
        clearFeedback: true,
      ),
    );
    await _reloadInPlace(overrideFilter: nextFilter);
  }

  Future<void> setDirection(ActivityHistoryDirection direction) async {
    final current = state;
    if (current is! ActivityTimelineLoaded) return;
    final nextFilter = current.filter.copyWith(direction: direction);
    emit(
      current.copyWith(
        filter: nextFilter,
        isRefreshing: true,
        clearFeedback: true,
      ),
    );
    await _reloadInPlace(overrideFilter: nextFilter);
  }

  Future<void> setOperationType(ActivityOperationType operationType) async {
    final current = state;
    if (current is! ActivityTimelineLoaded) return;
    final nextFilter = current.filter.copyWith(operationType: operationType);
    emit(
      current.copyWith(
        filter: nextFilter,
        isRefreshing: true,
        clearFeedback: true,
      ),
    );
    await _reloadInPlace(overrideFilter: nextFilter);
  }

  Future<void> setModule(ActivityModule module) async {
    final current = state;
    if (current is! ActivityTimelineLoaded) return;
    final nextFilter = current.filter.copyWith(module: module);
    emit(
      current.copyWith(
        filter: nextFilter,
        isRefreshing: true,
        clearFeedback: true,
      ),
    );
    await _reloadInPlace(overrideFilter: nextFilter);
  }

  Future<void> setDatePreset(
    ActivityDatePreset preset, {
    DateTimeRange? customRange,
  }) async {
    final current = state;
    if (current is! ActivityTimelineLoaded) return;
    final nowLocal = DateTime.now();
    final fmt = DateFormat(core.DateUtil.dateFormat7);

    late final ActivityFilter nextFilter;
    switch (preset) {
      case ActivityDatePreset.all:
        nextFilter = current.filter.copyWith(clearDateRange: true);
      case ActivityDatePreset.today:
        final todayKey = fmt.format(nowLocal);
        nextFilter = current.filter.copyWith(
          datePreset: ActivityDatePreset.today,
          fromDayKey: todayKey,
          toDayKey: todayKey,
        );
      case ActivityDatePreset.yesterday:
        final yesterdayKey = fmt.format(
          nowLocal.subtract(const Duration(days: 1)),
        );
        nextFilter = current.filter.copyWith(
          datePreset: ActivityDatePreset.yesterday,
          fromDayKey: yesterdayKey,
          toDayKey: yesterdayKey,
        );
      case ActivityDatePreset.custom:
        if (customRange == null) return;
        nextFilter = current.filter.copyWith(
          datePreset: ActivityDatePreset.custom,
          fromDayKey: fmt.format(customRange.start),
          toDayKey: fmt.format(customRange.end),
        );
    }

    emit(
      current.copyWith(
        filter: nextFilter,
        isRefreshing: true,
        clearFeedback: true,
      ),
    );
    await _reloadInPlace(overrideFilter: nextFilter);
  }

  void setSearchQuery(String query) {
    final current = state;
    if (current is! ActivityTimelineLoaded) return;
    final trimmed = query.trim();
    final nextFilter = trimmed.isEmpty
        ? current.filter.copyWith(clearSearch: true)
        : current.filter.copyWith(searchQuery: trimmed);
    emit(current.copyWith(filter: nextFilter, clearFeedback: true));

    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 220), () {
      unawaited(_reloadInPlace(overrideFilter: nextFilter));
    });
  }

  Future<void> clearFilters() async {
    final current = state;
    if (current is! ActivityTimelineLoaded) return;
    final nextFilter = _isEmbedded
        ? ActivityFilter(
            personUserId: current.filter.personUserId,
            personUsername: current.filter.personUsername,
          )
        : const ActivityFilter();
    emit(
      current.copyWith(
        filter: nextFilter,
        selectedPerson: _isEmbedded ? current.selectedPerson : null,
        clearSelectedPerson: !_isEmbedded,
        isRefreshing: true,
        clearFeedback: true,
      ),
    );
    await _reloadInPlace(overrideFilter: nextFilter);
  }

  Future<bool> deleteEntry(UserActivityLogEntity entry) async {
    final current = state;
    if (current is! ActivityTimelineLoaded) return false;
    emit(current.copyWith(isMutatingDelete: true, clearFeedback: true));

    final res = await deleteActivityLogUseCase(
      DeleteActivityLogParams(id: entry.id, hashId: entry.hashId),
    );
    if (isClosed) return false;

    return res.fold(
      (failure) {
        final latest = state;
        if (latest is ActivityTimelineLoaded) {
          emit(
            latest.copyWith(
              isMutatingDelete: false,
              feedbackMessage: failure.message,
              feedbackIsError: true,
            ),
          );
        }
        return false;
      },
      (_) async {
        final latest = state;
        if (latest is ActivityTimelineLoaded) {
          emit(latest.copyWith(isMutatingDelete: false));
          await _reloadInPlace(keepLoadedCount: true);
        }
        return true;
      },
    );
  }

  Future<int?> purgeByScope({
    String? beforeDayKey,
    String? fromDayKey,
    String? toDayKey,
    bool confirmAll = false,
  }) async {
    final current = state;
    if (current is! ActivityTimelineLoaded) return null;
    emit(current.copyWith(isMutatingDelete: true, clearFeedback: true));

    final res = await purgeActivityLogsUseCase(
      PurgeActivityLogsParams(
        beforeDayKey: beforeDayKey,
        fromDayKey: fromDayKey,
        toDayKey: toDayKey,
        confirmAll: confirmAll,
      ),
    );
    if (isClosed) return null;

    return res.fold(
      (failure) {
        final latest = state;
        if (latest is ActivityTimelineLoaded) {
          emit(
            latest.copyWith(
              isMutatingDelete: false,
              feedbackMessage: failure.message,
              feedbackIsError: true,
            ),
          );
        }
        return null;
      },
      (deletedCount) async {
        final latest = state;
        if (latest is ActivityTimelineLoaded) {
          emit(latest.copyWith(isMutatingDelete: false));
          await _reloadInPlace(keepLoadedCount: false);
        }
        return deletedCount;
      },
    );
  }

  void clearFeedback() {
    final current = state;
    if (current is ActivityTimelineLoaded && current.feedbackMessage != null) {
      emit(current.copyWith(clearFeedback: true));
    }
  }

  ActivityUserProfileSummary? _findSelectedPerson(
    List<ActivityUserProfileSummary> users,
    ActivityFilter filter,
  ) {
    if (!filter.hasPersonSelected) return null;
    if (filter.personUserId != null) {
      for (final user in users) {
        if (user.userId == filter.personUserId) return user;
      }
    }
    final uname = filter.personUsername?.trim().toLowerCase();
    if (uname != null && uname.isNotEmpty) {
      for (final user in users) {
        if (user.username.trim().toLowerCase() == uname) return user;
      }
    }
    return null;
  }

  @override
  Future<void> close() {
    _tickerSub?.cancel();
    _searchDebounce?.cancel();
    return super.close();
  }
}
