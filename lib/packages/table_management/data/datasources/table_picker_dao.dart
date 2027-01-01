import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:drift/drift.dart';
import 'package:rxdart/rxdart.dart';

import '../../domain/entities/table_entity.dart';

class TablePickerDao {
  final CoozyDatabase db;

  const TablePickerDao(this.db);

  Stream<List<TableEntity>> watchTablesWithStatus() {
    final ordersQuery =
        (db.select(
            db.tableInfoTable,
          )..where((t) => t.isActive.isNull() | t.isActive.equals(true))).join([
            leftOuterJoin(
              db.ordersTable,
              db.ordersTable.tableInfoId.equalsExp(db.tableInfoTable.id) &
                  (db.ordersTable.isCanceled.isNull() |
                      db.ordersTable.isCanceled.equals(false)) &
                  (db.ordersTable.isDeleted.isNull() |
                      db.ordersTable.isDeleted.equals(false)) &
                  db.ordersTable.status.isNotIn([
                    'completed',
                    'paid',
                    'cancelled',
                  ]),
            ),
          ])
          ..orderBy([
            OrderingTerm(
              expression: db.tableInfoTable.sortOrderIndex.isNull(),
              mode: OrderingMode.asc,
            ),
            OrderingTerm(
              expression: db.tableInfoTable.sortOrderIndex,
              mode: OrderingMode.asc,
            ),
            OrderingTerm(
              expression: db.tableInfoTable.id,
              mode: OrderingMode.asc,
            ),
          ]);

    final seatedWaitlistQuery = db.select(db.walkInWaitlistTable)
      ..where((w) => w.status.equals('seated') & w.assignedTableId.isNotNull())
      ..orderBy([
        (w) => OrderingTerm(expression: w.seatedAt, mode: OrderingMode.desc),
        (w) => OrderingTerm(expression: w.id, mode: OrderingMode.desc),
      ]);

    return Rx.combineLatest2<
      List<TypedResult>,
      List<WalkInWaitlistEntryData>,
      List<TableEntity>
    >(ordersQuery.watch(), seatedWaitlistQuery.watch(), (rows, seatedEntries) {
      final seatedByTableId = <int, WalkInWaitlistEntryData>{};
      for (final entry in seatedEntries) {
        final tableId = entry.assignedTableId;
        if (tableId != null) {
          seatedByTableId.putIfAbsent(tableId, () => entry);
        }
      }

      final tablesById = <int, TableEntity>{};
      final rawOrderById = <int, int?>{};

      for (final row in rows) {
        final table = row.readTable(db.tableInfoTable);
        rawOrderById[table.id] = table.sortOrderIndex;
        final order = row.readTableOrNull(db.ordersTable);
        final seatedWaitlist = seatedByTableId[table.id];
        final orderStatus = _resolveStatus(order);

        final TableStatus effectiveStatus;
        final DateTime? effectiveStartTime;
        if (orderStatus != TableStatus.empty) {
          effectiveStatus = orderStatus;
          effectiveStartTime = order != null
              ? DateTime.tryParse(order.creationDate ?? '')?.toLocal()
              : null;
        } else if (seatedWaitlist != null) {
          effectiveStatus = TableStatus.occupied;
          effectiveStartTime = DateTime.tryParse(
            seatedWaitlist.seatedAt ?? seatedWaitlist.joinedAt,
          )?.toLocal();
        } else {
          effectiveStatus = TableStatus.empty;
          effectiveStartTime = null;
        }

        final entity = TableEntity(
          id: table.id,
          name: table.tableLabel ?? 'Table ${table.id}',
          tableNumber: table.tableNo,
          colorValue: table.colorValue,
          sortOrderIndex: table.sortOrderIndex ?? 0,
          nosOfChairs: table.nosOfChairs ?? 0,
          status: effectiveStatus,
          orderCreationDate: effectiveStartTime,
          activeOrderId: order?.id,
          seatedGuestName: seatedWaitlist?.guestName,
          seatedPartySize: seatedWaitlist?.partySize,
        );

        final existing = tablesById[table.id];
        if (existing == null) {
          tablesById[table.id] = entity;
        } else {
          final pNew = _priority(entity.status);
          final pOld = _priority(existing.status);
          if (pNew > pOld) {
            tablesById[table.id] = entity;
          } else if (pNew == pOld && entity.orderCreationDate != null) {
            if (existing.orderCreationDate == null ||
                entity.orderCreationDate!.isAfter(
                  existing.orderCreationDate!,
                )) {
              tablesById[table.id] = entity;
            }
          }
        }
      }

      final list = tablesById.values.toList()
        ..sort((a, b) {
          final aId = a.id ?? 0;
          final bId = b.id ?? 0;
          final aOrder = rawOrderById[aId];
          final bOrder = rawOrderById[bId];
          if (aOrder == null && bOrder == null) return aId.compareTo(bId);
          if (aOrder == null) return 1;
          if (bOrder == null) return -1;
          final cmp = aOrder.compareTo(bOrder);
          return cmp != 0 ? cmp : aId.compareTo(bId);
        });
      return list;
    });
  }

  static TableStatus _resolveStatus(Order? order) {
    if (order == null) {
      return TableStatus.empty;
    }

    final statusValue = (order.status ?? '').trim().toLowerCase();

    if (statusValue == 'completed' ||
        statusValue == 'paid' ||
        statusValue == 'cancelled') {
      return TableStatus.empty;
    }

    if (statusValue.contains('pending_payment') ||
        statusValue.contains('pending_bill')) {
      return TableStatus.pendingBill;
    }

    return TableStatus.occupied;
  }

  static int _priority(TableStatus status) {
    switch (status) {
      case TableStatus.empty:
        return 0;
      case TableStatus.reserved:
        return 1;
      case TableStatus.occupied:
        return 2;
      case TableStatus.pendingBill:
        return 3;
    }
  }
}
