import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'staff_report_empty_view.dart';

class AttendanceTrendData {
  const AttendanceTrendData({
    this.date,
    required this.periodLabel,
    required this.present,
    this.halfDay = 0,
    required this.absent,
    required this.leave,
  });

  final DateTime? date;
  final String periodLabel;
  final int present;
  final int halfDay;
  final int absent;
  final int leave;
}

class WorkingHoursData {
  const WorkingHoursData({
    this.date,
    required this.periodLabel,
    required this.workedHours,
    required this.targetHours,
  });

  final DateTime? date;
  final String periodLabel;
  final double workedHours;
  final double targetHours;
}

class LeaveDistributionData {
  const LeaveDistributionData({
    required this.leaveType,
    required this.count,
    this.color,
  });

  final String leaveType;
  final int count;
  final Color? color;
}

class EmployeePerformanceData {
  const EmployeePerformanceData({
    required this.employeeName,
    required this.attendanceRate,
    this.presentDays = 0,
    this.halfDays = 0,
    this.absentDays = 0,
    this.leaveDays = 0,
  });

  final String employeeName;
  final double attendanceRate; // in %
  final int presentDays;
  final int halfDays;
  final int absentDays;
  final int leaveDays;
}

class StaffPayrollRoleData {
  const StaffPayrollRoleData({
    required this.role,
    required this.staffCount,
    required this.totalPayroll,
  });

  final String role;
  final int staffCount;
  final double totalPayroll;
}

/// Chart 1: Attendance & Leave Trend (Stacked Column <-> Multi-Line Trend)
class AttendanceTrendChart extends StatelessWidget {
  const AttendanceTrendChart({
    super.key,
    required this.data,
    this.showAsLine = false,
    this.onRefresh,
  });

  final List<AttendanceTrendData> data;
  final bool showAsLine;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return StaffReportEmptyView(
        icon: Icons.event_available_rounded,
        title:
            context.tr(
              shared.LocaleKeys.staffReportEmptyAttendanceTitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'No Attendance Records',
        subtitle:
            context.tr(
              shared.LocaleKeys.staffReportEmptyAttendanceSubtitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'Mark daily attendance to visualize present, absent, and leave trends.',
        actionLabel: onRefresh != null
            ? (context.tr(
                    shared.LocaleKeys.refreshChartTooltip,
                    track: shared.TrackConstants.staffManagementPageTrack,
                  ) ??
                  'Refresh chart')
            : null,
        onAction: onRefresh,
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final positiveColor = shared.AnalyticsChartPalette.positive(context);
    final infoColor = shared.AnalyticsChartPalette.info(context);
    final warningColor = shared.AnalyticsChartPalette.warning(context);
    final errorColor = shared.AnalyticsChartPalette.negative(context);
    final hasHalfDays = data.any((d) => d.halfDay > 0);
    final axisStyle = theme.textTheme.labelSmall?.copyWith(
      color: colorScheme.onSurface,
    );
    final gridLines = MajorGridLines(
      width: 0.5,
      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
    );

    final presentLabel =
        context.tr(
          shared.LocaleKeys.chartSeriesPresent,
          track: shared.TrackConstants.staffManagementPageTrack,
        ) ??
        'Present';
    final halfDayLabel =
        context.tr(
          shared.LocaleKeys.statusHalfDay,
          track: shared.TrackConstants.staffManagementPageTrack,
        ) ??
        'Half Day';
    final absentLabel =
        context.tr(
          shared.LocaleKeys.chartSeriesAbsent,
          track: shared.TrackConstants.staffManagementPageTrack,
        ) ??
        'Absent';
    final leaveLabel =
        context.tr(
          shared.LocaleKeys.chartSeriesOnLeave,
          track: shared.TrackConstants.staffManagementPageTrack,
        ) ??
        'On Leave';

    return SfCartesianChart(
      margin: const EdgeInsets.all(8),
      plotAreaBorderWidth: 0,
      legend: Legend(
        isVisible: true,
        position: LegendPosition.bottom,
        overflowMode: LegendItemOverflowMode.wrap,
        toggleSeriesVisibility: true,
        textStyle: axisStyle,
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        canShowMarker: true,
        activationMode: ActivationMode.singleTap,
      ),
      zoomPanBehavior: ZoomPanBehavior(
        enablePinching: true,
        enablePanning: true,
        enableDoubleTapZooming: true,
        enableMouseWheelZooming: true,
        zoomMode: ZoomMode.x,
      ),
      primaryXAxis: CategoryAxis(
        majorGridLines: const MajorGridLines(width: 0),
        labelStyle: axisStyle,
        labelRotation: data.length > 8 ? -30 : 0,
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        majorGridLines: gridLines,
        labelStyle: axisStyle,
      ),
      series: showAsLine
          ? <CartesianSeries<AttendanceTrendData, String>>[
              SplineSeries<AttendanceTrendData, String>(
                name: presentLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.present,
                color: positiveColor,
                width: 2.5,
                markerSettings: const MarkerSettings(isVisible: true),
                animationDuration: 0,
              ),
              if (hasHalfDays)
                SplineSeries<AttendanceTrendData, String>(
                  name: halfDayLabel,
                  dataSource: data,
                  xValueMapper: (item, _) => item.periodLabel,
                  yValueMapper: (item, _) => item.halfDay,
                  color: infoColor,
                  width: 2.2,
                  markerSettings: const MarkerSettings(isVisible: true),
                  animationDuration: 0,
                ),
              SplineSeries<AttendanceTrendData, String>(
                name: absentLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.absent,
                color: errorColor,
                width: 2.2,
                markerSettings: const MarkerSettings(isVisible: true),
                animationDuration: 0,
              ),
              SplineSeries<AttendanceTrendData, String>(
                name: leaveLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.leave,
                color: warningColor,
                width: 2.2,
                markerSettings: const MarkerSettings(isVisible: true),
                animationDuration: 0,
              ),
            ]
          : <CartesianSeries<AttendanceTrendData, String>>[
              StackedColumnSeries<AttendanceTrendData, String>(
                name: presentLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.present,
                color: positiveColor,
                animationDuration: 0,
              ),
              if (hasHalfDays)
                StackedColumnSeries<AttendanceTrendData, String>(
                  name: halfDayLabel,
                  dataSource: data,
                  xValueMapper: (item, _) => item.periodLabel,
                  yValueMapper: (item, _) => item.halfDay,
                  color: infoColor,
                  animationDuration: 0,
                ),
              StackedColumnSeries<AttendanceTrendData, String>(
                name: absentLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.absent,
                color: errorColor,
                animationDuration: 0,
              ),
              StackedColumnSeries<AttendanceTrendData, String>(
                name: leaveLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.leave,
                color: warningColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4),
                ),
                animationDuration: 0,
              ),
            ],
    );
  }
}

/// Chart 2: Working Hours vs Target (Grouped Column <-> Area + Target Line)
class WorkingHoursChart extends StatelessWidget {
  const WorkingHoursChart({
    super.key,
    required this.data,
    this.showAsArea = false,
    this.onRefresh,
  });

  final List<WorkingHoursData> data;
  final bool showAsArea;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return StaffReportEmptyView(
        icon: Icons.access_time_filled_rounded,
        title:
            context.tr(
              shared.LocaleKeys.staffReportEmptyHoursTitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'No Working Hours Logged',
        subtitle:
            context.tr(
              shared.LocaleKeys.staffReportEmptyHoursSubtitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'Log staff shifts or check-in/out times to compare worked vs target hours.',
        actionLabel: onRefresh != null
            ? (context.tr(
                    shared.LocaleKeys.refreshChartTooltip,
                    track: shared.TrackConstants.staffManagementPageTrack,
                  ) ??
                  'Refresh chart')
            : null,
        onAction: onRefresh,
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final tealColor = shared.AnalyticsChartPalette.teal(context);
    final axisStyle = theme.textTheme.labelSmall?.copyWith(
      color: colorScheme.onSurface,
    );
    final gridLines = MajorGridLines(
      width: 0.5,
      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
    );

    final workedLabel =
        context.tr(
          shared.LocaleKeys.chartSeriesWorkedHours,
          track: shared.TrackConstants.staffManagementPageTrack,
        ) ??
        'Worked Hours';
    final targetLabel =
        context.tr(
          shared.LocaleKeys.chartSeriesTargetHours,
          track: shared.TrackConstants.staffManagementPageTrack,
        ) ??
        'Target Hours';

    return SfCartesianChart(
      margin: const EdgeInsets.all(8),
      plotAreaBorderWidth: 0,
      legend: Legend(
        isVisible: true,
        position: LegendPosition.bottom,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: axisStyle,
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        canShowMarker: true,
        activationMode: ActivationMode.singleTap,
      ),
      zoomPanBehavior: ZoomPanBehavior(
        enablePinching: true,
        enablePanning: true,
        enableDoubleTapZooming: true,
        enableMouseWheelZooming: true,
        zoomMode: ZoomMode.x,
      ),
      primaryXAxis: CategoryAxis(
        majorGridLines: const MajorGridLines(width: 0),
        labelStyle: axisStyle,
        labelRotation: data.length > 8 ? -30 : 0,
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        majorGridLines: gridLines,
        labelFormat: '{value}h',
        labelStyle: axisStyle,
      ),
      series: showAsArea
          ? <CartesianSeries<WorkingHoursData, String>>[
              SplineAreaSeries<WorkingHoursData, String>(
                name: workedLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.workedHours,
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary.withValues(alpha: 0.38),
                    colorScheme.primary.withValues(alpha: 0.04),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderColor: colorScheme.primary,
                borderWidth: 2.5,
                markerSettings: const MarkerSettings(isVisible: true),
                animationDuration: 0,
              ),
              LineSeries<WorkingHoursData, String>(
                name: targetLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.targetHours,
                color: tealColor,
                width: 2,
                dashArray: const <double>[5, 5],
                markerSettings: const MarkerSettings(isVisible: true),
                animationDuration: 0,
              ),
            ]
          : <CartesianSeries<WorkingHoursData, String>>[
              ColumnSeries<WorkingHoursData, String>(
                name: workedLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.workedHours,
                color: colorScheme.primary,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(5),
                ),
                animationDuration: 0,
              ),
              LineSeries<WorkingHoursData, String>(
                name: targetLabel,
                dataSource: data,
                xValueMapper: (item, _) => item.periodLabel,
                yValueMapper: (item, _) => item.targetHours,
                color: tealColor,
                width: 2.5,
                dashArray: const <double>[5, 5],
                markerSettings: const MarkerSettings(isVisible: true),
                animationDuration: 0,
              ),
            ],
    );
  }
}

/// Chart 3: Leave Distribution (Doughnut <-> Horizontal Bar Chart)
class LeaveDistributionChart extends StatelessWidget {
  const LeaveDistributionChart({
    super.key,
    required this.data,
    this.showAsBar = false,
    this.onRefresh,
  });

  final List<LeaveDistributionData> data;
  final bool showAsBar;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return StaffReportEmptyView(
        icon: Icons.pie_chart_outline_rounded,
        title:
            context.tr(
              shared.LocaleKeys.staffReportEmptyLeavesTitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'No Leave Applications',
        subtitle:
            context.tr(
              shared.LocaleKeys.staffReportEmptyLeavesSubtitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'No leave requests match the selected staff member and time window.',
        actionLabel: onRefresh != null
            ? (context.tr(
                    shared.LocaleKeys.refreshChartTooltip,
                    track: shared.TrackConstants.staffManagementPageTrack,
                  ) ??
                  'Refresh chart')
            : null,
        onAction: onRefresh,
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final isMobile = shared.ResponsiveLayout.isMobile(context);
    final total = data.fold<int>(0, (s, d) => s + d.count);
    final sorted = List<LeaveDistributionData>.from(data)
      ..sort((a, b) => a.count.compareTo(b.count));

    if (showAsBar) {
      return SfCartesianChart(
        margin: const EdgeInsets.all(8),
        plotAreaBorderWidth: 0,
        tooltipBehavior: TooltipBehavior(enable: true),
        primaryXAxis: CategoryAxis(
          majorGridLines: const MajorGridLines(width: 0),
          labelStyle: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurface,
          ),
          maximumLabelWidth: 110,
        ),
        primaryYAxis: NumericAxis(
          minimum: 0,
          axisLine: const AxisLine(width: 0),
          majorTickLines: const MajorTickLines(size: 0),
          majorGridLines: MajorGridLines(
            width: 0.5,
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
          numberFormat: NumberFormat.decimalPattern(),
          labelStyle: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurface,
          ),
        ),
        series: <CartesianSeries<LeaveDistributionData, String>>[
          BarSeries<LeaveDistributionData, String>(
            name:
                context.tr(
                  shared.LocaleKeys.chartSeriesLeaves,
                  track: shared.TrackConstants.staffManagementPageTrack,
                ) ??
                'Leaves',
            dataSource: sorted,
            xValueMapper: (d, _) => d.leaveType,
            yValueMapper: (d, _) => d.count,
            pointColorMapper: (d, i) => d.color ?? palette[i % palette.length],
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(6),
            ),
            dataLabelSettings: DataLabelSettings(
              isVisible: true,
              textStyle: theme.textTheme.labelSmall,
            ),
            animationDuration: 0,
          ),
        ],
      );
    }

    return SfCircularChart(
      margin: const EdgeInsets.all(8),
      legend: Legend(
        isVisible: true,
        position: isMobile ? LegendPosition.bottom : LegendPosition.right,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: theme.textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      tooltipBehavior: TooltipBehavior(enable: true),
      series: <CircularSeries<LeaveDistributionData, String>>[
        DoughnutSeries<LeaveDistributionData, String>(
          name:
              context.tr(
                shared.LocaleKeys.chartSeriesLeaves,
                track: shared.TrackConstants.staffManagementPageTrack,
              ) ??
              'Leaves',
          dataSource: data,
          xValueMapper: (item, _) => item.leaveType,
          yValueMapper: (item, _) => item.count,
          pointColorMapper: (item, i) =>
              item.color ?? palette[i % palette.length],
          innerRadius: '55%',
          explode: true,
          explodeGesture: ActivationMode.singleTap,
          dataLabelMapper: (item, _) {
            if (total <= 0) return '${item.count}';
            final pct = (item.count / total * 100).toStringAsFixed(0);
            return '${item.count} ($pct%)';
          },
          dataLabelSettings: DataLabelSettings(
            isVisible: true,
            labelPosition: ChartDataLabelPosition.outside,
            textStyle: theme.textTheme.labelSmall,
          ),
          animationDuration: 0,
        ),
      ],
    );
  }
}

/// Chart 4: Employee Attendance Rate / Present-Absent-Leave Breakdown
class EmployeePerformanceChart extends StatelessWidget {
  const EmployeePerformanceChart({
    super.key,
    required this.data,
    this.showAsStatusBreakdown = false,
    this.onRefresh,
  });

  final List<EmployeePerformanceData> data;
  final bool showAsStatusBreakdown;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return StaffReportEmptyView(
        icon: Icons.badge_outlined,
        title:
            context.tr(
              shared.LocaleKeys.staffReportEmptyEmployeesTitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'No Employee Data Found',
        subtitle:
            context.tr(
              shared.LocaleKeys.staffReportEmptyEmployeesSubtitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'Add active staff members to compare individual attendance rates and role mix.',
        actionLabel: onRefresh != null
            ? (context.tr(
                    shared.LocaleKeys.refreshChartTooltip,
                    track: shared.TrackConstants.staffManagementPageTrack,
                  ) ??
                  'Refresh chart')
            : null,
        onAction: onRefresh,
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final positiveColor = shared.AnalyticsChartPalette.positive(context);
    final infoColor = shared.AnalyticsChartPalette.info(context);
    final warningColor = shared.AnalyticsChartPalette.warning(context);
    final errorColor = shared.AnalyticsChartPalette.negative(context);
    final hasHalfDays = data.any((d) => d.halfDays > 0);
    final axisStyle = theme.textTheme.labelSmall?.copyWith(
      color: colorScheme.onSurface,
    );

    final sorted = List<EmployeePerformanceData>.from(data)
      ..sort((a, b) => b.attendanceRate.compareTo(a.attendanceRate));
    final displayList = sorted.take(12).toList().reversed.toList();

    return SfCartesianChart(
      margin: const EdgeInsets.all(8),
      plotAreaBorderWidth: 0,
      legend: showAsStatusBreakdown
          ? Legend(
              isVisible: true,
              position: LegendPosition.bottom,
              overflowMode: LegendItemOverflowMode.wrap,
              textStyle: axisStyle,
            )
          : const Legend(isVisible: false),
      tooltipBehavior: TooltipBehavior(enable: true),
      primaryXAxis: CategoryAxis(
        majorGridLines: const MajorGridLines(width: 0),
        labelStyle: axisStyle,
        maximumLabelWidth: 110,
      ),
      primaryYAxis: NumericAxis(
        minimum: 0,
        maximum: showAsStatusBreakdown ? null : 100,
        axisLine: const AxisLine(width: 0),
        majorTickLines: const MajorTickLines(size: 0),
        majorGridLines: MajorGridLines(
          width: 0.5,
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
        labelFormat: showAsStatusBreakdown ? '{value}' : '{value}%',
        labelStyle: axisStyle,
      ),
      series: showAsStatusBreakdown
          ? <CartesianSeries<EmployeePerformanceData, String>>[
              StackedBarSeries<EmployeePerformanceData, String>(
                name:
                    context.tr(
                      shared.LocaleKeys.chartSeriesPresent,
                      track: shared.TrackConstants.staffManagementPageTrack,
                    ) ??
                    'Present',
                dataSource: displayList,
                xValueMapper: (item, _) => item.employeeName,
                yValueMapper: (item, _) => item.presentDays,
                color: positiveColor,
                animationDuration: 0,
              ),
              if (hasHalfDays)
                StackedBarSeries<EmployeePerformanceData, String>(
                  name:
                      context.tr(
                        shared.LocaleKeys.statusHalfDay,
                        track: shared.TrackConstants.staffManagementPageTrack,
                      ) ??
                      'Half Day',
                  dataSource: displayList,
                  xValueMapper: (item, _) => item.employeeName,
                  yValueMapper: (item, _) => item.halfDays,
                  color: infoColor,
                  animationDuration: 0,
                ),
              StackedBarSeries<EmployeePerformanceData, String>(
                name:
                    context.tr(
                      shared.LocaleKeys.chartSeriesAbsent,
                      track: shared.TrackConstants.staffManagementPageTrack,
                    ) ??
                    'Absent',
                dataSource: displayList,
                xValueMapper: (item, _) => item.employeeName,
                yValueMapper: (item, _) => item.absentDays,
                color: errorColor,
                animationDuration: 0,
              ),
              StackedBarSeries<EmployeePerformanceData, String>(
                name:
                    context.tr(
                      shared.LocaleKeys.chartSeriesOnLeave,
                      track: shared.TrackConstants.staffManagementPageTrack,
                    ) ??
                    'On Leave',
                dataSource: displayList,
                xValueMapper: (item, _) => item.employeeName,
                yValueMapper: (item, _) => item.leaveDays,
                color: warningColor,
                animationDuration: 0,
              ),
            ]
          : <CartesianSeries<EmployeePerformanceData, String>>[
              BarSeries<EmployeePerformanceData, String>(
                name:
                    context.tr(
                      shared.LocaleKeys.chartSeriesAttendancePercent,
                      track: shared.TrackConstants.staffManagementPageTrack,
                    ) ??
                    'Attendance (%)',
                dataSource: displayList,
                xValueMapper: (item, _) => item.employeeName,
                yValueMapper: (item, _) => item.attendanceRate,
                pointColorMapper: (item, _) => item.attendanceRate >= 85
                    ? positiveColor
                    : (item.attendanceRate >= 60 ? warningColor : errorColor),
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(6),
                ),
                dataLabelSettings: DataLabelSettings(
                  isVisible: true,
                  textStyle: theme.textTheme.labelSmall,
                ),
                dataLabelMapper: (item, _) =>
                    '${item.attendanceRate.toStringAsFixed(0)}%',
                animationDuration: 0,
              ),
            ],
    );
  }
}

/// Chart 5: Role Headcount & Base Payroll Allocation
class StaffPayrollRoleChart extends StatelessWidget {
  const StaffPayrollRoleChart({
    super.key,
    required this.data,
    this.showAsHeadcount = false,
    this.onRefresh,
  });

  final List<StaffPayrollRoleData> data;
  final bool showAsHeadcount;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return StaffReportEmptyView(
        icon: Icons.work_outline_rounded,
        title:
            context.tr(
              shared.LocaleKeys.staffReportEmptyEmployeesTitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'No Employee Data Found',
        subtitle:
            context.tr(
              shared.LocaleKeys.staffReportEmptyEmployeesSubtitle,
              track: shared.TrackConstants.staffManagementPageTrack,
            ) ??
            'Add active staff members to view role distribution and payroll allocation.',
        actionLabel: onRefresh != null
            ? (context.tr(
                    shared.LocaleKeys.refreshChartTooltip,
                    track: shared.TrackConstants.staffManagementPageTrack,
                  ) ??
                  'Refresh chart')
            : null,
        onAction: onRefresh,
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final palette = shared.AnalyticsChartPalette.colors(context);
    final isMobile = shared.ResponsiveLayout.isMobile(context);
    final totalPayroll = data.fold<double>(0.0, (s, d) => s + d.totalPayroll);
    final showHeadcountEffective = showAsHeadcount || totalPayroll <= 0;

    if (showHeadcountEffective) {
      final sorted = List<StaffPayrollRoleData>.from(data)
        ..sort((a, b) => a.staffCount.compareTo(b.staffCount));
      return SfCartesianChart(
        margin: const EdgeInsets.all(8),
        plotAreaBorderWidth: 0,
        tooltipBehavior: TooltipBehavior(enable: true),
        primaryXAxis: CategoryAxis(
          majorGridLines: const MajorGridLines(width: 0),
          labelStyle: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurface,
          ),
          maximumLabelWidth: 110,
        ),
        primaryYAxis: NumericAxis(
          minimum: 0,
          axisLine: const AxisLine(width: 0),
          majorTickLines: const MajorTickLines(size: 0),
          majorGridLines: MajorGridLines(
            width: 0.5,
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
          numberFormat: NumberFormat.decimalPattern(),
          labelStyle: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurface,
          ),
        ),
        series: <CartesianSeries<StaffPayrollRoleData, String>>[
          BarSeries<StaffPayrollRoleData, String>(
            name:
                context.tr(
                  shared.LocaleKeys.staffReportHeadcountSeries,
                  track: shared.TrackConstants.staffManagementPageTrack,
                ) ??
                'Headcount',
            dataSource: sorted,
            xValueMapper: (d, _) => d.role,
            yValueMapper: (d, _) => d.staffCount,
            pointColorMapper: (_, i) => palette[i % palette.length],
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(6),
            ),
            dataLabelSettings: DataLabelSettings(
              isVisible: true,
              textStyle: theme.textTheme.labelSmall,
            ),
            animationDuration: 0,
          ),
        ],
      );
    }

    final payrollRoles = data.where((d) => d.totalPayroll > 0).toList();
    return SfCircularChart(
      margin: const EdgeInsets.all(8),
      legend: Legend(
        isVisible: true,
        position: isMobile ? LegendPosition.bottom : LegendPosition.right,
        overflowMode: LegendItemOverflowMode.wrap,
        textStyle: theme.textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
      tooltipBehavior: TooltipBehavior(
        enable: true,
        builder: (dynamic dataPoint, dynamic _, dynamic _, int idx, int _) {
          final item = dataPoint as StaffPayrollRoleData;
          final pct = (item.totalPayroll / totalPayroll * 100).toStringAsFixed(
            1,
          );
          final formatted = core.CurrencyFormatter.format(
            value: item.totalPayroll,
          );
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colorScheme.inverseSurface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${item.role}: $formatted ($pct%)',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colorScheme.onInverseSurface,
              ),
            ),
          );
        },
      ),
      series: <CircularSeries<StaffPayrollRoleData, String>>[
        DoughnutSeries<StaffPayrollRoleData, String>(
          name:
              context.tr(
                shared.LocaleKeys.staffReportPayrollSeries,
                track: shared.TrackConstants.staffManagementPageTrack,
              ) ??
              'Monthly Payroll',
          dataSource: payrollRoles,
          xValueMapper: (d, _) => d.role,
          yValueMapper: (d, _) => d.totalPayroll,
          pointColorMapper: (_, i) => palette[i % palette.length],
          innerRadius: '55%',
          dataLabelMapper: (d, _) =>
              '${(d.totalPayroll / totalPayroll * 100).toStringAsFixed(1)}%',
          dataLabelSettings: DataLabelSettings(
            isVisible: true,
            labelPosition: ChartDataLabelPosition.outside,
            textStyle: theme.textTheme.labelSmall,
          ),
          animationDuration: 0,
        ),
      ],
    );
  }
}
