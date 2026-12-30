import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/demand_insights.dart';
import '../../../../utils/report_theme_colors.dart';
import '../report_chart_helpers.dart';
import '../report_empty_view.dart';

class InsightsPeakHoursCard extends StatefulWidget {
  const InsightsPeakHoursCard({
    super.key,
    required this.insights,
    this.onTapPeakHour,
    this.onOpenReservations,
  });

  final DemandInsights insights;
  final ValueChanged<int>? onTapPeakHour;
  final VoidCallback? onOpenReservations;

  @override
  State<InsightsPeakHoursCard> createState() => _InsightsPeakHoursCardState();
}

class _InsightsPeakHoursCardState extends State<InsightsPeakHoursCard> {
  late final ValueNotifier<bool> _asAreaNotifier;
  late final ValueNotifier<bool> _revenueAsPrimaryNotifier;

  @override
  void initState() {
    super.initState();
    _asAreaNotifier = ValueNotifier<bool>(false);
    _revenueAsPrimaryNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _asAreaNotifier.dispose();
    _revenueAsPrimaryNotifier.dispose();
    super.dispose();
  }

  List<HourlyDemandPoint> _trimToOperatingHours(List<HourlyDemandPoint> all) {
    final firstActive = all.indexWhere((h) => h.orderCount > 0);
    final lastActive = all.lastIndexWhere((h) => h.orderCount > 0);
    if (firstActive < 0 || lastActive < 0) return const [];
    final start = math.max(0, firstActive - 1);
    final end = math.min(all.length - 1, lastActive + 1);
    return all.sublist(start, end + 1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final warningColor = ReportThemeColors.warning(context);
    final infoColor = ReportThemeColors.info(context);
    final countFmt = NumberFormat.decimalPattern();

    final visibleHours = widget.insights.hasHourlyData
        ? _trimToOperatingHours(widget.insights.hourlyDemands)
        : const <HourlyDemandPoint>[];
    final peakLabels = visibleHours
        .where((h) => h.isPeakHour)
        .map((h) => h.timeLabel)
        .take(3)
        .join(', ');

    final reservations = widget.insights.upcomingReservations;
    final totalGuests = reservations.fold<int>(0, (s, r) => s + r.totalGuests);
    final totalBookings = reservations.fold<int>(
      0,
      (s, r) => s + r.reservationCount,
    );
    final amGuests = reservations.fold<int>(0, (s, r) => s + r.morningGuests);
    final pmGuests = reservations.fold<int>(0, (s, r) => s + r.afternoonGuests);
    final eveGuests = reservations.fold<int>(0, (s, r) => s + r.eveningGuests);

    return ValueListenableBuilder<bool>(
      valueListenable: _asAreaNotifier,
      builder: (context, asArea, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: _revenueAsPrimaryNotifier,
          builder: (context, revenueAsPrimary, _) {
            final ordersLabel = ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageAiOrdersSeries,
              'Orders',
            );
            final revenueLabel = ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageChartRevenue,
              'Revenue',
            );

            void handlePointTap(ChartPointDetails details) {
              if (widget.onTapPeakHour == null) return;
              final idx = details.pointIndex;
              if (idx != null && idx >= 0 && idx < visibleHours.length) {
                widget.onTapPeakHour!(visibleHours[idx].hourOfDay);
              }
            }

            return shared.AnalyticsChartCard(
              title: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiPeakHoursTitle,
                'Peak Rush Hours & Demand Curve',
              ),
              subtitle: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageAiPeakHoursSubtitle,
                'Order concentration across operating hours for staffing & prep',
              ),
              icon: Icons.access_time_filled_rounded,
              accentColor: warningColor,
              actions: [
                shared.AnalyticsChartSwitchAction(
                  icon: revenueAsPrimary
                      ? Icons.receipt_long_rounded
                      : Icons.payments_rounded,
                  tooltip: revenueAsPrimary
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToCount,
                          'Switch to Order Count',
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToRevenue,
                          'Switch to Revenue',
                        ),
                  isSelected: revenueAsPrimary,
                  onPressed: () =>
                      _revenueAsPrimaryNotifier.value = !revenueAsPrimary,
                ),
                shared.AnalyticsChartSwitchAction(
                  icon: asArea
                      ? Icons.bar_chart_rounded
                      : Icons.show_chart_rounded,
                  tooltip: asArea
                      ? ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToBar,
                          'Switch to Bar Chart',
                        )
                      : ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageChartSwitchToLine,
                          'Switch to Line Chart',
                        ),
                  isSelected: asArea,
                  onPressed: () => _asAreaNotifier.value = !asArea,
                ),
              ],
              footer: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (peakLabels.isNotEmpty)
                    Text(
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiPeakFooterSummary,
                        'Peak window: $peakLabels · Tap a bar to inspect orders',
                        params: {'hours': peakLabels},
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (reservations.isNotEmpty) ...[
                    if (peakLabels.isNotEmpty) const SizedBox(height: 6),
                    InkWell(
                      onTap: widget.onOpenReservations,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: infoColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: infoColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.event_available_rounded,
                              size: 16,
                              color: infoColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ReportChartHelpers.tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .reportPageAiReservationsSummary,
                                      'Upcoming Reservations (7d): ${countFmt.format(totalGuests)} guests (${countFmt.format(totalBookings)} bookings)',
                                      params: {
                                        'guests': countFmt.format(totalGuests),
                                        'bookings': countFmt.format(
                                          totalBookings,
                                        ),
                                      },
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: infoColor,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    ReportChartHelpers.tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .reportPageAiReservationsSlots,
                                      'AM: ${countFmt.format(amGuests)} · PM: ${countFmt.format(pmGuests)} · Eve: ${countFmt.format(eveGuests)}',
                                      params: {
                                        'am': countFmt.format(amGuests),
                                        'pm': countFmt.format(pmGuests),
                                        'eve': countFmt.format(eveGuests),
                                      },
                                    ),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.onOpenReservations != null)
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: infoColor,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              child: visibleHours.isEmpty
                  ? ReportEmptyView(
                      icon: Icons.schedule_rounded,
                      title: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageEmptyPeakHoursTitle,
                        'No Peak Hours Data',
                      ),
                      subtitle: ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageEmptyPeakHoursSubtitle,
                        'No hourly order data is available yet.',
                      ),
                    )
                  : SfCartesianChart(
                      plotAreaBorderWidth: 0,
                      legend: ReportChartHelpers.bottomLegend(context),
                      primaryXAxis: CategoryAxis(
                        majorGridLines: const MajorGridLines(width: 0),
                        labelRotation: visibleHours.length > 10 ? -35 : 0,
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      ),
                      primaryYAxis: NumericAxis(
                        minimum: 0,
                        axisLine: const AxisLine(width: 0),
                        majorTickLines: const MajorTickLines(size: 0),
                        majorGridLines: ReportChartHelpers.majorGridLines(
                          context,
                        ),
                        numberFormat: revenueAsPrimary
                            ? ReportChartHelpers.compactCurrencyFormat()
                            : countFmt,
                        labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      ),
                      axes: <ChartAxis>[
                        NumericAxis(
                          name: 'secondaryAxis',
                          opposedPosition: true,
                          minimum: 0,
                          axisLine: const AxisLine(width: 0),
                          majorTickLines: const MajorTickLines(size: 0),
                          majorGridLines: const MajorGridLines(width: 0),
                          numberFormat: revenueAsPrimary
                              ? countFmt
                              : ReportChartHelpers.compactCurrencyFormat(),
                          labelStyle: ReportChartHelpers.axisLabelStyle(
                            context,
                          ),
                        ),
                      ],
                      tooltipBehavior: ReportChartHelpers.tooltip(),
                      zoomPanBehavior: ReportChartHelpers.xZoomPan(),
                      series: <CartesianSeries<HourlyDemandPoint, String>>[
                        if (asArea) ...[
                          SplineAreaSeries<HourlyDemandPoint, String>(
                            name: revenueAsPrimary ? revenueLabel : ordersLabel,
                            dataSource: visibleHours,
                            xValueMapper: (h, _) => h.timeLabel,
                            yValueMapper: (h, _) =>
                                revenueAsPrimary ? h.totalSales : h.orderCount,
                            onPointTap: widget.onTapPeakHour == null
                                ? null
                                : handlePointTap,
                            color: scheme.primary.withValues(alpha: 0.16),
                            borderColor: scheme.primary,
                            borderWidth: 2.2,
                            markerSettings: const MarkerSettings(
                              isVisible: true,
                              height: 5,
                              width: 5,
                            ),
                            animationDuration: 0,
                          ),
                          ScatterSeries<HourlyDemandPoint, String>(
                            isVisibleInLegend: false,
                            dataSource: visibleHours
                                .where((h) => h.isPeakHour)
                                .toList(),
                            xValueMapper: (h, _) => h.timeLabel,
                            yValueMapper: (h, _) =>
                                revenueAsPrimary ? h.totalSales : h.orderCount,
                            onPointTap: widget.onTapPeakHour == null
                                ? null
                                : (details) {
                                    final peaks = visibleHours
                                        .where((h) => h.isPeakHour)
                                        .toList();
                                    final idx = details.pointIndex;
                                    if (idx != null &&
                                        idx >= 0 &&
                                        idx < peaks.length) {
                                      widget.onTapPeakHour!(
                                        peaks[idx].hourOfDay,
                                      );
                                    }
                                  },
                            color: warningColor,
                            markerSettings: const MarkerSettings(
                              height: 10,
                              width: 10,
                            ),
                            animationDuration: 0,
                          ),
                        ] else
                          ColumnSeries<HourlyDemandPoint, String>(
                            name: revenueAsPrimary ? revenueLabel : ordersLabel,
                            dataSource: visibleHours,
                            xValueMapper: (h, _) => h.timeLabel,
                            yValueMapper: (h, _) =>
                                revenueAsPrimary ? h.totalSales : h.orderCount,
                            onPointTap: widget.onTapPeakHour == null
                                ? null
                                : handlePointTap,
                            pointColorMapper: (h, _) => h.isPeakHour
                                ? warningColor
                                : scheme.primary.withValues(alpha: 0.68),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                            animationDuration: 0,
                          ),
                        LineSeries<HourlyDemandPoint, String>(
                          name: revenueAsPrimary ? ordersLabel : revenueLabel,
                          yAxisName: 'secondaryAxis',
                          dataSource: visibleHours,
                          xValueMapper: (h, _) => h.timeLabel,
                          yValueMapper: (h, _) =>
                              revenueAsPrimary ? h.orderCount : h.totalSales,
                          onPointTap: widget.onTapPeakHour == null
                              ? null
                              : handlePointTap,
                          color: scheme.tertiary,
                          width: 2.2,
                          markerSettings: const MarkerSettings(
                            isVisible: true,
                            width: 5,
                            height: 5,
                          ),
                          animationDuration: 0,
                        ),
                      ],
                    ),
            );
          },
        );
      },
    );
  }
}
