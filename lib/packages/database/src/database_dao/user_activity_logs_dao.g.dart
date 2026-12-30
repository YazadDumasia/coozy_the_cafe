// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_activity_logs_dao.dart';

// ignore_for_file: type=lint
mixin _$UserActivityLogsDaoMixin on DatabaseAccessor<CoozyDatabase> {
  $RolesTableTable get rolesTable => attachedDatabase.rolesTable;
  $UserLoginsTableTable get userLoginsTable => attachedDatabase.userLoginsTable;
  $UserActivityLogsTableTable get userActivityLogsTable =>
      attachedDatabase.userActivityLogsTable;
  UserActivityLogsDaoManager get managers => UserActivityLogsDaoManager(this);
}

class UserActivityLogsDaoManager {
  final _$UserActivityLogsDaoMixin _db;
  UserActivityLogsDaoManager(this._db);
  $$RolesTableTableTableManager get rolesTable =>
      $$RolesTableTableTableManager(_db.attachedDatabase, _db.rolesTable);
  $$UserLoginsTableTableTableManager get userLoginsTable =>
      $$UserLoginsTableTableTableManager(
        _db.attachedDatabase,
        _db.userLoginsTable,
      );
  $$UserActivityLogsTableTableTableManager get userActivityLogsTable =>
      $$UserActivityLogsTableTableTableManager(
        _db.attachedDatabase,
        _db.userActivityLogsTable,
      );
}
