import 'dart:convert';

import 'package:equatable/equatable.dart';

/// Classification of a split or multi-tender invoice payment.
enum InvoiceSplitKind { guests, partial, tenders }

/// Split mode derived from checkout `splitBillSession` or `paymentSplits`.
enum InvoiceSplitMode { equal, byItems, multiTender }

/// Single guest share or payment tender entry for display on invoice cards.
class InvoiceSplitPart extends Equatable {
  final int? guestIndex;
  final String method;
  final double amount;
  final bool isPaid;

  const InvoiceSplitPart({
    this.guestIndex,
    required this.method,
    required this.amount,
    required this.isPaid,
  });

  @override
  List<Object?> get props => [guestIndex, method, amount, isPaid];
}

/// Pre-parsed summary of `paymentMethodDetails` JSON so UI widgets never run
/// `jsonDecode` inside `build()`.
class InvoiceSplitSummary extends Equatable {
  final InvoiceSplitKind kind;
  final InvoiceSplitMode mode;
  final int paidCount;
  final int totalCount;
  final double paidAmount;
  final double dueAmount;
  final double progress;
  final List<InvoiceSplitPart> parts;

  const InvoiceSplitSummary({
    required this.kind,
    required this.mode,
    required this.paidCount,
    required this.totalCount,
    required this.paidAmount,
    required this.dueAmount,
    required this.progress,
    required this.parts,
  });

  /// Returns `null` for standard single-tender full payments or malformed JSON.
  static InvoiceSplitSummary? tryParse({
    required String? paymentMethodDetails,
    required double recordAmountPaid,
    required double netPaymentAmount,
  }) {
    if (paymentMethodDetails == null) return null;
    final trimmed = paymentMethodDetails.trim();
    if (trimmed.isEmpty) return null;

    final Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(trimmed);
      if (raw is! Map) return null;
      decoded = Map<String, dynamic>.from(raw);
    } catch (_) {
      return null;
    }

    final rawSession = decoded['splitBillSession'];
    if (rawSession is Map) {
      final session = Map<String, dynamic>.from(rawSession);
      final rawShares = session['shares'];
      if (rawShares is List && rawShares.isNotEmpty) {
        final modeName = session['mode']?.toString() ?? 'equal';
        final mode = modeName == 'byItems'
            ? InvoiceSplitMode.byItems
            : InvoiceSplitMode.equal;

        final parts = <InvoiceSplitPart>[];
        var paidCount = 0;

        for (final entry in rawShares) {
          if (entry is! Map) continue;
          final share = Map<String, dynamic>.from(entry);
          final guestIndex = (share['guestIndex'] as num?)?.toInt() ?? 0;
          final allocatedTotal =
              (share['allocatedTotal'] as num?)?.toDouble() ?? 0.0;
          final isPaid = share['isPaid'] == true;
          if (isPaid) {
            paidCount++;
          }

          String method = '';
          final rawPayments = share['paymentEntries'];
          if (rawPayments is List && rawPayments.isNotEmpty) {
            final methods = <String>{};
            for (final p in rawPayments) {
              if (p is Map) {
                final m = p['methodName']?.toString().trim() ?? '';
                if (m.isNotEmpty) methods.add(m);
              }
            }
            method = methods.join(' + ');
          }

          parts.add(
            InvoiceSplitPart(
              guestIndex: guestIndex,
              method: method,
              amount: allocatedTotal,
              isPaid: isPaid,
            ),
          );
        }

        if (parts.isNotEmpty) {
          final effectivePaid = recordAmountPaid.clamp(0.0, double.infinity);
          final isPartial =
              paidCount < parts.length ||
              (netPaymentAmount - effectivePaid) > 0.01;
          final due = (netPaymentAmount - effectivePaid).clamp(
            0.0,
            double.infinity,
          );
          final progress = netPaymentAmount > 0
              ? (effectivePaid / netPaymentAmount).clamp(0.0, 1.0)
              : (isPartial ? 0.0 : 1.0);

          return InvoiceSplitSummary(
            kind: isPartial
                ? InvoiceSplitKind.partial
                : InvoiceSplitKind.guests,
            mode: mode,
            paidCount: paidCount,
            totalCount: parts.length,
            paidAmount: effectivePaid,
            dueAmount: due,
            progress: progress,
            parts: parts,
          );
        }
      }
    }

    final rawSplits = decoded['paymentSplits'];
    if (rawSplits is List && rawSplits.length > 1) {
      final parts = <InvoiceSplitPart>[];

      for (final entry in rawSplits) {
        if (entry is! Map) continue;
        final split = Map<String, dynamic>.from(entry);
        final method = split['methodName']?.toString().trim() ?? '';
        final amount = (split['appliedAmount'] as num?)?.toDouble() ?? 0.0;
        parts.add(
          InvoiceSplitPart(method: method, amount: amount, isPaid: true),
        );
      }

      if (parts.length > 1) {
        final effectivePaid = recordAmountPaid.clamp(0.0, double.infinity);
        final isPartial = (netPaymentAmount - effectivePaid) > 0.01;
        final due = (netPaymentAmount - effectivePaid).clamp(
          0.0,
          double.infinity,
        );
        final progress = netPaymentAmount > 0
            ? (effectivePaid / netPaymentAmount).clamp(0.0, 1.0)
            : (isPartial ? 0.0 : 1.0);

        return InvoiceSplitSummary(
          kind: isPartial ? InvoiceSplitKind.partial : InvoiceSplitKind.tenders,
          mode: InvoiceSplitMode.multiTender,
          paidCount: isPartial ? 0 : parts.length,
          totalCount: parts.length,
          paidAmount: effectivePaid,
          dueAmount: due,
          progress: progress,
          parts: parts,
        );
      }
    }

    return null;
  }

  @override
  List<Object?> get props => [
    kind,
    mode,
    paidCount,
    totalCount,
    paidAmount,
    dueAmount,
    progress,
    parts,
  ];
}
