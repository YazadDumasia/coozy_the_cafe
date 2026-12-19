part of 'walk_in_waitlist_cubit.dart';

sealed class WalkInWaitlistState extends Equatable {
  const WalkInWaitlistState();

  @override
  List<Object?> get props => [];
}

class WalkInWaitlistInitial extends WalkInWaitlistState {
  const WalkInWaitlistInitial();
}

class WalkInWaitlistLoading extends WalkInWaitlistState {
  const WalkInWaitlistLoading();
}

class WalkInWaitlistError extends WalkInWaitlistState {
  final String message;

  const WalkInWaitlistError(this.message);

  @override
  List<Object?> get props => [message];
}

class WalkInWaitlistLoaded extends WalkInWaitlistState {
  final List<WaitlistEntryEntity> allEntries;
  final List<TableEntity> tables;
  final WaitlistStatusFilter statusFilter;
  final String searchQuery;
  final bool isSubmitting;
  final bool navigateToMenuOnSeat;
  final String? snackMessage;
  final bool isErrorSnack;

  const WalkInWaitlistLoaded({
    required this.allEntries,
    required this.tables,
    this.statusFilter = WaitlistStatusFilter.waiting,
    this.searchQuery = '',
    this.isSubmitting = false,
    this.navigateToMenuOnSeat = true,
    this.snackMessage,
    this.isErrorSnack = false,
  });

  List<WaitlistEntryEntity> get waitingEntries =>
      allEntries.where((e) => e.status == WaitlistEntryStatus.waiting).toList();

  List<WaitlistEntryEntity> get seatedEntries =>
      allEntries.where((e) => e.status == WaitlistEntryStatus.seated).toList();

  List<WaitlistEntryEntity> get historyEntries =>
      allEntries.where((e) => e.status != WaitlistEntryStatus.waiting).toList();

  List<TableEntity> get vacantTables =>
      tables.where((t) => t.status == TableStatus.empty).toList();

  int get totalWaitingGuests =>
      waitingEntries.fold(0, (sum, entry) => sum + entry.partySize);

  int? queuePositionOf(WaitlistEntryEntity entry) {
    if (!entry.isWaiting) return null;
    final idx = waitingEntries.indexWhere((e) => e.id == entry.id);
    return idx >= 0 ? idx + 1 : null;
  }

  List<WaitlistEntryEntity> get filteredEntries {
    final q = searchQuery.trim().toLowerCase();
    final Iterable<WaitlistEntryEntity> source;
    switch (statusFilter) {
      case WaitlistStatusFilter.waiting:
        source = waitingEntries;
        break;
      case WaitlistStatusFilter.seated:
        source = seatedEntries.reversed;
        break;
      case WaitlistStatusFilter.history:
        source = historyEntries.reversed;
        break;
      case WaitlistStatusFilter.all:
        source = [...waitingEntries, ...historyEntries.reversed];
        break;
    }

    if (q.isEmpty) return source.toList();
    return source.where((entry) {
      final nameMatch = entry.guestName.toLowerCase().contains(q);
      final phoneMatch = (entry.phoneNumber ?? '').toLowerCase().contains(q);
      final notesMatch = (entry.notes ?? '').toLowerCase().contains(q);
      final tableMatch = (entry.assignedTableName ?? '').toLowerCase().contains(
        q,
      );
      return nameMatch || phoneMatch || notesMatch || tableMatch;
    }).toList();
  }

  WalkInWaitlistLoaded copyWith({
    List<WaitlistEntryEntity>? allEntries,
    List<TableEntity>? tables,
    WaitlistStatusFilter? statusFilter,
    String? searchQuery,
    bool? isSubmitting,
    bool? navigateToMenuOnSeat,
    String? snackMessage,
    bool? isErrorSnack,
    bool clearSnack = false,
  }) {
    return WalkInWaitlistLoaded(
      allEntries: allEntries ?? this.allEntries,
      tables: tables ?? this.tables,
      statusFilter: statusFilter ?? this.statusFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      navigateToMenuOnSeat: navigateToMenuOnSeat ?? this.navigateToMenuOnSeat,
      snackMessage: clearSnack ? null : (snackMessage ?? this.snackMessage),
      isErrorSnack: clearSnack ? false : (isErrorSnack ?? this.isErrorSnack),
    );
  }

  @override
  List<Object?> get props => [
    allEntries,
    tables,
    statusFilter,
    searchQuery,
    isSubmitting,
    navigateToMenuOnSeat,
    snackMessage,
    isErrorSnack,
  ];
}
