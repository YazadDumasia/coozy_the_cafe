part of 'sync_bloc.dart';

sealed class SyncEvent extends Equatable {
  const SyncEvent();

  @override
  List<Object?> get props => [];
}

class SyncStartedEvent extends SyncEvent {
  const SyncStartedEvent();
}

class SyncStatusUpdatedEvent extends SyncEvent {
  final SyncStatus status;
  const SyncStatusUpdatedEvent(this.status);

  @override
  List<Object?> get props => [status];
}

class TriggerFullSyncEvent extends SyncEvent {
  const TriggerFullSyncEvent();
}

class TriggerFlushQueueEvent extends SyncEvent {
  const TriggerFlushQueueEvent();
}

class UpdateSyncTimerIntervalEvent extends SyncEvent {
  final int minutes;
  const UpdateSyncTimerIntervalEvent(this.minutes);

  @override
  List<Object?> get props => [minutes];
}

class LoadSyncConflictsEvent extends SyncEvent {
  const LoadSyncConflictsEvent();
}

class RetrySyncConflictEvent extends SyncEvent {
  final int mutationId;
  const RetrySyncConflictEvent(this.mutationId);

  @override
  List<Object?> get props => [mutationId];
}

class DiscardSyncConflictEvent extends SyncEvent {
  final int mutationId;
  const DiscardSyncConflictEvent(this.mutationId);

  @override
  List<Object?> get props => [mutationId];
}
