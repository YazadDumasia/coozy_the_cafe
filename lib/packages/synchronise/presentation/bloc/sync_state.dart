part of 'sync_bloc.dart';

sealed class SyncState extends Equatable {
  final SyncStatus status;
  final int timerIntervalMinutes;

  const SyncState({
    this.status = const SyncStatus(),
    this.timerIntervalMinutes = 15,
  });

  @override
  List<Object?> get props => [status, timerIntervalMinutes];
}

class SyncInitialState extends SyncState {
  const SyncInitialState() : super();
}

class SyncLoadedState extends SyncState {
  const SyncLoadedState({
    required super.status,
    super.timerIntervalMinutes = 15,
  });

  SyncLoadedState copyWith({SyncStatus? status, int? timerIntervalMinutes}) {
    return SyncLoadedState(
      status: status ?? this.status,
      timerIntervalMinutes: timerIntervalMinutes ?? this.timerIntervalMinutes,
    );
  }
}
