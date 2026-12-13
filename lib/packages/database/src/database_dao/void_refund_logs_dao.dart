import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'void_refund_logs_dao.g.dart';

@DriftAccessor(tables: [VoidRefundLogsTable])
class VoidRefundLogsDao extends DatabaseAccessor<CoozyDatabase>
    with _$VoidRefundLogsDaoMixin {
  VoidRefundLogsDao(super.db);

  Future<int> insertLog(VoidRefundLogsTableCompanion companion) {
    return into(voidRefundLogsTable).insert(companion);
  }

  Stream<List<VoidRefundLogData>> watchAllLogs() {
    final query = select(voidRefundLogsTable)
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ]);
    return query.watch();
  }

  Future<List<VoidRefundLogData>> getLogs({
    String? eventType,
    String? searchQuery,
    String? startIso,
    String? endIso,
    int limit = 200,
    int offset = 0,
  }) {
    final query = select(voidRefundLogsTable);

    if (eventType != null && eventType.isNotEmpty && eventType != 'all') {
      query.where((t) => t.eventType.equals(eventType));
    }

    if (startIso != null && endIso != null) {
      query.where(
        (t) => t.createdAt.isBetween(Constant(startIso), Constant(endIso)),
      );
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final pattern = '%${searchQuery.trim()}%';
      query.where(
        (t) =>
            t.reasonLabel.like(pattern) |
            t.itemName.like(pattern) |
            t.tableLabel.like(pattern) |
            t.customNotes.like(pattern),
      );
    }

    query
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ])
      ..limit(limit, offset: offset);

    return query.get();
  }
}
