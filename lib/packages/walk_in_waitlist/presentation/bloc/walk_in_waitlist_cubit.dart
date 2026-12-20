import 'dart:async';

import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/table_management/domain/entities/table_entity.dart';
import 'package:coozy_the_cafe/packages/table_management/domain/usecases/watch_tables_use_case.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/walk_in_waitlist_models.dart';
import '../../domain/usecases/walk_in_waitlist_usecases.dart';

part 'walk_in_waitlist_state.dart';

class WalkInWaitlistCubit extends Cubit<WalkInWaitlistState> {
  final WatchWaitlistEntriesUseCase watchWaitlistEntriesUseCase;
  final WatchTablesUseCase watchTablesUseCase;
  final AddWaitlistGuestUseCase addWaitlistGuestUseCase;
  final UpdateWaitlistGuestUseCase updateWaitlistGuestUseCase;
  final SeatWaitlistGuestUseCase seatWaitlistGuestUseCase;
  final UpdateWaitlistStatusUseCase updateWaitlistStatusUseCase;
  final ClearPastWaitlistEntriesUseCase clearPastWaitlistEntriesUseCase;

  StreamSubscription<List<WaitlistEntryEntity>>? _entriesSub;
  StreamSubscription<List<TableEntity>>? _tablesSub;
  late final ValueListenable<bool> _navigateToMenuListenable;

  List<WaitlistEntryEntity> _latestEntries = const [];
  List<TableEntity> _latestTables = const [];
  bool _entriesReady = false;

  WalkInWaitlistCubit({
    required this.watchWaitlistEntriesUseCase,
    required this.watchTablesUseCase,
    required this.addWaitlistGuestUseCase,
    required this.updateWaitlistGuestUseCase,
    required this.seatWaitlistGuestUseCase,
    required this.updateWaitlistStatusUseCase,
    required this.clearPastWaitlistEntriesUseCase,
  }) : super(const WalkInWaitlistInitial()) {
    _navigateToMenuListenable = shared.LocalManager.instance.listenableBool(
      key: shared.PreferencesKeys.navigateToMenuOnWaitlistSeat,
      defaultValue: true,
    );
    _navigateToMenuListenable.addListener(_onNavigateToMenuPrefChanged);
  }

  void _onNavigateToMenuPrefChanged() {
    final current = state;
    if (current is WalkInWaitlistLoaded &&
        current.navigateToMenuOnSeat != _navigateToMenuListenable.value) {
      emit(
        current.copyWith(
          navigateToMenuOnSeat: _navigateToMenuListenable.value,
          clearSnack: true,
        ),
      );
    }
  }

  void startWatching() {
    if (_entriesSub == null) {
      emit(const WalkInWaitlistLoading());
    }

    _entriesSub?.cancel();
    _tablesSub?.cancel();

    _entriesSub = watchWaitlistEntriesUseCase().listen(
      (entries) {
        _latestEntries = entries;
        _entriesReady = true;
        _emitSyncedState();
      },
      onError: (Object err) {
        emit(WalkInWaitlistError(err.toString()));
      },
    );

    _tablesSub = watchTablesUseCase().listen((tables) {
      _latestTables = tables;
      if (_entriesReady) {
        _emitSyncedState();
      }
    }, onError: (_) {});
  }

  void _emitSyncedState({String? snackMessage, bool isErrorSnack = false}) {
    final current = state;
    final navigateToMenu = _navigateToMenuListenable.value;
    if (current is WalkInWaitlistLoaded) {
      emit(
        current.copyWith(
          allEntries: _latestEntries,
          tables: _latestTables,
          isSubmitting: false,
          navigateToMenuOnSeat: navigateToMenu,
          snackMessage: snackMessage,
          isErrorSnack: isErrorSnack,
          clearSnack: snackMessage == null,
        ),
      );
    } else {
      emit(
        WalkInWaitlistLoaded(
          allEntries: _latestEntries,
          tables: _latestTables,
          navigateToMenuOnSeat: navigateToMenu,
          snackMessage: snackMessage,
          isErrorSnack: isErrorSnack,
        ),
      );
    }
  }

  Future<void> setNavigateToMenuOnSeat(bool enabled) async {
    await shared.LocalManager.instance.setBoolValue(
      key: shared.PreferencesKeys.navigateToMenuOnWaitlistSeat,
      value: enabled,
    );
    final current = state;
    if (current is WalkInWaitlistLoaded &&
        current.navigateToMenuOnSeat != enabled) {
      emit(current.copyWith(navigateToMenuOnSeat: enabled, clearSnack: true));
    }
  }

  void setStatusFilter(WaitlistStatusFilter filter) {
    final current = state;
    if (current is! WalkInWaitlistLoaded) return;
    emit(current.copyWith(statusFilter: filter, clearSnack: true));
  }

  void setSearchQuery(String query) {
    final current = state;
    if (current is! WalkInWaitlistLoaded) return;
    emit(current.copyWith(searchQuery: query, clearSnack: true));
  }

  void clearFilters() {
    final current = state;
    if (current is! WalkInWaitlistLoaded) return;
    emit(
      current.copyWith(
        statusFilter: WaitlistStatusFilter.waiting,
        searchQuery: '',
        clearSnack: true,
      ),
    );
  }

  void clearSnack() {
    final current = state;
    if (current is! WalkInWaitlistLoaded) return;
    emit(current.copyWith(clearSnack: true));
  }

  Future<bool> addGuest({
    required String guestName,
    required int partySize,
    String? phoneNumber,
    required SeatingPreference seatingPreference,
    String? notes,
  }) async {
    final current = state;
    if (current is WalkInWaitlistLoaded) {
      emit(current.copyWith(isSubmitting: true, clearSnack: true));
    }

    final result = await addWaitlistGuestUseCase(
      guestName: guestName,
      partySize: partySize,
      phoneNumber: phoneNumber,
      seatingPreference: seatingPreference,
      notes: notes,
    );

    return result.fold(
      (failure) {
        if (state is WalkInWaitlistLoaded) {
          emit(
            (state as WalkInWaitlistLoaded).copyWith(
              isSubmitting: false,
              snackMessage: failure.message,
              isErrorSnack: true,
            ),
          );
        }
        return false;
      },
      (_) {
        if (state is WalkInWaitlistLoaded) {
          emit((state as WalkInWaitlistLoaded).copyWith(isSubmitting: false));
        }
        return true;
      },
    );
  }

  Future<bool> updateGuest({
    required int id,
    required String guestName,
    required int partySize,
    String? phoneNumber,
    required SeatingPreference seatingPreference,
    String? notes,
  }) async {
    final current = state;
    if (current is WalkInWaitlistLoaded) {
      emit(current.copyWith(isSubmitting: true, clearSnack: true));
    }

    final result = await updateWaitlistGuestUseCase(
      id: id,
      guestName: guestName,
      partySize: partySize,
      phoneNumber: phoneNumber,
      seatingPreference: seatingPreference,
      notes: notes,
    );

    return result.fold(
      (failure) {
        if (state is WalkInWaitlistLoaded) {
          emit(
            (state as WalkInWaitlistLoaded).copyWith(
              isSubmitting: false,
              snackMessage: failure.message,
              isErrorSnack: true,
            ),
          );
        }
        return false;
      },
      (_) {
        if (state is WalkInWaitlistLoaded) {
          emit((state as WalkInWaitlistLoaded).copyWith(isSubmitting: false));
        }
        return true;
      },
    );
  }

  Future<bool> seatGuestAtTable({
    required WaitlistEntryEntity entry,
    required TableEntity table,
  }) async {
    final tableId = table.id;
    if (tableId == null) return false;
    final tableLabel =
        (table.tableNumber != null && table.tableNumber!.trim().isNotEmpty)
        ? '${table.name} (${table.tableNumber})'
        : table.name;

    final current = state;
    if (current is WalkInWaitlistLoaded) {
      emit(current.copyWith(isSubmitting: true, clearSnack: true));
    }

    final result = await seatWaitlistGuestUseCase(
      entryId: entry.id,
      tableId: tableId,
      tableName: tableLabel,
    );

    return result.fold(
      (failure) {
        if (state is WalkInWaitlistLoaded) {
          emit(
            (state as WalkInWaitlistLoaded).copyWith(
              isSubmitting: false,
              snackMessage: failure.message,
              isErrorSnack: true,
            ),
          );
        }
        return false;
      },
      (_) {
        if (state is WalkInWaitlistLoaded) {
          emit((state as WalkInWaitlistLoaded).copyWith(isSubmitting: false));
        }
        return true;
      },
    );
  }

  Future<bool> markStatus({
    required int entryId,
    required WaitlistEntryStatus status,
  }) async {
    final result = await updateWaitlistStatusUseCase(
      entryId: entryId,
      status: status,
    );
    return result.fold((failure) {
      if (state is WalkInWaitlistLoaded) {
        emit(
          (state as WalkInWaitlistLoaded).copyWith(
            snackMessage: failure.message,
            isErrorSnack: true,
          ),
        );
      }
      return false;
    }, (_) => true);
  }

  Future<void> clearPastEntries() async {
    final result = await clearPastWaitlistEntriesUseCase();
    result.fold((failure) {
      if (state is WalkInWaitlistLoaded) {
        emit(
          (state as WalkInWaitlistLoaded).copyWith(
            snackMessage: failure.message,
            isErrorSnack: true,
          ),
        );
      }
    }, (_) {});
  }

  @override
  Future<void> close() {
    _navigateToMenuListenable.removeListener(_onNavigateToMenuPrefChanged);
    _entriesSub?.cancel();
    _tablesSub?.cancel();
    return super.close();
  }
}
