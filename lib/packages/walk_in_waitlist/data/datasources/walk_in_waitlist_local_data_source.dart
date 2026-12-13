import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:drift/drift.dart';

import '../../domain/entities/walk_in_waitlist_models.dart';

abstract class WalkInWaitlistLocalDataSource {
  Stream<List<WaitlistEntryEntity>> watchWaitlistEntries();

  Future<List<WaitlistEntryEntity>> getWaitlistEntries();

  Future<int> addGuest({
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  });

  Future<bool> updateGuest({
    required int id,
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  });

  Future<bool> markSeated({
    required int entryId,
    required int tableId,
    required String tableName,
  });

  Future<bool> updateStatus({
    required int entryId,
    required WaitlistEntryStatus status,
  });

  Future<int> clearPastEntries();
}

class WalkInWaitlistLocalDataSourceImpl
    implements WalkInWaitlistLocalDataSource {
  final CoozyDatabase database;

  const WalkInWaitlistLocalDataSourceImpl({required this.database});

  WaitlistEntryEntity _mapToEntity(WalkInWaitlistEntryData row) {
    return WaitlistEntryEntity(
      id: row.id,
      hashId: row.hashId,
      guestName: row.guestName,
      partySize: row.partySize,
      phoneNumber: row.phoneNumber,
      seatingPreference: SeatingPreference.fromDb(row.seatingPreference),
      notes: row.notes,
      status: WaitlistEntryStatus.fromDb(row.status),
      assignedTableId: row.assignedTableId,
      assignedTableName: row.assignedTableName,
      joinedAt: DateTime.tryParse(row.joinedAt)?.toLocal() ?? DateTime.now(),
      seatedAt: row.seatedAt != null
          ? DateTime.tryParse(row.seatedAt!)?.toLocal()
          : null,
      modificationDate: row.modificationDate != null
          ? DateTime.tryParse(row.modificationDate!)?.toLocal()
          : null,
    );
  }

  @override
  Stream<List<WaitlistEntryEntity>> watchWaitlistEntries() {
    return database.walkInWaitlistDao.watchAllEntries().map(
      (rows) => rows.map(_mapToEntity).toList(),
    );
  }

  @override
  Future<List<WaitlistEntryEntity>> getWaitlistEntries() async {
    final rows = await database.walkInWaitlistDao.getAllEntries();
    return rows.map(_mapToEntity).toList();
  }

  @override
  Future<int> addGuest({
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  }) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final trimmedPhone = phoneNumber?.trim();
    final trimmedNotes = notes?.trim();

    return database.walkInWaitlistDao.insertEntry(
      WalkInWaitlistTableCompanion.insert(
        guestName: guestName.trim(),
        partySize: Value(partySize),
        phoneNumber: trimmedPhone != null && trimmedPhone.isNotEmpty
            ? Value(trimmedPhone)
            : const Value.absent(),
        seatingPreference: Value(seatingPreference.dbValue),
        notes: trimmedNotes != null && trimmedNotes.isNotEmpty
            ? Value(trimmedNotes)
            : const Value.absent(),
        status: Value(WaitlistEntryStatus.waiting.dbValue),
        joinedAt: Value(nowIso),
        modificationDate: Value(nowIso),
        isDirty: const Value(true),
      ),
    );
  }

  @override
  Future<bool> updateGuest({
    required int id,
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  }) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final trimmedPhone = phoneNumber?.trim();
    final trimmedNotes = notes?.trim();

    return database.walkInWaitlistDao.updateEntry(
      id,
      WalkInWaitlistTableCompanion(
        guestName: Value(guestName.trim()),
        partySize: Value(partySize),
        phoneNumber: Value(
          trimmedPhone != null && trimmedPhone.isNotEmpty ? trimmedPhone : null,
        ),
        seatingPreference: Value(seatingPreference.dbValue),
        notes: Value(
          trimmedNotes != null && trimmedNotes.isNotEmpty ? trimmedNotes : null,
        ),
        modificationDate: Value(nowIso),
        isDirty: const Value(true),
      ),
    );
  }

  @override
  Future<bool> markSeated({
    required int entryId,
    required int tableId,
    required String tableName,
  }) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return database.walkInWaitlistDao.updateEntry(
      entryId,
      WalkInWaitlistTableCompanion(
        status: Value(WaitlistEntryStatus.seated.dbValue),
        assignedTableId: Value(tableId),
        assignedTableName: Value(tableName),
        seatedAt: Value(nowIso),
        modificationDate: Value(nowIso),
        isDirty: const Value(true),
      ),
    );
  }

  @override
  Future<bool> updateStatus({
    required int entryId,
    required WaitlistEntryStatus status,
  }) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    return database.walkInWaitlistDao.updateEntry(
      entryId,
      WalkInWaitlistTableCompanion(
        status: Value(status.dbValue),
        modificationDate: Value(nowIso),
        isDirty: const Value(true),
      ),
    );
  }

  @override
  Future<int> clearPastEntries() {
    return database.walkInWaitlistDao.clearNonWaitingEntries();
  }
}
