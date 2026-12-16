import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/staff_attendance_entry.dart';
import '../../../utils/report_theme_colors.dart';
import 'report_empty_view.dart';

class StaffAttendanceView extends StatelessWidget {
  const StaffAttendanceView({
    super.key,
    required this.entries,
    this.onStaffTap,
  });

  final List<StaffAttendanceEntry> entries;
  final ValueChanged<StaffAttendanceEntry>? onStaffTap;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return ReportEmptyView(
        icon: Icons.badge_rounded,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyStaffTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Staff Records',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyStaffSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No staff or attendance records found for this period.',
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 24 ? bottomInset : 24.0;
    final scrollController = PrimaryScrollController.maybeOf(context);
    final countFormat = NumberFormat.decimalPattern();
    final totalPayroll = entries.fold<double>(
      0.0,
      (s, e) => s + e.monthlySalary,
    );
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);

    return Scrollbar(
      controller: scrollController,
      child: ListView.builder(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: true,
        itemCount: entries.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            final payrollFormatted = core.CurrencyFormatter.format(
              value: totalPayroll,
            );
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.badge_rounded, color: colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.tr(
                            shared
                                .LocaleKeys
                                .reportPageAttendanceStaffPayrollSummary,
                            track: shared.TrackConstants.reportPageTrack,
                            params: {
                              'count': countFormat.format(entries.length),
                              'amount': payrollFormatted,
                            },
                          ) ??
                          '${countFormat.format(entries.length)} active staff · Monthly Base Payroll: $payrollFormatted',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          final entry = entries[index - 1];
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
              onTap: onStaffTap != null ? () => onStaffTap!(entry) : null,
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
                        if (onStaffTap != null) ...[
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
        },
      ),
    );
  }
}
