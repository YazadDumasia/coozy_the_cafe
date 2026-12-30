import 'dart:async';

import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';
import 'package:uuid/uuid.dart';
import 'package:drift/drift.dart';

import '../../domain/entities/void_refund_log_models.dart';

abstract class VoidRefundLogLocalDataSource {
  Stream<List<VoidRefundLogEntity>> watchLogs();

  Future<List<VoidRefundLogEntity>> getLogs({
    VoidRefundEventType? eventType,
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<int> logEvent({
    required VoidRefundEventType eventType,
    required String referenceType,
    int? referenceId,
    int? orderId,
    int? invoiceId,
    String? tableLabel,
    String? itemName,
    int quantity = 1,
    double amountAffected = 0.0,
    required String reasonCode,
    required String reasonLabel,
    String? customNotes,
    String? performedBy,
  });
}

class VoidRefundLogLocalDataSourceImpl implements VoidRefundLogLocalDataSource {
  final CoozyDatabase database;

  const VoidRefundLogLocalDataSourceImpl({required this.database});

  VoidRefundLogEntity _mapToEntity(VoidRefundLogData row) {
    return VoidRefundLogEntity(
      id: row.id,
      hashId: row.hashId,
      eventType: VoidRefundEventType.fromDb(row.eventType),
      referenceType: row.referenceType,
      referenceId: row.referenceId,
      orderId: row.orderId,
      invoiceId: row.invoiceId,
      tableLabel: row.tableLabel,
      itemName: row.itemName,
      quantity: row.quantity,
      amountAffected: row.amountAffected,
      reasonCode: row.reasonCode,
      reasonLabel: row.reasonLabel,
      customNotes: row.customNotes,
      performedBy: row.performedBy,
      createdAt: DateTime.tryParse(row.createdAt)?.toLocal() ?? DateTime.now(),
    );
  }

  @override
  Stream<List<VoidRefundLogEntity>> watchLogs() {
    return database.voidRefundLogsDao.watchAllLogs().map(
      (rows) => rows.map(_mapToEntity).toList(),
    );
  }

  @override
  Future<List<VoidRefundLogEntity>> getLogs({
    VoidRefundEventType? eventType,
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final rows = await database.voidRefundLogsDao.getLogs(
      eventType: eventType?.dbValue,
      searchQuery: searchQuery,
      startIso: startDate != null
          ? DateTime.utc(
              startDate.year,
              startDate.month,
              startDate.day,
            ).toIso8601String()
          : null,
      endIso: endDate != null
          ? DateTime.utc(
              endDate.year,
              endDate.month,
              endDate.day,
              23,
              59,
              59,
              999,
            ).toIso8601String()
          : null,
    );
    return rows.map(_mapToEntity).toList();
  }

  @override
  Future<int> logEvent({
    required VoidRefundEventType eventType,
    required String referenceType,
    int? referenceId,
    int? orderId,
    int? invoiceId,
    String? tableLabel,
    String? itemName,
    int quantity = 1,
    double amountAffected = 0.0,
    required String reasonCode,
    required String reasonLabel,
    String? customNotes,
    String? performedBy,
  }) async {
    final trimmedNotes = customNotes?.trim();
    final trimmedTable = tableLabel?.trim();
    final trimmedItem = itemName?.trim();
    final trimmedBy = performedBy?.trim();

    final id = await database.voidRefundLogsDao.insertLog(
      VoidRefundLogsTableCompanion.insert(
        eventType: eventType.dbValue,
        referenceType: referenceType,
        referenceId: Value(referenceId),
        orderId: Value(orderId),
        invoiceId: Value(invoiceId),
        tableLabel: Value(
          trimmedTable != null && trimmedTable.isNotEmpty ? trimmedTable : null,
        ),
        itemName: Value(
          trimmedItem != null && trimmedItem.isNotEmpty ? trimmedItem : null,
        ),
        quantity: Value(quantity),
        amountAffected: Value(amountAffected),
        reasonCode: reasonCode,
        reasonLabel: reasonLabel,
        customNotes: Value(
          trimmedNotes != null && trimmedNotes.isNotEmpty ? trimmedNotes : null,
        ),
        performedBy: Value(
          trimmedBy != null && trimmedBy.isNotEmpty ? trimmedBy : null,
        ),
        createdAt: Value(DateTime.now().toUtc().toIso8601String()),
        isDirty: const Value(true),
      ),
    );
    if (eventType == VoidRefundEventType.invoiceVoid ||
        eventType == VoidRefundEventType.refund) {
      String? invoiceHashId;
      if (invoiceId != null) {
        final invoice = await (database.select(
          database.invoicesTable,
        )..where((row) => row.id.equals(invoiceId))).getSingleOrNull();
        invoiceHashId = invoice?.hashId;
      }
      if (invoiceHashId != null) {
        await SyncDispatcher.dispatch(
          entityType: SyncEntityType.invoices.key,
          operation: eventType == VoidRefundEventType.invoiceVoid
              ? SyncOperationType.voidOperation
              : SyncOperationType.refundOperation,
          recordHashId: invoiceHashId,
          payload: {
            'hashId': invoiceHashId,
            'idempotencyKey': const Uuid().v4(),
            'reason': customNotes,
          },
        );
      }
    }
    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: ActivityOperationType.voidRefund,
        module: ActivityModule.voidRefund.dbKey,
        entityType: referenceType,
        entityId: '${referenceId ?? invoiceId ?? orderId ?? id}',
        title: '${eventType.name}: $reasonLabel',
        summary: [
          if (trimmedItem != null && trimmedItem.isNotEmpty) trimmedItem,
          if (trimmedTable != null && trimmedTable.isNotEmpty) trimmedTable,
          'Qty: $quantity',
          'Amount: ${amountAffected.toStringAsFixed(2)}',
          if (trimmedNotes != null && trimmedNotes.isNotEmpty) trimmedNotes,
        ].join(' • '),
        diffItems: [
          ActivityDiffItem(field: 'eventType', after: eventType.dbValue),
          ActivityDiffItem(field: 'reason', after: reasonLabel),
          ActivityDiffItem(
            field: 'amountAffected',
            after: amountAffected.toStringAsFixed(2),
          ),
          if (trimmedItem != null && trimmedItem.isNotEmpty)
            ActivityDiffItem(field: 'itemName', after: trimmedItem),
        ],
      ),
    );
    return id;
  }
}
