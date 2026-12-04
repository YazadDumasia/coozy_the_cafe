import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/sync_status.dart';
import '../../domain/repositories/sync_repository.dart';
import '../../domain/usecases/flush_sync_queue_usecase.dart';
import '../../domain/usecases/get_sync_status_stream_usecase.dart';
import '../../domain/usecases/perform_full_sync_usecase.dart';

part 'sync_event.dart';
part 'sync_state.dart';

class SyncBloc extends Bloc<SyncEvent, SyncState> {
  final PerformFullSyncUseCase performFullSyncUseCase;
  final FlushSyncQueueUseCase flushSyncQueueUseCase;
  final GetSyncStatusStreamUseCase getSyncStatusStreamUseCase;
  final SyncRepository syncRepository;

  StreamSubscription<SyncStatus>? _statusSubscription;
  Timer? _periodicTimer;

  SyncBloc({
    required this.performFullSyncUseCase,
    required this.flushSyncQueueUseCase,
    required this.getSyncStatusStreamUseCase,
    required this.syncRepository,
  }) : super(const SyncInitialState()) {
    on<SyncStartedEvent>(_onSyncStarted);
    on<SyncStatusUpdatedEvent>(_onSyncStatusUpdated);
    on<TriggerFullSyncEvent>(_onTriggerFullSync);
    on<TriggerFlushQueueEvent>(_onTriggerFlushQueue);
    on<UpdateSyncTimerIntervalEvent>(_onUpdateSyncTimerInterval);

    add(const SyncStartedEvent());
  }

  Future<void> _onSyncStarted(
    SyncStartedEvent event,
    Emitter<SyncState> emit,
  ) async {
    final interval = await syncRepository.getSyncIntervalMinutes();
    final initialStatus = await syncRepository.getCurrentStatus();

    emit(
      SyncLoadedState(status: initialStatus, timerIntervalMinutes: interval),
    );

    // Listen to continuous sync repository status
    await _statusSubscription?.cancel();
    _statusSubscription = getSyncStatusStreamUseCase().listen((status) {
      add(SyncStatusUpdatedEvent(status));
    });

    _resetPeriodicTimer(interval);
  }

  void _onSyncStatusUpdated(
    SyncStatusUpdatedEvent event,
    Emitter<SyncState> emit,
  ) {
    if (state is SyncLoadedState) {
      emit((state as SyncLoadedState).copyWith(status: event.status));
    } else {
      emit(SyncLoadedState(status: event.status));
    }
  }

  Future<void> _onTriggerFullSync(
    TriggerFullSyncEvent event,
    Emitter<SyncState> emit,
  ) async {
    await performFullSyncUseCase();
  }

  Future<void> _onTriggerFlushQueue(
    TriggerFlushQueueEvent event,
    Emitter<SyncState> emit,
  ) async {
    await flushSyncQueueUseCase();
  }

  Future<void> _onUpdateSyncTimerInterval(
    UpdateSyncTimerIntervalEvent event,
    Emitter<SyncState> emit,
  ) async {
    await syncRepository.setSyncIntervalMinutes(event.minutes);
    if (state is SyncLoadedState) {
      emit(
        (state as SyncLoadedState).copyWith(
          timerIntervalMinutes: event.minutes,
        ),
      );
    }
    _resetPeriodicTimer(event.minutes);
  }

  void _resetPeriodicTimer(int minutes) {
    _periodicTimer?.cancel();
    if (minutes <= 0) return; // 0 disables periodic auto-sync

    _periodicTimer = Timer.periodic(Duration(minutes: minutes), (_) {
      if (!isClosed && state.status.isOnline && !state.status.isSyncing) {
        add(const TriggerFlushQueueEvent());
      }
    });
  }

  @override
  Future<void> close() {
    _statusSubscription?.cancel();
    _periodicTimer?.cancel();
    return super.close();
  }
}
