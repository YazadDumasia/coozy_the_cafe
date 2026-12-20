import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';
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
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final trimmedName = guestName.trim();
    final trimmedPhone = phoneNumber?.trim();
    final trimmedNotes = notes?.trim();

    final id = await database.walkInWaitlistDao.insertEntry(
      WalkInWaitlistTableCompanion.insert(
        guestName: trimmedName,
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
    if (id > 0) {
      final created = await database.walkInWaitlistDao.getEntryById(id);
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.walkInWaitlist.key,
        operation: SyncOperationType.create,
        recordHashId: created?.hashId,
        payload: {
          'id': id,
          'hashId': created?.hashId,
          'guestName': trimmedName,
          'partySize': partySize,
          'phoneNumber': trimmedPhone,
          'seatingPreference': seatingPreference.dbValue,
          'notes': trimmedNotes,
          'status': WaitlistEntryStatus.waiting.dbValue,
          'joinedAt': nowIso,
        },
      );
    }
    return id;
  }

  @override
  Future<bool> updateGuest({
    required int id,
    required String guestName,
    required int partySize,
    String? phoneNumber,
    SeatingPreference seatingPreference = SeatingPreference.any,
    String? notes,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final trimmedName = guestName.trim();
    final trimmedPhone = phoneNumber?.trim();
    final trimmedNotes = notes?.trim();

    final updated = await database.walkInWaitlistDao.updateEntry(
      id,
      WalkInWaitlistTableCompanion(
        guestName: Value(trimmedName),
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
    if (updated) {
      final record = await database.walkInWaitlistDao.getEntryById(id);
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.walkInWaitlist.key,
        operation: SyncOperationType.update,
        recordHashId: record?.hashId,
        payload: {
          'id': id,
          'hashId': record?.hashId,
          'guestName': trimmedName,
          'partySize': partySize,
          'phoneNumber': trimmedPhone,
          'seatingPreference': seatingPreference.dbValue,
          'notes': trimmedNotes,
          'modificationDate': nowIso,
        },
      );
    }
    return updated;
  }

  @override
  Future<bool> markSeated({
    required int entryId,
    required int tableId,
    required String tableName,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final existing = await database.walkInWaitlistDao.getEntryById(entryId);
    final seatedAtIso =
        (existing?.status == WaitlistEntryStatus.seated.dbValue &&
            existing?.seatedAt != null)
        ? existing!.seatedAt!
        : nowIso;
    final updated = await database.walkInWaitlistDao.updateEntry(
      entryId,
      WalkInWaitlistTableCompanion(
        status: Value(WaitlistEntryStatus.seated.dbValue),
        assignedTableId: Value(tableId),
        assignedTableName: Value(tableName),
        seatedAt: Value(seatedAtIso),
        modificationDate: Value(nowIso),
        isDirty: const Value(true),
      ),
    );
    if (updated) {
      final record = await database.walkInWaitlistDao.getEntryById(entryId);
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.walkInWaitlist.key,
        operation: SyncOperationType.update,
        recordHashId: record?.hashId,
        payload: {
          'id': entryId,
          'hashId': record?.hashId,
          'status': WaitlistEntryStatus.seated.dbValue,
          'assignedTableId': tableId,
          'assignedTableName': tableName,
          'seatedAt': seatedAtIso,
          'modificationDate': nowIso,
        },
      );
    }
    return updated;
  }

  @override
  Future<bool> updateStatus({
    required int entryId,
    required WaitlistEntryStatus status,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final clearTableAssignment = status == WaitlistEntryStatus.waiting;
    final updated = await database.walkInWaitlistDao.updateEntry(
      entryId,
      WalkInWaitlistTableCompanion(
        status: Value(status.dbValue),
        assignedTableId: clearTableAssignment
            ? const Value(null)
            : const Value.absent(),
        assignedTableName: clearTableAssignment
            ? const Value(null)
            : const Value.absent(),
        seatedAt: clearTableAssignment
            ? const Value(null)
            : const Value.absent(),
        modificationDate: Value(nowIso),
        isDirty: const Value(true),
      ),
    );
    if (updated) {
      final record = await database.walkInWaitlistDao.getEntryById(entryId);
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.walkInWaitlist.key,
        operation: SyncOperationType.update,
        recordHashId: record?.hashId,
        payload: {
          'id': entryId,
          'hashId': record?.hashId,
          'status': status.dbValue,
          if (clearTableAssignment) ...{
            'assignedTableId': null,
            'assignedTableName': null,
            'seatedAt': null,
          },
          'modificationDate': nowIso,
        },
      );
    }
    return updated;
  }

  @override
  Future<int> clearPastEntries() async {
    final deletedCount = await database.walkInWaitlistDao
        .clearNonWaitingEntries();
    if (deletedCount > 0) {
      SyncDispatcher.dispatch(
        entityType: SyncEntityType.walkInWaitlist.key,
        operation: SyncOperationType.delete,
        payload: {'clearedNonWaiting': true, 'count': deletedCount},
      );
    }
    return deletedCount;
  }
}
