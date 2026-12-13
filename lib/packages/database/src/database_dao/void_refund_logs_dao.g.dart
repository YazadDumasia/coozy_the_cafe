// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'void_refund_logs_dao.dart';

// ignore_for_file: type=lint
mixin _$VoidRefundLogsDaoMixin on DatabaseAccessor<CoozyDatabase> {
  $VoidRefundLogsTableTable get voidRefundLogsTable =>
      attachedDatabase.voidRefundLogsTable;
  VoidRefundLogsDaoManager get managers => VoidRefundLogsDaoManager(this);
}

class VoidRefundLogsDaoManager {
  final _$VoidRefundLogsDaoMixin _db;
  VoidRefundLogsDaoManager(this._db);
  $$VoidRefundLogsTableTableTableManager get voidRefundLogsTable =>
      $$VoidRefundLogsTableTableTableManager(
        _db.attachedDatabase,
        _db.voidRefundLogsTable,
      );
}
