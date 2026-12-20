import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'walk_in_waitlist_dao.g.dart';

@DriftAccessor(tables: [WalkInWaitlistTable, TableInfoTable])
class WalkInWaitlistDao extends DatabaseAccessor<CoozyDatabase>
    with _$WalkInWaitlistDaoMixin {
  WalkInWaitlistDao(super.db);

  Stream<List<WalkInWaitlistEntryData>> watchAllEntries() {
    final query = select(walkInWaitlistTable)
      ..orderBy([
        (t) => OrderingTerm(expression: t.joinedAt, mode: OrderingMode.asc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
      ]);
    return query.watch();
  }

  Future<List<WalkInWaitlistEntryData>> getAllEntries() {
    final query = select(walkInWaitlistTable)
      ..orderBy([
        (t) => OrderingTerm(expression: t.joinedAt, mode: OrderingMode.asc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.asc),
      ]);
    return query.get();
  }

  Future<int> insertEntry(WalkInWaitlistTableCompanion companion) {
    return into(walkInWaitlistTable).insert(companion);
  }

  Future<bool> updateEntry(
    int id,
    WalkInWaitlistTableCompanion companion,
  ) async {
    final updated = await (update(
      walkInWaitlistTable,
    )..where((t) => t.id.equals(id))).write(companion);
    return updated > 0;
  }

  Future<bool> deleteEntry(int id) async {
    final deleted = await (delete(
      walkInWaitlistTable,
    )..where((t) => t.id.equals(id))).go();
    return deleted > 0;
  }

  Future<int> clearNonWaitingEntries() {
    return (delete(
          walkInWaitlistTable,
        )..where((t) => t.status.isIn(['waiting', 'notified', 'seated']).not()))
        .go();
  }

  Future<WalkInWaitlistEntryData?> getEntryById(int id) {
    return (select(
      walkInWaitlistTable,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }
}
