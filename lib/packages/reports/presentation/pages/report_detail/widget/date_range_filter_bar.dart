import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

enum DateRangePreset {
  today,
  thisWeek,
  thisMonth,
  last30Days,
  last6Months,
  thisYear,
  custom,
}

class DateRangeFilterBar extends StatefulWidget {
  const DateRangeFilterBar({
    super.key,
    required this.onRangeChanged,
    this.initialPreset = DateRangePreset.last30Days,
    this.initialRange,
  });

  final ValueChanged<DateTimeRange> onRangeChanged;
  final DateRangePreset initialPreset;
  final DateTimeRange? initialRange;

  @override
  State<DateRangeFilterBar> createState() => _DateRangeFilterBarState();
}

class _DateRangeFilterBarState extends State<DateRangeFilterBar> {
  late final ValueNotifier<DateRangePreset> _selectedNotifier;
  late final ValueNotifier<DateTimeRange> _activeRangeNotifier;
  late final ScrollController _scrollController;
  final Map<DateRangePreset, GlobalKey> _chipKeys = {
    for (final preset in DateRangePreset.values) preset: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    final startPreset = _resolveInitialPreset();
    _selectedNotifier = ValueNotifier<DateRangePreset>(startPreset);
    final initialRange = widget.initialRange ?? _rangeFor(startPreset);
    _activeRangeNotifier = ValueNotifier<DateTimeRange>(initialRange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onRangeChanged(_activeRangeNotifier.value);
      _ensureChipVisible(startPreset);
    });
  }

  DateRangePreset _resolveInitialPreset() {
    final provided = widget.initialRange;
    if (provided == null) return widget.initialPreset;
    final today = _rangeFor(DateRangePreset.today);
    if (_isSameDayRange(provided, today)) {
      return DateRangePreset.today;
    }
    for (final preset in DateRangePreset.values) {
      if (preset == DateRangePreset.custom) continue;
      if (_isSameDayRange(provided, _rangeFor(preset))) {
        return preset;
      }
    }
    return DateRangePreset.custom;
  }

  static bool _isSameDayRange(DateTimeRange a, DateTimeRange b) =>
      a.start.year == b.start.year &&
      a.start.month == b.start.month &&
      a.start.day == b.start.day &&
      a.end.year == b.end.year &&
      a.end.month == b.end.month &&
      a.end.day == b.end.day;

  @override
  void dispose() {
    _scrollController.dispose();
    _selectedNotifier.dispose();
    _activeRangeNotifier.dispose();
    super.dispose();
  }

  DateTimeRange _rangeFor(DateRangePreset preset) {
    final now = DateTime.now();
    return switch (preset) {
      DateRangePreset.today => DateTimeRange(
        start: DateUtil.startOfDay(now),
        end: DateUtil.endOfDay(now),
      ),
      DateRangePreset.thisWeek => DateTimeRange(
        start: DateUtil.startOfWeek(now),
        end: DateUtil.endOfDay(now),
      ),
      DateRangePreset.thisMonth => DateTimeRange(
        start: DateUtil.startOfDay(DateTime(now.year, now.month, 1)),
        end: DateUtil.endOfDay(now),
      ),
      DateRangePreset.last30Days => DateTimeRange(
        start: DateUtil.startOfDay(now.subtract(const Duration(days: 29))),
        end: DateUtil.endOfDay(now),
      ),
      DateRangePreset.last6Months => DateTimeRange(
        start: DateUtil.startOfDay(DateTime(now.year, now.month - 5, 1)),
        end: DateUtil.endOfDay(now),
      ),
      DateRangePreset.thisYear => DateTimeRange(
        start: DateUtil.startOfDay(DateTime(now.year, 1, 1)),
        end: DateUtil.endOfDay(now),
      ),
      DateRangePreset.custom => _activeRangeNotifier.value,
    };
  }

  void _ensureChipVisible(DateRangePreset preset) {
    final ctx = _chipKeys[preset]?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignment: 0.5,
      );
    }
  }

  Future<void> _pickCustomRange() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final currentRange = _activeRangeNotifier.value;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final result = await shared.DateRangeFilterDialog.show(
      context: context,
      asBottomSheet: isMobile,
      asPopupDialog: !isMobile,
      initialFromDate: currentRange.start,
      initialToDate: currentRange.end,
      title:
          context.tr(
            shared.LocaleKeys.commonFilterByDate,
            track: shared.TrackConstants.commonTrack,
          ) ??
          'FILTER BY DATE',
    );

    if (result != null && mounted) {
      final normalized = DateTimeRange(
        start: DateUtil.startOfDay(result.fromDate),
        end: DateUtil.endOfDay(result.toDate),
      );
      _selectedNotifier.value = DateRangePreset.custom;
      _activeRangeNotifier.value = normalized;
      widget.onRangeChanged(normalized);
      _ensureChipVisible(DateRangePreset.custom);
    }
  }

  void _select(DateRangePreset preset) {
    HapticFeedback.selectionClick();
    if (preset == DateRangePreset.custom) {
      _pickCustomRange();
      return;
    }
    final nextRange = _rangeFor(preset);
    _selectedNotifier.value = preset;
    _activeRangeNotifier.value = nextRange;
    widget.onRangeChanged(nextRange);
    _ensureChipVisible(preset);
  }

  String _formatActiveRange(BuildContext context, DateTimeRange range) {
    final startStr =
        DateUtil.localFormatDateTime(range.start, DateUtil.dateFormat10) ??
        DateUtil.formatDateLabel(range.start);
    final endStr =
        DateUtil.localFormatDateTime(range.end, DateUtil.dateFormat10) ??
        DateUtil.formatDateLabel(range.end);
    return context.tr(
          shared.LocaleKeys.reportPageDateRangeTo,
          track: shared.TrackConstants.reportPageTrack,
          params: {'start': startStr, 'end': endStr},
        ) ??
        '$startStr to $endStr';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final presets = <(DateRangePreset, String)>[
      (
        DateRangePreset.today,
        context.tr(
              shared.LocaleKeys.reportPagePresetToday,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Today',
      ),
      (
        DateRangePreset.thisWeek,
        context.tr(
              shared.LocaleKeys.reportPagePresetThisWeek,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'This Week',
      ),
      (
        DateRangePreset.thisMonth,
        context.tr(
              shared.LocaleKeys.reportPagePresetThisMonth,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'This Month',
      ),
      (
        DateRangePreset.last30Days,
        context.tr(
              shared.LocaleKeys.reportPagePresetLast30Days,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Last 30 Days',
      ),
      (
        DateRangePreset.last6Months,
        context.tr(
              shared.LocaleKeys.reportPagePresetLast6Months,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Last 6 Months',
      ),
      (
        DateRangePreset.thisYear,
        context.tr(
              shared.LocaleKeys.reportPagePresetThisYear,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'This Year',
      ),
      (
        DateRangePreset.custom,
        context.tr(
              shared.LocaleKeys.reportPagePresetCustom,
              track: shared.TrackConstants.reportPageTrack,
            ) ??
            'Custom',
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ValueListenableBuilder<DateRangePreset>(
          valueListenable: _selectedNotifier,
          builder: (context, selectedPreset, _) {
            return SizedBox(
              height: 48,
              child: ListView.separated(
                controller: _scrollController,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                itemCount: presets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final (preset, label) = presets[index];
                  return KeyedSubtree(
                    key: _chipKeys[preset],
                    child: _buildChip(
                      theme,
                      label,
                      preset,
                      selectedPreset,
                      scheme,
                    ),
                  );
                },
              ),
            );
          },
        ),
        ValueListenableBuilder<DateTimeRange>(
          valueListenable: _activeRangeNotifier,
          builder: (context, range, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: InkWell(
                onTap: _pickCustomRange,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.date_range_rounded,
                        size: 14,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _formatActiveRange(context, range),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildChip(
    ThemeData theme,
    String label,
    DateRangePreset preset,
    DateRangePreset selectedPreset,
    ColorScheme scheme,
  ) {
    final isSelected = selectedPreset == preset;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => _select(preset),
      selectedColor: scheme.primary.withValues(alpha: 0.18),
      checkmarkColor: scheme.primary,
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: isSelected ? scheme.primary : scheme.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? scheme.primary : scheme.outlineVariant,
      ),
    );
  }
}
