import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import 'report_empty_view.dart';
import '../../../../domain/entities/expenditure_summary_entry.dart';
import '../../../utils/report_theme_colors.dart';

class ExpenditureSummaryPieChart extends StatefulWidget {
  const ExpenditureSummaryPieChart({
    super.key,
    required this.entries,
    this.onSliceTap,
  });
  final List<ExpenditureSummaryEntry> entries;
  final void Function(String categoryName, String type)? onSliceTap;

  @override
  State<ExpenditureSummaryPieChart> createState() =>
      _ExpenditureSummaryPieChartState();
}

class _ExpenditureSummaryPieChartState
    extends State<ExpenditureSummaryPieChart> {
  late List<_AggregatedExpenditure> _aggregated;
  late double _total;

  @override
  void initState() {
    super.initState();
    _rebuildData();
  }

  @override
  void didUpdateWidget(covariant ExpenditureSummaryPieChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.entries, widget.entries)) {
      _rebuildData();
    }
  }

  void _rebuildData() {
    if (widget.entries.isEmpty) {
      _aggregated = const [];
      _total = 0;
      return;
    }
    // Aggregate by category & type across periods
    final Map<String, _AggregatedExpenditure> categoryTotals = {};
    for (final e in widget.entries) {
      final key = '${e.categoryName} (${e.type})';
      final existing = categoryTotals[key];
      if (existing == null) {
        categoryTotals[key] = _AggregatedExpenditure(
          name: key,
          categoryName: e.categoryName,
          type: e.type,
          amount: e.totalAmount,
        );
      } else {
        categoryTotals[key] = _AggregatedExpenditure(
          name: key,
          categoryName: e.categoryName,
          type: e.type,
          amount: existing.amount + e.totalAmount,
        );
      }
    }
    _aggregated = categoryTotals.values.toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    _total = _aggregated.fold<double>(0, (s, e) => s + e.amount);
  }

  @override
  Widget build(BuildContext context) {
    if (_aggregated.isEmpty) {
      return ReportEmptyView(
        icon: Icons.account_balance_wallet_outlined,
        title:
            context.tr(
              shared.LocaleKeys.reportPageEmptyExpenditureTitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No Expenditure Recorded',
        subtitle:
            context.tr(
              shared.LocaleKeys.reportPageEmptyExpenditureSubtitle,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'No expense or expenditure entries found for the selected date range.',
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final aggregated = _aggregated;
    final total = _total;
    return SfCircularChart(
      palette: <Color>[
        scheme.primary,
        ReportThemeColors.warning(context),
        scheme.tertiary,
        ReportThemeColors.accentTeal(context),
        ReportThemeColors.info(context),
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
        DoughnutSeries<_AggregatedExpenditure, String>(
          dataSource: aggregated,
          xValueMapper: (_AggregatedExpenditure e, _) => e.name,
          yValueMapper: (_AggregatedExpenditure e, _) => e.amount,
          onPointTap: widget.onSliceTap == null
              ? null
              : (details) {
                  final idx = details.pointIndex;
                  if (idx != null && idx >= 0 && idx < aggregated.length) {
                    final item = aggregated[idx];
                    widget.onSliceTap!(item.categoryName, item.type);
                  }
                },
          dataLabelMapper: (_AggregatedExpenditure e, _) => total > 0
              ? '${(e.amount / total * 100).toStringAsFixed(1)}%'
              : '0%',
          dataLabelSettings: DataLabelSettings(
            isVisible: aggregated.length <= 15,
            labelPosition: ChartDataLabelPosition.outside,
            textStyle: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurface,
            ),
          ),
          innerRadius: '55%',
          animationDuration: 800,
        ),
      ],
    );
  }
}

class _AggregatedExpenditure {
  const _AggregatedExpenditure({
    required this.name,
    required this.categoryName,
    required this.type,
    required this.amount,
  });
  final String name;
  final String categoryName;
  final String type;
  final double amount;
}
