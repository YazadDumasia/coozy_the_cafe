import 'dart:async';

import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';

import '../entities/activity_tracking_models.dart';
import 'activity_tracker.dart';

/// Maps synced entity mutations dispatched through [SyncDispatcher] into
/// human-readable [UserActivityLogEntity] entries while avoiding recursion
/// and avoiding duplicating modules that record richer explicit events.
class SyncActivityMapper {
  const SyncActivityMapper._();

  static void handleMutation({
    required String entityType,
    required SyncOperationType operation,
    String? recordHashId,
    required Map<String, dynamic> payload,
  }) {
    final normalizedEntity = entityType.trim().toLowerCase();
    if (normalizedEntity.isEmpty ||
        normalizedEntity == SyncEntityType.userActivityLogs.key ||
        normalizedEntity == SyncEntityType.voidRefundLogs.key) {
      return;
    }
    if (operation == SyncOperationType.voidOperation ||
        operation == SyncOperationType.refundOperation) {
      // Explicit void/refund events are recorded with reason & amount in VoidRefundLogLocalDataSource.
      return;
    }

    final mapped = _describeEntity(normalizedEntity);
    final opType = switch (operation) {
      SyncOperationType.create => ActivityOperationType.create,
      SyncOperationType.update ||
      SyncOperationType.reorder => ActivityOperationType.update,
      SyncOperationType.delete => ActivityOperationType.delete,
      SyncOperationType.voidOperation ||
      SyncOperationType.refundOperation => ActivityOperationType.voidRefund,
    };

    final label = _extractBestLabel(payload, recordHashId);
    final entityId = _extractEntityId(payload, recordHashId);
    final verb = switch (operation) {
      SyncOperationType.create => 'Created',
      SyncOperationType.update => 'Updated',
      SyncOperationType.delete => 'Deleted',
      SyncOperationType.reorder => 'Reordered',
      SyncOperationType.voidOperation => 'Voided',
      SyncOperationType.refundOperation => 'Refunded',
    };

    final title = label != null && label.isNotEmpty
        ? '$verb ${mapped.displayName}: $label'
        : '$verb ${mapped.displayName}';

    final summary = _buildSummary(
      verb: verb,
      displayName: mapped.displayName,
      payload: payload,
      entityId: entityId,
    );

    final diffs = _extractDiffs(payload);

    unawaited(
      ActivityTracker.recordBestEffort(
        operationType: opType,
        module: mapped.module,
        entityType: mapped.entityType,
        entityId: entityId,
        title: title,
        summary: summary,
        diffItems: diffs,
      ),
    );
  }

  static ({String module, String entityType, String displayName})
  _describeEntity(String raw) {
    return switch (raw) {
      'combos' || 'combo_engine' => (
        module: ActivityModule.combos.dbKey,
        entityType: 'combo',
        displayName: 'Combo',
      ),
      'customers' => (
        module: ActivityModule.customer.dbKey,
        entityType: 'customer',
        displayName: 'Customer',
      ),
      'expenditure_categories' => (
        module: ActivityModule.expenditure.dbKey,
        entityType: 'expenditure_category',
        displayName: 'Expenditure Category',
      ),
      'expenditures' || 'expenditure' => (
        module: ActivityModule.expenditure.dbKey,
        entityType: 'expenditure',
        displayName: 'Expenditure',
      ),
      'inventory' => (
        module: ActivityModule.inventory.dbKey,
        entityType: 'inventory_item',
        displayName: 'Inventory Item',
      ),
      'invoices' => (
        module: ActivityModule.invoices.dbKey,
        entityType: 'invoice',
        displayName: 'Invoice',
      ),
      'order_items' => (
        module: ActivityModule.orders.dbKey,
        entityType: 'order_item',
        displayName: 'Order Item',
      ),
      'orders' => (
        module: ActivityModule.orders.dbKey,
        entityType: 'order',
        displayName: 'Order',
      ),
      'categories' || 'menu_categories' => (
        module: ActivityModule.menu.dbKey,
        entityType: 'menu_category',
        displayName: 'Menu Category',
      ),
      'subcategories' || 'menu_subcategories' => (
        module: ActivityModule.menu.dbKey,
        entityType: 'menu_subcategory',
        displayName: 'Menu Subcategory',
      ),
      'menu_items' => (
        module: ActivityModule.menu.dbKey,
        entityType: 'menu_item',
        displayName: 'Menu Item',
      ),
      'purchases' => (
        module: ActivityModule.purchase.dbKey,
        entityType: 'purchase',
        displayName: 'Purchase',
      ),
      'recipes' => (
        module: ActivityModule.recipes.dbKey,
        entityType: 'recipe',
        displayName: 'Recipe',
      ),
      'reservations' => (
        module: ActivityModule.reservation.dbKey,
        entityType: 'reservation',
        displayName: 'Reservation',
      ),
      'staff' || 'staff_attendance' || 'staff_leaves' => (
        module: ActivityModule.staff.dbKey,
        entityType: raw,
        displayName: switch (raw) {
          'staff_attendance' => 'Staff Attendance',
          'staff_leaves' => 'Staff Leave',
          _ => 'Staff Member',
        },
      ),
      'tables' || 'table_info' => (
        module: ActivityModule.tables.dbKey,
        entityType: 'table',
        displayName: 'Table',
      ),
      'walk_in_waitlist' => (
        module: ActivityModule.waitlist.dbKey,
        entityType: 'waitlist_entry',
        displayName: 'Waitlist Entry',
      ),
      'waste_logs' || 'shelf_counts' => (
        module: ActivityModule.waste.dbKey,
        entityType: raw,
        displayName: raw == 'waste_logs' ? 'Waste Log' : 'Shelf Count',
      ),
      _ => (
        module: ActivityModule.settings.dbKey,
        entityType: raw,
        displayName: raw.replaceAll('_', ' '),
      ),
    };
  }

  static String? _extractBestLabel(
    Map<String, dynamic> payload,
    String? recordHashId,
  ) {
    const keys = [
      'name',
      'title',
      'itemName',
      'customerName',
      'tableName',
      'categoryName',
      'supplierName',
      'staffName',
      'guestName',
      'status',
    ];
    for (final k in keys) {
      final val = payload[k]?.toString().trim();
      if (val != null && val.isNotEmpty && val != 'null') {
        return val;
      }
    }
    final idVal = payload['id']?.toString().trim();
    if (idVal != null && idVal.isNotEmpty && idVal != 'null') {
      return '#$idVal';
    }
    if (recordHashId != null && recordHashId.trim().isNotEmpty) {
      return recordHashId.length > 8
          ? recordHashId.substring(0, 8)
          : recordHashId;
    }
    return null;
  }

  static String? _extractEntityId(
    Map<String, dynamic> payload,
    String? recordHashId,
  ) {
    final id = payload['id']?.toString().trim();
    if (id != null && id.isNotEmpty && id != 'null') return id;
    final hash = recordHashId?.trim() ?? payload['hashId']?.toString().trim();
    if (hash != null && hash.isNotEmpty && hash != 'null') return hash;
    return null;
  }

  static String _buildSummary({
    required String verb,
    required String displayName,
    required Map<String, dynamic> payload,
    String? entityId,
  }) {
    final parts = <String>['$verb $displayName'.trim()];
    if (entityId != null && entityId.isNotEmpty) {
      parts.add('Ref: $entityId');
    }
    final status = payload['status']?.toString().trim();
    if (status != null && status.isNotEmpty && status != 'null') {
      parts.add('Status: $status');
    }
    final amount =
        payload['grandTotal'] ??
        payload['netPaymentAmount'] ??
        payload['totalCost'] ??
        payload['amount'];
    if (amount != null) {
      parts.add('Amount: $amount');
    }
    return parts.join(' • ');
  }

  static List<ActivityDiffItem> _extractDiffs(Map<String, dynamic> payload) {
    const allowedKeys = [
      'name',
      'title',
      'status',
      'price',
      'sellingPrice',
      'costPrice',
      'quantity',
      'currentStock',
      'amount',
      'totalCost',
      'grandTotal',
      'netPaymentAmount',
      'paymentMethodName',
      'partySize',
      'seatCapacity',
      'isActive',
      'isAvailable',
      'reason',
    ];
    final items = <ActivityDiffItem>[];
    for (final k in allowedKeys) {
      if (!payload.containsKey(k)) continue;
      final val = payload[k];
      if (val == null) continue;
      items.add(ActivityDiffItem(field: k, after: val.toString()));
      if (items.length >= 6) break;
    }
    return ActivityTracker.redactDiffItems(items);
  }
}
