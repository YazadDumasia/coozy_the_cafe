import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../entities/walk_in_waitlist_models.dart';

abstract class WalkInWaitlistRepository {
  Stream<List<WaitlistEntryEntity>> watchWaitlistEntries();

  Future<Either<Failure, List<WaitlistEntryEntity>>> getWaitlistEntries();

  Future<Either<Failure, int>> addGuest({
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  });

  Future<Either<Failure, bool>> updateGuest({
    required int id,
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  });

  Future<Either<Failure, bool>> markSeated({
    required int entryId,
    required int tableId,
    required String tableName,
  });

  Future<Either<Failure, bool>> updateStatus({
    required int entryId,
    required WaitlistEntryStatus status,
  });

  Future<Either<Failure, int>> clearPastEntries();
}
