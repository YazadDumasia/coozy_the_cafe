import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../../domain/entities/walk_in_waitlist_models.dart';
import '../../domain/repositories/walk_in_waitlist_repository.dart';
import '../datasources/walk_in_waitlist_local_data_source.dart';

class WalkInWaitlistRepositoryImpl implements WalkInWaitlistRepository {
  final WalkInWaitlistLocalDataSource localDataSource;

  const WalkInWaitlistRepositoryImpl({required this.localDataSource});

  @override
  Stream<List<WaitlistEntryEntity>> watchWaitlistEntries() {
    return localDataSource.watchWaitlistEntries();
  }

  @override
  Future<Either<Failure, List<WaitlistEntryEntity>>>
  getWaitlistEntries() async {
    try {
      final result = await localDataSource.getWaitlistEntries();
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> addGuest({
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  }) async {
    try {
      final result = await localDataSource.addGuest(
        guestName: guestName,
        partySize: partySize,
        phoneNumber: phoneNumber,
        seatingPreference: seatingPreference,
        notes: notes,
      );
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> updateGuest({
    required int id,
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  }) async {
    try {
      final result = await localDataSource.updateGuest(
        id: id,
        guestName: guestName,
        partySize: partySize,
        phoneNumber: phoneNumber,
        seatingPreference: seatingPreference,
        notes: notes,
      );
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> markSeated({
    required int entryId,
    required int tableId,
    required String tableName,
  }) async {
    try {
      final result = await localDataSource.markSeated(
        entryId: entryId,
        tableId: tableId,
        tableName: tableName,
      );
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> updateStatus({
    required int entryId,
    required WaitlistEntryStatus status,
  }) async {
    try {
      final result = await localDataSource.updateStatus(
        entryId: entryId,
        status: status,
      );
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> clearPastEntries() async {
    try {
      final result = await localDataSource.clearPastEntries();
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }
}
