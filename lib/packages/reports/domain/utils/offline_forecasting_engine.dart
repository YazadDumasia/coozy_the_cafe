import 'dart:math' as math;

import '../entities/demand_insights.dart';

class SalesForecastOutput {
  const SalesForecastOutput({
    required this.forecasts,
    required this.weekdayPatterns,
    required this.growthTrendPercentage,
  });

  final List<SalesForecastPoint> forecasts;
  final List<WeekdayPatternPoint> weekdayPatterns;
  final double growthTrendPercentage;
}

/// Pure offline forecasting analytics using Weekday-Seasonal Double Exponential Smoothing
/// (Holt's Linear Trend) and Moving Averages, runnable in background isolates.
class OfflineForecastingEngine {
  const OfflineForecastingEngine();

  /// Predict future [forecastDays] sales based on historical daily sales [historicalSales].
  /// Returns an empty list when [historicalSales] is empty so UI renders empty states cleanly.
  List<SalesForecastPoint> predictSales(
    List<Map<String, dynamic>> historicalSales, {
    int forecastDays = 7,
    double alpha = 0.35,
    double beta = 0.2,
    DateTime? analysisEndDate,
    DateTime? anchorToday,
  }) => predictSalesWithPatterns(
    historicalSales,
    forecastDays: forecastDays,
    alpha: alpha,
    beta: beta,
    analysisEndDate: analysisEndDate,
    anchorToday: anchorToday,
  ).forecasts;

  /// Full sales projection returning weekday seasonality profiles, growth momentum,
  /// and gap-filled weekday-seasonal Holt forecasts.
  SalesForecastOutput predictSalesWithPatterns(
    List<Map<String, dynamic>> historicalSales, {
    int forecastDays = 7,
    double alpha = 0.35,
    double beta = 0.2,
    DateTime? analysisEndDate,
    DateTime? anchorToday,
  }) {
    if (historicalSales.isEmpty) {
      return const SalesForecastOutput(
        forecasts: [],
        weekdayPatterns: [],
        growthTrendPercentage: 0.0,
      );
    }

    final mergedByDate = <DateTime, ({double sales, double orders})>{};
    for (final row in historicalSales) {
      final rawDate = (row['date'] as String? ?? '').trim();
      final parsed = DateTime.tryParse(rawDate);
      if (parsed == null) continue;
      final day = DateTime(parsed.year, parsed.month, parsed.day);
      final sales = (row['sales'] as num?)?.toDouble() ?? 0.0;
      final orders = (row['orders'] as num?)?.toDouble() ?? 0.0;
      final prev = mergedByDate[day];
      mergedByDate[day] = (
        sales: (prev?.sales ?? 0.0) + sales,
        orders: (prev?.orders ?? 0.0) + orders,
      );
    }

    if (mergedByDate.isEmpty) {
      return const SalesForecastOutput(
        forecasts: [],
        weekdayPatterns: [],
        growthTrendPercentage: 0.0,
      );
    }

    final sortedDates = mergedByDate.keys.toList()..sort();
    final firstDate = sortedDates.first;
    final lastHistDate = sortedDates.last;
    final now = anchorToday ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    var gapEnd = analysisEndDate != null
        ? DateTime(
            analysisEndDate.year,
            analysisEndDate.month,
            analysisEndDate.day,
          )
        : lastHistDate;
    if (gapEnd.isAfter(today) && !lastHistDate.isAfter(today)) {
      gapEnd = today;
    }
    if (gapEnd.isBefore(lastHistDate)) {
      gapEnd = lastHistDate;
    }

    final rawSpanDays = gapEnd.difference(firstDate).inDays + 1;
    final spanDays = math.min(math.max(1, rawSpanDays), 3650);
    final effectiveStart = rawSpanDays > 3650
        ? gapEnd.subtract(const Duration(days: 3649))
        : firstDate;

    final dailyPoints = <({DateTime date, double sales, double orders})>[];
    for (int i = 0; i < spanDays; i++) {
      final d = effectiveStart.add(Duration(days: i));
      final found = mergedByDate[d];
      dailyPoints.add((
        date: d,
        sales: found?.sales ?? 0.0,
        orders: found?.orders ?? 0.0,
      ));
    }

    // Weekday averages & damped seasonal indices (1=Mon..7=Sun)
    final weekdaySalesSum = List<double>.filled(8, 0.0);
    final weekdayOrdersSum = List<double>.filled(8, 0.0);
    final weekdayCounts = List<int>.filled(8, 0);
    double totalSales = 0.0;

    for (final pt in dailyPoints) {
      final wd = pt.date.weekday;
      weekdaySalesSum[wd] += pt.sales;
      weekdayOrdersSum[wd] += pt.orders;
      weekdayCounts[wd] += 1;
      totalSales += pt.sales;
    }

    final overallMeanSales = dailyPoints.isNotEmpty
        ? totalSales / dailyPoints.length
        : 0.0;
    final useSeasonality = dailyPoints.length >= 14 && overallMeanSales > 0;
    final seasonalFactors = List<double>.filled(8, 1.0);
    final weekdayPatterns = <WeekdayPatternPoint>[];

    for (int wd = 1; wd <= 7; wd++) {
      final cnt = weekdayCounts[wd];
      final avgSales = cnt > 0 ? weekdaySalesSum[wd] / cnt : 0.0;
      final avgOrders = cnt > 0 ? weekdayOrdersSum[wd] / cnt : 0.0;
      final rawRel = (overallMeanSales > 0 && cnt > 0)
          ? avgSales / overallMeanSales
          : 1.0;
      final damped = (useSeasonality && cnt >= 2)
          ? (0.65 * rawRel + 0.35 * 1.0).clamp(0.55, 1.75)
          : 1.0;
      seasonalFactors[wd] = damped;
      weekdayPatterns.add(
        WeekdayPatternPoint(
          weekday: wd,
          averageSales: double.parse(avgSales.toStringAsFixed(2)),
          averageOrders: double.parse(avgOrders.toStringAsFixed(1)),
          relativeIndex: double.parse(
            (cnt > 0 && overallMeanSales > 0 ? rawRel : 1.0).toStringAsFixed(2),
          ),
        ),
      );
    }

    // Deseasonalized Holt's linear trend
    final deseasonSales = <double>[
      for (final pt in dailyPoints) pt.sales / seasonalFactors[pt.date.weekday],
    ];
    final deseasonOrders = <double>[
      for (final pt in dailyPoints)
        pt.orders / seasonalFactors[pt.date.weekday],
    ];

    double level = deseasonSales.first;
    double trend = deseasonSales.length > 1
        ? deseasonSales[1] - deseasonSales[0]
        : 0.0;
    double orderLevel = deseasonOrders.first;
    double orderTrend = deseasonOrders.length > 1
        ? deseasonOrders[1] - deseasonOrders[0]
        : 0.0;
    double varianceSum = 0.0;

    for (int t = 1; t < deseasonSales.length; t++) {
      final val = deseasonSales[t];
      final prevLevel = level;
      level = alpha * val + (1 - alpha) * (prevLevel + trend);
      trend = beta * (level - prevLevel) + (1 - beta) * trend;

      final orderVal = deseasonOrders[t];
      final prevOrderLevel = orderLevel;
      orderLevel =
          alpha * orderVal + (1 - alpha) * (prevOrderLevel + orderTrend);
      orderTrend =
          beta * (orderLevel - prevOrderLevel) + (1 - beta) * orderTrend;

      final diff = val - (prevLevel + trend);
      varianceSum += diff * diff;
    }

    // Damp extreme negative or explosive trends on sparse series
    if (level > 0) {
      trend = trend.clamp(-level * 0.25, level * 0.25);
    }
    if (orderLevel > 0) {
      orderTrend = orderTrend.clamp(-orderLevel * 0.25, orderLevel * 0.25);
    }

    final stdDev = deseasonSales.length > 1
        ? math.sqrt(varianceSum / (deseasonSales.length - 1))
        : 0.0;

    final forecastAnchor = lastHistDate.isAfter(today) ? lastHistDate : today;
    final results = <SalesForecastPoint>[];
    for (int m = 1; m <= forecastDays; m++) {
      final futureDate = forecastAnchor.add(Duration(days: m));
      final dateStr =
          '${futureDate.year}-${futureDate.month.toString().padLeft(2, '0')}-${futureDate.day.toString().padLeft(2, '0')}';
      final factor = seasonalFactors[futureDate.weekday];

      final projectedSales = math.max(0.0, (level + m * trend) * factor);
      final projectedOrders = math.max(
        0,
        ((orderLevel + m * orderTrend) * factor).round(),
      );

      final errorMargin = 1.28 * stdDev * math.sqrt(m.toDouble()) * factor;
      final lower = math.max(0.0, projectedSales - errorMargin);
      final upper = projectedSales + errorMargin;

      results.add(
        SalesForecastPoint(
          dateIso: dateStr,
          predictedSales: double.parse(projectedSales.toStringAsFixed(2)),
          predictedOrders: projectedOrders,
          lowerBound: double.parse(lower.toStringAsFixed(2)),
          upperBound: double.parse(upper.toStringAsFixed(2)),
          dayOfWeek: futureDate.weekday,
          seasonalFactor: double.parse(factor.toStringAsFixed(2)),
        ),
      );
    }

    double growthTrend = 0.0;
    if (dailyPoints.length >= 2) {
      final half = dailyPoints.length ~/ 2;
      final firstHalf = dailyPoints.take(half);
      final secondHalf = dailyPoints.skip(half);
      final firstAvg =
          firstHalf.fold<double>(0.0, (s, e) => s + e.sales) / firstHalf.length;
      final secondAvg =
          secondHalf.fold<double>(0.0, (s, e) => s + e.sales) /
          secondHalf.length;
      if (firstAvg > 0) {
        growthTrend = ((secondAvg - firstAvg) / firstAvg) * 100;
      } else if (secondAvg > 0) {
        growthTrend = 100.0;
      }
    }

    return SalesForecastOutput(
      forecasts: results,
      weekdayPatterns: weekdayPatterns,
      growthTrendPercentage: double.parse(growthTrend.toStringAsFixed(1)),
    );
  }

  /// Analyze hourly demand distribution and peak hours from raw order timestamps.
  /// Returns an empty list when no orders exist in the dataset.
  List<HourlyDemandPoint> analyzeHourlyDemand(
    List<Map<String, dynamic>> hourlyRawData,
  ) {
    final map = <int, ({int orders, double sales})>{};
    for (int h = 0; h < 24; h++) {
      map[h] = (orders: 0, sales: 0.0);
    }

    int maxOrders = 0;
    int totalOrders = 0;
    for (final row in hourlyRawData) {
      final hour = (row['hour'] as num?)?.toInt() ?? 0;
      final orders = (row['orders'] as num?)?.toInt() ?? 0;
      final sales = (row['sales'] as num?)?.toDouble() ?? 0.0;
      if (hour >= 0 && hour < 24) {
        map[hour] = (orders: orders, sales: sales);
        totalOrders += orders;
        if (orders > maxOrders) {
          maxOrders = orders;
        }
      }
    }

    if (totalOrders <= 0) {
      return const [];
    }

    final threshold = maxOrders > 0 ? (maxOrders * 0.75).round() : 1;

    return List.generate(24, (h) {
      final d = map[h]!;
      return HourlyDemandPoint(
        hourOfDay: h,
        orderCount: d.orders,
        totalSales: d.sales,
        isPeakHour: d.orders >= threshold && d.orders > 0,
      );
    });
  }

  /// Forecast inventory stock depletion velocity, including threshold/supplier
  /// metadata and waste adjustments.
  List<StockDepletionForecast> forecastDepletion({
    required List<Map<String, dynamic>> currentInventory,
    required List<Map<String, dynamic>> recentConsumption,
    int daysAnalyzed = 14,
  }) {
    final consumptionMap = <int, ({double consumed, double waste})>{};
    for (final row in recentConsumption) {
      final invId = (row['inventoryId'] as num?)?.toInt();
      final qty = (row['consumedQty'] as num?)?.toDouble() ?? 0.0;
      final waste = (row['wasteQty'] as num?)?.toDouble() ?? 0.0;
      if (invId != null) {
        final prev = consumptionMap[invId];
        consumptionMap[invId] = (
          consumed: (prev?.consumed ?? 0.0) + qty,
          waste: (prev?.waste ?? 0.0) + waste,
        );
      }
    }

    final results = <StockDepletionForecast>[];

    for (final item in currentInventory) {
      final id = (item['id'] as num).toInt();
      final name = (item['name'] as String?) ?? 'Unknown Item';
      final stock = (item['currentStock'] as num?)?.toDouble() ?? 0.0;
      final unit = (item['purchaseUnit'] as String?) ?? 'units';
      final minThreshold = (item['minThreshold'] as num?)?.toDouble() ?? 5.0;
      final reorderQty = (item['reorderQuantity'] as num?)?.toDouble() ?? 20.0;
      final preferredSupplier =
          (item['preferredSupplier'] as String?)?.trim() ?? '';
      final preferredUnitCost =
          (item['preferredUnitCost'] as num?)?.toDouble() ?? 0.0;
      final lastPurchaseUnitCost =
          (item['lastPurchaseUnitCost'] as num?)?.toDouble() ?? 0.0;
      final unitCost = preferredUnitCost > 0
          ? preferredUnitCost
          : lastPurchaseUnitCost;

      final record = consumptionMap[id];
      final totalConsumed = record?.consumed ?? 0.0;
      final wasteConsumed = record?.waste ?? 0.0;
      final dailyRate = totalConsumed / math.max(1, daysAnalyzed);
      final hasConsumption = dailyRate > 0;

      final daysRemaining = hasConsumption
          ? math.max(0.0, stock) / dailyRate
          : (stock > 0 ? 999.0 : 0.0);
      final isUrgent = stock <= 0 || (hasConsumption && daysRemaining <= 2.5);

      results.add(
        StockDepletionForecast(
          inventoryId: id,
          inventoryName: name,
          currentStock: stock,
          unit: unit,
          dailyConsumptionRate: double.parse(dailyRate.toStringAsFixed(2)),
          estimatedDaysRemaining: double.parse(
            daysRemaining.toStringAsFixed(1),
          ),
          isUrgentReorder: isUrgent,
          minThreshold: minThreshold,
          reorderQuantity: reorderQty,
          preferredSupplier: preferredSupplier,
          estimatedUnitCost: double.parse(unitCost.toStringAsFixed(2)),
          wasteConsumedQty: double.parse(wasteConsumed.toStringAsFixed(2)),
          hasConsumption: hasConsumption,
        ),
      );
    }

    results.sort((a, b) {
      if (a.isUrgentReorder != b.isUrgentReorder) {
        return a.isUrgentReorder ? -1 : 1;
      }
      if (a.hasConsumption != b.hasConsumption) {
        return a.hasConsumption ? -1 : 1;
      }
      final daysCmp = a.estimatedDaysRemaining.compareTo(
        b.estimatedDaysRemaining,
      );
      if (daysCmp != 0) return daysCmp;
      return a.currentStock.compareTo(b.currentStock);
    });

    return results;
  }

  /// Build prioritized reorder recommendations for items below threshold or
  /// running out within 14 days (enabling live What-If buffer scaling).
  List<ReorderRecommendation> buildReorderRecommendations(
    List<StockDepletionForecast> forecasts, {
    int coverageDays = 7,
  }) {
    final recs = <ReorderRecommendation>[];
    for (final f in forecasts) {
      final belowMin = f.currentStock <= f.minThreshold;
      final depletingSoon =
          f.hasConsumption && f.estimatedDaysRemaining <= 14.0;
      if (!belowMin && !depletingSoon) continue;

      final ReorderUrgency urgency;
      if (f.currentStock <= 0 ||
          (f.hasConsumption && f.estimatedDaysRemaining <= 2.5)) {
        urgency = ReorderUrgency.critical;
      } else if (belowMin ||
          (f.hasConsumption && f.estimatedDaysRemaining <= 7.0)) {
        urgency = ReorderUrgency.soon;
      } else {
        urgency = ReorderUrgency.watch;
      }

      final neededForHorizon = math.max(
        0.0,
        (f.dailyConsumptionRate * coverageDays) - f.currentStock,
      );
      final deficitBelowMin = math.max(0.0, f.minThreshold - f.currentStock);
      final rawNeeded = math.max(neededForHorizon, deficitBelowMin);
      final suggestedQty = (belowMin || urgency != ReorderUrgency.watch)
          ? math.max(f.reorderQuantity, rawNeeded.ceilToDouble())
          : (rawNeeded > 0
                ? rawNeeded.ceilToDouble()
                : (f.reorderQuantity > 0 ? f.reorderQuantity : 1.0));
      final totalCost = suggestedQty * f.estimatedUnitCost;

      recs.add(
        ReorderRecommendation(
          inventoryId: f.inventoryId,
          inventoryName: f.inventoryName,
          currentStock: f.currentStock,
          minThreshold: f.minThreshold,
          reorderQuantity: f.reorderQuantity,
          unit: f.unit,
          dailyConsumptionRate: f.dailyConsumptionRate,
          estimatedDaysRemaining: f.estimatedDaysRemaining,
          suggestedReorderQty: double.parse(suggestedQty.toStringAsFixed(1)),
          preferredSupplier: f.preferredSupplier,
          estimatedUnitCost: f.estimatedUnitCost,
          estimatedTotalCost: double.parse(totalCost.toStringAsFixed(2)),
          urgency: urgency,
        ),
      );
    }

    recs.sort((a, b) {
      final urgCmp = a.urgency.index.compareTo(b.urgency.index);
      if (urgCmp != 0) return urgCmp;
      return a.estimatedDaysRemaining.compareTo(b.estimatedDaysRemaining);
    });
    return recs;
  }

  /// Classify menu items via BCG Matrix (Popularity vs Unit Margin).
  List<MenuEngineeringItem> computeMenuEngineering(
    List<Map<String, dynamic>> itemSalesWithCost,
  ) {
    if (itemSalesWithCost.isEmpty) return [];

    double totalVolume = 0.0;
    double totalMarginSum = 0.0;
    int itemCount = 0;

    final parsedItems = <Map<String, dynamic>>[];

    for (final row in itemSalesWithCost) {
      final qty = (row['totalQuantity'] as num?)?.toInt() ?? 0;
      final revenue = (row['totalRevenue'] as num?)?.toDouble() ?? 0.0;
      final totalCost = (row['totalCost'] as num?)?.toDouble() ?? 0.0;
      final unitPrice = qty > 0 ? revenue / qty : 0.0;
      final unitCost = qty > 0 ? totalCost / qty : 0.0;
      final unitMargin = unitPrice - unitCost;
      final marginPct = unitPrice > 0 ? (unitMargin / unitPrice) * 100 : 0.0;

      totalVolume += qty;
      totalMarginSum += unitMargin;
      itemCount++;

      parsedItems.add({
        'id': (row['itemId'] as num?)?.toInt() ?? 0,
        'name': (row['itemName'] as String?) ?? 'Unknown Item',
        'qty': qty,
        'revenue': revenue,
        'unitMargin': unitMargin,
        'marginPct': marginPct,
      });
    }

    final avgVolume = itemCount > 0 ? totalVolume / itemCount : 0.0;
    final avgMargin = itemCount > 0 ? totalMarginSum / itemCount : 0.0;

    return parsedItems.map((item) {
      final qty = item['qty'] as int;
      final margin = item['unitMargin'] as double;

      final isHighSales = qty >= avgVolume;
      final isHighMargin = margin >= avgMargin;

      final MenuEngineeringCategory category;
      if (isHighSales && isHighMargin) {
        category = MenuEngineeringCategory.star;
      } else if (isHighSales && !isHighMargin) {
        category = MenuEngineeringCategory.plowhorse;
      } else if (!isHighSales && isHighMargin) {
        category = MenuEngineeringCategory.puzzle;
      } else {
        category = MenuEngineeringCategory.dog;
      }

      return MenuEngineeringItem(
        itemId: item['id'] as int,
        name: item['name'] as String,
        totalQuantitySold: qty,
        totalRevenue: item['revenue'] as double,
        unitMargin: double.parse(margin.toStringAsFixed(2)),
        marginPercentage: double.parse(
          (item['marginPct'] as double).toStringAsFixed(1),
        ),
        category: category,
      );
    }).toList();
  }

  /// Forecast tomorrow and next 7 days demand per dish using recent momentum
  /// weighted with weekday seasonality.
  List<DishDemandForecast> predictDishDemand({
    required List<Map<String, dynamic>> menuItemDailyHistory,
    required List<MenuEngineeringItem> menuMatrixItems,
    required List<SalesForecastPoint> salesForecasts,
    required List<WeekdayPatternPoint> weekdayPatterns,
    required int daysAnalyzed,
    DateTime? anchorToday,
  }) {
    if (menuItemDailyHistory.isEmpty && menuMatrixItems.isEmpty) {
      return const [];
    }

    final matrixById = <int, MenuEngineeringItem>{};
    final matrixByName = <String, MenuEngineeringItem>{};
    for (final m in menuMatrixItems) {
      if (m.itemId > 0) matrixById[m.itemId] = m;
      matrixByName[m.name.toLowerCase().trim()] = m;
    }

    final itemDaily =
        <
          String,
          ({int id, String name, Map<DateTime, int> qtyByDay, int totalQty})
        >{};

    DateTime? latestSaleDay;
    DateTime? earliestSaleDay;

    for (final row in menuItemDailyHistory) {
      final id = (row['itemId'] as num?)?.toInt() ?? 0;
      final name = (row['itemName'] as String?)?.trim() ?? 'Menu Item';
      final dateStr = (row['saleDate'] as String?)?.trim() ?? '';
      final qty = (row['totalQuantity'] as num?)?.toInt() ?? 0;
      final parsedDate = DateTime.tryParse(dateStr);
      if (parsedDate == null || qty <= 0) continue;
      final day = DateTime(parsedDate.year, parsedDate.month, parsedDate.day);

      if (earliestSaleDay == null || day.isBefore(earliestSaleDay)) {
        earliestSaleDay = day;
      }
      if (latestSaleDay == null || day.isAfter(latestSaleDay)) {
        latestSaleDay = day;
      }

      final key = '${id}_${name.toLowerCase()}';
      final prev = itemDaily[key];
      if (prev == null) {
        itemDaily[key] = (
          id: id,
          name: name,
          qtyByDay: {day: qty},
          totalQty: qty,
        );
      } else {
        prev.qtyByDay[day] = (prev.qtyByDay[day] ?? 0) + qty;
        itemDaily[key] = (
          id: prev.id,
          name: prev.name,
          qtyByDay: prev.qtyByDay,
          totalQty: prev.totalQty + qty,
        );
      }
    }

    final now = anchorToday ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final weekdayFactorMap = <int, double>{
      for (final w in weekdayPatterns) w.weekday: w.relativeIndex,
    };
    final tomorrowFactor = salesForecasts.isNotEmpty
        ? salesForecasts.first.seasonalFactor
        : (weekdayFactorMap[tomorrow.weekday] ?? 1.0);
    final sevenDayFactorSum = salesForecasts.isNotEmpty
        ? salesForecasts.fold<double>(0.0, (s, p) => s + p.seasonalFactor)
        : 7.0;

    final spanDays = earliestSaleDay != null
        ? math.max(
            1,
            math.min(
              daysAnalyzed,
              (today.isAfter(earliestSaleDay)
                  ? today.difference(earliestSaleDay).inDays + 1
                  : 1),
            ),
          )
        : math.max(1, daysAnalyzed);

    final recentCutoff = (latestSaleDay ?? today).subtract(
      const Duration(days: 6),
    );
    final recentWindowDays = math.min(7, spanDays);

    final results = <DishDemandForecast>[];

    if (itemDaily.isNotEmpty) {
      for (final entry in itemDaily.values) {
        final matrix =
            (entry.id > 0 ? matrixById[entry.id] : null) ??
            matrixByName[entry.name.toLowerCase()];
        final overallAvg = entry.totalQty / spanDays;
        int recentSum = 0;
        for (final kv in entry.qtyByDay.entries) {
          if (!kv.key.isBefore(recentCutoff)) {
            recentSum += kv.value;
          }
        }
        final recentAvg = recentSum / math.max(1, recentWindowDays);
        final blendedAvg = spanDays >= 7
            ? (0.6 * recentAvg + 0.4 * overallAvg)
            : overallAvg;

        final tomorrowUnits = math.max(
          0,
          (blendedAvg * tomorrowFactor).round(),
        );
        final sevenDayUnits = math.max(
          tomorrowUnits,
          (blendedAvg * sevenDayFactorSum).round(),
        );
        final deltaPct = overallAvg > 0
            ? (((blendedAvg * tomorrowFactor) - overallAvg) / overallAvg) * 100
            : 0.0;

        results.add(
          DishDemandForecast(
            itemId: entry.id,
            itemName: entry.name,
            tomorrowPredictedUnits: tomorrowUnits,
            sevenDayPredictedUnits: sevenDayUnits,
            recentDailyAverage: double.parse(blendedAvg.toStringAsFixed(1)),
            trendDeltaPct: double.parse(deltaPct.toStringAsFixed(1)),
            unitMargin: matrix?.unitMargin ?? 0.0,
            marginPercentage: matrix?.marginPercentage ?? 0.0,
            category: matrix?.category ?? MenuEngineeringCategory.dog,
          ),
        );
      }
    } else {
      for (final m in menuMatrixItems) {
        final avg = m.totalQuantitySold / math.max(1, daysAnalyzed);
        final tomorrowUnits = math.max(0, (avg * tomorrowFactor).round());
        final sevenDayUnits = math.max(
          tomorrowUnits,
          (avg * sevenDayFactorSum).round(),
        );
        results.add(
          DishDemandForecast(
            itemId: m.itemId,
            itemName: m.name,
            tomorrowPredictedUnits: tomorrowUnits,
            sevenDayPredictedUnits: sevenDayUnits,
            recentDailyAverage: double.parse(avg.toStringAsFixed(1)),
            trendDeltaPct: 0.0,
            unitMargin: m.unitMargin,
            marginPercentage: m.marginPercentage,
            category: m.category,
          ),
        );
      }
    }

    results.sort((a, b) {
      final sevenCmp = b.sevenDayPredictedUnits.compareTo(
        a.sevenDayPredictedUnits,
      );
      if (sevenCmp != 0) return sevenCmp;
      return b.tomorrowPredictedUnits.compareTo(a.tomorrowPredictedUnits);
    });
    return results.take(15).toList();
  }

  /// Bucket upcoming reservation guest load into daily Morning / Afternoon / Evening windows.
  List<ReservationPrepWindow> buildReservationPrepWindows(
    List<Map<String, dynamic>> rows,
  ) {
    if (rows.isEmpty) return const [];
    final grouped = <String, ({int count, int total, int m, int a, int e})>{};

    for (final row in rows) {
      final dateIso = (row['dateIso'] as String?)?.trim() ?? '';
      if (dateIso.isEmpty) continue;
      final hour = (row['hourOfDay'] as num?)?.toInt() ?? 12;
      final count = (row['reservationCount'] as num?)?.toInt() ?? 0;
      final guests = (row['totalGuests'] as num?)?.toInt() ?? 0;
      final prev = grouped[dateIso] ?? (count: 0, total: 0, m: 0, a: 0, e: 0);
      grouped[dateIso] = (
        count: prev.count + count,
        total: prev.total + guests,
        m: prev.m + (hour < 12 ? guests : 0),
        a: prev.a + (hour >= 12 && hour < 17 ? guests : 0),
        e: prev.e + (hour >= 17 ? guests : 0),
      );
    }

    final dates = grouped.keys.toList()..sort();
    return [
      for (final d in dates)
        ReservationPrepWindow(
          dateIso: d,
          reservationCount: grouped[d]!.count,
          totalGuests: grouped[d]!.total,
          morningGuests: grouped[d]!.m,
          afternoonGuests: grouped[d]!.a,
          eveningGuests: grouped[d]!.e,
        ),
    ];
  }

  /// Transform co-ordered invoice item pairs into combo recommendations.
  List<ComboOpportunity> buildComboOpportunities(
    List<Map<String, dynamic>> rows,
  ) {
    if (rows.isEmpty) return const [];
    final list = <ComboOpportunity>[];
    for (final row in rows) {
      final pairOrders = (row['pairOrders'] as num?)?.toInt() ?? 0;
      if (pairOrders < 2) continue;
      final itemAOrders = (row['itemAOrders'] as num?)?.toInt() ?? 0;
      final itemBOrders = (row['itemBOrders'] as num?)?.toInt() ?? 0;
      final union = math.max(
        pairOrders,
        itemAOrders + itemBOrders - pairOrders,
      );
      final supportPct = union > 0 ? (pairOrders / union) * 100 : 0.0;
      final priceA = (row['itemAAvgPrice'] as num?)?.toDouble() ?? 0.0;
      final priceB = (row['itemBAvgPrice'] as num?)?.toDouble() ?? 0.0;
      final already =
          row['alreadyInCombo'] == 1 || row['alreadyInCombo'] == true;

      list.add(
        ComboOpportunity(
          itemAId: (row['itemAId'] as num?)?.toInt() ?? 0,
          itemAName: (row['itemAName'] as String?) ?? 'Item A',
          itemBId: (row['itemBId'] as num?)?.toInt() ?? 0,
          itemBName: (row['itemBName'] as String?) ?? 'Item B',
          coOrderCount: pairOrders,
          supportPct: double.parse(supportPct.toStringAsFixed(1)),
          combinedUnitPrice: double.parse((priceA + priceB).toStringAsFixed(2)),
          alreadyInCombo: already,
        ),
      );
    }
    return list;
  }

  /// Synthesize prioritized executive brief signals with typed values for localization.
  List<InsightsBriefSignal> buildBriefSignals({
    required List<SalesForecastPoint> salesForecasts,
    required double growthTrendPercentage,
    required List<HourlyDemandPoint> hourlyDemands,
    required List<StockDepletionForecast> depletionForecasts,
    required List<ReorderRecommendation> reorderRecommendations,
    required List<ReservationPrepWindow> upcomingReservations,
    required List<ComboOpportunity> comboOpportunities,
    required List<MenuEngineeringItem> menuMatrixItems,
  }) {
    final signals = <InsightsBriefSignal>[];

    final urgentReorders = reorderRecommendations
        .where((r) => r.urgency == ReorderUrgency.critical)
        .toList();
    if (urgentReorders.isNotEmpty) {
      final totalCost = urgentReorders.fold<double>(
        0.0,
        (s, r) => s + r.estimatedTotalCost,
      );
      signals.add(
        InsightsBriefSignal(
          type: InsightsBriefSignalType.urgentReorderAction,
          severity: InsightsBriefSeverity.critical,
          primaryText: urgentReorders.first.inventoryName,
          numericValue: totalCost,
          countValue: urgentReorders.length,
        ),
      );
    }

    if (salesForecasts.isNotEmpty) {
      final sevenDayTotal = salesForecasts.fold<double>(
        0.0,
        (s, p) => s + p.predictedSales,
      );
      signals.add(
        InsightsBriefSignal(
          type: InsightsBriefSignalType.revenueMomentum,
          severity: growthTrendPercentage >= 0
              ? InsightsBriefSeverity.positive
              : InsightsBriefSeverity.warning,
          numericValue: sevenDayTotal,
          secondaryText: growthTrendPercentage.toStringAsFixed(1),
        ),
      );
    }

    final peakHours = hourlyDemands.where((h) => h.isPeakHour).toList();
    if (peakHours.isNotEmpty) {
      peakHours.sort((a, b) => b.orderCount.compareTo(a.orderCount));
      final busiest = peakHours.first;
      signals.add(
        InsightsBriefSignal(
          type: InsightsBriefSignalType.peakRushWindow,
          severity: InsightsBriefSeverity.info,
          primaryText: busiest.timeLabel,
          countValue: peakHours.length,
          numericValue: busiest.totalSales,
        ),
      );
    }

    if (upcomingReservations.isNotEmpty) {
      final totalGuests = upcomingReservations.fold<int>(
        0,
        (s, r) => s + r.totalGuests,
      );
      final totalBookings = upcomingReservations.fold<int>(
        0,
        (s, r) => s + r.reservationCount,
      );
      signals.add(
        InsightsBriefSignal(
          type: InsightsBriefSignalType.reservationLoad,
          severity: InsightsBriefSeverity.info,
          countValue: totalGuests,
          secondaryText: '$totalBookings',
        ),
      );
    }

    final wasteItems =
        depletionForecasts.where((d) => d.wasteConsumedQty > 0).toList()
          ..sort((a, b) => b.wasteConsumedQty.compareTo(a.wasteConsumedQty));
    if (wasteItems.isNotEmpty) {
      final topWaste = wasteItems.first;
      signals.add(
        InsightsBriefSignal(
          type: InsightsBriefSignalType.wasteWatch,
          severity: InsightsBriefSeverity.warning,
          primaryText: topWaste.inventoryName,
          secondaryText: topWaste.unit,
          numericValue: topWaste.wasteConsumedQty,
          countValue: wasteItems.length,
        ),
      );
    }

    final unbundled = comboOpportunities
        .where((c) => !c.alreadyInCombo)
        .toList();
    if (unbundled.isNotEmpty) {
      final best = unbundled.first;
      signals.add(
        InsightsBriefSignal(
          type: InsightsBriefSignalType.comboOpportunity,
          severity: InsightsBriefSeverity.positive,
          primaryText: best.itemAName,
          secondaryText: best.itemBName,
          countValue: best.coOrderCount,
          numericValue: best.supportPct,
        ),
      );
    }

    final stars =
        menuMatrixItems
            .where((m) => m.category == MenuEngineeringCategory.star)
            .toList()
          ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));
    if (stars.isNotEmpty) {
      final topStar = stars.first;
      signals.add(
        InsightsBriefSignal(
          type: InsightsBriefSignalType.topStarItem,
          severity: InsightsBriefSeverity.positive,
          primaryText: topStar.name,
          countValue: topStar.totalQuantitySold,
          numericValue: topStar.totalRevenue,
        ),
      );
    }

    return signals;
  }
}
