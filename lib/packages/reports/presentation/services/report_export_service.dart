import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xls;
import 'package:coozy_the_cafe/packages/business_profile/coozy_business_profile.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../domain/entities/report_drill_down.dart';

enum ReportColumnFormat { text, count, currency, decimal, percent }

class ReportExportSection {
  const ReportExportSection({
    required this.title,
    required this.headers,
    required this.rows,
    this.columnFormats,
  });

  final String title;
  final List<String> headers;
  final List<List<dynamic>> rows;
  final List<ReportColumnFormat>? columnFormats;
}

class ReportExportRowData {
  const ReportExportRowData({
    required this.headers,
    required this.rows,
    required this.reportTitle,
    this.dateRangeStr,
    this.columnFormats,
    this.extraSections = const [],
    this.drillDownQueries,
    this.dateRangePrefix = 'Date Range',
    this.periodPrefix = 'Period',
    this.generatedPrefix = 'Generated',
  });

  final String reportTitle;
  final String? dateRangeStr;
  final List<String> headers;
  final List<List<dynamic>> rows;
  final List<ReportColumnFormat>? columnFormats;
  final List<ReportExportSection> extraSections;
  final List<ReportDrillDownQuery?>? drillDownQueries;
  final String dateRangePrefix;
  final String periodPrefix;
  final String generatedPrefix;
}

final RegExp _pureNumericCsvPattern = RegExp(r'^-?\d+(?:\.\d+)?$');

/// Neutralizes CSV/spreadsheet formula injection (`=`, `+`, `-`, `@`, `\t`, `\r`)
/// on non-numeric cells while preserving plain negative numbers.
String sanitizeCsvCell(dynamic value) {
  final raw = value?.toString() ?? '';
  if (raw.isEmpty) return '';
  final trimmedLeft = raw.trimLeft();
  if (trimmedLeft.isEmpty) return raw;
  final first = trimmedLeft[0];
  if ((first == '=' ||
          first == '+' ||
          first == '-' ||
          first == '@' ||
          raw[0] == '\t' ||
          raw[0] == '\r') &&
      !_pureNumericCsvPattern.hasMatch(raw.trim())) {
    return "'$raw";
  }
  return raw;
}

Uint8List _encodeCsvBytes(List<List<dynamic>> csvContent) {
  final sanitized = csvContent
      .map((row) => row.map(sanitizeCsvCell).toList(growable: false))
      .toList(growable: false);
  final csvString = csv.encode(sanitized);
  final encoded = utf8.encode(csvString);
  return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...encoded]);
}

class ReportExportService {
  static String? _cachedCountLocale;
  static NumberFormat? _cachedCountFormat;
  static String? _cachedDecimalLocale;
  static NumberFormat? _cachedDecimalFormat;
  static final RegExp _invalidSheetChars = RegExp(r'[:\\/?*\[\]]');

  static NumberFormat _countFormatter() {
    final loc = Intl.defaultLocale ?? Intl.systemLocale;
    if (_cachedCountFormat == null || _cachedCountLocale != loc) {
      _cachedCountLocale = loc;
      _cachedCountFormat = NumberFormat.decimalPattern();
    }
    return _cachedCountFormat!;
  }

  static NumberFormat _decimalFormatter() {
    final loc = Intl.defaultLocale ?? Intl.systemLocale;
    if (_cachedDecimalFormat == null || _cachedDecimalLocale != loc) {
      _cachedDecimalLocale = loc;
      _cachedDecimalFormat = NumberFormat('#,##0.##');
    }
    return _cachedDecimalFormat!;
  }

  static String formatCellValue(
    dynamic value, {
    ReportColumnFormat format = ReportColumnFormat.text,
  }) {
    if (value == null) return '—';
    if (value is num) {
      switch (format) {
        case ReportColumnFormat.currency:
          return core.CurrencyFormatter.format(value: value);
        case ReportColumnFormat.count:
          return _countFormatter().format(value.round());
        case ReportColumnFormat.decimal:
          return _decimalFormatter().format(value);
        case ReportColumnFormat.percent:
          return '${value.toStringAsFixed(1)}%';
        case ReportColumnFormat.text:
          return value is double
              ? (value == value.truncateToDouble()
                    ? value.toInt().toString()
                    : value.toStringAsFixed(2))
              : value.toString();
      }
    }
    final str = value.toString().trim();
    if (str.isEmpty || str == 'null') return '—';
    return str;
  }

  static String _sanitizeExcelSheetName(String raw, Set<String> usedNames) {
    var cleaned = raw.replaceAll(_invalidSheetChars, ' ').trim();
    if (cleaned.isEmpty) cleaned = 'Report';
    if (cleaned.length > 31) cleaned = cleaned.substring(0, 31).trim();

    var candidate = cleaned;
    var suffix = 2;
    while (usedNames.contains(candidate.toLowerCase())) {
      final tag = ' ($suffix)';
      final maxBase = 31 - tag.length;
      final base = cleaned.length > maxBase
          ? cleaned.substring(0, maxBase).trim()
          : cleaned;
      candidate = '$base$tag';
      suffix++;
    }
    usedNames.add(candidate.toLowerCase());
    return candidate;
  }

  static Future<String> _resolveCafeName() async {
    try {
      final sl = GetIt.instance;
      if (sl.isRegistered<GetBusinessProfileUseCase>()) {
        final result = await sl<GetBusinessProfileUseCase>()();
        final resolved = result.fold<String>(
          (_) => 'Coozy The Cafe',
          (profile) => profile.cafeName.trim().isNotEmpty
              ? profile.cafeName.trim()
              : 'Coozy The Cafe',
        );
        return resolved;
      }
    } catch (_) {}
    return 'Coozy The Cafe';
  }

  static List<dynamic> _formatExportRow(
    List<dynamic> row,
    List<ReportColumnFormat>? formats,
  ) {
    return List.generate(row.length, (c) {
      final fmt = (formats != null && c < formats.length)
          ? formats[c]
          : ReportColumnFormat.text;
      final val = row[c];
      if (fmt == ReportColumnFormat.text && val is! num) {
        return val?.toString() ?? '—';
      }
      return formatCellValue(val, format: fmt);
    });
  }

  /// Public test/caller hook for CSV formula-injection neutralization.
  static String sanitizeCsvValue(dynamic value) => sanitizeCsvCell(value);

  /// Export tabular data (and optional extra sections) to UTF-8 CSV with BOM.
  static Future<shared.PdfSaveResult> exportToCsv(
    ReportExportRowData data, {
    required String baseFilename,
  }) async {
    try {
      final List<List<dynamic>> csvContent = [
        [data.reportTitle],
        if (data.dateRangeStr != null)
          ['${data.dateRangePrefix}: ${data.dateRangeStr}'],
        [],
        data.headers,
        ...data.rows.map((r) => _formatExportRow(r, data.columnFormats)),
      ];

      for (final section in data.extraSections) {
        if (section.rows.isEmpty) continue;
        csvContent.addAll([
          [],
          [section.title],
          section.headers,
          ...section.rows.map(
            (r) => _formatExportRow(r, section.columnFormats),
          ),
        ]);
      }

      final bytes = csvContent.length > 500
          ? await compute(_encodeCsvBytes, csvContent)
          : _encodeCsvBytes(csvContent);
      final filename = '$baseFilename.csv';

      return await shared.PdfSaveHelper.saveAndDownloadPdf(
        bytes: bytes,
        filename: filename,
      );
    } catch (e) {
      return shared.PdfSaveResult.failure(e.toString());
    }
  }

  /// Export tabular data to Excel (.xlsx) using syncfusion_flutter_xlsio.
  static Future<shared.PdfSaveResult> exportToExcel(
    ReportExportRowData data, {
    required String baseFilename,
  }) async {
    xls.Workbook? workbook;
    try {
      workbook = xls.Workbook();
      final usedSheetNames = <String>{};

      void writeSheet(
        xls.Worksheet sheet, {
        required String title,
        String? dateRangeStr,
        required List<String> headers,
        required List<List<dynamic>> rows,
        List<ReportColumnFormat>? columnFormats,
      }) {
        int currentRow = 1;

        sheet.getRangeByIndex(currentRow, 1).setText(title);
        sheet.getRangeByIndex(currentRow, 1).cellStyle.bold = true;
        sheet.getRangeByIndex(currentRow, 1).cellStyle.fontSize = 14;
        currentRow++;

        if (dateRangeStr != null) {
          sheet
              .getRangeByIndex(currentRow, 1)
              .setText('${data.dateRangePrefix}: $dateRangeStr');
          sheet.getRangeByIndex(currentRow, 1).cellStyle.italic = true;
          currentRow++;
        }
        currentRow++;

        for (int c = 0; c < headers.length; c++) {
          final cell = sheet.getRangeByIndex(currentRow, c + 1);
          cell.setText(headers[c]);
          cell.cellStyle.bold = true;
          cell.cellStyle.backColor = '#EEEEEE';
        }
        currentRow++;

        for (final row in rows) {
          for (int c = 0; c < row.length; c++) {
            final cell = sheet.getRangeByIndex(currentRow, c + 1);
            final val = row[c];
            final fmt = (columnFormats != null && c < columnFormats.length)
                ? columnFormats[c]
                : ReportColumnFormat.text;
            if (val is num) {
              cell.setNumber(val.toDouble());
              if (fmt == ReportColumnFormat.currency) {
                cell.numberFormat =
                    '${core.CurrencyFormatter.activeSymbol}#,##0.00';
              } else if (fmt == ReportColumnFormat.count) {
                cell.numberFormat = '#,##0';
              } else if (fmt == ReportColumnFormat.percent) {
                cell.setText('${val.toStringAsFixed(1)}%');
              }
            } else {
              cell.setText(val?.toString() ?? '');
            }
          }
          currentRow++;
        }

        for (int c = 0; c < headers.length; c++) {
          sheet.autoFitColumn(c + 1);
        }
      }

      final primarySheet = workbook.worksheets[0];
      primarySheet.name = _sanitizeExcelSheetName(
        data.reportTitle,
        usedSheetNames,
      );
      writeSheet(
        primarySheet,
        title: data.reportTitle,
        dateRangeStr: data.dateRangeStr,
        headers: data.headers,
        rows: data.rows,
        columnFormats: data.columnFormats,
      );

      for (final section in data.extraSections) {
        if (section.rows.isEmpty) continue;
        final extraSheet = workbook.worksheets.add();
        extraSheet.name = _sanitizeExcelSheetName(
          section.title,
          usedSheetNames,
        );
        writeSheet(
          extraSheet,
          title: section.title,
          dateRangeStr: data.dateRangeStr,
          headers: section.headers,
          rows: section.rows,
          columnFormats: section.columnFormats,
        );
      }

      final List<int> bytesList = workbook.saveAsStream();
      final bytes = Uint8List.fromList(bytesList);
      final filename = '$baseFilename.xlsx';

      return await shared.PdfSaveHelper.saveAndDownloadPdf(
        bytes: bytes,
        filename: filename,
      );
    } catch (e) {
      return shared.PdfSaveResult.failure(e.toString());
    } finally {
      workbook?.dispose();
    }
  }

  /// Export tabular data to PDF document using Syncfusion Flutter PDF.
  static Future<shared.PdfSaveResult> exportToPdf(
    ReportExportRowData data, {
    required String baseFilename,
  }) async {
    PdfDocument? document;
    try {
      final cafeName = await _resolveCafeName();
      document = PdfDocument();
      document.pageSettings.orientation = PdfPageOrientation.landscape;
      document.pageSettings.margins.all = 24;

      Uint8List? fontBytes;
      Uint8List? boldFontBytes;
      try {
        final fontByteData = await rootBundle.load(
          'assets/font/BwAletaNo10/BwAletaNo10_Regular.ttf',
        );
        fontBytes = fontByteData.buffer.asUint8List();
        final boldFontByteData = await rootBundle.load(
          'assets/font/BwAletaNo10/BwAletaNo10_Bold.ttf',
        );
        boldFontBytes = boldFontByteData.buffer.asUint8List();
      } catch (_) {
        fontBytes = null;
        boldFontBytes = null;
      }

      PdfFont regularFont(double size) => fontBytes != null
          ? PdfTrueTypeFont(fontBytes, size)
          : PdfStandardFont(PdfFontFamily.helvetica, size);

      PdfFont boldFont(double size) => boldFontBytes != null
          ? PdfTrueTypeFont(boldFontBytes, size)
          : (fontBytes != null
                ? PdfTrueTypeFont(fontBytes, size)
                : PdfStandardFont(
                    PdfFontFamily.helvetica,
                    size,
                    style: PdfFontStyle.bold,
                  ));

      final page = document.pages.add();
      final graphics = page.graphics;
      final clientSize = page.getClientSize();
      final generatedStr =
          core.DateUtil.dateToString(
            DateTime.now(),
            core.DateUtil.dateFormat3,
          ) ??
          '';

      graphics.drawString(
        cafeName,
        boldFont(16),
        brush: PdfBrushes.black,
        bounds: Rect.fromLTWH(0, 0, clientSize.width - 190, 20),
      );
      graphics.drawString(
        '${data.generatedPrefix}: $generatedStr',
        regularFont(8.5),
        brush: PdfSolidBrush(PdfColor(117, 117, 117)),
        bounds: Rect.fromLTWH(clientSize.width - 190, 0, 190, 16),
        format: PdfStringFormat(alignment: PdfTextAlignment.right),
      );

      graphics.drawString(
        data.reportTitle,
        boldFont(12),
        brush: PdfSolidBrush(PdfColor(55, 71, 79)),
        bounds: Rect.fromLTWH(0, 22, clientSize.width, 16),
      );

      double startY = 42;
      if (data.dateRangeStr != null) {
        graphics.drawString(
          '${data.periodPrefix}: ${data.dateRangeStr}',
          regularFont(9),
          brush: PdfSolidBrush(PdfColor(97, 97, 97)),
          bounds: Rect.fromLTWH(0, startY, clientSize.width, 14),
        );
        startY += 18;
      } else {
        startY += 4;
      }

      void drawSectionGrid(
        PdfPage targetPage, {
        required double topY,
        required List<String> headers,
        required List<List<dynamic>> rows,
        List<ReportColumnFormat>? columnFormats,
      }) {
        if (headers.isEmpty) return;
        final grid = PdfGrid();
        grid.style.font = regularFont(8.5);
        grid.columns.add(count: headers.length);

        final headerRow = grid.headers.add(1)[0];
        headerRow.style.font = boldFont(9);
        headerRow.style.backgroundBrush = PdfSolidBrush(PdfColor(69, 90, 100));
        headerRow.style.textBrush = PdfBrushes.white;

        for (int c = 0; c < headers.length; c++) {
          headerRow.cells[c].value = headers[c];
        }

        for (final rowData in rows) {
          final gridRow = grid.rows.add();
          final formatted = _formatExportRow(rowData, columnFormats);
          for (int c = 0; c < formatted.length; c++) {
            if (c < grid.columns.count) {
              gridRow.cells[c].value = formatted[c]?.toString() ?? '';
            }
          }
        }

        for (int r = 0; r < grid.rows.count; r++) {
          if (r % 2 == 1) {
            grid.rows[r].style.backgroundBrush = PdfSolidBrush(
              PdfColor(245, 245, 245),
            );
          }
        }

        grid.draw(page: targetPage, bounds: Rect.fromLTWH(0, topY, 0, 0));
      }

      drawSectionGrid(
        page,
        topY: startY,
        headers: data.headers,
        rows: data.rows,
        columnFormats: data.columnFormats,
      );

      for (final section in data.extraSections) {
        if (section.rows.isEmpty) continue;
        final nextPage = document.pages.add();
        nextPage.graphics.drawString(
          section.title,
          boldFont(12),
          brush: PdfSolidBrush(PdfColor(55, 71, 79)),
          bounds: Rect.fromLTWH(0, 0, nextPage.getClientSize().width, 18),
        );
        drawSectionGrid(
          nextPage,
          topY: 24,
          headers: section.headers,
          rows: section.rows,
          columnFormats: section.columnFormats,
        );
      }

      final bytes = Uint8List.fromList(document.saveSync());
      final filename = '$baseFilename.pdf';

      return await shared.PdfSaveHelper.saveAndDownloadPdf(
        bytes: bytes,
        filename: filename,
      );
    } catch (e) {
      return shared.PdfSaveResult.failure(e.toString());
    } finally {
      document?.dispose();
    }
  }
}
