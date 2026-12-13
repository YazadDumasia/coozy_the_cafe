part of 'void_refund_log_cubit.dart';

sealed class VoidRefundLogState extends Equatable {
  const VoidRefundLogState();

  @override
  List<Object?> get props => [];
}

class VoidRefundLogInitial extends VoidRefundLogState {
  const VoidRefundLogInitial();
}

class VoidRefundLogLoading extends VoidRefundLogState {
  const VoidRefundLogLoading();
}

class VoidRefundLogError extends VoidRefundLogState {
  final String message;

  const VoidRefundLogError(this.message);

  @override
  List<Object?> get props => [message];
}

class VoidRefundLogLoaded extends VoidRefundLogState {
  final List<VoidRefundLogEntity> allLogs;
  final VoidRefundEventType selectedType;
  final String searchQuery;
  final DateTimeRange? dateRange;

  const VoidRefundLogLoaded({
    required this.allLogs,
    this.selectedType = VoidRefundEventType.all,
    this.searchQuery = '',
    this.dateRange,
  });

  List<VoidRefundLogEntity> get filteredLogs {
    final q = searchQuery.trim().toLowerCase();
    return allLogs.where((log) {
      if (selectedType != VoidRefundEventType.all &&
          log.eventType != selectedType) {
        return false;
      }

      if (dateRange != null) {
        final start = DateTime(
          dateRange!.start.year,
          dateRange!.start.month,
          dateRange!.start.day,
        );
        final end = DateTime(
          dateRange!.end.year,
          dateRange!.end.month,
          dateRange!.end.day,
          23,
          59,
          59,
          999,
        );
        if (log.createdAt.isBefore(start) || log.createdAt.isAfter(end)) {
          return false;
        }
      }

      if (q.isNotEmpty) {
        final reasonMatch = log.reasonLabel.toLowerCase().contains(q);
        final itemMatch = (log.itemName ?? '').toLowerCase().contains(q);
        final tableMatch = (log.tableLabel ?? '').toLowerCase().contains(q);
        final noteMatch = (log.customNotes ?? '').toLowerCase().contains(q);
        final orderMatch = log.orderId?.toString().contains(q) ?? false;
        final invoiceMatch = log.invoiceId?.toString().contains(q) ?? false;
        if (!reasonMatch &&
            !itemMatch &&
            !tableMatch &&
            !noteMatch &&
            !orderMatch &&
            !invoiceMatch) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  VoidRefundSummary get summary => VoidRefundSummary.fromLogs(filteredLogs);

  int countForType(VoidRefundEventType type) {
    if (type == VoidRefundEventType.all) return allLogs.length;
    return allLogs.where((log) => log.eventType == type).length;
  }

  VoidRefundLogLoaded copyWith({
    List<VoidRefundLogEntity>? allLogs,
    VoidRefundEventType? selectedType,
    String? searchQuery,
    DateTimeRange? dateRange,
    bool clearDateRange = false,
  }) {
    return VoidRefundLogLoaded(
      allLogs: allLogs ?? this.allLogs,
      selectedType: selectedType ?? this.selectedType,
      searchQuery: searchQuery ?? this.searchQuery,
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
    );
  }

  @override
  List<Object?> get props => [allLogs, selectedType, searchQuery, dateRange];
}
