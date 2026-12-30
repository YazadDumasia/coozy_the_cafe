import 'package:material_ui/material_ui.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../utils/report_theme_colors.dart';

enum ReportExportFormat { pdf, excel, csv }

class ReportExportSheet extends StatelessWidget {
  const ReportExportSheet({super.key, required this.onSelected});

  final ValueChanged<ReportExportFormat> onSelected;

  static Future<ReportExportFormat?> show(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    final title =
        context.tr(
          shared.LocaleKeys.reportPageExportButton,
          track: shared.TrackConstants.reportPageTrack,
        ) ??
        'Export';
    return shared.showResponsiveModal<ReportExportFormat>(
      context: context,
      title: shared.ResponsiveLayout.isMobile(context) ? null : title,
      maxWidth: 460,
      child: ReportExportSheet(
        onSelected: (format) => Navigator.of(context).pop(format),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 16 ? bottomInset : 16.0;
    final showInlineTitle = shared.ResponsiveLayout.isMobile(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showInlineTitle) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                context.tr(
                      shared.LocaleKeys.reportPageExportButton,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Export',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.picture_as_pdf_rounded, color: scheme.error),
            ),
            title: Text(
              context.tr(
                    shared.LocaleKeys.reportPageExportAsPdf,
                    track: shared.TrackConstants.reportPageTrack,
                  ) ??
                  'Export as PDF',
            ),
            onTap: () => onSelected(ReportExportFormat.pdf),
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ReportThemeColors.positive(context)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.table_chart_rounded,
                color: ReportThemeColors.positive(context),
              ),
            ),
            title: Text(
              context.tr(
                    shared.LocaleKeys.reportPageExportAsExcel,
                    track: shared.TrackConstants.reportPageTrack,
                  ) ??
                  'Export as Excel (.xlsx)',
            ),
            onTap: () => onSelected(ReportExportFormat.excel),
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.file_present_rounded, color: scheme.primary),
            ),
            title: Text(
              context.tr(
                    shared.LocaleKeys.reportPageExportAsCsv,
                    track: shared.TrackConstants.reportPageTrack,
                  ) ??
                  'Export as CSV',
            ),
            onTap: () => onSelected(ReportExportFormat.csv),
          ),
        ],
      ),
    );
  }
}
