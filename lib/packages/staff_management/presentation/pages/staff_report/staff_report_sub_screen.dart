import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_sliders/sliders.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../domain/entities/staff_entities.dart';
import '../../bloc/attendance/attendance_bloc.dart';
import '../../bloc/attendance/attendance_event_state.dart';
import '../../bloc/employee/employee_bloc.dart';
import '../../bloc/employee/employee_event_state.dart';
import '../../bloc/leave/leave_bloc.dart';
import '../../bloc/leave/leave_event_state.dart';
import '../../widgets/staff_report/report_duration_enum.dart';
import '../../widgets/staff_report/staff_report_charts.dart';

enum _StaffAttendanceStatus { present, halfDay, absent, leave }

class StaffReportSubScreen extends StatefulWidget {
  const StaffReportSubScreen({super.key});

  @override
  State<StaffReportSubScreen> createState() => _StaffReportSubScreenState();
}

class _StaffReportSubScreenState extends State<StaffReportSubScreen>
    with AutomaticKeepAliveClientMixin {
  final ValueNotifier<ReportDuration> _selectedDurationNotifier =
      ValueNotifier<ReportDuration>(ReportDuration.monthly);
  final ValueNotifier<int?> _selectedEmployeeIdNotifier = ValueNotifier<int?>(
    null,
  );
  final ValueNotifier<SfRangeValues> _sliderRangeValuesNotifier =
      ValueNotifier<SfRangeValues>(const SfRangeValues(0.0, 100.0));

  late final ValueNotifier<bool> _trendAsLineNotifier;
  late final ValueNotifier<bool> _hoursAsAreaNotifier;
  late final ValueNotifier<bool> _leaveAsBarNotifier;
  late final ValueNotifier<bool> _perfAsBreakdownNotifier;
  late final ValueNotifier<bool> _roleAsHeadcountNotifier;
  late final ScrollController _scrollController;
  late final Listenable _filterListenable;

  static final RegExp _hoursMinsRegex = RegExp(
    r'(?:(\d+(?:\.\d+)?)\s*h(?:ours?|rs?)?)?\s*(?:(\d+(?:\.\d+)?)\s*m(?:ins?|inutes?)?)?',
    caseSensitive: false,
  );
  static final RegExp _colonTimeRegex = RegExp(r'^(\d{1,2}):(\d{2})$');

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _trendAsLineNotifier = ValueNotifier<bool>(false);
    _hoursAsAreaNotifier = ValueNotifier<bool>(false);
    _leaveAsBarNotifier = ValueNotifier<bool>(false);
    _perfAsBreakdownNotifier = ValueNotifier<bool>(false);
    _roleAsHeadcountNotifier = ValueNotifier<bool>(false);
    _scrollController = ScrollController();
    _filterListenable = Listenable.merge([
      _selectedDurationNotifier,
      _selectedEmployeeIdNotifier,
      _sliderRangeValuesNotifier,
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshAllData();
    });
  }

  @override
  void dispose() {
    _selectedDurationNotifier.dispose();
    _selectedEmployeeIdNotifier.dispose();
    _sliderRangeValuesNotifier.dispose();
    _trendAsLineNotifier.dispose();
    _hoursAsAreaNotifier.dispose();
    _leaveAsBarNotifier.dispose();
    _perfAsBreakdownNotifier.dispose();
    _roleAsHeadcountNotifier.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _refreshAllData() {
    context.read<EmployeeBloc>().add(LoadEmployeesEvent());
    context.read<AttendanceBloc>().add(LoadAttendanceEvent());
    context.read<LeaveBloc>().add(LoadLeavesEvent());
  }

  String _tr(String key, String fallback, {Map<String, String>? params}) =>
      context.tr(
        key,
        track: shared.TrackConstants.staffManagementPageTrack,
        params: params,
      ) ??
      fallback;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return PrimaryScrollController(
      controller: _scrollController,
      child: RefreshIndicator(
        onRefresh: () async {
          HapticFeedback.lightImpact();
          _refreshAllData();
        },
        child: AnimatedBuilder(
          animation: _filterListenable,
          builder: (context, _) {
            return BlocBuilder<EmployeeBloc, EmployeeState>(
              builder: (context, employeeState) {
                return BlocBuilder<AttendanceBloc, AttendanceState>(
                  builder: (context, attendanceState) {
                    return BlocBuilder<LeaveBloc, LeaveState>(
                      builder: (context, leaveState) {
                        final employees = employeeState is EmployeeLoadedState
                            ? employeeState.employees
                            : <EmployeeEntity>[];
                        final attendanceList =
                            attendanceState is AttendanceLoadedState
                            ? attendanceState.attendanceList
                            : <AttendanceEntity>[];
                        final leaves = leaveState is LeaveLoadedState
                            ? leaveState.leaves
                            : <LeaveEntity>[];

                        final activeEmployees = employees
                            .where((e) => e.isDeleted != true)
                            .toList();
                        final roleData = _generatePayrollRoleData(
                          activeEmployees,
                        );
                        final hasPayroll = roleData.any(
                          (r) => r.totalPayroll > 0,
                        );

                        return shared.AnalyticsPageShell(
                          scrollController: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            _buildHeaderFilterCard(
                              context,
                              theme,
                              scheme,
                              activeEmployees,
                            ),
                            const SizedBox(height: 16),
                            _buildSyncfusionRangeSliderCard(
                              context,
                              theme,
                              scheme,
                            ),
                            const SizedBox(height: 16),
                            _buildKpiStrip(
                              context: context,
                              scheme: scheme,
                              employees: activeEmployees,
                              attendanceList: attendanceList,
                              leaves: leaves,
                            ),
                            const SizedBox(height: 16),
                            shared.ResponsiveChartGrid(
                              children: [
                                ValueListenableBuilder<bool>(
                                  valueListenable: _trendAsLineNotifier,
                                  builder: (context, showAsLine, _) {
                                    return shared.AnalyticsChartCard(
                                      title: _tr(
                                        shared
                                            .LocaleKeys
                                            .attendanceLeaveTrendTitle,
                                        'Attendance & Leave Trend',
                                      ),
                                      subtitle: _tr(
                                        shared
                                            .LocaleKeys
                                            .attendanceLeaveTrendSubtitle,
                                        '${_selectedDurationNotifier.value.getLocalizedName(context)} overview of Present, Absent, and On Leave days',
                                        params: {
                                          'duration': _selectedDurationNotifier
                                              .value
                                              .getLocalizedName(context),
                                        },
                                      ),
                                      icon: showAsLine
                                          ? Icons.show_chart_rounded
                                          : Icons.bar_chart_rounded,
                                      accentColor:
                                          shared.AnalyticsChartPalette.positive(
                                            context,
                                          ),
                                      actions: [
                                        shared.AnalyticsChartSwitchAction(
                                          icon: showAsLine
                                              ? Icons.bar_chart_rounded
                                              : Icons.show_chart_rounded,
                                          tooltip: showAsLine
                                              ? _tr(
                                                  shared
                                                      .LocaleKeys
                                                      .staffReportSwitchToStackedColumn,
                                                  'Switch to Stacked Column',
                                                )
                                              : _tr(
                                                  shared
                                                      .LocaleKeys
                                                      .staffReportSwitchToLineTrend,
                                                  'Switch to Line Trend',
                                                ),
                                          onPressed: () {
                                            _trendAsLineNotifier.value =
                                                !showAsLine;
                                          },
                                        ),
                                      ],
                                      child: AttendanceTrendChart(
                                        data: _generateAttendanceTrendData(
                                          attendanceList,
                                          leaves,
                                        ),
                                        showAsLine: showAsLine,
                                        onRefresh: _refreshAllData,
                                      ),
                                    );
                                  },
                                ),
                                ValueListenableBuilder<bool>(
                                  valueListenable: _hoursAsAreaNotifier,
                                  builder: (context, showAsArea, _) {
                                    return shared.AnalyticsChartCard(
                                      title: _tr(
                                        shared
                                            .LocaleKeys
                                            .workingHoursVsTargetTitle,
                                        'Working Hours vs Target',
                                      ),
                                      subtitle: _tr(
                                        shared
                                            .LocaleKeys
                                            .workingHoursVsTargetSubtitle,
                                        'Tracked staff working hours against standard targets',
                                      ),
                                      icon: Icons.access_time_filled_rounded,
                                      accentColor: scheme.primary,
                                      actions: [
                                        shared.AnalyticsChartSwitchAction(
                                          icon: showAsArea
                                              ? Icons.bar_chart_rounded
                                              : Icons.area_chart_rounded,
                                          tooltip: showAsArea
                                              ? _tr(
                                                  shared
                                                      .LocaleKeys
                                                      .staffReportSwitchToColumnChart,
                                                  'Switch to Column Chart',
                                                )
                                              : _tr(
                                                  shared
                                                      .LocaleKeys
                                                      .staffReportSwitchToAreaChart,
                                                  'Switch to Area Chart',
                                                ),
                                          onPressed: () {
                                            _hoursAsAreaNotifier.value =
                                                !showAsArea;
                                          },
                                        ),
                                      ],
                                      child: WorkingHoursChart(
                                        data: _generateWorkingHoursData(
                                          attendanceList,
                                          activeEmployees,
                                        ),
                                        showAsArea: showAsArea,
                                        onRefresh: _refreshAllData,
                                      ),
                                    );
                                  },
                                ),
                                ValueListenableBuilder<bool>(
                                  valueListenable: _leaveAsBarNotifier,
                                  builder: (context, showAsBar, _) {
                                    return shared.AnalyticsChartCard(
                                      title: _tr(
                                        shared
                                            .LocaleKeys
                                            .leaveDistributionTitle,
                                        'Leave Distribution',
                                      ),
                                      subtitle: _tr(
                                        shared
                                            .LocaleKeys
                                            .leaveDistributionSubtitle,
                                        'Breakdown of leaves by category',
                                      ),
                                      icon: showAsBar
                                          ? Icons.bar_chart_rounded
                                          : Icons.donut_large_rounded,
                                      accentColor:
                                          shared.AnalyticsChartPalette.warning(
                                            context,
                                          ),
                                      actions: [
                                        shared.AnalyticsChartSwitchAction(
                                          icon: showAsBar
                                              ? Icons.donut_large_rounded
                                              : Icons.bar_chart_rounded,
                                          tooltip: showAsBar
                                              ? _tr(
                                                  shared
                                                      .LocaleKeys
                                                      .staffReportSwitchToDoughnutChart,
                                                  'Switch to Doughnut Chart',
                                                )
                                              : _tr(
                                                  shared
                                                      .LocaleKeys
                                                      .staffReportSwitchToBarChart,
                                                  'Switch to Bar Chart',
                                                ),
                                          onPressed: () {
                                            _leaveAsBarNotifier.value =
                                                !showAsBar;
                                          },
                                        ),
                                      ],
                                      child: LeaveDistributionChart(
                                        data: _generateLeaveDistributionData(
                                          leaves,
                                        ),
                                        showAsBar: showAsBar,
                                        onRefresh: _refreshAllData,
                                      ),
                                    );
                                  },
                                ),
                                ValueListenableBuilder<bool>(
                                  valueListenable: _perfAsBreakdownNotifier,
                                  builder: (context, showBreakdown, _) {
                                    return shared.AnalyticsChartCard(
                                      title: _tr(
                                        shared
                                            .LocaleKeys
                                            .employeeAttendanceRateTitle,
                                        'Employee Attendance Rate',
                                      ),
                                      subtitle: _tr(
                                        shared
                                            .LocaleKeys
                                            .employeeAttendanceRateSubtitle,
                                        'Attendance percentage per staff member',
                                      ),
                                      icon: showBreakdown
                                          ? Icons.stacked_bar_chart_rounded
                                          : Icons.percent_rounded,
                                      accentColor: shared
                                          .AnalyticsChartPalette.teal(context),
                                      actions: [
                                        shared.AnalyticsChartSwitchAction(
                                          icon: showBreakdown
                                              ? Icons.percent_rounded
                                              : Icons.stacked_bar_chart_rounded,
                                          tooltip: showBreakdown
                                              ? _tr(
                                                  shared
                                                      .LocaleKeys
                                                      .staffReportSwitchToAttendanceRate,
                                                  'Switch to Attendance %',
                                                )
                                              : _tr(
                                                  shared
                                                      .LocaleKeys
                                                      .staffReportSwitchToStatusBreakdown,
                                                  'Switch to Status Breakdown',
                                                ),
                                          onPressed: () {
                                            _perfAsBreakdownNotifier.value =
                                                !showBreakdown;
                                          },
                                        ),
                                      ],
                                      child: EmployeePerformanceChart(
                                        data: _generateEmployeePerformanceData(
                                          activeEmployees,
                                          attendanceList,
                                        ),
                                        showAsStatusBreakdown: showBreakdown,
                                        onRefresh: _refreshAllData,
                                      ),
                                    );
                                  },
                                ),
                                ValueListenableBuilder<bool>(
                                  valueListenable: _roleAsHeadcountNotifier,
                                  builder: (context, showAsHeadcount, _) {
                                    final effectiveHeadcount =
                                        showAsHeadcount || !hasPayroll;
                                    return shared.AnalyticsChartCard(
                                      title: _tr(
                                        shared
                                            .LocaleKeys
                                            .staffReportPayrollRoleTitle,
                                        'Payroll & Role Breakdown',
                                      ),
                                      subtitle: _tr(
                                        shared
                                            .LocaleKeys
                                            .staffReportPayrollRoleSubtitle,
                                        'Monthly base payroll & staff headcount by role',
                                      ),
                                      icon: effectiveHeadcount
                                          ? Icons.groups_rounded
                                          : Icons.payments_rounded,
                                      accentColor: shared
                                          .AnalyticsChartPalette.info(context),
                                      actions: [
                                        if (hasPayroll)
                                          shared.AnalyticsChartSwitchAction(
                                            icon: showAsHeadcount
                                                ? Icons.donut_large_rounded
                                                : Icons.groups_rounded,
                                            tooltip: showAsHeadcount
                                                ? _tr(
                                                    shared
                                                        .LocaleKeys
                                                        .staffReportSwitchToPayroll,
                                                    'Switch to Payroll Share',
                                                  )
                                                : _tr(
                                                    shared
                                                        .LocaleKeys
                                                        .staffReportSwitchToHeadcount,
                                                    'Switch to Role Headcount',
                                                  ),
                                            onPressed: () {
                                              _roleAsHeadcountNotifier.value =
                                                  !showAsHeadcount;
                                            },
                                          ),
                                      ],
                                      child: StaffPayrollRoleChart(
                                        data: roleData,
                                        showAsHeadcount: effectiveHeadcount,
                                        onRefresh: _refreshAllData,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderFilterCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    List<EmployeeEntity> employees,
  ) {
    final isMobile = shared.ResponsiveLayout.isMobile(context);
    final allEmployeesText = _tr(
      shared.LocaleKeys.allEmployeesDropdown,
      'All Employees',
    );
    final selectedId =
        employees.any((e) => e.id == _selectedEmployeeIdNotifier.value)
        ? _selectedEmployeeIdNotifier.value
        : null;

    final employeeDropdown = DropdownButtonHideUnderline(
      child: Container(
        constraints: BoxConstraints(maxWidth: isMobile ? 260 : 280),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: DropdownButton<int?>(
          value: selectedId,
          hint: Text(allEmployeesText, style: theme.textTheme.bodyMedium),
          isDense: true,
          isExpanded: isMobile,
          items: [
            DropdownMenuItem<int?>(
              value: null,
              child: Text(allEmployeesText, overflow: TextOverflow.ellipsis),
            ),
            ...employees.map(
              (e) => DropdownMenuItem<int?>(
                value: e.id,
                child: Text(
                  e.name?.trim().isNotEmpty == true
                      ? e.name!.trim()
                      : _tr(
                          shared.LocaleKeys.staffIdFallback,
                          'Staff #${e.id}',
                          params: {'id': '${e.id}'},
                        ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
          onChanged: (val) {
            HapticFeedback.selectionClick();
            _selectedEmployeeIdNotifier.value = val;
          },
        ),
      ),
    );

    final titleCluster = Row(
      children: [
        Icon(Icons.analytics_rounded, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _tr(
              shared.LocaleKeys.staffAnalyticsReportsTitle,
              'Staff Analytics & Reports',
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          tooltip: _tr(
            shared.LocaleKeys.reloadReportDataTooltip,
            'Reload Report Data',
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            _refreshAllData();
            shared.SnackBarUtils.showSuccess(
              context,
              message: _tr(
                shared.LocaleKeys.staffReportsReloadedSuccess,
                'Staff reports reloaded successfully!',
              ),
              duration: const Duration(seconds: 2),
            );
          },
        ),
      ],
    );

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) ...[
              titleCluster,
              const SizedBox(height: 12),
              employeeDropdown,
            ] else
              Row(
                children: [
                  Expanded(child: titleCluster),
                  const SizedBox(width: 12),
                  employeeDropdown,
                ],
              ),
            const SizedBox(height: 16),
            Text(
              _tr(
                shared.LocaleKeys.selectReportDurationLabel,
                'Select Report Duration:',
              ),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: ReportDuration.values.map((duration) {
                final isSelected = _selectedDurationNotifier.value == duration;
                return FilterChip(
                  selected: isSelected,
                  label: Text(duration.getLocalizedName(context)),
                  selectedColor: scheme.primary,
                  checkmarkColor: scheme.onPrimary,
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    color: isSelected ? scheme.onPrimary : scheme.onSurface,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  ),
                  onSelected: (bool selected) {
                    if (selected) {
                      HapticFeedback.selectionClick();
                      _selectedDurationNotifier.value = duration;
                      _sliderRangeValuesNotifier.value = const SfRangeValues(
                        0.0,
                        100.0,
                      );
                    }
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncfusionRangeSliderCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final activeRange = _getActiveDateRange();
    final dateFormat = DateFormat.yMMMd();

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.tune_rounded, size: 20, color: scheme.secondary),
                    const SizedBox(width: 6),
                    Text(
                      _tr(
                        shared.LocaleKeys.interactiveTimeWindowTitle,
                        'Interactive Time Window',
                      ),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${dateFormat.format(activeRange.start)} - ${dateFormat.format(activeRange.end)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimaryContainer,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SfRangeSliderTheme(
              data: SfRangeSliderThemeData(
                activeTrackColor: scheme.primary,
                inactiveTrackColor: scheme.primary.withValues(alpha: 0.2),
                thumbColor: scheme.primary,
                overlayColor: scheme.primary.withValues(alpha: 0.12),
                tooltipBackgroundColor: scheme.primary,
                tooltipTextStyle: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onPrimary,
                ),
                activeLabelStyle: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                inactiveLabelStyle: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              child: SfRangeSlider(
                min: 0.0,
                max: 100.0,
                values: _sliderRangeValuesNotifier.value,
                interval: 25.0,
                showTicks: true,
                showLabels: true,
                enableTooltip: true,
                numberFormat: NumberFormat('#'),
                labelFormatterCallback: (_, formattedText) => '$formattedText%',
                tooltipTextFormatterCallback: (actualValue, _) =>
                    '${double.parse(actualValue.toString()).toStringAsFixed(0)}%',
                onChanged: (SfRangeValues newValues) {
                  _sliderRangeValuesNotifier.value = newValues;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiStrip({
    required BuildContext context,
    required ColorScheme scheme,
    required List<EmployeeEntity> employees,
    required List<AttendanceEntity> attendanceList,
    required List<LeaveEntity> leaves,
  }) {
    final countFormat = NumberFormat.decimalPattern();
    final filteredAttendance = _filterAttendance(attendanceList);
    final filteredLeaves = _filterLeaves(leaves);
    final selectedEmpId = _selectedEmployeeIdNotifier.value;
    final scopedEmployees = selectedEmpId == null
        ? employees
        : employees.where((e) => e.id == selectedEmpId).toList();

    final totalPresent = filteredAttendance
        .where(
          (a) => _classifyStatus(a.status) == _StaffAttendanceStatus.present,
        )
        .length;
    final totalHalfDays = filteredAttendance
        .where(
          (a) => _classifyStatus(a.status) == _StaffAttendanceStatus.halfDay,
        )
        .length;
    final totalRecords = filteredAttendance.length;
    final attendanceRate = totalRecords > 0
        ? ((totalPresent + totalHalfDays * 0.5) / totalRecords) * 100
        : 0.0;
    final totalPayroll = scopedEmployees.fold<double>(
      0.0,
      (s, e) => s + (e.salary ?? 0.0),
    );

    return shared.AnalyticsKpiStrip(
      desktopColumns: 5,
      tabletColumns: 3,
      mobileColumns: 2,
      items: [
        shared.AnalyticsKpiItem(
          label: _tr(
            shared.LocaleKeys.totalActiveStaffKpi,
            'Total Active Staff',
          ),
          value: countFormat.format(scopedEmployees.length),
          icon: Icons.people_alt_rounded,
          accentColor: shared.AnalyticsChartPalette.info(context),
        ),
        shared.AnalyticsKpiItem(
          label: _tr(shared.LocaleKeys.attendanceRateKpi, 'Attendance Rate'),
          value: '${attendanceRate.toStringAsFixed(1)}%',
          icon: Icons.fact_check_rounded,
          accentColor: shared.AnalyticsChartPalette.teal(context),
        ),
        shared.AnalyticsKpiItem(
          label: _tr(shared.LocaleKeys.leavesRequestedKpi, 'Leaves Requested'),
          value: countFormat.format(filteredLeaves.length),
          icon: Icons.event_busy_rounded,
          accentColor: shared.AnalyticsChartPalette.warning(context),
        ),
        shared.AnalyticsKpiItem(
          label: _tr(shared.LocaleKeys.presentDaysKpi, 'Present Days'),
          value: countFormat.format(totalPresent),
          icon: Icons.check_circle_rounded,
          accentColor: shared.AnalyticsChartPalette.positive(context),
        ),
        shared.AnalyticsKpiItem(
          label: _tr(
            shared.LocaleKeys.staffReportTotalPayrollKpi,
            'Monthly Base Payroll',
          ),
          value: core.CurrencyFormatter.format(value: totalPayroll),
          icon: Icons.payments_rounded,
          accentColor: scheme.primary,
        ),
      ],
    );
  }

  DateTimeRange _getActiveDateRange() {
    final now = DateTime.now();
    final fullRange = _selectedDurationNotifier.value.getDateRange(now);
    final rangeDays = fullRange.end.difference(fullRange.start).inDays;

    final activeStartDays =
        (rangeDays * (_sliderRangeValuesNotifier.value.start / 100)).round();
    final activeEndDays =
        (rangeDays * (_sliderRangeValuesNotifier.value.end / 100)).round();

    final activeStartDate = DateTime(
      fullRange.start.year,
      fullRange.start.month,
      fullRange.start.day,
    ).add(Duration(days: activeStartDays));

    final activeEndDate = DateTime(
      fullRange.start.year,
      fullRange.start.month,
      fullRange.start.day,
      23,
      59,
      59,
    ).add(Duration(days: activeEndDays));

    return DateTimeRange(start: activeStartDate, end: activeEndDate);
  }

  List<AttendanceEntity> _filterAttendance(List<AttendanceEntity> list) {
    final activeRange = _getActiveDateRange();
    final selectedEmpId = _selectedEmployeeIdNotifier.value;

    return list.where((a) {
      if (a.isDeleted == true) return false;
      if (selectedEmpId != null && a.employeeId != selectedEmpId) {
        return false;
      }
      final date = _parseDateTime(a.date) ?? _parseDateTime(a.createdDate);
      if (date == null) return false;
      return !date.isBefore(activeRange.start) &&
          !date.isAfter(activeRange.end);
    }).toList();
  }

  List<LeaveEntity> _filterLeaves(List<LeaveEntity> list) {
    final activeRange = _getActiveDateRange();
    final selectedEmpId = _selectedEmployeeIdNotifier.value;

    return list.where((l) {
      if (l.isDeleted == true) return false;
      if (selectedEmpId != null && l.employeeId != selectedEmpId) {
        return false;
      }
      final date = _parseDateTime(
        l.startDate ?? l.startDateTime ?? l.appliedDate ?? l.createdDate,
      );
      if (date != null) {
        if (date.isBefore(activeRange.start) || date.isAfter(activeRange.end)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  DateTime? _parseDateTime(String? rawDate) {
    if (rawDate == null || rawDate.trim().isEmpty) return null;
    final trimmed = rawDate.trim();
    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) return parsed;
    for (final pattern in const [
      core.DateUtil.dateFormat9,
      core.DateUtil.dateFormat7,
      core.DateUtil.dateFormat1,
      core.DateUtil.dateFormat2,
    ]) {
      try {
        return DateFormat(pattern).parse(trimmed);
      } catch (_) {}
    }
    return null;
  }

  _StaffAttendanceStatus _classifyStatus(String? rawStatus) {
    final s = (rawStatus ?? '1').trim().toLowerCase();
    if (s == '1' || s == 'present') {
      return _StaffAttendanceStatus.present;
    }
    if (s == '2' ||
        s == 'half' ||
        s == 'half day' ||
        s == 'half_day' ||
        s == 'half-day') {
      return _StaffAttendanceStatus.halfDay;
    }
    if (s == '3' || s == 'absent') {
      return _StaffAttendanceStatus.absent;
    }
    return _StaffAttendanceStatus.leave;
  }

  double? _parseHoursString(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim().toLowerCase();
    if (trimmed.isEmpty ||
        trimmed == 'n/a' ||
        trimmed == 'na' ||
        trimmed == 'null') {
      return null;
    }
    final direct = double.tryParse(trimmed);
    if (direct != null && direct >= 0) {
      return direct.clamp(0.0, 24.0);
    }
    final colon = _colonTimeRegex.firstMatch(trimmed);
    if (colon != null) {
      final h = int.tryParse(colon.group(1) ?? '') ?? 0;
      final m = int.tryParse(colon.group(2) ?? '') ?? 0;
      return (h + m / 60.0).clamp(0.0, 24.0);
    }
    final match = _hoursMinsRegex.firstMatch(trimmed);
    if (match != null && (match.group(1) != null || match.group(2) != null)) {
      final h = double.tryParse(match.group(1) ?? '') ?? 0.0;
      final m = double.tryParse(match.group(2) ?? '') ?? 0.0;
      return (h + m / 60.0).clamp(0.0, 24.0);
    }
    return null;
  }

  DateTime? _parseTimeOfDay(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso;
    for (final format in [
      DateFormat.jm(),
      DateFormat('h:mm a'),
      DateFormat(core.DateUtil.timeFormat2),
      DateFormat('HH:mm'),
      DateFormat('H:mm'),
    ]) {
      try {
        return format.parse(trimmed);
      } catch (_) {}
    }
    return null;
  }

  double? _diffTimeOfDayHours(String? fromRaw, String? toRaw) {
    final start = _parseTimeOfDay(fromRaw);
    final end = _parseTimeOfDay(toRaw);
    if (start == null || end == null) return null;
    var minutes = end.difference(start).inMinutes;
    if (minutes <= 0 && fromRaw?.trim() != toRaw?.trim()) {
      minutes += 1440; // Overnight shift wrap
    }
    if (minutes <= 0) return null;
    return (minutes / 60.0).clamp(0.0, 24.0);
  }

  double _resolveWorkedHours(AttendanceEntity a, double expectedShiftHours) {
    final status = _classifyStatus(a.status);
    if (status == _StaffAttendanceStatus.absent ||
        status == _StaffAttendanceStatus.leave) {
      return 0.0;
    }
    final fromDuration =
        _parseHoursString(a.employeeWorkingDurations) ??
        _parseHoursString(a.workingTimeDurations) ??
        _parseHoursString(a.notes);
    if (fromDuration != null) return fromDuration;

    final diffHours = _diffTimeOfDayHours(a.checkIn, a.checkOut);
    if (diffHours != null) return diffHours;

    if (status == _StaffAttendanceStatus.halfDay) {
      return (expectedShiftHours * 0.5).clamp(0.0, 24.0);
    }
    return expectedShiftHours;
  }

  double _expectedHoursForEmployee(EmployeeEntity? employee) {
    return _parseHoursString(employee?.workingHours) ??
        _diffTimeOfDayHours(
          employee?.startWorkingTime,
          employee?.endWorkingTime,
        ) ??
        8.0;
  }

  List<AttendanceTrendData> _generateAttendanceTrendData(
    List<AttendanceEntity> attendanceList,
    List<LeaveEntity> leaves,
  ) {
    final filtered = _filterAttendance(attendanceList);
    final filteredLeaves = _filterLeaves(leaves);
    if (filtered.isEmpty && filteredLeaves.isEmpty) {
      return const [];
    }

    final Map<DateTime, Map<String, int>> map = {};
    final loggedLeaveKeys = <String>{};

    for (final a in filtered) {
      final parsedDate =
          _parseDateTime(a.date) ?? _parseDateTime(a.createdDate);
      if (parsedDate == null) continue;
      final dayDate = DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
      );

      map.putIfAbsent(
        dayDate,
        () => {'present': 0, 'halfDay': 0, 'absent': 0, 'leave': 0},
      );
      switch (_classifyStatus(a.status)) {
        case _StaffAttendanceStatus.present:
          map[dayDate]!['present'] = (map[dayDate]!['present'] ?? 0) + 1;
        case _StaffAttendanceStatus.halfDay:
          map[dayDate]!['halfDay'] = (map[dayDate]!['halfDay'] ?? 0) + 1;
        case _StaffAttendanceStatus.absent:
          map[dayDate]!['absent'] = (map[dayDate]!['absent'] ?? 0) + 1;
        case _StaffAttendanceStatus.leave:
          map[dayDate]!['leave'] = (map[dayDate]!['leave'] ?? 0) + 1;
          if (a.employeeId != null) {
            loggedLeaveKeys.add(
              '${a.employeeId}-${core.DateUtil.formatDateLabel(dayDate)}',
            );
          }
      }
    }

    for (final l in filteredLeaves) {
      final statusLower = (l.status ?? '').trim().toLowerCase();
      if (statusLower == 'rejected' || statusLower == '3') continue;
      final parsed = _parseDateTime(
        l.startDate ?? l.startDateTime ?? l.appliedDate ?? l.createdDate,
      );
      if (parsed == null) continue;
      final dayDate = DateTime(parsed.year, parsed.month, parsed.day);
      final key = l.employeeId != null
          ? '${l.employeeId}-${core.DateUtil.formatDateLabel(dayDate)}'
          : null;
      if (key != null && !loggedLeaveKeys.add(key)) continue;

      map.putIfAbsent(
        dayDate,
        () => {'present': 0, 'halfDay': 0, 'absent': 0, 'leave': 0},
      );
      map[dayDate]!['leave'] = (map[dayDate]!['leave'] ?? 0) + 1;
    }

    final sortedEntries = map.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final dateFormat = DateFormat.MMMd();
    return sortedEntries
        .map(
          (e) => AttendanceTrendData(
            date: e.key,
            periodLabel: dateFormat.format(e.key),
            present: e.value['present']!,
            halfDay: e.value['halfDay'] ?? 0,
            absent: e.value['absent']!,
            leave: e.value['leave']!,
          ),
        )
        .toList();
  }

  List<WorkingHoursData> _generateWorkingHoursData(
    List<AttendanceEntity> attendanceList,
    List<EmployeeEntity> employees,
  ) {
    final filtered = _filterAttendance(attendanceList);
    if (filtered.isEmpty) {
      return const [];
    }

    final employeeById = <int, EmployeeEntity>{
      for (final e in employees)
        if (e.id != null) e.id!: e,
    };

    final workedMap = <DateTime, double>{};
    final targetMap = <DateTime, double>{};
    final seenStaffPerDay = <DateTime, Set<int>>{};

    for (final a in filtered) {
      final parsedDate =
          _parseDateTime(a.date) ?? _parseDateTime(a.createdDate);
      if (parsedDate == null) continue;
      final dayDate = DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
      );

      final emp = a.employeeId != null ? employeeById[a.employeeId!] : null;
      final expectedShift = _expectedHoursForEmployee(emp);
      final worked = _resolveWorkedHours(a, expectedShift);

      workedMap[dayDate] = (workedMap[dayDate] ?? 0.0) + worked;
      final staffKey = a.employeeId ?? a.id ?? identityHashCode(a);
      final seen = seenStaffPerDay.putIfAbsent(dayDate, () => <int>{});
      if (seen.add(staffKey)) {
        targetMap[dayDate] = (targetMap[dayDate] ?? 0.0) + expectedShift;
      }
    }

    final sortedEntries = workedMap.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final dateFormat = DateFormat.MMMd();
    return sortedEntries
        .map(
          (e) => WorkingHoursData(
            date: e.key,
            periodLabel: dateFormat.format(e.key),
            workedHours: double.parse(e.value.toStringAsFixed(2)),
            targetHours: double.parse(
              (targetMap[e.key] ?? 8.0).toStringAsFixed(2),
            ),
          ),
        )
        .toList();
  }

  List<LeaveDistributionData> _generateLeaveDistributionData(
    List<LeaveEntity> leaves,
  ) {
    final filtered = _filterLeaves(leaves);
    if (filtered.isEmpty) {
      return const [];
    }

    final counts = <String, int>{};
    final fallbackType = _tr(shared.LocaleKeys.casualLeave, 'Casual Leave');
    for (final l in filtered) {
      final type = l.leaveType?.trim().isNotEmpty == true
          ? l.leaveType!.trim()
          : fallbackType;
      counts[type] = (counts[type] ?? 0) + 1;
    }
    return counts.entries
        .map((e) => LeaveDistributionData(leaveType: e.key, count: e.value))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));
  }

  List<EmployeePerformanceData> _generateEmployeePerformanceData(
    List<EmployeeEntity> employees,
    List<AttendanceEntity> attendanceList,
  ) {
    if (employees.isEmpty) {
      return const [];
    }

    final filteredAttendance = _filterAttendance(attendanceList);
    final selectedEmpId = _selectedEmployeeIdNotifier.value;
    final scopedEmployees = selectedEmpId == null
        ? employees
        : employees.where((e) => e.id == selectedEmpId).toList();

    return scopedEmployees.map((e) {
      final name = e.name?.trim().isNotEmpty == true
          ? e.name!.trim()
          : _tr(
              shared.LocaleKeys.staffIdFallback,
              'Staff #${e.id}',
              params: {'id': '${e.id}'},
            );
      final empAttendance = filteredAttendance.where(
        (a) => a.employeeId == e.id,
      );
      int present = 0;
      int halfDays = 0;
      int absent = 0;
      int leave = 0;
      for (final a in empAttendance) {
        switch (_classifyStatus(a.status)) {
          case _StaffAttendanceStatus.present:
            present++;
          case _StaffAttendanceStatus.halfDay:
            halfDays++;
          case _StaffAttendanceStatus.absent:
            absent++;
          case _StaffAttendanceStatus.leave:
            leave++;
        }
      }
      final total = empAttendance.length;
      final rate = total > 0 ? ((present + halfDays * 0.5) / total) * 100 : 0.0;
      return EmployeePerformanceData(
        employeeName: name,
        attendanceRate: rate,
        presentDays: present,
        halfDays: halfDays,
        absentDays: absent,
        leaveDays: leave,
      );
    }).toList();
  }

  List<StaffPayrollRoleData> _generatePayrollRoleData(
    List<EmployeeEntity> employees,
  ) {
    if (employees.isEmpty) return const [];
    final selectedEmpId = _selectedEmployeeIdNotifier.value;
    final scoped = selectedEmpId == null
        ? employees
        : employees.where((e) => e.id == selectedEmpId).toList();
    if (scoped.isEmpty) return const [];

    final fallbackRole =
        context.tr(
          shared.LocaleKeys.reportPageChartOthers,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        'Others';

    final roleCount = <String, int>{};
    final rolePayroll = <String, double>{};
    for (final e in scoped) {
      final role = e.position?.trim().isNotEmpty == true
          ? e.position!.trim()
          : fallbackRole;
      roleCount[role] = (roleCount[role] ?? 0) + 1;
      rolePayroll[role] = (rolePayroll[role] ?? 0.0) + (e.salary ?? 0.0);
    }

    return roleCount.entries
        .map(
          (e) => StaffPayrollRoleData(
            role: e.key,
            staffCount: e.value,
            totalPayroll: rolePayroll[e.key] ?? 0.0,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalPayroll.compareTo(a.totalPayroll));
  }
}
