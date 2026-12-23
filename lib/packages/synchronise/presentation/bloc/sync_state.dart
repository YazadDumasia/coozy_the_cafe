part of 'sync_bloc.dart';

sealed class SyncState extends Equatable {
  final SyncStatus status;
  final int timerIntervalMinutes;
  final List<SyncMutationDto> conflicts;

  const SyncState({
    this.status = const SyncStatus(),
    this.timerIntervalMinutes = 15,
    this.conflicts = const [],
  });

  @override
  List<Object?> get props => [status, timerIntervalMinutes, conflicts];
}

class SyncInitialState extends SyncState {
  const SyncInitialState() : super();
}

class SyncLoadedState extends SyncState {
  const SyncLoadedState({
    required super.status,
    super.timerIntervalMinutes = 15,
    super.conflicts = const [],
  });

  SyncLoadedState copyWith({
    SyncStatus? status,
    int? timerIntervalMinutes,
    List<SyncMutationDto>? conflicts,
  }) {
    return SyncLoadedState(
      status: status ?? this.status,
      timerIntervalMinutes: timerIntervalMinutes ?? this.timerIntervalMinutes,
      conflicts: conflicts ?? this.conflicts,
    );
  }
}
