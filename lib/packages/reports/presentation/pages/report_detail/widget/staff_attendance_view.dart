import 'package:flutter/material.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/entities/staff_attendance_entry.dart';
import 'report_empty_view.dart';

class StaffAttendanceView extends StatelessWidget {
  const StaffAttendanceView({super.key, required this.entries});

  final List<StaffAttendanceEntry> entries;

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
    final totalPayroll = entries.fold<double>(
      0.0,
      (s, e) => s + e.monthlySalary,
    );

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemCount: entries.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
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
                            'count': '${entries.length}',
                            'amount': totalPayroll.toStringAsFixed(2),
                          },
                        ) ??
                        '${entries.length} active staff · Monthly Base Payroll: ₹${totalPayroll.toStringAsFixed(2)}',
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
            ? Colors.green
            : (rate >= 60 ? Colors.orange : colorScheme.error);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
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
                          maxLines: 1,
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
                            shared.LocaleKeys.reportPageAttendanceRateBadge,
                            track: shared.TrackConstants.reportPageTrack,
                            params: {'rate': rate.toStringAsFixed(0)},
                          ) ??
                          '${rate.toStringAsFixed(0)}% Attendance',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: rateColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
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
                          params: {'count': '${entry.presentDays}'},
                        ) ??
                        'Present: ${entry.presentDays}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageAttendanceHalfDay,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {'count': '${entry.halfDays}'},
                        ) ??
                        'Half Day: ${entry.halfDays}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.orange,
                    ),
                  ),
                  Text(
                    context.tr(
                          shared.LocaleKeys.reportPageAttendanceAbsent,
                          track: shared.TrackConstants.reportPageTrack,
                          params: {'count': '${entry.absentDays}'},
                        ) ??
                        'Absent: ${entry.absentDays}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: entry.absentDays > 0 ? colorScheme.error : null,
                    ),
                  ),
                  if (entry.monthlySalary > 0)
                    Text(
                      context.tr(
                            shared.LocaleKeys.reportPageAttendanceBaseSalary,
                            track: shared.TrackConstants.reportPageTrack,
                            params: {
                              'amount': entry.monthlySalary.toStringAsFixed(2),
                            },
                          ) ??
                          'Base Salary: ₹${entry.monthlySalary.toStringAsFixed(2)}',
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
