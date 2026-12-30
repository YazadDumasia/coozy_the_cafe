import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../../domain/entities/demand_insights.dart';
import '../../../../utils/report_theme_colors.dart';
import '../report_chart_helpers.dart';
import 'insights_what_if_models.dart';

class InsightsExecutiveBriefCard extends StatelessWidget {
  const InsightsExecutiveBriefCard({
    super.key,
    required this.insights,
    required this.params,
    required this.snapshot,
    required this.onParamsChanged,
    this.onAskAiAssistant,
  });

  final DemandInsights insights;
  final InsightsSimulationParams params;
  final InsightsSimulationSnapshot snapshot;
  final ValueChanged<InsightsSimulationParams> onParamsChanged;
  final ValueChanged<String>? onAskAiAssistant;

  bool get _supportsOnDeviceAi =>
      !kIsWeb &&
      onAskAiAssistant != null &&
      (core.PlatformUtils.isMobileApp() || core.PlatformUtils.isMacOS());

  void _copyBrief(BuildContext context) {
    final text = buildInsightsBriefPrompt(context, insights, snapshot, params);
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    shared.SnackBarUtils.showSuccess(
      context,
      message: ReportChartHelpers.tr(
        context,
        shared.LocaleKeys.reportPageAiBriefCopied,
        'Executive insights brief copied to clipboard',
      ),
    );
  }

  void _previewBriefModal(BuildContext context) {
    final text = buildInsightsBriefPrompt(context, insights, snapshot, params);
    FocusManager.instance.primaryFocus?.unfocus();
    shared.showResponsiveModal<void>(
      context: context,
      maxWidth: 620,
      title: ReportChartHelpers.tr(
        context,
        shared.LocaleKeys.reportPageAiBriefPreviewTitle,
        'Executive Insights Brief',
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SelectableText(
              text,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _copyBrief(context);
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: Text(
                    ReportChartHelpers.tr(
                      context,
                      shared.LocaleKeys.reportPageAiCopyBriefBtn,
                      'Copy Brief',
                    ),
                  ),
                ),
                if (_supportsOnDeviceAi)
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onAskAiAssistant!(text);
                    },
                    icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(
                      ReportChartHelpers.tr(
                        context,
                        shared.LocaleKeys.reportPageAiAskAssistantBtn,
                        'Ask AI Assistant',
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final positiveColor = ReportThemeColors.positive(context);
    final warningColor = ReportThemeColors.warning(context);
    final infoColor = ReportThemeColors.info(context);
    final countFmt = NumberFormat.decimalPattern();
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final signals = insights.briefSignals;
    final briefText = buildInsightsBriefPrompt(
      context,
      insights,
      snapshot,
      params,
    );

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiBriefTitle,
                          'Daily Executive Brief',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiBriefSubtitle,
                          'Automated priorities, risks & What-If scenario planner',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _previewBriefModal(context),
                      icon: const Icon(Icons.visibility_outlined, size: 16),
                      label: Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiPreviewBriefBtn,
                          'Preview Brief',
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _copyBrief(context),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: Text(
                        ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiCopyBriefBtn,
                          'Copy Brief',
                        ),
                      ),
                    ),
                    if (_supportsOnDeviceAi)
                      FilledButton.icon(
                        onPressed: () => onAskAiAssistant!(briefText),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                        label: Text(
                          ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageAiAskAssistantBtn,
                            'Ask AI Assistant',
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (signals.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  ReportChartHelpers.tr(
                    context,
                    shared.LocaleKeys.reportPageAiBriefEmpty,
                    'Record sales, inventory items, or reservations to generate your daily brief.',
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final sig in signals)
                    _BriefSignalChip(
                      signal: sig,
                      positiveColor: positiveColor,
                      warningColor: warningColor,
                      infoColor: infoColor,
                    ),
                ],
              ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: params.isModified
                      ? scheme.primary.withValues(alpha: 0.5)
                      : scheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.tune_rounded, size: 17, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ReportChartHelpers.tr(
                            context,
                            shared.LocaleKeys.reportPageAiSimTitle,
                            'What-If Scenario Simulator',
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (params.isModified)
                        TextButton.icon(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            onParamsChanged(const InsightsSimulationParams());
                          },
                          icon: const Icon(Icons.restart_alt_rounded, size: 16),
                          label: Text(
                            ReportChartHelpers.tr(
                              context,
                              shared.LocaleKeys.reportPageAiSimReset,
                              'Reset',
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (isMobile) ...[
                    _buildDemandSlider(context, theme, scheme),
                    const SizedBox(height: 6),
                    _buildBufferSlider(context, theme, scheme),
                  ] else
                    Row(
                      children: [
                        Expanded(
                          child: _buildDemandSlider(context, theme, scheme),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildBufferSlider(context, theme, scheme),
                        ),
                      ],
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      _SimOutputPill(
                        label: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiForecastTitle,
                          '7-Day Forecast',
                        ),
                        value: core.CurrencyFormatter.format(
                          value: snapshot.sevenDayProjectedRevenue,
                          decimalDigits: 0,
                        ),
                        accent: scheme.primary,
                      ),
                      _SimOutputPill(
                        label: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiSimTomorrowOrders,
                          'Tomorrow Orders',
                        ),
                        value: countFmt.format(
                          snapshot.projectedTomorrowOrders,
                        ),
                        accent: infoColor,
                      ),
                      _SimOutputPill(
                        label: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiSimStockoutsLabel,
                          'At Risk (${params.bufferDays}d)',
                          params: {'days': '${params.bufferDays}'},
                        ),
                        value: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiItemsCount,
                          '${countFmt.format(snapshot.urgentStockoutCount)} Items',
                          params: {
                            'count': countFmt.format(
                              snapshot.urgentStockoutCount,
                            ),
                          },
                        ),
                        accent: snapshot.urgentStockoutCount > 0
                            ? scheme.error
                            : positiveColor,
                      ),
                      _SimOutputPill(
                        label: ReportChartHelpers.tr(
                          context,
                          shared.LocaleKeys.reportPageAiSimEstReorder,
                          'Est. Reorder',
                        ),
                        value: core.CurrencyFormatter.format(
                          value: snapshot.estimatedReorderTotalCost,
                          decimalDigits: 0,
                        ),
                        accent: warningColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDemandSlider(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiSimDemandShiftLabel,
            'Demand Shift: ${params.shiftLabel}',
            params: {'shift': params.shiftLabel},
          ),
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Slider(
          value: params.demandShiftPct.toDouble(),
          min: -30,
          max: 50,
          divisions: 16,
          label: params.shiftLabel,
          onChanged: (v) =>
              onParamsChanged(params.copyWith(demandShiftPct: v.round())),
        ),
      ],
    );
  }

  Widget _buildBufferSlider(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ReportChartHelpers.tr(
            context,
            shared.LocaleKeys.reportPageAiSimBufferLabel,
            'Safety Buffer: ${params.bufferDays}d (${params.targetCoverageDays}d cover)',
            params: {
              'days': '${params.bufferDays}',
              'cover': '${params.targetCoverageDays}',
            },
          ),
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Slider(
          value: params.bufferDays.toDouble(),
          min: 1,
          max: 14,
          divisions: 13,
          label: '${params.bufferDays}d',
          onChanged: (v) =>
              onParamsChanged(params.copyWith(bufferDays: v.round())),
        ),
      ],
    );
  }
}

class _BriefSignalChip extends StatelessWidget {
  const _BriefSignalChip({
    required this.signal,
    required this.positiveColor,
    required this.warningColor,
    required this.infoColor,
  });

  final InsightsBriefSignal signal;
  final Color positiveColor;
  final Color warningColor;
  final Color infoColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (color, icon) = switch (signal.severity) {
      InsightsBriefSeverity.critical => (
        scheme.error,
        Icons.warning_amber_rounded,
      ),
      InsightsBriefSeverity.warning => (
        warningColor,
        Icons.priority_high_rounded,
      ),
      InsightsBriefSeverity.positive => (
        positiveColor,
        Icons.check_circle_outline_rounded,
      ),
      InsightsBriefSeverity.info => (infoColor, Icons.insights_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              formatBriefSignalText(context, signal),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SimOutputPill extends StatelessWidget {
  const _SimOutputPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
