import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/staff_attendance_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_chart_helpers.dart';
import 'report_empty_view.dart';

class StaffAttendanceView extends StatefulWidget {
  const StaffAttendanceView({
    super.key,
    required this.entries,
    this.onStaffTap,
  });

  final List<StaffAttendanceEntry> entries;
  final ValueChanged<StaffAttendanceEntry>? onStaffTap;

  @override
  State<StaffAttendanceView> createState() => _StaffAttendanceViewState();
}

class _StaffAttendanceViewState extends State<StaffAttendanceView> {
  late final ValueNotifier<bool> _attendanceAsRateBarNotifier;
  late final ValueNotifier<bool> _payrollByStaffNotifier;

  @override
  void initState() {
    super.initState();
    _attendanceAsRateBarNotifier = ValueNotifier<bool>(false);
    _payrollByStaffNotifier = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    _attendanceAsRateBarNotifier.dispose();
    _payrollByStaffNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.entries;
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.badge_rounded,
        title: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyStaffTitle,
          'No Staff Records',
        ),
        subtitle: ReportChartHelpers.tr(
          context,
          shared.LocaleKeys.reportPageEmptyStaffSubtitle,
          'No staff or attendance records found for this period.',
        ),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final countFormat = NumberFormat.decimalPattern();
    final palette = shared.AnalyticsChartPalette.colors(context);
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);

    final totalPayroll = entries.fold<double>(
      0.0,
      (s, e) => s + e.monthlySalary,
    );
    final avgAttendance =
        entries.fold<double>(0.0, (s, e) => s + e.attendanceRatePct) /
        entries.length;
    final totalAbsences = entries.fold<int>(0, (s, e) => s + e.absentDays);

    final topAttendance = List<StaffAttendanceEntry>.from(entries)
      ..sort((a, b) => b.attendanceRatePct.compareTo(a.attendanceRatePct));
    final chartStaff = topAttendance.take(12).toList().reversed.toList();

    final payrollByRoleMap = <String, double>{};
    for (final e in entries) {
      if (e.monthlySalary <= 0) continue;
      final role = e.position.trim().isNotEmpty
          ? e.position.trim()
          : ReportChartHelpers.tr(
              context,
              shared.LocaleKeys.reportPageChartOthers,
              'Others',
            );
      payrollByRoleMap[role] =
          (payrollByRoleMap[role] ?? 0.0) + e.monthlySalary;
    }
    final roleSlices =
        payrollByRoleMap.entries
            .map(
              (e) => ReportChartSlice<String>(
                label: e.key,
                value: e.value,
                source: e.key,
              ),
            )
            .toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    final payrollStaff = entries.where((e) => e.monthlySalary > 0).toList()
      ..sort((a, b) => b.monthlySalary.compareTo(a.monthlySalary));
    final topPayrollBar = payrollStaff.take(10).toList().reversed.toList();

    return shared.AnalyticsPageShell(
      children: [
        shared.AnalyticsKpiStrip(
          items: [
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageStaffActiveCount,
                'Active Staff',
              ),
              value: countFormat.format(entries.length),
              icon: Icons.badge_rounded,
              accentColor: colorScheme.primary,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageStaffAvgAttendance,
                'Avg Attendance',
              ),
              value: '${avgAttendance.toStringAsFixed(1)}%',
              icon: Icons.verified_user_rounded,
              accentColor: avgAttendance >= 85 ? positiveColor : warningColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageStaffTotalAbsences,
                'Total Absences',
              ),
              value: countFormat.format(totalAbsences),
              icon: Icons.event_busy_rounded,
              accentColor: totalAbsences > 0
                  ? colorScheme.error
                  : positiveColor,
            ),
            shared.AnalyticsKpiItem(
              label: ReportChartHelpers.tr(
                context,
                shared.LocaleKeys.reportPageStaffTotalPayroll,
                'Monthly Payroll',
              ),
              value: core.CurrencyFormatter.format(value: totalPayroll),
              icon: Icons.payments_rounded,
              accentColor: ReportThemeColors.info(context),
            ),
          ],
        ),
        const SizedBox(height: 16),
        shared.ResponsiveChartGrid(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _attendanceAsRateBarNotifier,
              builder: (context, showRateOnly, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageStaffAttendanceChartTitle,
                    'Attendance & Leave Breakdown',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageStaffAttendanceChartSubtitle,
                    'Present, half-day, and absent days per staff member',
                  ),
                  icon: Icons.stacked_bar_chart_rounded,
                  accentColor: positiveColor,
                  actions: [
                    shared.AnalyticsChartSwitchAction(
                      icon: showRateOnly
                          ? Icons.stacked_bar_chart_rounded
                          : Icons.percent_rounded,
                      tooltip: showRateOnly
                          ? ReportChartHelpers.tr(
                              context,
                              shared
                                  .LocaleKeys
                                  .reportPageChartSwitchToBreakdown,
                              'Switch to Breakdown',
                            )
                          : ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageChartSwitchToBar,
                              'Switch to Bar Chart',
                            ),
                      onPressed: () =>
                          _attendanceAsRateBarNotifier.value = !showRateOnly,
                    ),
                  ],
                  child: SfCartesianChart(
                    plotAreaBorderWidth: 0,
                    legend: showRateOnly
                        ? const Legend(isVisible: false)
                        : ReportChartHelpers.bottomLegend(context),
                    primaryXAxis: CategoryAxis(
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                      majorGridLines: const MajorGridLines(width: 0),
                      maximumLabelWidth: 110,
                    ),
                    primaryYAxis: NumericAxis(
                      minimum: 0,
                      maximum: showRateOnly ? 100 : null,
                      axisLine: const AxisLine(width: 0),
                      majorTickLines: const MajorTickLines(size: 0),
                      majorGridLines: ReportChartHelpers.majorGridLines(
                        context,
                      ),
                      labelStyle: ReportChartHelpers.axisLabelStyle(context),
                    ),
                    tooltipBehavior: ReportChartHelpers.tooltip(),
                    series: showRateOnly
                        ? <CartesianSeries<StaffAttendanceEntry, String>>[
                            BarSeries<StaffAttendanceEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnAttendancePct,
                                'Attendance %',
                              ),
                              dataSource: chartStaff,
                              xValueMapper: (e, _) => e.employeeName,
                              yValueMapper: (e, _) => e.attendanceRatePct,
                              pointColorMapper: (e, _) =>
                                  e.attendanceRatePct >= 85
                                  ? positiveColor
                                  : (e.attendanceRatePct >= 60
                                        ? warningColor
                                        : colorScheme.error),
                              borderRadius: const BorderRadius.horizontal(
                                right: Radius.circular(6),
                              ),
                              onPointTap: widget.onStaffTap == null
                                  ? null
                                  : (details) {
                                      final idx = details.pointIndex;
                                      if (idx != null &&
                                          idx >= 0 &&
                                          idx < chartStaff.length) {
                                        widget.onStaffTap!(chartStaff[idx]);
                                      }
                                    },
                              animationDuration: 0,
                            ),
                          ]
                        : <CartesianSeries<StaffAttendanceEntry, String>>[
                            StackedBarSeries<StaffAttendanceEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnPresent,
                                'Present',
                              ),
                              dataSource: chartStaff,
                              xValueMapper: (e, _) => e.employeeName,
                              yValueMapper: (e, _) => e.presentDays,
                              color: positiveColor,
                              onPointTap: widget.onStaffTap == null
                                  ? null
                                  : (details) {
                                      final idx = details.pointIndex;
                                      if (idx != null &&
                                          idx >= 0 &&
                                          idx < chartStaff.length) {
                                        widget.onStaffTap!(chartStaff[idx]);
                                      }
                                    },
                              animationDuration: 0,
                            ),
                            StackedBarSeries<StaffAttendanceEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnHalfDay,
                                'Half Day',
                              ),
                              dataSource: chartStaff,
                              xValueMapper: (e, _) => e.employeeName,
                              yValueMapper: (e, _) => e.halfDays,
                              color: warningColor,
                              onPointTap: widget.onStaffTap == null
                                  ? null
                                  : (details) {
                                      final idx = details.pointIndex;
                                      if (idx != null &&
                                          idx >= 0 &&
                                          idx < chartStaff.length) {
                                        widget.onStaffTap!(chartStaff[idx]);
                                      }
                                    },
                              animationDuration: 0,
                            ),
                            StackedBarSeries<StaffAttendanceEntry, String>(
                              name: ReportChartHelpers.tr(
                                context,
                                shared.LocaleKeys.reportPageColumnAbsent,
                                'Absent',
                              ),
                              dataSource: chartStaff,
                              xValueMapper: (e, _) => e.employeeName,
                              yValueMapper: (e, _) => e.absentDays,
                              color: colorScheme.error,
                              onPointTap: widget.onStaffTap == null
                                  ? null
                                  : (details) {
                                      final idx = details.pointIndex;
                                      if (idx != null &&
                                          idx >= 0 &&
                                          idx < chartStaff.length) {
                                        widget.onStaffTap!(chartStaff[idx]);
                                      }
                                    },
                              animationDuration: 0,
                            ),
                          ],
                  ),
                );
              },
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _payrollByStaffNotifier,
              builder: (context, byStaff, _) {
                return shared.AnalyticsChartCard(
                  title: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageStaffPayrollChartTitle,
                    'Base Payroll Allocation',
                  ),
                  subtitle: ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageStaffPayrollChartSubtitle,
                    'Monthly salary allocation across roles & staff',
                  ),
                  icon: byStaff
                      ? Icons.bar_chart_rounded
                      : Icons.donut_large_rounded,
                  accentColor: ReportThemeColors.info(context),
                  actions: [
                    if (topPayrollBar.isNotEmpty)
                      shared.AnalyticsChartSwitchAction(
                        icon: byStaff
                            ? Icons.donut_large_rounded
                            : Icons.bar_chart_rounded,
                        tooltip: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageStaffSwitchRole,
                          'Switch Role Breakdown',
                        ),
                        onPressed: () =>
                            _payrollByStaffNotifier.value = !byStaff,
                      ),
                  ],
                  child: totalPayroll <= 0 || roleSlices.isEmpty
                      ? ReportEmptyView(
                          icon: Icons.payments_outlined,
                          title: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageEmptyPayrollTitle,
                            'No Payroll Data',
                          ),
                          subtitle: ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageEmptyPayrollSubtitle,
                            'Add monthly base salaries in Staff Management to see payroll breakdowns.',
                          ),
                        )
                      : byStaff
                      ? SfCartesianChart(
                          plotAreaBorderWidth: 0,
                          primaryXAxis: CategoryAxis(
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            majorGridLines: const MajorGridLines(width: 0),
                            maximumLabelWidth: 110,
                          ),
                          primaryYAxis: NumericAxis(
                            minimum: 0,
                            axisLine: const AxisLine(width: 0),
                            majorTickLines: const MajorTickLines(size: 0),
                            majorGridLines: ReportChartHelpers.majorGridLines(
                              context,
                            ),
                            labelStyle: ReportChartHelpers.axisLabelStyle(
                              context,
                            ),
                            numberFormat:
                                ReportChartHelpers.compactCurrencyFormat(),
                          ),
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          series:
                              <CartesianSeries<StaffAttendanceEntry, String>>[
                                BarSeries<StaffAttendanceEntry, String>(
                                  name: ReportChartHelpers.tr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .reportPageColumnBaseSalary,
                                    'Base Salary',
                                  ),
                                  dataSource: topPayrollBar,
                                  xValueMapper: (e, _) => e.employeeName,
                                  yValueMapper: (e, _) => e.monthlySalary,
                                  pointColorMapper: (_, i) =>
                                      palette[i % palette.length],
                                  borderRadius: const BorderRadius.horizontal(
                                    right: Radius.circular(6),
                                  ),
                                  onPointTap: widget.onStaffTap == null
                                      ? null
                                      : (details) {
                                          final idx = details.pointIndex;
                                          if (idx != null &&
                                              idx >= 0 &&
                                              idx < topPayrollBar.length) {
                                            widget.onStaffTap!(
                                              topPayrollBar[idx],
                                            );
                                          }
                                        },
                                  animationDuration: 0,
                                ),
                              ],
                        )
                      : SfCircularChart(
                          legend: ReportChartHelpers.pieLegend(context),
                          tooltipBehavior: ReportChartHelpers.tooltip(),
                          series:
                              <
                                CircularSeries<ReportChartSlice<String>, String>
                              >[
                                DoughnutSeries<
                                  ReportChartSlice<String>,
                                  String
                                >(
                                  dataSource: roleSlices,
                                  xValueMapper: (s, _) => s.label,
                                  yValueMapper: (s, _) => s.value,
                                  pointColorMapper: (_, i) =>
                                      palette[i % palette.length],
                                  innerRadius: '55%',
                                  dataLabelMapper: (s, _) =>
                                      ReportChartHelpers.formatSharePct(
                                        s.value,
                                        totalPayroll,
                                      ),
                                  dataLabelSettings: DataLabelSettings(
                                    isVisible: true,
                                    labelPosition:
                                        ChartDataLabelPosition.outside,
                                    textStyle: theme.textTheme.labelSmall,
                                  ),
                                  animationDuration: 0,
                                ),
                              ],
                        ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...entries.map((entry) {
          final rate = entry.attendanceRatePct;
          final rateColor = rate >= 85
              ? positiveColor
              : (rate >= 60 ? warningColor : colorScheme.error);
          final salaryFormatted = core.CurrencyFormatter.format(
            value: entry.monthlySalary,
          );

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: widget.onStaffTap != null
                  ? () => widget.onStaffTap!(entry)
                  : null,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.employeeName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                entry.position,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: rateColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .reportPageAttendanceRateBadge,
                                  track: shared.TrackConstants.reportPageTrack,
                                  params: {'rate': rate.toStringAsFixed(0)},
                                ) ??
                                '${rate.toStringAsFixed(0)}% Attendance',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: rateColor,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (widget.onStaffTap != null) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageAttendancePresent,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {
                                  'count': countFormat.format(
                                    entry.presentDays,
                                  ),
                                },
                              ) ??
                              'Present: ${countFormat.format(entry.presentDays)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: positiveColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageAttendanceHalfDay,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {
                                  'count': countFormat.format(entry.halfDays),
                                },
                              ) ??
                              'Half Day: ${countFormat.format(entry.halfDays)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: warningColor,
                          ),
                        ),
                        Text(
                          context.tr(
                                shared.LocaleKeys.reportPageAttendanceAbsent,
                                track: shared.TrackConstants.reportPageTrack,
                                params: {
                                  'count': countFormat.format(entry.absentDays),
                                },
                              ) ??
                              'Absent: ${countFormat.format(entry.absentDays)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: entry.absentDays > 0
                                ? colorScheme.error
                                : null,
                          ),
                        ),
                        if (entry.monthlySalary > 0)
                          Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .reportPageAttendanceBaseSalary,
                                  track: shared.TrackConstants.reportPageTrack,
                                  params: {'amount': salaryFormatted},
                                ) ??
                                'Base Salary: $salaryFormatted',
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
