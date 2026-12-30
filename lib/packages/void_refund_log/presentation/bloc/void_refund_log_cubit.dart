import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/void_refund_log_models.dart';
import '../../domain/usecases/void_refund_log_usecases.dart';

part 'void_refund_log_state.dart';

class VoidRefundLogCubit extends Cubit<VoidRefundLogState> {
  final WatchVoidRefundLogsUseCase watchLogsUseCase;

  StreamSubscription<List<VoidRefundLogEntity>>? _logsSub;

  VoidRefundLogCubit({required this.watchLogsUseCase})
    : super(const VoidRefundLogInitial());

  void startWatching() {
    if (_logsSub == null) {
      emit(const VoidRefundLogLoading());
    }

    _logsSub?.cancel();
    _logsSub = watchLogsUseCase().listen(
      (logs) {
        final current = state;
        if (current is VoidRefundLogLoaded) {
          emit(current.copyWith(allLogs: logs));
        } else {
          emit(VoidRefundLogLoaded(allLogs: logs));
        }
      },
      onError: (Object err) {
        emit(VoidRefundLogError(err.toString()));
      },
    );
  }

  void setEventTypeFilter(VoidRefundEventType type) {
    final current = state;
    if (current is! VoidRefundLogLoaded) return;
    emit(current.copyWith(selectedType: type));
  }

  void setSearchQuery(String query) {
    final current = state;
    if (current is! VoidRefundLogLoaded) return;
    emit(current.copyWith(searchQuery: query));
  }

  void setDateRange(DateTimeRange? range) {
    final current = state;
    if (current is! VoidRefundLogLoaded) return;
    emit(current.copyWith(dateRange: range, clearDateRange: range == null));
  }

  void clearFilters() {
    final current = state;
    if (current is! VoidRefundLogLoaded) return;
    emit(
      current.copyWith(
        selectedType: VoidRefundEventType.all,
        searchQuery: '',
        clearDateRange: true,
      ),
    );
  }

  @override
  Future<void> close() {
    _logsSub?.cancel();
    return super.close();
  }
}
