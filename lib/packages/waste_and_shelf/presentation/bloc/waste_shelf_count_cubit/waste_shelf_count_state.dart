part of 'waste_shelf_count_cubit.dart';

sealed class WasteShelfCountState extends Equatable {
  const WasteShelfCountState();

  @override
  List<Object?> get props => [];
}

class WasteShelfCountInitial extends WasteShelfCountState {}

class WasteShelfCountLoading extends WasteShelfCountState {}

class WasteShelfCountError extends WasteShelfCountState {
  final String message;

  const WasteShelfCountError(this.message);

  @override
  List<Object?> get props => [message];
}

class WasteShelfCountLoaded extends WasteShelfCountState {
  final List<InventoryItem> items;
  final List<StockAdjustment> recentAdjustments;
  final Map<int, double> countedByItemId;
  final InventoryItem? selectedWasteItem;
  final String searchQuery;
  final bool onlyDiscrepancies;
  final bool isSubmitting;
  final ShelfCountBatchResult? lastBatchResult;
  final String? actionError;

  const WasteShelfCountLoaded({
    required this.items,
    required this.recentAdjustments,
    this.countedByItemId = const {},
    this.selectedWasteItem,
    this.searchQuery = '',
    this.onlyDiscrepancies = false,
    this.isSubmitting = false,
    this.lastBatchResult,
    this.actionError,
  });

  ShelfCountDraftSummary get draftSummary =>
      WasteAndShelfCountCalculator.summarizeDraft(
        items: items,
        countedByItemId: countedByItemId,
      );

  List<InventoryItem> get filteredShelfItems {
    final query = searchQuery.trim().toLowerCase();
    return items.where((item) {
      if (query.isNotEmpty) {
        final nameMatch = (item.name ?? '').toLowerCase().contains(query);
        final unitMatch = (item.purchaseUnit ?? '').toLowerCase().contains(
          query,
        );
        if (!nameMatch && !unitMatch) return false;
      }
      if (onlyDiscrepancies) {
        final id = item.id;
        if (id == null) return false;
        final entered = countedByItemId[id];
        if (entered == null) return false;
        final variance = WasteAndShelfCountCalculator.calculateVariance(
          expectedStock: item.currentStock ?? 0.0,
          countedStock: entered,
        );
        if (variance == 0.0) return false;
      }
      return true;
    }).toList();
  }

  List<StockAdjustment> get recentWasteLogs => recentAdjustments
      .where(
        (a) =>
            WasteAndShelfCountCalculator.classifyReason(a.reason) ==
            StockAdjustmentLogKind.waste,
      )
      .toList();

  List<StockAdjustment> get recentShelfCountLogs => recentAdjustments
      .where(
        (a) =>
            WasteAndShelfCountCalculator.classifyReason(a.reason) ==
            StockAdjustmentLogKind.shelfCount,
      )
      .toList();

  WasteShelfCountLoaded copyWith({
    List<InventoryItem>? items,
    List<StockAdjustment>? recentAdjustments,
    Map<int, double>? countedByItemId,
    InventoryItem? selectedWasteItem,
    bool clearSelectedWasteItem = false,
    String? searchQuery,
    bool? onlyDiscrepancies,
    bool? isSubmitting,
    ShelfCountBatchResult? lastBatchResult,
    bool clearLastBatchResult = false,
    String? actionError,
    bool clearActionError = false,
  }) {
    return WasteShelfCountLoaded(
      items: items ?? this.items,
      recentAdjustments: recentAdjustments ?? this.recentAdjustments,
      countedByItemId: countedByItemId ?? this.countedByItemId,
      selectedWasteItem: clearSelectedWasteItem
          ? null
          : (selectedWasteItem ?? this.selectedWasteItem),
      searchQuery: searchQuery ?? this.searchQuery,
      onlyDiscrepancies: onlyDiscrepancies ?? this.onlyDiscrepancies,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      lastBatchResult: clearLastBatchResult
          ? null
          : (lastBatchResult ?? this.lastBatchResult),
      actionError: clearActionError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
    items,
    recentAdjustments,
    countedByItemId,
    selectedWasteItem,
    searchQuery,
    onlyDiscrepancies,
    isSubmitting,
    lastBatchResult,
    actionError,
  ];
}
