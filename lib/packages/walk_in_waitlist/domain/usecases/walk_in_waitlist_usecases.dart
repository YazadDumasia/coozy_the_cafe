import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../entities/walk_in_waitlist_models.dart';
import '../repositories/walk_in_waitlist_repository.dart';

class WatchWaitlistEntriesUseCase {
  final WalkInWaitlistRepository repository;

  const WatchWaitlistEntriesUseCase(this.repository);

  Stream<List<WaitlistEntryEntity>> call() {
    return repository.watchWaitlistEntries();
  }
}

class GetWaitlistEntriesUseCase {
  final WalkInWaitlistRepository repository;

  const GetWaitlistEntriesUseCase(this.repository);

  Future<Either<Failure, List<WaitlistEntryEntity>>> call() {
    return repository.getWaitlistEntries();
  }
}

class AddWaitlistGuestUseCase {
  final WalkInWaitlistRepository repository;

  const AddWaitlistGuestUseCase(this.repository);

  Future<Either<Failure, int>> call({
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  }) {
    return repository.addGuest(
      guestName: guestName,
      partySize: partySize,
      phoneNumber: phoneNumber,
      seatingPreference: seatingPreference,
      notes: notes,
    );
  }
}

class UpdateWaitlistGuestUseCase {
  final WalkInWaitlistRepository repository;

  const UpdateWaitlistGuestUseCase(this.repository);

  Future<Either<Failure, bool>> call({
    required int id,
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  }) {
    return repository.updateGuest(
      id: id,
      guestName: guestName,
      partySize: partySize,
      phoneNumber: phoneNumber,
      seatingPreference: seatingPreference,
      notes: notes,
    );
  }
}

class SeatWaitlistGuestUseCase {
  final WalkInWaitlistRepository repository;

  const SeatWaitlistGuestUseCase(this.repository);

  Future<Either<Failure, bool>> call({
    required int entryId,
    required int tableId,
    required String tableName,
  }) {
    return repository.markSeated(
      entryId: entryId,
      tableId: tableId,
      tableName: tableName,
    );
  }
}

class UpdateWaitlistStatusUseCase {
  final WalkInWaitlistRepository repository;

  const UpdateWaitlistStatusUseCase(this.repository);

  Future<Either<Failure, bool>> call({
    required int entryId,
    required WaitlistEntryStatus status,
  }) {
    return repository.updateStatus(entryId: entryId, status: status);
  }
}

class ClearPastWaitlistEntriesUseCase {
  final WalkInWaitlistRepository repository;

  const ClearPastWaitlistEntriesUseCase(this.repository);

  Future<Either<Failure, int>> call() {
    return repository.clearPastEntries();
  }
}
