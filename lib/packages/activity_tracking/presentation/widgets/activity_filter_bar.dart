import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/activity_tracking_models.dart';
import 'activity_ui_helpers.dart';

class ActivityFilterBar extends StatelessWidget {
  const ActivityFilterBar({
    super.key,
    required this.filter,
    required this.searchController,
    required this.showDirectionSelector,
    required this.canDeleteLogs,
    required this.onSearchChanged,
    required this.onSearchClear,
    required this.onDirectionChanged,
    required this.onOperationChanged,
    required this.onModuleChanged,
    required this.onDatePresetSelected,
    required this.onPickCustomDateRange,
    required this.onClearFilters,
    this.onPurgePressed,
  });

  final ActivityFilter filter;
  final TextEditingController searchController;
  final bool showDirectionSelector;
  final bool canDeleteLogs;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchClear;
  final ValueChanged<ActivityHistoryDirection> onDirectionChanged;
  final ValueChanged<ActivityOperationType> onOperationChanged;
  final ValueChanged<ActivityModule> onModuleChanged;
  final ValueChanged<ActivityDatePreset> onDatePresetSelected;
  final VoidCallback onPickCustomDateRange;
  final VoidCallback onClearFilters;
  final VoidCallback? onPurgePressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const t = shared.TrackConstants.activityTrackingPageTrack;

    final customRangeText =
        filter.datePreset == ActivityDatePreset.custom &&
            filter.fromDayKey != null &&
            filter.toDayKey != null
        ? '${filter.fromDayKey} → ${filter.toDayKey}'
        : (context.tr(shared.LocaleKeys.activityTrackingDateCustom, track: t) ??
              'Custom Range');

    final searchField = TextField(
      controller: searchController,
      onChanged: onSearchChanged,
      decoration: InputDecoration(
        isDense: true,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        hintText:
            context.tr(
              shared.LocaleKeys.activityTrackingSearchHint,
              track: t,
            ) ??
            'Search user, action, item, or reference...',
        suffixIcon: (filter.searchQuery?.isNotEmpty ?? false)
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: onSearchClear,
                icon: const Icon(Icons.close_rounded, size: 18),
              )
            : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    final moduleDropdown = DropdownButtonFormField<ActivityModule>(
      initialValue: filter.module,
      isExpanded: true,
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      items: ActivityModule.values
          .map(
            (m) => DropdownMenuItem<ActivityModule>(
              value: m,
              child: Text(
                ActivityUiHelpers.moduleLabel(context, m),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(growable: false),
      onChanged: (val) {
        if (val != null) onModuleChanged(val);
      },
    );

    final purgeButton = (canDeleteLogs && onPurgePressed != null)
        ? OutlinedButton.icon(
            onPressed: onPurgePressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.error,
              side: BorderSide(
                color: colorScheme.error.withValues(alpha: 0.45),
              ),
              minimumSize: const Size(0, 42),
            ),
            icon: const Icon(Icons.delete_sweep_outlined, size: 18),
            label: Text(
              context.tr(
                    shared.LocaleKeys.activityTrackingPurgeBtn,
                    track: t,
                  ) ??
                  'Purge Logs',
            ),
          )
        : null;

    final wideControlsRow = Row(
      children: [
        Expanded(child: searchField),
        const SizedBox(width: 8),
        SizedBox(width: 180, child: moduleDropdown),
        if (purgeButton != null) ...[const SizedBox(width: 8), purgeButton],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        shared.ResponsiveLayout(
          mobile: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: moduleDropdown),
                  if (purgeButton != null) ...[
                    const SizedBox(width: 8),
                    purgeButton,
                  ],
                ],
              ),
            ],
          ),
          tablet: wideControlsRow,
          desktop: wideControlsRow,
        ),
        const SizedBox(height: 10),
        if (showDirectionSelector) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<ActivityHistoryDirection>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ActivityHistoryDirection.all,
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.activityTrackingDirectionAll,
                          track: t,
                        ) ??
                        'All Activity',
                  ),
                ),
                ButtonSegment(
                  value: ActivityHistoryDirection.byUser,
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.activityTrackingDirectionByUser,
                          track: t,
                        ) ??
                        'Done by User',
                  ),
                ),
                ButtonSegment(
                  value: ActivityHistoryDirection.onUser,
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.activityTrackingDirectionOnUser,
                          track: t,
                        ) ??
                        'Edits to Profile',
                  ),
                ),
              ],
              selected: {filter.direction},
              onSelectionChanged: (selected) {
                if (selected.isNotEmpty) {
                  onDirectionChanged(selected.first);
                }
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _DateChip(
                label:
                    context.tr(
                      shared.LocaleKeys.activityTrackingDateAll,
                      track: t,
                    ) ??
                    'All Dates',
                selected: filter.datePreset == ActivityDatePreset.all,
                onTap: () => onDatePresetSelected(ActivityDatePreset.all),
              ),
              const SizedBox(width: 6),
              _DateChip(
                label:
                    context.tr(
                      shared.LocaleKeys.activityTrackingDateToday,
                      track: t,
                    ) ??
                    'Today',
                selected: filter.datePreset == ActivityDatePreset.today,
                onTap: () => onDatePresetSelected(ActivityDatePreset.today),
              ),
              const SizedBox(width: 6),
              _DateChip(
                label:
                    context.tr(
                      shared.LocaleKeys.activityTrackingDateYesterday,
                      track: t,
                    ) ??
                    'Yesterday',
                selected: filter.datePreset == ActivityDatePreset.yesterday,
                onTap: () => onDatePresetSelected(ActivityDatePreset.yesterday),
              ),
              const SizedBox(width: 6),
              _DateChip(
                icon: Icons.date_range_rounded,
                label: customRangeText,
                selected: filter.datePreset == ActivityDatePreset.custom,
                onTap: onPickCustomDateRange,
              ),
              if (filter.hasAnyFilter) ...[
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: onClearFilters,
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.activityTrackingClearFilters,
                          track: t,
                        ) ??
                        'Clear Filters',
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ActivityOperationType.values
                .map(
                  (op) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        ActivityUiHelpers.operationLabel(context, op),
                      ),
                      selected: filter.operationType == op,
                      onSelected: (_) => onOperationChanged(op),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
        ),
      ],
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: icon == null ? null : Icon(icon, size: 16),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
