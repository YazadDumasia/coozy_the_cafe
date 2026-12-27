import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/data/datasources/auth_local_data_source.dart';
import '../../../database/coozy_database.dart';
import '../../../invoice_management/invoice_management.dart';

part 'today_invoices_state.dart';

class TodayInvoicesCubit extends Cubit<TodayInvoicesState> {
  final GetInvoicesCursorFeedUseCase getInvoicesCursorFeedUseCase;
  final GetDailyInvoiceSummariesUseCase getDailyInvoiceSummariesUseCase;
  final GetInvoiceDetailsUseCase getInvoiceDetailsUseCase;
  final AuthLocalDataSource? authLocalDataSource;

  bool _isSilentRefreshing = false;
  int _activePageSize = 10;
  int _loadEpoch = 0;

  TodayInvoicesCubit({
    required this.getInvoicesCursorFeedUseCase,
    required this.getDailyInvoiceSummariesUseCase,
    required this.getInvoiceDetailsUseCase,
    this.authLocalDataSource,
  }) : super(const TodayInvoicesInitial());

  String get _todayKey => InvoiceDateKeys.toLocalDayKey(DateTime.now());

  bool _hasAccess() {
    final local = authLocalDataSource;
    if (local == null) return false;
    return InvoiceAccessPolicy.canViewInvoices(
      userRole: local.getUserRole(),
      isSuperUser: local.getSuperUserFlag(),
    );
  }

  Future<void> loadInitial({required int pageSize}) async {
    _activePageSize = pageSize;
    if (!_hasAccess()) {
      emit(const TodayInvoicesUnauthorized());
      return;
    }
    await _loadForAnchorDay(anchorDayKey: _todayKey, pageSize: pageSize);
  }

  void updatePageSize(int pageSize) {
    if (pageSize <= 0 || pageSize == _activePageSize) return;
    _activePageSize = pageSize;
    final current = state;
    if (current is TodayInvoicesLoaded && current.pageSize != pageSize) {
      emit(current.copyWith(pageSize: pageSize));
    }
  }

  Future<void> selectAnchorDay(String dayKey) async {
    if (!_hasAccess()) {
      emit(const TodayInvoicesUnauthorized());
      return;
    }
    final todayKey = _todayKey;
    final clamped = dayKey.compareTo(todayKey) > 0 ? todayKey : dayKey;
    await _loadForAnchorDay(anchorDayKey: clamped, pageSize: _activePageSize);
  }

  Future<void> stepDay(int deltaDays) async {
    final current = state;
    final baseDay = switch (current) {
      TodayInvoicesLoaded s => s.anchorDayKey,
      TodayInvoicesLoading s => s.anchorDayKey,
      TodayInvoicesError s => s.anchorDayKey,
      _ => _todayKey,
    };
    final target = InvoiceDateKeys.shiftDayKey(baseDay, deltaDays);
    await selectAnchorDay(target);
  }

  Future<void> refreshManual() async {
    if (!_hasAccess()) {
      emit(const TodayInvoicesUnauthorized());
      return;
    }
    final current = state;
    final anchor = current is TodayInvoicesLoaded
        ? current.anchorDayKey
        : _todayKey;
    await _loadForAnchorDay(anchorDayKey: anchor, pageSize: _activePageSize);
  }

  Future<void> _loadForAnchorDay({
    required String anchorDayKey,
    required int pageSize,
  }) async {
    final epoch = ++_loadEpoch;
    emit(TodayInvoicesLoading(anchorDayKey: anchorDayKey, pageSize: pageSize));

    final feedResult = await getInvoicesCursorFeedUseCase(
      GetInvoicesCursorFeedParams(limit: pageSize, maxDayKey: anchorDayKey),
    );
    if (isClosed || epoch != _loadEpoch) return;

    await feedResult.fold(
      (failure) async {
        if (!isClosed && epoch == _loadEpoch) {
          emit(
            TodayInvoicesError(
              message: failure.message,
              anchorDayKey: anchorDayKey,
            ),
          );
        }
      },
      (feed) async {
        final keysToFetch = <String>{
          anchorDayKey,
          for (final inv in feed.invoices)
            if (inv.dayKey != null && inv.dayKey!.isNotEmpty) inv.dayKey!,
        }.toList();

        final summaryResult = await getDailyInvoiceSummariesUseCase(
          keysToFetch,
        );
        if (isClosed || epoch != _loadEpoch) return;

        final summaries = summaryResult.fold(
          (_) => const <String, DailyInvoiceSummaryEntity>{},
          (map) => map,
        );

        final last = feed.invoices.isNotEmpty ? feed.invoices.last : null;

        emit(
          TodayInvoicesLoaded(
            anchorDayKey: anchorDayKey,
            activeHeadingDayKey: anchorDayKey,
            invoices: feed.invoices,
            dailySummaries: summaries,
            hasMore: feed.hasMore,
            pageSize: pageSize,
            cursorDayKey: last?.dayKey,
            cursorCreatedAtMs: last?.createdAtMs,
            cursorId: last?.id,
          ),
        );
      },
    );
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! TodayInvoicesLoaded) return;
    if (current.isFetchingMore || !current.hasMore) return;

    final epoch = _loadEpoch;
    final anchorAtStart = current.anchorDayKey;
    emit(current.copyWith(isFetchingMore: true));

    final feedResult = await getInvoicesCursorFeedUseCase(
      GetInvoicesCursorFeedParams(
        limit: current.pageSize,
        maxDayKey: anchorAtStart,
        cursorDayKey: current.cursorDayKey,
        cursorCreatedAtMs: current.cursorCreatedAtMs,
        cursorId: current.cursorId,
      ),
    );
    if (isClosed || epoch != _loadEpoch) return;

    await feedResult.fold(
      (_) async {
        final latest = state;
        if (latest is TodayInvoicesLoaded &&
            !isClosed &&
            epoch == _loadEpoch &&
            latest.anchorDayKey == anchorAtStart) {
          emit(latest.copyWith(isFetchingMore: false));
        }
      },
      (feed) async {
        final latest = state;
        if (latest is! TodayInvoicesLoaded ||
            isClosed ||
            epoch != _loadEpoch ||
            latest.anchorDayKey != anchorAtStart) {
          return;
        }

        final existingIds = latest.invoices.map((e) => e.id).toSet();
        final merged = <InvoiceEntity>[
          ...latest.invoices,
          ...feed.invoices.where((e) => !existingIds.contains(e.id)),
        ];

        final missingSummaryKeys = <String>{
          for (final inv in feed.invoices)
            if (inv.dayKey != null &&
                inv.dayKey!.isNotEmpty &&
                !latest.dailySummaries.containsKey(inv.dayKey))
              inv.dayKey!,
        }.toList();

        var updatedSummaries = latest.dailySummaries;
        if (missingSummaryKeys.isNotEmpty) {
          final summaryResult = await getDailyInvoiceSummariesUseCase(
            missingSummaryKeys,
          );
          if (isClosed ||
              epoch != _loadEpoch ||
              state is! TodayInvoicesLoaded ||
              (state as TodayInvoicesLoaded).anchorDayKey != anchorAtStart) {
            return;
          }
          summaryResult.fold((_) {}, (map) {
            updatedSummaries = {...latest.dailySummaries, ...map};
          });
        }

        final last = feed.invoices.isNotEmpty
            ? feed.invoices.last
            : (merged.isNotEmpty ? merged.last : null);

        // Advance epoch so any concurrent silentRefresh discards its stale snapshot.
        _loadEpoch++;
        emit(
          latest.copyWith(
            invoices: merged,
            dailySummaries: updatedSummaries,
            hasMore: feed.hasMore,
            isFetchingMore: false,
            cursorDayKey: last?.dayKey,
            cursorCreatedAtMs: last?.createdAtMs,
            cursorId: last?.id,
          ),
        );
      },
    );
  }

  /// Silently merges newly created/updated/deleted invoices and fresh daily
  /// summaries without replacing the list with a loading skeleton or moving
  /// the user's scroll position.
  Future<void> silentRefresh({
    int? affectedInvoiceId,
    String? affectedDayKey,
  }) async {
    if (!_hasAccess()) {
      if (state is! TodayInvoicesUnauthorized) {
        emit(const TodayInvoicesUnauthorized());
      }
      return;
    }
    final current = state;
    if (current is! TodayInvoicesLoaded ||
        _isSilentRefreshing ||
        current.isFetchingMore) {
      return;
    }

    final epoch = _loadEpoch;
    _isSilentRefreshing = true;
    try {
      final headLimit = math.max(
        current.pageSize,
        math.min(current.invoices.length, current.pageSize * 2),
      );
      final feedResult = await getInvoicesCursorFeedUseCase(
        GetInvoicesCursorFeedParams(
          limit: headLimit,
          maxDayKey: current.anchorDayKey,
        ),
      );
      if (isClosed || epoch != _loadEpoch) return;

      List<InvoiceEntity>? freshHead;
      bool? freshHeadHasMore;
      feedResult.fold((_) {}, (feed) {
        freshHead = feed.invoices;
        freshHeadHasMore = feed.hasMore;
      });
      if (freshHead == null) return;

      final headIds = freshHead!.map((e) => e.id).toSet();
      final oldestHead = freshHead!.isNotEmpty ? freshHead!.last : null;

      // Keep older paginated rows strictly past the refreshed head boundary.
      final tail = <InvoiceEntity>[];
      if (oldestHead != null && current.invoices.length > headLimit) {
        for (final inv in current.invoices) {
          if (headIds.contains(inv.id)) continue;
          if (_isStrictlyOlderThan(inv, oldestHead)) {
            tail.add(inv);
          }
        }
      }

      final merged = <InvoiceEntity>[...freshHead!, ...tail];

      // Handle edits/deletes for an invoice opened from deeper than the head window.
      String? extraAffectedDayKey;
      if (affectedInvoiceId != null && !headIds.contains(affectedInvoiceId)) {
        final detailResult = await getInvoiceDetailsUseCase(affectedInvoiceId);
        if (isClosed || epoch != _loadEpoch) return;

        final existingIdx = merged.indexWhere((e) => e.id == affectedInvoiceId);
        detailResult.fold(
          (failure) {
            if (existingIdx != -1 &&
                failure.message.toLowerCase().contains('not found')) {
              merged.removeAt(existingIdx);
            }
          },
          (details) {
            final updatedInv = details.invoice;
            extraAffectedDayKey = updatedInv.dayKey;
            final isVisible =
                !updatedInv.isDeleted &&
                (updatedInv.dayKey == null ||
                    updatedInv.dayKey!.compareTo(current.anchorDayKey) <= 0);
            if (!isVisible) {
              if (existingIdx != -1) {
                merged.removeAt(existingIdx);
              }
            } else if (existingIdx != -1) {
              merged[existingIdx] = updatedInv;
            }
          },
        );
      }

      final keysToRefresh = <String>{
        current.anchorDayKey,
        current.activeHeadingDayKey,
        ...current.dailySummaries.keys,
        for (final inv in merged)
          if (inv.dayKey != null && inv.dayKey!.isNotEmpty) inv.dayKey!,
        if (affectedDayKey != null && affectedDayKey.isNotEmpty) affectedDayKey,
        if (extraAffectedDayKey != null && extraAffectedDayKey!.isNotEmpty)
          extraAffectedDayKey!,
      }.toList();

      final summaryResult = await getDailyInvoiceSummariesUseCase(
        keysToRefresh,
      );
      if (isClosed || epoch != _loadEpoch) return;

      final latest = state;
      if (latest is! TodayInvoicesLoaded ||
          latest.isFetchingMore ||
          latest.anchorDayKey != current.anchorDayKey) {
        return;
      }

      final freshSummaries = summaryResult.fold(
        (_) => latest.dailySummaries,
        (map) => map,
      );

      final effectiveLast = merged.isNotEmpty ? merged.last : null;
      final hasMore = tail.isNotEmpty
          ? latest.hasMore
          : (freshHeadHasMore ?? latest.hasMore);

      // Avoid emitting if nothing changed so the widget tree doesn't rebuild needlessly.
      if (_invoicesEqual(latest.invoices, merged) &&
          _summariesEqual(latest.dailySummaries, freshSummaries) &&
          latest.hasMore == hasMore) {
        return;
      }

      emit(
        latest.copyWith(
          invoices: merged,
          dailySummaries: freshSummaries,
          hasMore: hasMore,
          cursorDayKey: effectiveLast?.dayKey,
          cursorCreatedAtMs: effectiveLast?.createdAtMs,
          cursorId: effectiveLast?.id,
          clearCursor: effectiveLast == null,
        ),
      );
    } finally {
      _isSilentRefreshing = false;
    }
  }

  void updateActiveHeadingDay(String dayKey) {
    final current = state;
    if (current is! TodayInvoicesLoaded) return;
    if (dayKey.isEmpty || current.activeHeadingDayKey == dayKey) return;
    emit(current.copyWith(activeHeadingDayKey: dayKey));
  }

  void toggleSplitExpanded(int invoiceId) {
    final current = state;
    if (current is! TodayInvoicesLoaded) return;
    final next = Set<int>.from(current.expandedSplitInvoiceIds);
    if (!next.add(invoiceId)) {
      next.remove(invoiceId);
    }
    emit(current.copyWith(expandedSplitInvoiceIds: next));
  }

  bool _isStrictlyOlderThan(InvoiceEntity a, InvoiceEntity b) {
    final aDay = a.dayKey ?? '';
    final bDay = b.dayKey ?? '';
    final dayCmp = aDay.compareTo(bDay);
    if (dayCmp != 0) return dayCmp < 0;
    final aMs = a.createdAtMs ?? 0;
    final bMs = b.createdAtMs ?? 0;
    if (aMs != bMs) return aMs < bMs;
    return a.id < b.id;
  }

  bool _invoicesEqual(List<InvoiceEntity> a, List<InvoiceEntity> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  bool _summariesEqual(
    Map<String, DailyInvoiceSummaryEntity> a,
    Map<String, DailyInvoiceSummaryEntity> b,
  ) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }
}
