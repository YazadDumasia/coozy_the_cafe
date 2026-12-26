import 'package:equatable/equatable.dart';

class SalesForecastPoint extends Equatable {
  const SalesForecastPoint({
    required this.dateIso,
    required this.predictedSales,
    required this.predictedOrders,
    required this.lowerBound,
    required this.upperBound,
    this.dayOfWeek = 1,
    this.seasonalFactor = 1.0,
  });

  final String dateIso;
  final double predictedSales;
  final int predictedOrders;
  final double lowerBound;
  final double upperBound;
  final int dayOfWeek; // 1 = Monday .. 7 = Sunday
  final double seasonalFactor;

  Map<String, dynamic> toMap() => {
    'dateIso': dateIso,
    'predictedSales': predictedSales,
    'predictedOrders': predictedOrders,
    'lowerBound': lowerBound,
    'upperBound': upperBound,
    'dayOfWeek': dayOfWeek,
    'seasonalFactor': seasonalFactor,
  };

  @override
  List<Object?> get props => [
    dateIso,
    predictedSales,
    predictedOrders,
    lowerBound,
    upperBound,
    dayOfWeek,
    seasonalFactor,
  ];
}

class HourlyDemandPoint extends Equatable {
  const HourlyDemandPoint({
    required this.hourOfDay,
    required this.orderCount,
    required this.totalSales,
    required this.isPeakHour,
  });

  final int hourOfDay; // 0..23
  final int orderCount;
  final double totalSales;
  final bool isPeakHour;

  String get timeLabel {
    final hour = hourOfDay % 12 == 0 ? 12 : hourOfDay % 12;
    final amPm = hourOfDay < 12 ? 'AM' : 'PM';
    return '$hour $amPm';
  }

  @override
  List<Object?> get props => [hourOfDay, orderCount, totalSales, isPeakHour];
}

class StockDepletionForecast extends Equatable {
  const StockDepletionForecast({
    required this.inventoryId,
    required this.inventoryName,
    required this.currentStock,
    required this.unit,
    required this.dailyConsumptionRate,
    required this.estimatedDaysRemaining,
    required this.isUrgentReorder,
    this.minThreshold = 5.0,
    this.reorderQuantity = 20.0,
    this.preferredSupplier = '',
    this.estimatedUnitCost = 0.0,
    this.wasteConsumedQty = 0.0,
    this.hasConsumption = false,
  });

  final int inventoryId;
  final String inventoryName;
  final double currentStock;
  final String unit;
  final double dailyConsumptionRate;
  final double estimatedDaysRemaining;
  final bool isUrgentReorder; // <= 2.5 days or out-of-stock
  final double minThreshold;
  final double reorderQuantity;
  final String preferredSupplier;
  final double estimatedUnitCost;
  final double wasteConsumedQty;
  final bool hasConsumption;

  @override
  List<Object?> get props => [
    inventoryId,
    inventoryName,
    currentStock,
    unit,
    dailyConsumptionRate,
    estimatedDaysRemaining,
    isUrgentReorder,
    minThreshold,
    reorderQuantity,
    preferredSupplier,
    estimatedUnitCost,
    wasteConsumedQty,
    hasConsumption,
  ];
}

enum MenuEngineeringCategory {
  star, // High profit, high sales
  plowhorse, // Low profit, high sales (popular workhorse)
  puzzle, // High profit, low sales (niche/gem)
  dog, // Low profit, low sales (reconsider/remove)
}

class MenuEngineeringItem extends Equatable {
  const MenuEngineeringItem({
    required this.itemId,
    required this.name,
    required this.totalQuantitySold,
    required this.totalRevenue,
    required this.unitMargin,
    required this.marginPercentage,
    required this.category,
  });

  final int itemId;
  final String name;
  final int totalQuantitySold;
  final double totalRevenue;
  final double unitMargin;
  final double marginPercentage;
  final MenuEngineeringCategory category;

  @override
  List<Object?> get props => [
    itemId,
    name,
    totalQuantitySold,
    totalRevenue,
    unitMargin,
    marginPercentage,
    category,
  ];
}

class WeekdayPatternPoint extends Equatable {
  const WeekdayPatternPoint({
    required this.weekday,
    required this.averageSales,
    required this.averageOrders,
    required this.relativeIndex,
  });

  final int weekday; // 1 = Monday .. 7 = Sunday
  final double averageSales;
  final double averageOrders;
  final double relativeIndex; // 1.0 = baseline daily average

  @override
  List<Object?> get props => [
    weekday,
    averageSales,
    averageOrders,
    relativeIndex,
  ];
}

class DishDemandForecast extends Equatable {
  const DishDemandForecast({
    required this.itemId,
    required this.itemName,
    required this.tomorrowPredictedUnits,
    required this.sevenDayPredictedUnits,
    required this.recentDailyAverage,
    required this.trendDeltaPct,
    required this.unitMargin,
    required this.marginPercentage,
    required this.category,
  });

  final int itemId;
  final String itemName;
  final int tomorrowPredictedUnits;
  final int sevenDayPredictedUnits;
  final double recentDailyAverage;
  final double trendDeltaPct;
  final double unitMargin;
  final double marginPercentage;
  final MenuEngineeringCategory category;

  @override
  List<Object?> get props => [
    itemId,
    itemName,
    tomorrowPredictedUnits,
    sevenDayPredictedUnits,
    recentDailyAverage,
    trendDeltaPct,
    unitMargin,
    marginPercentage,
    category,
  ];
}

class ReservationPrepWindow extends Equatable {
  const ReservationPrepWindow({
    required this.dateIso,
    required this.reservationCount,
    required this.totalGuests,
    required this.morningGuests,
    required this.afternoonGuests,
    required this.eveningGuests,
  });

  final String dateIso;
  final int reservationCount;
  final int totalGuests;
  final int morningGuests;
  final int afternoonGuests;
  final int eveningGuests;

  @override
  List<Object?> get props => [
    dateIso,
    reservationCount,
    totalGuests,
    morningGuests,
    afternoonGuests,
    eveningGuests,
  ];
}

enum ReorderUrgency { critical, soon, watch }

class ReorderRecommendation extends Equatable {
  const ReorderRecommendation({
    required this.inventoryId,
    required this.inventoryName,
    required this.currentStock,
    required this.minThreshold,
    required this.reorderQuantity,
    required this.unit,
    required this.dailyConsumptionRate,
    required this.estimatedDaysRemaining,
    required this.suggestedReorderQty,
    required this.preferredSupplier,
    required this.estimatedUnitCost,
    required this.estimatedTotalCost,
    required this.urgency,
  });

  final int inventoryId;
  final String inventoryName;
  final double currentStock;
  final double minThreshold;
  final double reorderQuantity;
  final String unit;
  final double dailyConsumptionRate;
  final double estimatedDaysRemaining;
  final double suggestedReorderQty;
  final String preferredSupplier;
  final double estimatedUnitCost;
  final double estimatedTotalCost;
  final ReorderUrgency urgency;

  @override
  List<Object?> get props => [
    inventoryId,
    inventoryName,
    currentStock,
    minThreshold,
    reorderQuantity,
    unit,
    dailyConsumptionRate,
    estimatedDaysRemaining,
    suggestedReorderQty,
    preferredSupplier,
    estimatedUnitCost,
    estimatedTotalCost,
    urgency,
  ];
}

class ComboOpportunity extends Equatable {
  const ComboOpportunity({
    required this.itemAId,
    required this.itemAName,
    required this.itemBId,
    required this.itemBName,
    required this.coOrderCount,
    required this.supportPct,
    required this.combinedUnitPrice,
    required this.alreadyInCombo,
  });

  final int itemAId;
  final String itemAName;
  final int itemBId;
  final String itemBName;
  final int coOrderCount;
  final double supportPct;
  final double combinedUnitPrice;
  final bool alreadyInCombo;

  @override
  List<Object?> get props => [
    itemAId,
    itemAName,
    itemBId,
    itemBName,
    coOrderCount,
    supportPct,
    combinedUnitPrice,
    alreadyInCombo,
  ];
}

enum InsightsBriefSignalType {
  revenueMomentum,
  peakRushWindow,
  urgentReorderAction,
  reservationLoad,
  comboOpportunity,
  wasteWatch,
  topStarItem,
}

enum InsightsBriefSeverity { info, positive, warning, critical }

class InsightsBriefSignal extends Equatable {
  const InsightsBriefSignal({
    required this.type,
    required this.severity,
    this.primaryText = '',
    this.secondaryText = '',
    this.numericValue = 0.0,
    this.countValue = 0,
  });

  final InsightsBriefSignalType type;
  final InsightsBriefSeverity severity;
  final String primaryText;
  final String secondaryText;
  final double numericValue;
  final int countValue;

  @override
  List<Object?> get props => [
    type,
    severity,
    primaryText,
    secondaryText,
    numericValue,
    countValue,
  ];
}

class DemandInsights extends Equatable {
  const DemandInsights({
    required this.salesForecasts,
    required this.hourlyDemands,
    required this.depletionForecasts,
    required this.menuMatrixItems,
    required this.expectedTomorrowSales,
    required this.growthTrendPercentage,
    this.hasSalesHistory = false,
    this.hasHourlyData = false,
    this.hasConsumptionHistory = false,
    this.predictedTomorrowOrders = 0,
    this.sevenDayProjectedRevenue = 0.0,
    this.sevenDayProjectedOrders = 0,
    this.weekdayPatterns = const <WeekdayPatternPoint>[],
    this.dishForecasts = const <DishDemandForecast>[],
    this.upcomingReservations = const <ReservationPrepWindow>[],
    this.reorderRecommendations = const <ReorderRecommendation>[],
    this.comboOpportunities = const <ComboOpportunity>[],
    this.briefSignals = const <InsightsBriefSignal>[],
  });

  final List<SalesForecastPoint> salesForecasts;
  final List<HourlyDemandPoint> hourlyDemands;
  final List<StockDepletionForecast> depletionForecasts;
  final List<MenuEngineeringItem> menuMatrixItems;
  final double expectedTomorrowSales;
  final double growthTrendPercentage;
  final bool hasSalesHistory;
  final bool hasHourlyData;
  final bool hasConsumptionHistory;
  final int predictedTomorrowOrders;
  final double sevenDayProjectedRevenue;
  final int sevenDayProjectedOrders;
  final List<WeekdayPatternPoint> weekdayPatterns;
  final List<DishDemandForecast> dishForecasts;
  final List<ReservationPrepWindow> upcomingReservations;
  final List<ReorderRecommendation> reorderRecommendations;
  final List<ComboOpportunity> comboOpportunities;
  final List<InsightsBriefSignal> briefSignals;

  @override
  List<Object?> get props => [
    salesForecasts,
    hourlyDemands,
    depletionForecasts,
    menuMatrixItems,
    expectedTomorrowSales,
    growthTrendPercentage,
    hasSalesHistory,
    hasHourlyData,
    hasConsumptionHistory,
    predictedTomorrowOrders,
    sevenDayProjectedRevenue,
    sevenDayProjectedOrders,
    weekdayPatterns,
    dishForecasts,
    upcomingReservations,
    reorderRecommendations,
    comboOpportunities,
    briefSignals,
  ];
}

typedef AiDemandInsights = DemandInsights;
