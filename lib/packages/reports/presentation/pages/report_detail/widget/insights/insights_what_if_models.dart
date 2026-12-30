import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/demand_insights.dart';
import '../report_chart_helpers.dart';

class InsightsSimulationParams {
  const InsightsSimulationParams({
    this.demandShiftPct = 0,
    this.bufferDays = 3,
  });

  final int demandShiftPct; // -30 .. +50
  final int bufferDays; // 1 .. 14 (default 3 -> 7d coverage)

  double get demandFactor => 1.0 + (demandShiftPct / 100.0);

  int get targetCoverageDays => math.max(1, 4 + bufferDays);

  bool get isModified => demandShiftPct != 0 || bufferDays != 3;

  String get shiftLabel => '${demandShiftPct >= 0 ? '+' : ''}$demandShiftPct%';

  InsightsSimulationParams copyWith({int? demandShiftPct, int? bufferDays}) {
    return InsightsSimulationParams(
      demandShiftPct: demandShiftPct ?? this.demandShiftPct,
      bufferDays: bufferDays ?? this.bufferDays,
    );
  }
}

class InsightsSimulationSnapshot {
  const InsightsSimulationSnapshot({
    required this.salesForecasts,
    required this.dishForecasts,
    required this.depletionForecasts,
    required this.reorderRecommendations,
    required this.projectedTomorrowSales,
    required this.projectedTomorrowOrders,
    required this.sevenDayProjectedRevenue,
    required this.sevenDayProjectedOrders,
    required this.urgentStockoutCount,
    required this.estimatedReorderTotalCost,
  });

  final List<SalesForecastPoint> salesForecasts;
  final List<DishDemandForecast> dishForecasts;
  final List<StockDepletionForecast> depletionForecasts;
  final List<ReorderRecommendation> reorderRecommendations;
  final double projectedTomorrowSales;
  final int projectedTomorrowOrders;
  final double sevenDayProjectedRevenue;
  final int sevenDayProjectedOrders;
  final int urgentStockoutCount;
  final double estimatedReorderTotalCost;

  static InsightsSimulationSnapshot compute(
    DemandInsights insights,
    InsightsSimulationParams params,
  ) {
    final factor = params.demandFactor;
    final bufferDays = params.bufferDays;
    final coverageDays = params.targetCoverageDays;

    final simForecasts = [
      for (final f in insights.salesForecasts)
        SalesForecastPoint(
          dateIso: f.dateIso,
          predictedSales: double.parse(
            (f.predictedSales * factor).toStringAsFixed(2),
          ),
          predictedOrders: math.max(0, (f.predictedOrders * factor).round()),
          lowerBound: double.parse((f.lowerBound * factor).toStringAsFixed(2)),
          upperBound: double.parse((f.upperBound * factor).toStringAsFixed(2)),
          dayOfWeek: f.dayOfWeek,
          seasonalFactor: f.seasonalFactor,
        ),
    ];

    final simDishes = [
      for (final d in insights.dishForecasts)
        DishDemandForecast(
          itemId: d.itemId,
          itemName: d.itemName,
          tomorrowPredictedUnits: math.max(
            0,
            (d.tomorrowPredictedUnits * factor).round(),
          ),
          sevenDayPredictedUnits: math.max(
            0,
            (d.sevenDayPredictedUnits * factor).round(),
          ),
          recentDailyAverage: double.parse(
            (d.recentDailyAverage * factor).toStringAsFixed(1),
          ),
          trendDeltaPct: d.trendDeltaPct,
          unitMargin: d.unitMargin,
          marginPercentage: d.marginPercentage,
          category: d.category,
        ),
    ];

    final simDepletions = <StockDepletionForecast>[];
    final simReorders = <ReorderRecommendation>[];

    for (final f in insights.depletionForecasts) {
      final simRate = f.dailyConsumptionRate * factor;
      final hasUse = simRate > 0;
      final simDays = hasUse
          ? math.max(0.0, f.currentStock) / simRate
          : (f.currentStock > 0 ? 999.0 : 0.0);
      final isUrgent = f.currentStock <= 0 || (hasUse && simDays <= bufferDays);

      simDepletions.add(
        StockDepletionForecast(
          inventoryId: f.inventoryId,
          inventoryName: f.inventoryName,
          currentStock: f.currentStock,
          unit: f.unit,
          dailyConsumptionRate: double.parse(simRate.toStringAsFixed(2)),
          estimatedDaysRemaining: double.parse(simDays.toStringAsFixed(1)),
          isUrgentReorder: isUrgent,
          minThreshold: f.minThreshold,
          reorderQuantity: f.reorderQuantity,
          preferredSupplier: f.preferredSupplier,
          estimatedUnitCost: f.estimatedUnitCost,
          wasteConsumedQty: f.wasteConsumedQty,
          hasConsumption: hasUse,
        ),
      );

      final belowMin = f.currentStock <= f.minThreshold;
      final withinHorizon = hasUse && simDays <= 14.0;
      if (belowMin || withinHorizon) {
        final ReorderUrgency urgency;
        if (f.currentStock <= 0 || (hasUse && simDays <= bufferDays)) {
          urgency = ReorderUrgency.critical;
        } else if (belowMin || (hasUse && simDays <= math.max(7, bufferDays))) {
          urgency = ReorderUrgency.soon;
        } else {
          urgency = ReorderUrgency.watch;
        }

        final neededForCover = math.max(
          0.0,
          (simRate * coverageDays) - f.currentStock,
        );
        final deficitMin = math.max(0.0, f.minThreshold - f.currentStock);
        final rawNeeded = math.max(neededForCover, deficitMin);
        final qty = (belowMin || urgency != ReorderUrgency.watch)
            ? math.max(f.reorderQuantity, rawNeeded.ceilToDouble())
            : (rawNeeded > 0
                  ? rawNeeded.ceilToDouble()
                  : (f.reorderQuantity > 0 ? f.reorderQuantity : 1.0));
        final cost = qty * f.estimatedUnitCost;

        simReorders.add(
          ReorderRecommendation(
            inventoryId: f.inventoryId,
            inventoryName: f.inventoryName,
            currentStock: f.currentStock,
            minThreshold: f.minThreshold,
            reorderQuantity: f.reorderQuantity,
            unit: f.unit,
            dailyConsumptionRate: double.parse(simRate.toStringAsFixed(2)),
            estimatedDaysRemaining: double.parse(simDays.toStringAsFixed(1)),
            suggestedReorderQty: double.parse(qty.toStringAsFixed(1)),
            preferredSupplier: f.preferredSupplier,
            estimatedUnitCost: f.estimatedUnitCost,
            estimatedTotalCost: double.parse(cost.toStringAsFixed(2)),
            urgency: urgency,
          ),
        );
      }
    }

    simDepletions.sort((a, b) {
      if (a.isUrgentReorder != b.isUrgentReorder) {
        return a.isUrgentReorder ? -1 : 1;
      }
      if (a.hasConsumption != b.hasConsumption) {
        return a.hasConsumption ? -1 : 1;
      }
      return a.estimatedDaysRemaining.compareTo(b.estimatedDaysRemaining);
    });

    simReorders.sort((a, b) {
      final urgCmp = a.urgency.index.compareTo(b.urgency.index);
      if (urgCmp != 0) return urgCmp;
      return a.estimatedDaysRemaining.compareTo(b.estimatedDaysRemaining);
    });

    final tomorrowSales = simForecasts.isNotEmpty
        ? simForecasts.first.predictedSales
        : insights.expectedTomorrowSales * factor;
    final tomorrowOrders = simForecasts.isNotEmpty
        ? simForecasts.first.predictedOrders
        : (insights.predictedTomorrowOrders * factor).round();
    final sevenDayRev = simForecasts.fold<double>(
      0.0,
      (s, p) => s + p.predictedSales,
    );
    final sevenDayOrd = simForecasts.fold<int>(
      0,
      (s, p) => s + p.predictedOrders,
    );
    final urgentCount = simReorders
        .where((r) => r.urgency == ReorderUrgency.critical)
        .length;
    final reorderCost = simReorders
        .where((r) => r.urgency != ReorderUrgency.watch)
        .fold<double>(0.0, (s, r) => s + r.estimatedTotalCost);

    return InsightsSimulationSnapshot(
      salesForecasts: simForecasts,
      dishForecasts: simDishes,
      depletionForecasts: simDepletions,
      reorderRecommendations: simReorders,
      projectedTomorrowSales: tomorrowSales,
      projectedTomorrowOrders: tomorrowOrders,
      sevenDayProjectedRevenue: sevenDayRev,
      sevenDayProjectedOrders: sevenDayOrd,
      urgentStockoutCount: urgentCount,
      estimatedReorderTotalCost: reorderCost,
    );
  }
}

String formatBriefSignalText(BuildContext context, InsightsBriefSignal signal) {
  final countFmt = NumberFormat.decimalPattern();
  final qtyFmt = NumberFormat('#,##0.##');

  return switch (signal.type) {
    InsightsBriefSignalType.urgentReorderAction => ReportChartHelpers.tr(
      context,
      shared.LocaleKeys.reportPageAiSignalUrgentReorder,
      '${countFmt.format(signal.countValue)} critical stock item(s) starting with ${signal.primaryText} (est. ${core.CurrencyFormatter.format(value: signal.numericValue)} reorder).',
      params: {
        'count': countFmt.format(signal.countValue),
        'name': signal.primaryText,
        'amount': core.CurrencyFormatter.format(value: signal.numericValue),
      },
    ),
    InsightsBriefSignalType.revenueMomentum => ReportChartHelpers.tr(
      context,
      shared.LocaleKeys.reportPageAiSignalMomentum,
      '7-day forecast ${core.CurrencyFormatter.format(value: signal.numericValue)} (${(double.tryParse(signal.secondaryText) ?? 0) >= 0 ? '+' : ''}${signal.secondaryText}% vs prior half-period).',
      params: {
        'amount': core.CurrencyFormatter.format(value: signal.numericValue),
        'trend':
            '${(double.tryParse(signal.secondaryText) ?? 0) >= 0 ? '+' : ''}${signal.secondaryText}%',
      },
    ),
    InsightsBriefSignalType.peakRushWindow => ReportChartHelpers.tr(
      context,
      shared.LocaleKeys.reportPageAiSignalPeakRush,
      'Busiest rush at ${signal.primaryText} (${countFmt.format(signal.countValue)} peak hour(s) · ${core.CurrencyFormatter.format(value: signal.numericValue)} peak sales).',
      params: {
        'hour': signal.primaryText,
        'count': countFmt.format(signal.countValue),
        'amount': core.CurrencyFormatter.format(value: signal.numericValue),
      },
    ),
    InsightsBriefSignalType.reservationLoad => ReportChartHelpers.tr(
      context,
      shared.LocaleKeys.reportPageAiSignalReservations,
      '${countFmt.format(signal.countValue)} upcoming reserved guests across ${signal.secondaryText} booking(s) over the next 7 days.',
      params: {
        'count': countFmt.format(signal.countValue),
        'bookings': signal.secondaryText,
      },
    ),
    InsightsBriefSignalType.wasteWatch => ReportChartHelpers.tr(
      context,
      shared.LocaleKeys.reportPageAiSignalWaste,
      'Waste watch: ${qtyFmt.format(signal.numericValue)} ${signal.secondaryText} lost on ${signal.primaryText} (${countFmt.format(signal.countValue)} item(s) with logged waste).',
      params: {
        'qty': qtyFmt.format(signal.numericValue),
        'unit': signal.secondaryText,
        'name': signal.primaryText,
        'count': countFmt.format(signal.countValue),
      },
    ),
    InsightsBriefSignalType.comboOpportunity => ReportChartHelpers.tr(
      context,
      shared.LocaleKeys.reportPageAiSignalCombo,
      'Combo idea: ${signal.primaryText} + ${signal.secondaryText} ordered together ${countFmt.format(signal.countValue)}x (${signal.numericValue.toStringAsFixed(0)}% affinity).',
      params: {
        'itemA': signal.primaryText,
        'itemB': signal.secondaryText,
        'count': countFmt.format(signal.countValue),
        'pct': signal.numericValue.toStringAsFixed(0),
      },
    ),
    InsightsBriefSignalType.topStarItem => ReportChartHelpers.tr(
      context,
      shared.LocaleKeys.reportPageAiSignalTopStar,
      'Top Star dish: ${signal.primaryText} (${countFmt.format(signal.countValue)} sold · ${core.CurrencyFormatter.format(value: signal.numericValue)} revenue).',
      params: {
        'name': signal.primaryText,
        'count': countFmt.format(signal.countValue),
        'amount': core.CurrencyFormatter.format(value: signal.numericValue),
      },
    ),
  };
}

String buildInsightsBriefPrompt(
  BuildContext context,
  DemandInsights insights,
  InsightsSimulationSnapshot sim,
  InsightsSimulationParams params,
) {
  final buffer = StringBuffer();
  final title = ReportChartHelpers.tr(
    context,
    shared.LocaleKeys.reportPageAiBriefPreviewTitle,
    'Executive Insights Brief',
  );
  buffer.writeln(
    '$title (${params.shiftLabel}, ${params.bufferDays}d buffer / ${params.targetCoverageDays}d cover)',
  );
  buffer.writeln(
    '- Tomorrow: ${core.CurrencyFormatter.format(value: sim.projectedTomorrowSales)} (~${sim.projectedTomorrowOrders} orders)',
  );
  buffer.writeln(
    '- 7-Day Forecast: ${core.CurrencyFormatter.format(value: sim.sevenDayProjectedRevenue)} (~${sim.sevenDayProjectedOrders} orders)',
  );
  buffer.writeln(
    '- At-risk stock (${params.bufferDays}d): ${sim.urgentStockoutCount} items (Est. PO: ${core.CurrencyFormatter.format(value: sim.estimatedReorderTotalCost)})',
  );

  for (final sig in insights.briefSignals) {
    buffer.writeln('• ${formatBriefSignalText(context, sig)}');
  }

  if (sim.dishForecasts.isNotEmpty) {
    final topDishes = sim.dishForecasts
        .take(5)
        .map((d) => '${d.itemName}: ${d.tomorrowPredictedUnits}/day')
        .join(', ');
    buffer.writeln('Top prep tomorrow: $topDishes');
  }

  if (sim.reorderRecommendations.isNotEmpty) {
    final topReorders = sim.reorderRecommendations
        .take(5)
        .map(
          (r) =>
              '${r.inventoryName} (${r.suggestedReorderQty} ${r.unit}, est. ${core.CurrencyFormatter.format(value: r.estimatedTotalCost)})',
        )
        .join(', ');
    buffer.writeln('Priority reorders: $topReorders');
  }

  return buffer.toString().trim();
}
