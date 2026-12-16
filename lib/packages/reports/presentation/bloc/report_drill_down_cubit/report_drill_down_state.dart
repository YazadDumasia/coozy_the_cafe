part of 'report_drill_down_cubit.dart';

sealed class ReportDrillDownState extends Equatable {
  const ReportDrillDownState();

  @override
  List<Object?> get props => const [];
}

final class ReportDrillDownInitial extends ReportDrillDownState {
  const ReportDrillDownInitial();
}

final class ReportDrillDownLoading extends ReportDrillDownState {
  const ReportDrillDownLoading({required this.query});

  final ReportDrillDownQuery query;

  @override
  List<Object?> get props => [query];
}

final class ReportDrillDownLoaded extends ReportDrillDownState {
  const ReportDrillDownLoaded({required this.query, required this.result});

  final ReportDrillDownQuery query;
  final ReportDrillDownResult result;

  @override
  List<Object?> get props => [query, result];
}

final class ReportDrillDownError extends ReportDrillDownState {
  const ReportDrillDownError({required this.query, required this.message});

  final ReportDrillDownQuery query;
  final String message;

  @override
  List<Object?> get props => [query, message];
}
