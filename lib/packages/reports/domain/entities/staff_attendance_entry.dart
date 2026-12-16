import 'package:equatable/equatable.dart';

class StaffAttendanceEntry extends Equatable {
  const StaffAttendanceEntry({
    required this.employeeId,
    required this.employeeName,
    required this.position,
    required this.monthlySalary,
    required this.presentDays,
    required this.halfDays,
    required this.absentDays,
    required this.totalRecords,
  });

  factory StaffAttendanceEntry.fromMap(Map<String, dynamic> map) {
    return StaffAttendanceEntry(
      employeeId: (map['employeeId'] as num?)?.toInt() ?? 0,
      employeeName: (map['employeeName'] as String?) ?? 'Staff',
      position: (map['position'] as String?) ?? 'Staff',
      monthlySalary: (map['monthlySalary'] as num?)?.toDouble() ?? 0.0,
      presentDays: (map['presentDays'] as num?)?.toInt() ?? 0,
      halfDays: (map['halfDays'] as num?)?.toInt() ?? 0,
      absentDays: (map['absentDays'] as num?)?.toInt() ?? 0,
      totalRecords: (map['totalRecords'] as num?)?.toInt() ?? 0,
    );
  }

  final int employeeId;
  final String employeeName;
  final String position;
  final double monthlySalary;
  final int presentDays;
  final int halfDays;
  final int absentDays;
  final int totalRecords;

  double get attendanceRatePct {
    if (totalRecords <= 0) return 0.0;
    return ((presentDays + (halfDays * 0.5)) / totalRecords) * 100;
  }

  @override
  List<Object?> get props => [
    employeeId,
    employeeName,
    position,
    monthlySalary,
    presentDays,
    halfDays,
    absentDays,
    totalRecords,
  ];
}
