part of 'today_invoices_cubit.dart';

sealed class TodayInvoicesState extends Equatable {
  const TodayInvoicesState();

  @override
  List<Object?> get props => [];
}

class TodayInvoicesInitial extends TodayInvoicesState {
  const TodayInvoicesInitial();
}

class TodayInvoicesUnauthorized extends TodayInvoicesState {
  const TodayInvoicesUnauthorized();
}

class TodayInvoicesLoading extends TodayInvoicesState {
  final String anchorDayKey;
  final int pageSize;

  const TodayInvoicesLoading({
    required this.anchorDayKey,
    required this.pageSize,
  });

  @override
  List<Object?> get props => [anchorDayKey, pageSize];
}

class TodayInvoicesError extends TodayInvoicesState {
  final String message;
  final String anchorDayKey;

  const TodayInvoicesError({required this.message, required this.anchorDayKey});

  @override
  List<Object?> get props => [message, anchorDayKey];
}

class TodayInvoicesLoaded extends TodayInvoicesState {
  final String anchorDayKey;
  final String activeHeadingDayKey;
  final List<InvoiceEntity> invoices;
  final Map<String, DailyInvoiceSummaryEntity> dailySummaries;
  final Set<int> expandedSplitInvoiceIds;
  final bool hasMore;
  final bool isFetchingMore;
  final int pageSize;
  final String? cursorDayKey;
  final int? cursorCreatedAtMs;
  final int? cursorId;

  const TodayInvoicesLoaded({
    required this.anchorDayKey,
    required this.activeHeadingDayKey,
    required this.invoices,
    required this.dailySummaries,
    this.expandedSplitInvoiceIds = const {},
    required this.hasMore,
    this.isFetchingMore = false,
    required this.pageSize,
    this.cursorDayKey,
    this.cursorCreatedAtMs,
    this.cursorId,
  });

  DailyInvoiceSummaryEntity? summaryFor(String dayKey) =>
      dailySummaries[dayKey];

  /// Returns `true` when the selected [anchorDayKey] has no invoices at the top
  /// of the feed (even if earlier days might exist).
  bool get isAnchorDayEmpty {
    final anchorSummary = dailySummaries[anchorDayKey];
    if (anchorSummary != null && anchorSummary.invoiceCount > 0) {
      return false;
    }
    return invoices.isEmpty ||
        invoices.first.dayKey == null ||
        invoices.first.dayKey!.compareTo(anchorDayKey) < 0;
  }

  TodayInvoicesLoaded copyWith({
    String? anchorDayKey,
    String? activeHeadingDayKey,
    List<InvoiceEntity>? invoices,
    Map<String, DailyInvoiceSummaryEntity>? dailySummaries,
    Set<int>? expandedSplitInvoiceIds,
    bool? hasMore,
    bool? isFetchingMore,
    int? pageSize,
    String? cursorDayKey,
    int? cursorCreatedAtMs,
    int? cursorId,
    bool clearCursor = false,
  }) {
    return TodayInvoicesLoaded(
      anchorDayKey: anchorDayKey ?? this.anchorDayKey,
      activeHeadingDayKey: activeHeadingDayKey ?? this.activeHeadingDayKey,
      invoices: invoices ?? this.invoices,
      dailySummaries: dailySummaries ?? this.dailySummaries,
      expandedSplitInvoiceIds:
          expandedSplitInvoiceIds ?? this.expandedSplitInvoiceIds,
      hasMore: hasMore ?? this.hasMore,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
      pageSize: pageSize ?? this.pageSize,
      cursorDayKey: clearCursor ? null : (cursorDayKey ?? this.cursorDayKey),
      cursorCreatedAtMs: clearCursor
          ? null
          : (cursorCreatedAtMs ?? this.cursorCreatedAtMs),
      cursorId: clearCursor ? null : (cursorId ?? this.cursorId),
    );
  }

  @override
  List<Object?> get props => [
    anchorDayKey,
    activeHeadingDayKey,
    invoices,
    dailySummaries,
    expandedSplitInvoiceIds,
    hasMore,
    isFetchingMore,
    pageSize,
    cursorDayKey,
    cursorCreatedAtMs,
    cursorId,
  ];
}
