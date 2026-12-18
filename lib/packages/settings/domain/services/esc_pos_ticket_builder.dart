import 'dart:convert';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/invoice_management/domain/entities/invoice_management_entity.dart';
import 'package:coozy_the_cafe/packages/kitchen_management/domain/entities/kitchen_order_entity.dart';

import '../../domain/entities/thermal_printer_config.dart';

/// Builder utility that generates raw ESC/POS command byte buffers
/// for Customer Invoices and Kitchen Order Tickets (KOT).
class EscPosTicketBuilder {
  EscPosTicketBuilder._();

  static final RegExp _controlCharsRegex = RegExp(r'[\x00-\x1F\x7F-\x9F]');

  /// Strips ESC/GS/DLE C0/C1 control sequences and bounds length before
  /// encoding text for raw thermal printers.
  static String sanitizeEscPosText(String? input, {int maxLength = 256}) {
    if (input == null || input.isEmpty) return '';
    final normalized = input
        .replaceAll('\r', ' ')
        .replaceAll('\n', ' ')
        .replaceAll('\t', ' ')
        .replaceAll(_controlCharsRegex, '')
        .trim();
    if (normalized.length <= maxLength) return normalized;
    return normalized.substring(0, maxLength);
  }

  static double _finiteAmount(num? value) {
    if (value == null || !value.isFinite) return 0.0;
    return value.toDouble();
  }

  /// Builds ESC/POS bytes for a Customer Receipt Invoice
  static Future<List<int>> buildCustomerReceiptBytes({
    required InvoiceDetailsEntity details,
    required ThermalPaperSize paperSize,
    String? cafeName,
    String? cafeAddress,
    String? cafePhone,
    String? footerMessage,
  }) async {
    final finalCafeName = sanitizeEscPosText(
      cafeName ?? 'Coozy The Cafe',
      maxLength: 80,
    );
    final finalCafeAddress = sanitizeEscPosText(
      cafeAddress ?? 'G-24, Marvella business hub, Adajan pal, Pal RTO BRTS Rd, Surat, Gujarat 394510',
      maxLength: 200,
    );
    final finalCafePhone = sanitizeEscPosText(
      cafePhone ?? '+91 9974776639',
      maxLength: 40,
    );
    final paper = paperSize == ThermalPaperSize.mm58
        ? PaperSize.mm58
        : PaperSize.mm80;
    final profile = await CapabilityProfile.load();
    final generator = Generator(paper, profile);

    List<int> bytes = [];
    bytes += generator.reset();

    // 1. Header
    bytes += generator.text(
      finalCafeName.isEmpty ? 'Coozy The Cafe' : finalCafeName,
      styles: const PosStyles(
        align: PosAlign.center,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
        bold: true,
      ),
    );
    if (finalCafeAddress.isNotEmpty) {
      bytes += generator.text(
        finalCafeAddress,
        styles: const PosStyles(align: PosAlign.center),
      );
    }
    if (finalCafePhone.isNotEmpty) {
      bytes += generator.text(
        'Tel: $finalCafePhone',
        styles: const PosStyles(align: PosAlign.center),
      );
    }
    bytes += generator.feed(1);
    bytes += generator.text(
      'TAX INVOICE / RECEIPT',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.hr();

    // 2. Metadata (Invoice No, Date, Table, Customer)
    final invoice = details.invoice;
    final String invoiceNumber = sanitizeEscPosText(
      invoice.hashId.isNotEmpty ? invoice.hashId : '#INV-${invoice.id}',
      maxLength: 64,
    );
    final String dateStr =
        invoice.createdDate != null && invoice.createdDate!.isNotEmpty
        ? sanitizeEscPosText(
            core.DateUtil.localFormat(
                  invoice.createdDate,
                  'dd/MM/yyyy HH:mm',
                ) ??
                invoice.createdDate!,
            maxLength: 64,
          )
        : '';

    bytes += generator.row([
      PosColumn(text: 'Inv No:', width: 4, styles: const PosStyles(bold: true)),
      PosColumn(text: invoiceNumber, width: 8),
    ]);
    if (dateStr.isNotEmpty) {
      bytes += generator.row([
        PosColumn(text: 'Date:', width: 4, styles: const PosStyles(bold: true)),
        PosColumn(text: dateStr, width: 8),
      ]);
    }
    final sanitizedTableName = sanitizeEscPosText(
      details.tableName,
      maxLength: 64,
    );
    if (sanitizedTableName.isNotEmpty) {
      bytes += generator.row([
        PosColumn(
          text: 'Table:',
          width: 4,
          styles: const PosStyles(bold: true),
        ),
        PosColumn(text: sanitizedTableName, width: 8),
      ]);
    }
    final sanitizedCustomerName = sanitizeEscPosText(
      invoice.customerName,
      maxLength: 80,
    );
    if (sanitizedCustomerName.isNotEmpty) {
      bytes += generator.row([
        PosColumn(
          text: 'Customer:',
          width: 4,
          styles: const PosStyles(bold: true),
        ),
        PosColumn(text: sanitizedCustomerName, width: 8),
      ]);
    }

    bytes += generator.hr();

    // 3. Items Table Header
    bytes += generator.row([
      PosColumn(text: 'Item', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: 'Qty',
        width: 2,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
      PosColumn(
        text: 'Price',
        width: 4,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);
    bytes += generator.hr(ch: '-');

    // 4. Line Items
    for (final item in details.items) {
      bytes += generator.row([
        PosColumn(
          text: sanitizeEscPosText(item.itemName, maxLength: 80),
          width: 6,
        ),
        PosColumn(
          text: '${item.quantity}',
          width: 2,
          styles: const PosStyles(align: PosAlign.right),
        ),
        PosColumn(
          text: _finiteAmount(item.totalPrice).toStringAsFixed(2),
          width: 4,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr(ch: '-');

    // 5. Financial Summary
    bytes += generator.row([
      PosColumn(text: 'Subtotal:', width: 6),
      PosColumn(
        text: _finiteAmount(invoice.totalCost).toStringAsFixed(2),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    if (invoice.discountAmount > 0 && invoice.discountAmount.isFinite) {
      bytes += generator.row([
        PosColumn(text: 'Discount:', width: 6),
        PosColumn(
          text: '-${invoice.discountAmount.toStringAsFixed(2)}',
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    if (invoice.taxCost > 0 && invoice.taxCost.isFinite) {
      final taxPct = _finiteAmount(invoice.taxPercentage);
      bytes += generator.row([
        PosColumn(text: 'Tax ($taxPct%):', width: 6),
        PosColumn(
          text: invoice.taxCost.toStringAsFixed(2),
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    double tipAmount = 0.0;
    if (invoice.paymentMethodDetails != null &&
        invoice.paymentMethodDetails!.isNotEmpty) {
      try {
        final decoded = jsonDecode(invoice.paymentMethodDetails!);
        if (decoded is Map && decoded['tipAmount'] is num) {
          tipAmount = _finiteAmount(decoded['tipAmount'] as num);
        }
      } catch (_) {}
    }

    if (tipAmount > 0) {
      bytes += generator.row([
        PosColumn(text: 'Tip:', width: 6),
        PosColumn(
          text: tipAmount.toStringAsFixed(2),
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr();
    bytes += generator.row([
      PosColumn(
        text: 'TOTAL AMOUNT:',
        width: 6,
        styles: const PosStyles(bold: true, height: PosTextSize.size1),
      ),
      PosColumn(
        text: _finiteAmount(invoice.netPaymentAmount).toStringAsFixed(2),
        width: 6,
        styles: const PosStyles(
          align: PosAlign.right,
          bold: true,
          height: PosTextSize.size1,
        ),
      ),
    ]);

    final sanitizedPaymentMethod = sanitizeEscPosText(
      invoice.paymentMethodName,
      maxLength: 64,
    );
    if (sanitizedPaymentMethod.isNotEmpty) {
      bytes += generator.row([
        PosColumn(text: 'Paid via:', width: 6),
        PosColumn(
          text: sanitizedPaymentMethod,
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    if (details.paymentTransactions.length > 1) {
      for (final tx in details.paymentTransactions) {
        final label = sanitizeEscPosText(
          tx.paymentMethodName ?? 'Payment',
          maxLength: 48,
        );
        final amt = _finiteAmount(tx.amount).toStringAsFixed(2);
        bytes += generator.row([
          PosColumn(text: '  $label:', width: 6),
          PosColumn(
            text: amt,
            width: 6,
            styles: const PosStyles(align: PosAlign.right),
          ),
        ]);
      }
    }

    bytes += generator.hr();
    bytes += generator.feed(1);
    final sanitizedFooter = sanitizeEscPosText(footerMessage, maxLength: 200);
    if (sanitizedFooter.isNotEmpty) {
      bytes += generator.text(
        sanitizedFooter,
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
    } else {
      bytes += generator.text(
        'Thank you for visiting!',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
      bytes += generator.text(
        'Please visit again',
        styles: const PosStyles(align: PosAlign.center),
      );
    }
    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }

  /// Builds ESC/POS bytes for a Kitchen Station KOT ticket
  static Future<List<int>> buildKitchenTicketBytes({
    required KitchenOrderEntity order,
    required ThermalPaperSize paperSize,
    String? serverName,
    String? remarks,
  }) async {
    final paper = paperSize == ThermalPaperSize.mm58
        ? PaperSize.mm58
        : PaperSize.mm80;
    final profile = await CapabilityProfile.load();
    final generator = Generator(paper, profile);

    List<int> bytes = [];
    bytes += generator.reset();

    // 1. KOT Header
    bytes += generator.text(
      '*** KITCHEN ORDER TICKET ***',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.feed(1);

    // 2. Big Table / Order Identification
    final String tableName = sanitizeEscPosText(
      order.tableNameText != null && order.tableNameText!.isNotEmpty
          ? order.tableNameText!
          : (order.orderType?.toUpperCase() ?? 'TAKEAWAY'),
      maxLength: 64,
    );

    bytes += generator.text(
      tableName.isEmpty ? 'TAKEAWAY' : tableName,
      styles: const PosStyles(
        align: PosAlign.center,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
        bold: true,
      ),
    );

    bytes += generator.hr();

    // 3. Ticket Meta Info
    bytes += generator.row([
      PosColumn(
        text: 'Ticket #:',
        width: 4,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(text: '${order.id}', width: 8),
    ]);

    final String dateStr =
        order.creationDate != null && order.creationDate!.isNotEmpty
        ? sanitizeEscPosText(
            core.DateUtil.localFormat(order.creationDate, 'dd/MM/yyyy HH:mm') ??
                order.creationDate!,
            maxLength: 64,
          )
        : '';
    if (dateStr.isNotEmpty) {
      bytes += generator.row([
        PosColumn(text: 'Time:', width: 4, styles: const PosStyles(bold: true)),
        PosColumn(text: dateStr, width: 8),
      ]);
    }
    final sanitizedOrderType = sanitizeEscPosText(
      order.orderType?.toUpperCase(),
      maxLength: 32,
    );
    if (sanitizedOrderType.isNotEmpty) {
      bytes += generator.row([
        PosColumn(text: 'Type:', width: 4, styles: const PosStyles(bold: true)),
        PosColumn(text: sanitizedOrderType, width: 8),
      ]);
    }
    final sanitizedServerName = sanitizeEscPosText(serverName, maxLength: 64);
    if (sanitizedServerName.isNotEmpty) {
      bytes += generator.row([
        PosColumn(
          text: 'Server:',
          width: 4,
          styles: const PosStyles(bold: true),
        ),
        PosColumn(text: sanitizedServerName, width: 8),
      ]);
    }

    bytes += generator.hr();

    // 4. Items Table Header
    bytes += generator.row([
      PosColumn(text: 'QTY', width: 3, styles: const PosStyles(bold: true)),
      PosColumn(
        text: 'ITEM NAME',
        width: 9,
        styles: const PosStyles(bold: true),
      ),
    ]);
    bytes += generator.hr(ch: '-');

    // 5. Kitchen Items
    for (final item in order.items) {
      bytes += generator.row([
        PosColumn(
          text: '${item.quantity}x',
          width: 3,
          styles: const PosStyles(
            bold: true,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          ),
        ),
        PosColumn(
          text: sanitizeEscPosText(item.itemName, maxLength: 80),
          width: 9,
          styles: const PosStyles(
            bold: true,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          ),
        ),
      ]);

      // Modifiers / Variations
      final varQty = sanitizeEscPosText(item.variationQuantity, maxLength: 32);
      final varUnit = sanitizeEscPosText(item.variationUnit, maxLength: 32);
      if (varQty.isNotEmpty) {
        bytes += generator.row([
          PosColumn(text: '', width: 3),
          PosColumn(text: '> $varQty $varUnit'.trim(), width: 9),
        ]);
      }

      // Remarks / Instructions
      final sanitizedItemRemarks = sanitizeEscPosText(
        item.remarks,
        maxLength: 200,
      );
      if (sanitizedItemRemarks.isNotEmpty) {
        bytes += generator.row([
          PosColumn(text: '', width: 3),
          PosColumn(
            text: '* NOTE: $sanitizedItemRemarks',
            width: 9,
            styles: const PosStyles(bold: true),
          ),
        ]);
      }
    }

    // 6. Global Remarks
    final sanitizedOrderRemarks = sanitizeEscPosText(remarks, maxLength: 256);
    if (sanitizedOrderRemarks.isNotEmpty) {
      bytes += generator.hr(ch: '-');
      bytes += generator.text(
        'ORDER NOTE: $sanitizedOrderRemarks',
        styles: const PosStyles(bold: true),
      );
    }

    bytes += generator.hr();
    bytes += generator.feed(1);
    bytes += generator.text(
      '--- END OF ORDER ---',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }
}
