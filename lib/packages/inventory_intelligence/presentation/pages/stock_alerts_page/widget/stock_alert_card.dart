import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/inventory_intelligence/domain/entities/stock_alert.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

class StockAlertCard extends StatelessWidget {
  final StockAlert alert;
  final VoidCallback? onReorder;
  final VoidCallback? onDismiss;
  final VoidCallback? onConfigureThreshold;

  const StockAlertCard({
    super.key,
    required this.alert,
    this.onReorder,
    this.onDismiss,
    this.onConfigureThreshold,
  });

  Color _getSeverityColor(ColorScheme colorScheme, AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.outOfStock:
        return colorScheme.error;
      case AlertSeverity.critical:
        return colorScheme.tertiary;
      case AlertSeverity.warning:
        return colorScheme.secondary;
    }
  }

  String _getSeverityLabel(BuildContext context, AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.outOfStock:
        return context.tr(
              shared.LocaleKeys.stockAlertsSeverityOutOfStock,
              track: shared.TrackConstants.stockAlertsPageTrack,
            ) ??
            'OUT OF STOCK';
      case AlertSeverity.critical:
        return context.tr(
              shared.LocaleKeys.stockAlertsSeverityCritical,
              track: shared.TrackConstants.stockAlertsPageTrack,
            ) ??
            'CRITICAL DEFICIT';
      case AlertSeverity.warning:
        return context.tr(
              shared.LocaleKeys.stockAlertsSeverityLow,
              track: shared.TrackConstants.stockAlertsPageTrack,
            ) ??
            'LOW STOCK';
    }
  }

  IconData _getSeverityIcon(AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.outOfStock:
        return Icons.error_outline_rounded;
      case AlertSeverity.critical:
        return Icons.warning_amber_rounded;
      case AlertSeverity.warning:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final severityColor = _getSeverityColor(colorScheme, alert.severity);
    final qtyFmt = NumberFormat('#,##0.##');

    final progress = alert.minThreshold > 0
        ? (alert.currentStock / alert.minThreshold).clamp(0.0, 1.0)
        : 0.0;

    final rawUnit = alert.purchaseUnit?.trim();
    final hasUnit = rawUnit != null && rawUnit.isNotEmpty && rawUnit != 'null';
    final unitName = hasUnit
        ? rawUnit
        : (context.tr(
                shared.LocaleKeys.stockAlertsUnitDefault,
                track: shared.TrackConstants.stockAlertsPageTrack,
              ) ??
              'pcs');
    final unitText = hasUnit ? rawUnit : '';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: severityColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      color: theme.cardColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Severity badge and configure icon
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: severityColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: severityColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getSeverityIcon(alert.severity),
                          size: 14,
                          color: severityColor,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _getSeverityLabel(context, alert.severity),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: severityColor,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (onConfigureThreshold != null)
                  IconButton(
                    icon: const Icon(Icons.tune_rounded, size: 20),
                    tooltip:
                        context.tr(
                          shared.LocaleKeys.stockAlertsThresholdTooltip,
                          track: shared.TrackConstants.stockAlertsPageTrack,
                        ) ??
                        'Adjust Safety Threshold',
                    onPressed: onConfigureThreshold,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // Item Name and Unit
            Row(
              children: [
                Expanded(
                  child: Text(
                    alert.inventoryName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  flex: 0,
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.stockAlertsUnitLabel,
                          track: shared.TrackConstants.stockAlertsPageTrack,
                          params: {'unit': unitName},
                        ) ??
                        'Unit: $unitName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Stock progress indicators
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: RichText(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                          children: [
                            TextSpan(
                              text:
                                  '${context.tr(shared.LocaleKeys.stockAlertsCurrentLabel, track: shared.TrackConstants.stockAlertsPageTrack) ?? 'Current:'} ',
                            ),
                            TextSpan(
                              text: qtyFmt.format(alert.currentStock),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: severityColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        context.tr(
                              shared.LocaleKeys.stockAlertsMinThresholdLabel,
                              track: shared.TrackConstants.stockAlertsPageTrack,
                              params: {
                                'qty': qtyFmt.format(alert.minThreshold),
                              },
                            ) ??
                            'Min Threshold: ${qtyFmt.format(alert.minThreshold)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(severityColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Suggested Reorder details & Action Buttons
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  context
                          .tr(
                            shared.LocaleKeys.stockAlertsDeficitLabel,
                            track: shared.TrackConstants.stockAlertsPageTrack,
                            params: {
                              'qty': qtyFmt.format(alert.deficit),
                              'unit': unitText,
                            },
                          )
                          ?.trim() ??
                      'Deficit: ${qtyFmt.format(alert.deficit)} $unitText'
                          .trim(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onDismiss != null)
                      TextButton(
                        onPressed: onDismiss,
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.commonDismiss,
                                track: shared.TrackConstants.commonTrack,
                              ) ??
                              'Dismiss',
                        ),
                      ),
                    if (onDismiss != null && onReorder != null)
                      const SizedBox(width: 4),
                    if (onReorder != null)
                      Flexible(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: onReorder,
                          icon: const Icon(
                            Icons.shopping_cart_checkout_rounded,
                            size: 16,
                          ),
                          label: Text(
                            context.tr(
                                  shared.LocaleKeys.stockAlertsReorderBtn,
                                  track: shared
                                      .TrackConstants
                                      .stockAlertsPageTrack,
                                ) ??
                                '1-Click Reorder',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
