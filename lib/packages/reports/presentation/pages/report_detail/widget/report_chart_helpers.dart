import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

/// Generic slice model for Top-N + "Others" circular or bar charts.
class ReportChartSlice<T> {
  const ReportChartSlice({
    required this.label,
    required this.value,
    this.source,
    this.isOthers = false,
  });

  final String label;
  final double value;
  final T? source;
  final bool isOthers;
}

/// Shared formatting, legend, axis, and Top-N grouping utilities for report charts.
class ReportChartHelpers {
  ReportChartHelpers._();

  static String tr(
    BuildContext context,
    String key,
    String fallback, {
    Map<String, String>? params,
    String? track,
  }) =>
      context.tr(
        key,
        track: track ?? shared.TrackConstants.reportPageTrack,
        params: params,
      ) ??
      fallback;

  static LegendPosition pieLegendPosition(BuildContext context) =>
      shared.ResponsiveLayout.isMobile(context)
      ? LegendPosition.bottom
      : LegendPosition.right;

  static Legend pieLegend(BuildContext context) => Legend(
    isVisible: true,
    position: pieLegendPosition(context),
    overflowMode: LegendItemOverflowMode.wrap,
    textStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
    ),
  );

  static Legend bottomLegend(BuildContext context) => Legend(
    isVisible: true,
    position: LegendPosition.bottom,
    overflowMode: LegendItemOverflowMode.wrap,
    textStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
    ),
  );

  static TextStyle? axisLabelStyle(BuildContext context) => Theme.of(
    context,
  ).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.onSurface);

  static MajorGridLines majorGridLines(BuildContext context) => MajorGridLines(
    width: 0.5,
    color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
  );

  static NumberFormat compactCurrencyFormat() => NumberFormat.compactCurrency(
    symbol: core.CurrencyFormatter.activeSymbol,
  );

  static TooltipBehavior tooltip() => TooltipBehavior(enable: true);

  static ZoomPanBehavior xZoomPan() => ZoomPanBehavior(
    enablePinching: true,
    enablePanning: true,
    enableDoubleTapZooming: true,
    enableMouseWheelZooming: true,
    enableSelectionZooming: true,
    zoomMode: ZoomMode.x,
  );

  static ZoomPanBehavior yZoomPan() => ZoomPanBehavior(
    enablePinching: true,
    enablePanning: true,
    enableDoubleTapZooming: true,
    enableMouseWheelZooming: true,
    enableSelectionZooming: true,
    zoomMode: ZoomMode.y,
  );

  /// Aggregates [items] into at most [topCount] slices sorted descending by [valueOf],
  /// appending an `"Others"` slice whenever remaining items or [overallTotal] exceed the top N sum.
  static List<ReportChartSlice<T>> buildTopSlices<T>({
    required BuildContext context,
    required List<T> items,
    required String Function(T item) labelOf,
    required double Function(T item) valueOf,
    double? overallTotal,
    int topCount = 5,
  }) {
    final positive = items
        .where((e) => valueOf(e) > 0)
        .toList()
      ..sort((a, b) => valueOf(b).compareTo(valueOf(a)));
    if (positive.isEmpty) return const [];

    final top = positive.take(topCount).toList();
    final topSum = top.fold<double>(0.0, (s, e) => s + valueOf(e));
    final listSum = positive.fold<double>(0.0, (s, e) => s + valueOf(e));
    final effectiveTotal = overallTotal != null && overallTotal > listSum
        ? overallTotal
        : listSum;
    final remainder = effectiveTotal - topSum;

    final slices = <ReportChartSlice<T>>[
      for (final item in top)
        ReportChartSlice<T>(
          label: labelOf(item),
          value: valueOf(item),
          source: item,
        ),
    ];

    if (remainder > 0.0001) {
      slices.add(
        ReportChartSlice<T>(
          label: tr(
            context,
            shared.LocaleKeys.reportPageChartOthers,
            'Others',
          ),
          value: remainder,
          isOthers: true,
        ),
      );
    }

    return slices;
  }

  static String formatSharePct(double part, double total) {
    if (total <= 0 || part <= 0) return '0%';
    return '${(part / total * 100).toStringAsFixed(1)}%';
  }
}
