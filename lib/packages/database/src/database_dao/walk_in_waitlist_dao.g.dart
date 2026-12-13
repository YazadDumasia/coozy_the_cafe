// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'walk_in_waitlist_dao.dart';

// ignore_for_file: type=lint
mixin _$WalkInWaitlistDaoMixin on DatabaseAccessor<CoozyDatabase> {
  $TableInfoTableTable get tableInfoTable => attachedDatabase.tableInfoTable;
  $WalkInWaitlistTableTable get walkInWaitlistTable =>
      attachedDatabase.walkInWaitlistTable;
  WalkInWaitlistDaoManager get managers => WalkInWaitlistDaoManager(this);
}

class WalkInWaitlistDaoManager {
  final _$WalkInWaitlistDaoMixin _db;
  WalkInWaitlistDaoManager(this._db);
  $$TableInfoTableTableTableManager get tableInfoTable =>
      $$TableInfoTableTableTableManager(
        _db.attachedDatabase,
        _db.tableInfoTable,
      );
  $$WalkInWaitlistTableTableTableManager get walkInWaitlistTable =>
      $$WalkInWaitlistTableTableTableManager(
        _db.attachedDatabase,
        _db.walkInWaitlistTable,
      );
}
