import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../domain/entities/report_category.dart';
import '../../../domain/entities/report_drill_down.dart';
import '../../bloc/reports_cubit/reports_cubit.dart';
import '../../services/report_export_service.dart';
import 'report_export_data_mapper.dart';
import 'widget/drill_down/report_drill_down_modal.dart';
import 'widget/report_export_sheet.dart';

class ReportDetailActions {
  ReportDetailActions._();

  static void handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(core.AppRoutePath.reportScreenRoute);
    }
  }

  static Future<void> openReportType(
    BuildContext context, {
    required ReportType type,
    String? itemName,
    DateTimeRange? range,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    await context.push(
      core.AppRoutePath.reportDetailRoute(type.slug, itemName: itemName),
      extra: range,
    );
  }

  static Future<void> openAppRoute(
    BuildContext context,
    String routePath, {
    Object? extra,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    await context.push(routePath, extra: extra);
  }

  static Future<void> openAiAssistant(
    BuildContext context, {
    required String initialPrompt,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    await context.push(
      core.AppRoutePath.aiAssistantScreenRoute,
      extra: <String, dynamic>{'initialPrompt': initialPrompt},
    );
  }

  static Future<void> openDrillDown(
    BuildContext context, {
    required ReportDrillDownQuery query,
    DateTimeRange? range,
  }) async {
    HapticFeedback.selectionClick();
    await ReportDrillDownModal.show(context, query: query, range: range);
  }

  static void refreshReport(
    BuildContext context, {
    required ReportCategory category,
    required DateTimeRange? range,
  }) {
    final cubit = context.read<ReportsCubit>();
    if (range != null) {
      cubit.loadReport(category.type, range, itemName: category.filterItemName);
    } else {
      cubit.refresh(category.type);
    }
  }

  static Future<void> exportReport(
    BuildContext context, {
    required ReportsState state,
    required ReportCategory category,
    required DateTimeRange? range,
  }) async {
    final exportData = ReportExportDataMapper.fromState(
      context,
      state: state,
      category: category,
      range: range,
    );
    if (exportData == null ||
        (exportData.rows.isEmpty && exportData.extraSections.isEmpty)) {
      if (!context.mounted) return;
      shared.SnackBarUtils.showWarning(
        context,
        message:
            context.tr(
              shared.LocaleKeys.reportPageEmptyData,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No data found for the selected range',
      );
      return;
    }

    await exportDataWithSheet(
      context,
      exportData: exportData,
      fileSlug: category.id,
    );
  }

  static Future<void> exportDataWithSheet(
    BuildContext context, {
    required ReportExportRowData exportData,
    required String fileSlug,
  }) async {
    if (exportData.rows.isEmpty && exportData.extraSections.isEmpty) {
      if (!context.mounted) return;
      shared.SnackBarUtils.showWarning(
        context,
        message:
            context.tr(
              shared.LocaleKeys.reportPageEmptyData,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No data found for the selected range',
      );
      return;
    }

    final format = await ReportExportSheet.show(context);
    if (format == null || !context.mounted) return;

    final safeBase = fileSlug
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final safeName =
        '${safeBase}_report_${DateTime.now().millisecondsSinceEpoch}';

    final shared.PdfSaveResult result = switch (format) {
      ReportExportFormat.pdf => await ReportExportService.exportToPdf(
        exportData,
        baseFilename: safeName,
      ),
      ReportExportFormat.excel => await ReportExportService.exportToExcel(
        exportData,
        baseFilename: safeName,
      ),
      ReportExportFormat.csv => await ReportExportService.exportToCsv(
        exportData,
        baseFilename: safeName,
      ),
    };

    if (!context.mounted) return;
    if (result.isSuccess) {
      HapticFeedback.lightImpact();
      final successMsg =
          context.tr(
            shared.LocaleKeys.reportPageExportSuccess,
            track: shared.TrackConstants.reportPageTrack,
            params: {'filename': result.filePath ?? 'Report'},
          ) ??
          'Report exported successfully: ${result.filePath ?? 'Report'}';
      shared.SnackBarUtils.showSuccess(context, message: successMsg);
    } else {
      HapticFeedback.heavyImpact();
      final errorMsg =
          context.tr(
            shared.LocaleKeys.reportPageExportFailed,
            track: shared.TrackConstants.reportPageTrack,
            params: {'error': result.errorMessage ?? 'Unknown error'},
          ) ??
          'Export failed: ${result.errorMessage ?? 'Unknown error'}';
      shared.SnackBarUtils.showError(context, message: errorMsg);
    }
  }
}
