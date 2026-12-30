import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/table_management/domain/entities/table_entity.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/walk_in_waitlist_models.dart';
import 'vacant_tables_empty_view.dart';

class SeatGuestTableDialog extends StatelessWidget {
  final WaitlistEntryEntity entry;
  final List<TableEntity> tables;
  final bool navigateToMenuOnSeat;

  const SeatGuestTableDialog({
    super.key,
    required this.entry,
    required this.tables,
    this.navigateToMenuOnSeat = true,
  });

  static Future<TableEntity?> show(
    BuildContext context, {
    required WaitlistEntryEntity entry,
    required List<TableEntity> tables,
    bool navigateToMenuOnSeat = true,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    return shared.showResponsiveModal<TableEntity>(
      context: context,
      maxWidth: 680,
      child: SeatGuestTableDialog(
        entry: entry,
        tables: tables,
        navigateToMenuOnSeat: navigateToMenuOnSeat,
      ),
    );
  }

  String _tableStatusLabel(BuildContext context, TableStatus status) {
    switch (status) {
      case TableStatus.empty:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistTableStatusEmpty,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Available';
      case TableStatus.occupied:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistTableStatusOccupied,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Occupied';
      case TableStatus.pendingBill:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistTableStatusPendingBill,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Pending Bill';
      case TableStatus.reserved:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistTableStatusReserved,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Reserved';
    }
  }

  String _preferenceLabel(BuildContext context, SeatingPreference pref) {
    switch (pref) {
      case SeatingPreference.any:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefAny,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Any Table';
      case SeatingPreference.indoor:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefIndoor,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Indoor';
      case SeatingPreference.outdoor:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefOutdoor,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Outdoor / Patio';
      case SeatingPreference.window:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefWindow,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Window Seat';
      case SeatingPreference.quiet:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefQuiet,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Quiet Corner';
    }
  }

  Future<void> _selectTable(
    BuildContext context,
    TableEntity table,
    String tableTitle,
  ) async {
    final isUndersized =
        table.nosOfChairs > 0 && table.nosOfChairs < entry.partySize;
    if (isUndersized) {
      final confirmed = await shared.DialogUtils.showConfirmationDialog<bool>(
        context: context,
        title:
            context.tr(
              shared.LocaleKeys.walkInWaitlistUndersizedConfirmTitle,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Smaller Table Capacity',
        content:
            context.tr(
              shared.LocaleKeys.walkInWaitlistUndersizedConfirmMsg,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
              params: {
                'table': tableTitle,
                'chairs': '${table.nosOfChairs}',
                'name': entry.guestName,
                'partySize': '${entry.partySize}',
              },
            ) ??
            '$tableTitle only has ${table.nosOfChairs} seats for ${entry.guestName}\'s party of ${entry.partySize}. Seat anyway?',
        cancelText:
            context.tr(
              shared.LocaleKeys.commonCancel,
              track: shared.TrackConstants.commonTrack,
            ) ??
            'Cancel',
        confirmText:
            context.tr(
              shared.LocaleKeys.commonConfirm,
              track: shared.TrackConstants.commonTrack,
            ) ??
            'Confirm',
      );
      if (confirmed != true || !context.mounted) return;
    }
    Navigator.of(context).pop(table);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final vacantTables =
        tables
            .where((t) => t.status == TableStatus.empty && t.id != null)
            .toList()
          ..sort((a, b) {
            final aFits = a.nosOfChairs >= entry.partySize ? 0 : 1;
            final bFits = b.nosOfChairs >= entry.partySize ? 0 : 1;
            if (aFits != bFits) return aFits.compareTo(bFits);
            return a.sortOrderIndex.compareTo(b.sortOrderIndex);
          });

    final busyTables = tables
        .where((t) => t.status != TableStatus.empty)
        .toList();

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.table_restaurant, color: colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.walkInWaitlistAssignTableTitle,
                          track: shared.TrackConstants.walkInWaitlistPageTrack,
                          params: {'name': entry.guestName},
                        ) ??
                        'Seat ${entry.guestName}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              navigateToMenuOnSeat
                  ? (context.tr(
                          shared.LocaleKeys.walkInWaitlistAssignTableSubtitle,
                          track: shared.TrackConstants.walkInWaitlistPageTrack,
                          params: {
                            'name': entry.guestName,
                            'size': '${entry.partySize}',
                          },
                        ) ??
                        'Choose a vacant table to seat ${entry.guestName} (Party of ${entry.partySize}) and start their order right away.')
                  : (context.tr(
                          shared
                              .LocaleKeys
                              .walkInWaitlistAssignTableOnlySubtitle,
                          track: shared.TrackConstants.walkInWaitlistPageTrack,
                          params: {
                            'name': entry.guestName,
                            'size': '${entry.partySize}',
                          },
                        ) ??
                        'Choose a vacant table to seat ${entry.guestName} (Party of ${entry.partySize}).'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (entry.seatingPreference != SeatingPreference.any ||
                (entry.notes != null && entry.notes!.trim().isNotEmpty)) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (entry.seatingPreference != SeatingPreference.any)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.tertiaryContainer.withValues(
                          alpha: 0.7,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.event_seat_outlined,
                            size: 14,
                            color: colorScheme.onTertiaryContainer,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _preferenceLabel(context, entry.seatingPreference),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onTertiaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (entry.notes != null && entry.notes!.trim().isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notes_outlined,
                            size: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              entry.notes!.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),

            Flexible(
              child: Scrollbar(
                interactive: true,
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (vacantTables.isEmpty) ...[
                        const VacantTablesEmptyView(),
                      ] else ...[
                        Text(
                          context.tr(
                                shared
                                    .LocaleKeys
                                    .walkInWaitlistVacantSectionTitle,
                                track: shared
                                    .TrackConstants
                                    .walkInWaitlistPageTrack,
                                params: {'count': '${vacantTables.length}'},
                              ) ??
                              'Ready to Seat (${vacantTables.length})',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...vacantTables.map((table) {
                          final fits = table.nosOfChairs >= entry.partySize;
                          final tableTitle =
                              (table.tableNumber != null &&
                                  table.tableNumber!.trim().isNotEmpty)
                              ? '${table.name} (${table.tableNumber})'
                              : table.name;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: fits
                                    ? colorScheme.primary.withValues(alpha: 0.6)
                                    : colorScheme.outlineVariant,
                              ),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: fits
                                    ? colorScheme.primaryContainer
                                    : colorScheme.surfaceContainerHighest,
                                child: Icon(
                                  Icons.table_bar,
                                  color: fits
                                      ? colorScheme.onPrimaryContainer
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                              title: Text(
                                tableTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    fits
                                        ? (context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .walkInWaitlistSeatsCount,
                                                track: shared
                                                    .TrackConstants
                                                    .walkInWaitlistPageTrack,
                                                params: {
                                                  'chairs':
                                                      '${table.nosOfChairs}',
                                                },
                                              ) ??
                                              '${table.nosOfChairs} seats')
                                        : (context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .walkInWaitlistSeatingCapacityTooSmall,
                                                track: shared
                                                    .TrackConstants
                                                    .walkInWaitlistPageTrack,
                                                params: {
                                                  'chairs':
                                                      '${table.nosOfChairs}',
                                                },
                                              ) ??
                                              '${table.nosOfChairs} seats (smaller than party)'),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: fits
                                          ? colorScheme.onSurfaceVariant
                                          : colorScheme.tertiary,
                                    ),
                                  ),
                                  if (fits)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorScheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        context.tr(
                                              shared
                                                  .LocaleKeys
                                                  .walkInWaitlistFitsPartyBadge,
                                              track: shared
                                                  .TrackConstants
                                                  .walkInWaitlistPageTrack,
                                            ) ??
                                            'Fits party',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme
                                                  .onPrimaryContainer,
                                            ),
                                      ),
                                    ),
                                ],
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios,
                                size: 16,
                              ),
                              onTap: () =>
                                  _selectTable(context, table, tableTitle),
                            ),
                          );
                        }),
                      ],

                      if (busyTables.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          context.tr(
                                shared
                                    .LocaleKeys
                                    .walkInWaitlistOccupiedSectionTitle,
                                track: shared
                                    .TrackConstants
                                    .walkInWaitlistPageTrack,
                                params: {'count': '${busyTables.length}'},
                              ) ??
                              'Currently Busy / Reserved Tables (${busyTables.length})',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: busyTables.map((t) {
                            final statusText =
                                (t.seatedGuestName != null &&
                                    t.activeOrderId == null)
                                ? (context.tr(
                                        shared
                                            .LocaleKeys
                                            .walkInWaitlistSeatedByGuest,
                                        track: shared
                                            .TrackConstants
                                            .walkInWaitlistPageTrack,
                                        params: {'name': t.seatedGuestName!},
                                      ) ??
                                      'Seated (${t.seatedGuestName})')
                                : _tableStatusLabel(context, t.status);
                            return Chip(
                              label: Text(
                                '${t.name} • $statusText',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              visualDensity: VisualDensity.compact,
                              backgroundColor: colorScheme.surfaceContainerLow,
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
