import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/report_drill_down.dart';
import '../../../domain/usecases/reports_usecases.dart';

part 'report_drill_down_state.dart';

class ReportDrillDownCubit extends Cubit<ReportDrillDownState> {
  ReportDrillDownCubit({required this.getReportDrillDownUseCase})
    : super(const ReportDrillDownInitial());

  final GetReportDrillDownUseCase getReportDrillDownUseCase;

  static const int _maxHistoryDepth = 15;

  final List<ReportDrillDownQuery> _history = [];
  int _requestToken = 0;

  bool get canGoBack => _history.length > 1;
  ReportDrillDownQuery? get currentQuery =>
      _history.isNotEmpty ? _history.last : null;

  Future<void> load(
    ReportDrillDownQuery query, {
    bool pushToHistory = true,
  }) async {
    if (isClosed) return;
    if (pushToHistory) {
      if (_history.isEmpty || _history.last != query) {
        if (_history.length >= _maxHistoryDepth) {
          _history.removeAt(0);
        }
        _history.add(query);
      }
    }

    final token = ++_requestToken;
    emit(ReportDrillDownLoading(query: query));

    final result = await getReportDrillDownUseCase(query);
    if (isClosed || token != _requestToken) return;

    result.fold(
      (failure) =>
          emit(ReportDrillDownError(query: query, message: failure.message)),
      (data) => emit(ReportDrillDownLoaded(query: query, result: data)),
    );
  }

  Future<void> goBack() async {
    if (_history.length <= 1) return;
    _history.removeLast();
    await load(_history.last, pushToHistory: false);
  }

  Future<void> retry() async {
    final query = currentQuery;
    if (query != null) {
      await load(query, pushToHistory: false);
    }
  }

  @override
  Future<void> close() {
    _history.clear();
    return super.close();
  }
}
