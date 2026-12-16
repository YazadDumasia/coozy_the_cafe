import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

import 'report_empty_view.dart';
import '../../../../domain/entities/payment_mode_entry.dart';
import '../../../utils/report_theme_colors.dart';

class PaymentModePieChart extends StatelessWidget {
  const PaymentModePieChart({
    super.key,
    required this.entries,
    this.onEntryTap,
  });
  final List<PaymentModeEntry> entries;
  final ValueChanged<PaymentModeEntry>? onEntryTap;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const ReportEmptyView(icon: Icons.payments_rounded);
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = entries.fold<double>(0, (s, e) => s + e.totalAmount);
    return SfCircularChart(
      palette: <Color>[
        scheme.primary,
        ReportThemeColors.accentTeal(context),
        scheme.tertiary,
        ReportThemeColors.info(context),
        ReportThemeColors.warning(context),
        scheme.secondary,
        ReportThemeColors.accentPurple(context),
      ],
      legend: Legend(
        isVisible: true,
        overflowMode: LegendItemOverflowMode.wrap,
        position: LegendPosition.bottom,
        textStyle: theme.textTheme.labelSmall?.copyWith(
          color: scheme.onSurface,
        ),
      ),
      tooltipBehavior: TooltipBehavior(enable: true),
      series: <CircularSeries>[
        DoughnutSeries<PaymentModeEntry, String>(
          dataSource: entries,
          xValueMapper: (PaymentModeEntry e, _) => e.paymentMethodName,
          yValueMapper: (PaymentModeEntry e, _) => e.totalAmount,
          onPointTap: onEntryTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < entries.length) {
                    onEntryTap!(entries[idx]);
                  }
                },
          dataLabelMapper: (PaymentModeEntry e, _) => total > 0
              ? '${(e.totalAmount / total * 100).toStringAsFixed(1)}%'
              : '0%',
          dataLabelSettings: DataLabelSettings(
            isVisible: true,
            labelPosition: ChartDataLabelPosition.outside,
            textStyle: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurface,
            ),
          ),
          innerRadius: '60%',
          animationDuration: 800,
        ),
      ],
    );
  }
}
