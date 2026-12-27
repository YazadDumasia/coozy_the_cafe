import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database.dart';
import '../tables.dart';
import '../utils/invoice_date_keys.dart';

part 'invoices_dao.g.dart';

@DriftAccessor(
  tables: [
    PaymentModesTable,
    InvoicesTable,
    DailyInvoiceSummariesTable,
    InvoiceItemsTable,
    PaymentTransactionsTable,
    OrdersTable,
    OrderItemsTable,
  ],
)
class InvoicesDao extends DatabaseAccessor<CoozyDatabase>
    with _$InvoicesDaoMixin {
  InvoicesDao(super.db);

  // ---- PAYMENT MODES ----
  Future<int> addPaymentMode(PaymentModesTableCompanion mode) =>
      into(paymentModesTable).insertOnConflictUpdate(mode);

  Future<List<PaymentMode>> getPaymentModes() {
    final query = select(paymentModesTable);
    return query.get();
  }

  Future<int> deletePaymentMode(int id) =>
      (delete(paymentModesTable)..where((t) => t.id.equals(id))).go();

  // ---- INVOICES ----
  Future<int> createInvoice({
    required InvoicesTableCompanion invoice,
    required List<InvoiceItemsTableCompanion> items,
    required List<PaymentTransactionsTableCompanion> payments,
    bool queueForSync = true,
  }) async {
    return transaction(() async {
      final now = DateTime.now();
      final createdIso =
          (invoice.createdDate.present &&
              invoice.createdDate.value != null &&
              invoice.createdDate.value!.trim().isNotEmpty)
          ? invoice.createdDate.value!
          : now.toUtc().toIso8601String();
      final resolvedDayKey =
          (invoice.dayKey.present &&
              invoice.dayKey.value != null &&
              invoice.dayKey.value!.isNotEmpty)
          ? invoice.dayKey.value!
          : (InvoiceDateKeys.dayKeyFromIso(createdIso) ??
                InvoiceDateKeys.toLocalDayKey(now));
      final resolvedCreatedAtMs =
          (invoice.createdAtMs.present && invoice.createdAtMs.value != null)
          ? invoice.createdAtMs.value!
          : (InvoiceDateKeys.epochMsFromIso(createdIso) ??
                now.toUtc().millisecondsSinceEpoch);

      final normalizedInvoice = invoice.copyWith(
        createdDate: Value(createdIso),
        dayKey: Value(resolvedDayKey),
        createdAtMs: Value(resolvedCreatedAtMs),
      );
      final invoiceId = await into(invoicesTable).insert(normalizedInvoice);
      for (final item in items) {
        await into(invoiceItemsTable)
            .insert(item.copyWith(invoiceId: Value(invoiceId)));
      }
      for (final payment in payments) {
        await into(paymentTransactionsTable)
            .insert(payment.copyWith(invoiceId: Value(invoiceId)));
      }
      if (queueForSync) {
        final savedInvoice = await (select(
          invoicesTable,
        )..where((row) => row.id.equals(invoiceId))).getSingle();
        final orderId = savedInvoice.orderId;
        if (orderId == null) {
          throw StateError('An offline invoice must reference an order.');
        }
        final order = await (select(
          ordersTable,
        )..where((row) => row.id.equals(orderId))).getSingleOrNull();
        if (order == null) {
          throw StateError(
            'The invoice order is missing from the local database.',
          );
        }
        final savedPayments =
            await (select(paymentTransactionsTable)
                  ..where((row) => row.invoiceId.equals(invoiceId))
                  ..orderBy([(row) => OrderingTerm.asc(row.id)]))
                .get();
        if (savedPayments.isEmpty ||
            savedPayments.any(
              (payment) =>
                  (payment.paymentMethodName?.trim().isEmpty ?? true) ||
                  (payment.amount ?? 0) <= 0,
            )) {
          throw StateError(
            'An offline invoice requires valid payment tenders.',
          );
        }
        final payload = {
          'hashId': savedInvoice.hashId,
          'idempotencyKey': const Uuid().v4(),
          'orderHashId': order.hashId,
          'discountAmount': savedInvoice.discountAmount.toStringAsFixed(2),
          'taxPercentage': savedInvoice.taxPercentage.toStringAsFixed(3),
          'tipAmount': '0.00',
          'tipPercentage': '0.000',
          'tenders': savedPayments
              .map(
                (payment) => {
                  'paymentMethodName': payment.paymentMethodName,
                  'amount': payment.amount!.toStringAsFixed(2),
                  'transactionReference': payment.transactionReference,
                },
              )
              .toList(),
        };
        await into(attachedDatabase.syncQueueTable).insert(
          SyncQueueTableCompanion.insert(
            entityType: 'invoices',
            operation: 'CREATE',
            recordHashId: Value(savedInvoice.hashId),
            payload: jsonEncode(payload),
          ),
        );
      }
      return invoiceId;
    });
  }

  Future<Invoice?> getInvoiceById(int id) {
    final query = select(invoicesTable)..where((t) => t.id.equals(id));
    return query.getSingleOrNull();
  }

  Future<List<InvoiceItem>> getInvoiceItemsByInvoiceId(int invoiceId) {
    final query = select(invoiceItemsTable)
      ..where((t) => t.invoiceId.equals(invoiceId));
    return query.get();
  }

  Future<List<PaymentTransaction>> getPaymentTransactionsByInvoiceId(
    int invoiceId,
  ) {
    final query = select(paymentTransactionsTable)
      ..where((t) => t.invoiceId.equals(invoiceId));
    return query.get();
  }

  Future<Invoice?> getInvoiceByHashId(String hashId) {
    final query = select(invoicesTable)..where((t) => t.hashId.equals(hashId));
    return query.getSingleOrNull();
  }

  Future<Invoice?> getInvoiceByOrderId(int orderId) {
    final query = select(invoicesTable)
      ..where(
        (t) =>
            t.orderId.equals(orderId) &
            (t.isDeleted.equals(false) | t.isDeleted.isNull()),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ])
      ..limit(1);
    return query.getSingleOrNull();
  }

  Future<Invoice?> getInvoiceByOrderHashId(String orderHashId) async {
    final order = await (select(
      ordersTable,
    )..where((t) => t.hashId.equals(orderHashId))).getSingleOrNull();
    if (order == null) return null;
    return getInvoiceByOrderId(order.id);
  }

  Expression<bool> _buildInvoiceFilterExpression({
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
    List<String>? paymentMethods,
  }) {
    Expression<bool> expr =
        invoicesTable.isDeleted.equals(false) |
        invoicesTable.isDeleted.isNull();

    if (startDate != null) {
      final startOfDay = DateTime.utc(
        startDate.year,
        startDate.month,
        startDate.day,
        0,
        0,
        0,
      );
      expr =
          expr &
          invoicesTable.createdDate.isBiggerOrEqualValue(
            startOfDay.toIso8601String(),
          );
    }
    if (endDate != null) {
      final endOfDay = DateTime.utc(
        endDate.year,
        endDate.month,
        endDate.day,
        23,
        59,
        59,
        999,
      );
      expr =
          expr &
          invoicesTable.createdDate.isSmallerOrEqualValue(
            endOfDay.toIso8601String(),
          );
    }

    if (paymentMethods != null && paymentMethods.isNotEmpty) {
      Expression<bool>? pExpr;
      for (final method in paymentMethods) {
        final clean = method.trim();
        if (clean.isEmpty) continue;
        final term = invoicesTable.paymentMethodName.like('%$clean%');
        pExpr = (pExpr == null) ? term : (pExpr | term);
      }
      if (pExpr != null) {
        expr = expr & pExpr;
      }
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final clean = '%${searchQuery.trim()}%';
      expr =
          expr &
          (invoicesTable.hashId.like(clean) |
              invoicesTable.customerName.like(clean) |
              invoicesTable.phoneNumber.like(clean) |
              invoicesTable.isoCode.like(clean));
    }

    return expr;
  }

  Future<List<Invoice>> getInvoicesWithFilters({
    required int limit,
    required int pageNo,
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
    List<String>? paymentMethods,
  }) {
    final offset = (pageNo - 1) * limit;
    final query = select(invoicesTable)
      ..where(
        (t) => _buildInvoiceFilterExpression(
          startDate: startDate,
          endDate: endDate,
          searchQuery: searchQuery,
          paymentMethods: paymentMethods,
        ),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdDate, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ])
      ..limit(limit, offset: offset);

    return query.get();
  }

  Future<int> getInvoicesCountWithFilters({
    DateTime? startDate,
    DateTime? endDate,
    String? searchQuery,
    List<String>? paymentMethods,
  }) async {
    final countExpr = invoicesTable.id.count();
    final query = selectOnly(invoicesTable)
      ..addColumns([countExpr])
      ..where(
        _buildInvoiceFilterExpression(
          startDate: startDate,
          endDate: endDate,
          searchQuery: searchQuery,
          paymentMethods: paymentMethods,
        ),
      );
    final row = await query.getSingle();
    return row.read(countExpr) ?? 0;
  }

  Future<List<Invoice>> getInvoicesPaginated({
    required int limit,
    required int pageNo,
    String? search,
  }) {
    return getInvoicesWithFilters(
      limit: limit,
      pageNo: pageNo,
      searchQuery: search,
    );
  }

  Future<int> getInvoicesCount({String? search}) async {
    return getInvoicesCountWithFilters(searchQuery: search);
  }

  Future<bool> updateInvoice(
    int id,
    InvoicesTableCompanion invoice, {
    List<InvoiceItemsTableCompanion>? items,
  }) async {
    return transaction(() async {
      // 1. Fetch current invoice to retrieve linked orderId
      final existingInvoice = await (select(
        invoicesTable,
      )..where((t) => t.id.equals(id))).getSingleOrNull();

      // 2. Update invoice record (keep day_key and created_at_ms in sync if createdDate changes)
      InvoicesTableCompanion normalizedInvoice = invoice;
      if (invoice.createdDate.present) {
        final rawIso = invoice.createdDate.value;
        final derivedDayKey = invoice.dayKey.present
            ? invoice.dayKey.value
            : InvoiceDateKeys.dayKeyFromIso(rawIso);
        final derivedCreatedAtMs = invoice.createdAtMs.present
            ? invoice.createdAtMs.value
            : InvoiceDateKeys.epochMsFromIso(rawIso);
        normalizedInvoice = invoice.copyWith(
          dayKey: derivedDayKey != null
              ? Value(derivedDayKey)
              : const Value.absent(),
          createdAtMs: derivedCreatedAtMs != null
              ? Value(derivedCreatedAtMs)
              : const Value.absent(),
        );
      }
      final rowsUpdated = await (update(
        invoicesTable,
      )..where((t) => t.id.equals(id))).write(normalizedInvoice);
      if (rowsUpdated <= 0) return false;

      // 2b. Sync invoice items if provided
      if (items != null) {
        await (delete(
          invoiceItemsTable,
        )..where((t) => t.invoiceId.equals(id))).go();
        for (final item in items) {
          await into(invoiceItemsTable)
              .insert(item.copyWith(invoiceId: Value(id)));
        }
      }

      // 3. Sync linked Order record if orderId exists
      final orderId = invoice.orderId.present
          ? invoice.orderId.value
          : existingInvoice?.orderId;
      if (orderId != null) {
        final nowIso = DateTime.now().toUtc().toIso8601String();

        final orderCompanion = OrdersTableCompanion(
          customerName: invoice.customerName.present
              ? invoice.customerName
              : const Value.absent(),
          phoneNumber: invoice.phoneNumber.present
              ? invoice.phoneNumber
              : const Value.absent(),
          isoCode: invoice.isoCode.present
              ? invoice.isoCode
              : const Value.absent(),
          paymentMethodName: invoice.paymentMethodName.present
              ? invoice.paymentMethodName
              : const Value.absent(),
          paymentMethodDetails: invoice.paymentMethodDetails.present
              ? invoice.paymentMethodDetails
              : const Value.absent(),
          cashReceived: invoice.cashReceived.present
              ? invoice.cashReceived
              : const Value.absent(),
          changeAmount: invoice.changeAmount.present
              ? invoice.changeAmount
              : const Value.absent(),
          subtotalAmount: invoice.totalCost.present
              ? invoice.totalCost
              : const Value.absent(),
          discountAmount: invoice.discountAmount.present
              ? invoice.discountAmount
              : const Value.absent(),
          taxAmount: invoice.taxCost.present
              ? invoice.taxCost
              : const Value.absent(),
          grandTotal: invoice.netPaymentAmount.present
              ? invoice.netPaymentAmount
              : const Value.absent(),
          modificationDate: Value(nowIso),
        );

        // Also update otherChargesAmount if present in paymentMethodDetails JSON
        double? extractedCharges;
        if (invoice.paymentMethodDetails.present &&
            invoice.paymentMethodDetails.value != null) {
          try {
            final dynamic decoded = jsonDecode(
              invoice.paymentMethodDetails.value!,
            );
            if (decoded is Map<String, dynamic> &&
                decoded['totalOtherCharges'] != null) {
              extractedCharges = (decoded['totalOtherCharges'] as num)
                  .toDouble();
            }
          } catch (_) {}
        }

        final finalOrderCompanion = extractedCharges != null
            ? orderCompanion.copyWith(
                otherChargesAmount: Value(extractedCharges),
              )
            : orderCompanion;

        await (update(
          ordersTable,
        )..where((t) => t.id.equals(orderId))).write(finalOrderCompanion);

        // Also sync order items if items are provided
        if (items != null) {
          await (delete(
            orderItemsTable,
          )..where((t) => t.orderId.equals(orderId))).go();
          for (final item in items) {
            int? validItemId;
            if (item.itemId.present && item.itemId.value != null) {
              final exists =
                  await (select(attachedDatabase.menuItemsTable)
                        ..where((m) => m.id.equals(item.itemId.value!)))
                      .getSingleOrNull();
              if (exists != null) {
                validItemId = item.itemId.value;
              }
            }

            final itemNameStr = item.itemName.present
                ? item.itemName.value
                : null;

            await into(orderItemsTable).insert(
              OrderItemsTableCompanion(
                orderId: Value(orderId),
                itemId: Value(validItemId),
                menuItemId: Value(validItemId),
                quantity: item.quantity,
                sellingPrice: item.sellingPrice,
                remarks: itemNameStr != null && itemNameStr.isNotEmpty
                    ? Value(itemNameStr)
                    : const Value.absent(),
                creationDate: Value(nowIso),
                status: const Value('completed'),
              ),
            );
          }
        }
      }

      return true;
    });
  }

  Future<int> deleteInvoice(int id) async {
    return transaction(() async {
      final nowUtcIso = DateTime.now().toUtc().toIso8601String();

      // 1. Fetch invoice to get linked orderId
      final invoice = await (select(
        invoicesTable,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (invoice == null) return 0;

      // 2. Soft delete the invoice
      final rowsUpdated =
          await (update(invoicesTable)..where((t) => t.id.equals(id))).write(
            InvoicesTableCompanion(
              isDeleted: const Value(true),
              modifiedDate: Value(nowUtcIso),
            ),
          );

      // 3. If invoice is linked to an order, soft delete the order and order items
      final linkedOrderId = invoice.orderId;
      if (linkedOrderId != null) {
        await (update(
          ordersTable,
        )..where((t) => t.id.equals(linkedOrderId))).write(
          OrdersTableCompanion(
            isDeleted: const Value(true),
            status: const Value('deleted'),
            modificationDate: Value(nowUtcIso),
          ),
        );

        await (update(orderItemsTable)
              ..where((t) => t.orderId.equals(linkedOrderId)))
            .write(const OrderItemsTableCompanion(status: Value('deleted')));
      }

      return rowsUpdated;
    });
  }

  Future<List<Invoice>> getInvoicesByDateRange(
    String startIso,
    String endIso, {
    int? limit,
    int? offset,
  }) {
    final query = select(invoicesTable)
      ..where(
        (t) =>
            t.createdDate.isBetween(Constant(startIso), Constant(endIso)) &
            (t.isDeleted.equals(false) | t.isDeleted.isNull()),
      );
    query.orderBy([
      (t) => OrderingTerm(expression: t.createdDate, mode: OrderingMode.desc),
      (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
    ]);

    if (limit != null) {
      query.limit(limit, offset: offset);
    }
    return query.get();
  }

  Future<int> getInvoicesCountByDateRange(
    String startIso,
    String endIso,
  ) async {
    final countExpr = invoicesTable.id.count();
    final query = selectOnly(invoicesTable)
      ..where(
        invoicesTable.createdDate.isBetween(
              Constant(startIso),
              Constant(endIso),
            ) &
            (invoicesTable.isDeleted.equals(false) |
                invoicesTable.isDeleted.isNull()),
      );
    query.addColumns([countExpr]);
    final row = await query.getSingle();
    return row.read(countExpr) ?? 0;
  }

  /// Keyset-cursor pagination for the Today tab feed. Fetches [limit] + 1 rows
  /// ordered by `day_key DESC, created_at_ms DESC, id DESC` (no `OFFSET`, no `COUNT(*)`).
  Future<({List<Invoice> rows, bool hasMore})> getInvoicesFeedCursor({
    required int limit,
    String? maxDayKey,
    String? cursorDayKey,
    int? cursorCreatedAtMs,
    int? cursorId,
  }) async {
    Expression<bool> expr =
        invoicesTable.isDeleted.equals(false) |
        invoicesTable.isDeleted.isNull();

    if (maxDayKey != null && maxDayKey.isNotEmpty) {
      expr = expr & invoicesTable.dayKey.isSmallerOrEqualValue(maxDayKey);
    }

    if (cursorDayKey != null && cursorCreatedAtMs != null && cursorId != null) {
      expr =
          expr &
          (invoicesTable.dayKey.isSmallerThanValue(cursorDayKey) |
              (invoicesTable.dayKey.equals(cursorDayKey) &
                  invoicesTable.createdAtMs.isSmallerThanValue(
                    cursorCreatedAtMs,
                  )) |
              (invoicesTable.dayKey.equals(cursorDayKey) &
                  invoicesTable.createdAtMs.equals(cursorCreatedAtMs) &
                  invoicesTable.id.isSmallerThanValue(cursorId)));
    }

    final query = select(invoicesTable)
      ..where((_) => expr)
      ..orderBy([
        (t) => OrderingTerm(expression: t.dayKey, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.createdAtMs, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ])
      ..limit(limit + 1);

    final rawRows = await query.get();
    final hasMore = rawRows.length > limit;
    final rows = hasMore ? rawRows.sublist(0, limit) : rawRows;
    return (rows: rows, hasMore: hasMore);
  }

  /// O(1) primary-key lookup of a single day's invoice summary.
  Future<DailyInvoiceSummary?> getDailySummary(String dayKey) {
    return (select(
      dailyInvoiceSummariesTable,
    )..where((t) => t.dayKey.equals(dayKey))).getSingleOrNull();
  }

  /// Batch primary-key lookup for a set of local `YYYY-MM-DD` keys.
  Future<Map<String, DailyInvoiceSummary>> getDailySummariesForKeys(
    List<String> dayKeys,
  ) async {
    final cleanKeys = dayKeys
        .where((k) => k.trim().isNotEmpty)
        .toSet()
        .toList();
    if (cleanKeys.isEmpty) return const {};

    final rows = await (select(
      dailyInvoiceSummariesTable,
    )..where((t) => t.dayKey.isIn(cleanKeys))).get();
    return {for (final row in rows) row.dayKey: row};
  }

  /// Backfills missing `day_key` / `created_at_ms` columns from `created_date`
  /// and rebuilds `daily_invoice_summaries` from active invoices' `record_amount_paid`.
  Future<void> rebuildDailyInvoiceSummaries() async {
    await transaction(() async {
      final rowsNeedingKeys =
          await (select(invoicesTable)..where(
                (t) =>
                    t.dayKey.isNull() |
                    t.dayKey.equals('') |
                    t.createdAtMs.isNull(),
              ))
              .get();

      final now = DateTime.now();
      for (final row in rowsNeedingKeys) {
        final derivedDayKey =
            InvoiceDateKeys.dayKeyFromIso(row.createdDate) ??
            InvoiceDateKeys.toLocalDayKey(now);
        final derivedMs =
            InvoiceDateKeys.epochMsFromIso(row.createdDate) ??
            now.toUtc().millisecondsSinceEpoch;
        await (update(invoicesTable)..where((t) => t.id.equals(row.id))).write(
          InvoicesTableCompanion(
            dayKey: Value(derivedDayKey),
            createdAtMs: Value(derivedMs),
          ),
        );
      }

      // Clear and recompute after updating invoices so update triggers never double-count.
      await customStatement('DELETE FROM daily_invoice_summaries;');
      await customStatement('''
        INSERT INTO daily_invoice_summaries (day_key, invoice_count, received_total, updated_at)
        SELECT
          day_key,
          COUNT(id),
          COALESCE(SUM(COALESCE(record_amount_paid, 0.0)), 0.0),
          MAX(COALESCE(modified_date, created_date))
        FROM invoices
        WHERE COALESCE(is_deleted, 0) = 0
          AND day_key IS NOT NULL
          AND day_key != ''
        GROUP BY day_key;
      ''');
    });
  }
}
