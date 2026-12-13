part of 'stock_alerts_cubit.dart';

enum StockAlertsFeedback { dismissed, thresholdUpdated, reorderCreated }

sealed class StockAlertsState extends Equatable {
  const StockAlertsState();

  @override
  List<Object?> get props => [];
}

class StockAlertsInitial extends StockAlertsState {
  const StockAlertsInitial();
}

class StockAlertsLoading extends StockAlertsState {
  const StockAlertsLoading();
}

class StockAlertsError extends StockAlertsState {
  final String errorMessage;
  const StockAlertsError(this.errorMessage);

  @override
  List<Object?> get props => [errorMessage];
}

class StockAlertsLoaded extends StockAlertsState {
  final List<StockAlert> alerts;
  final List<StockThreshold> thresholds;
  final List<AutoReorderSuggestion> reorderSuggestions;
  final AlertSeverity? filterSeverity;
  final String searchQuery;
  final StockAlertsFeedback? feedback;
  final int feedbackCount;

  const StockAlertsLoaded({
    required this.alerts,
    required this.thresholds,
    required this.reorderSuggestions,
    this.filterSeverity,
    this.searchQuery = '',
    this.feedback,
    this.feedbackCount = 0,
  });

  List<StockAlert> get filteredAlerts {
    return alerts.where((a) {
      final matchesSeverity =
          filterSeverity == null || a.severity == filterSeverity;

      final matchesQuery =
          searchQuery.isEmpty ||
          a.inventoryName.toLowerCase().contains(searchQuery.toLowerCase());

      return matchesSeverity && matchesQuery;
    }).toList();
  }

  int get criticalCount => alerts
      .where(
        (a) =>
            a.severity == AlertSeverity.critical ||
            a.severity == AlertSeverity.outOfStock,
      )
      .length;

  int get warningCount =>
      alerts.where((a) => a.severity == AlertSeverity.warning).length;

  double get totalSuggestedReorderCost => reorderSuggestions.fold<double>(
    0.0,
    (sum, s) => sum + s.estimatedTotalCost,
  );

  StockAlertsLoaded copyWith({
    List<StockAlert>? alerts,
    List<StockThreshold>? thresholds,
    List<AutoReorderSuggestion>? reorderSuggestions,
    AlertSeverity? filterSeverity,
    bool clearFilterSeverity = false,
    String? searchQuery,
    StockAlertsFeedback? feedback,
    bool clearFeedback = false,
    int? feedbackCount,
  }) {
    return StockAlertsLoaded(
      alerts: alerts ?? this.alerts,
      thresholds: thresholds ?? this.thresholds,
      reorderSuggestions: reorderSuggestions ?? this.reorderSuggestions,
      filterSeverity: clearFilterSeverity
          ? null
          : (filterSeverity ?? this.filterSeverity),
      searchQuery: searchQuery ?? this.searchQuery,
      feedback: clearFeedback ? null : (feedback ?? this.feedback),
      feedbackCount: clearFeedback ? 0 : (feedbackCount ?? this.feedbackCount),
    );
  }

  @override
  List<Object?> get props => [
    alerts,
    thresholds,
    reorderSuggestions,
    filterSeverity,
    searchQuery,
    feedback,
    feedbackCount,
  ];
}
