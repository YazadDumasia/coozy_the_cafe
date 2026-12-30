import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/activity_tracking_models.dart';
import 'activity_ui_helpers.dart';

Future<void> showActivityEventDetailModal(
  BuildContext context, {
  required UserActivityLogEntity entry,
  required bool canDeleteLogs,
  VoidCallback? onDeleteRequested,
}) {
  const t = shared.TrackConstants.activityTrackingPageTrack;
  final title =
      context.tr(shared.LocaleKeys.activityTrackingDetailTitle, track: t) ??
      'Activity Details';

  return shared.showResponsiveModal<void>(
    context: context,
    title: title,
    maxWidth: 640,
    child: _ActivityEventDetailBody(
      entry: entry,
      canDeleteLogs: canDeleteLogs,
      onDeleteRequested: onDeleteRequested,
    ),
  );
}

class _ActivityEventDetailBody extends StatelessWidget {
  const _ActivityEventDetailBody({
    required this.entry,
    required this.canDeleteLogs,
    this.onDeleteRequested,
  });

  final UserActivityLogEntity entry;
  final bool canDeleteLogs;
  final VoidCallback? onDeleteRequested;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const t = shared.TrackConstants.activityTrackingPageTrack;
    final opPalette = ActivityUiHelpers.operationColors(
      colorScheme,
      entry.operationType,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: opPalette.bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      ActivityUiHelpers.operationIcon(entry.operationType),
                      size: 15,
                      color: opPalette.fg,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      ActivityUiHelpers.operationLabel(
                        context,
                        entry.operationType,
                      ),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: opPalette.fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip:
                    context.tr(
                      shared.LocaleKeys.activityTrackingCancelBtn,
                      track: t,
                    ) ??
                    'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (entry.summary.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              entry.summary,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              children: [
                _DetailMetaRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.activityTrackingDetailTimestamp,
                        track: t,
                      ) ??
                      'Timestamp (AM/PM)',
                  value: ActivityUiHelpers.formatDateTimeAmPm(entry.createdAt),
                  tabular: true,
                ),
                const Divider(height: 16),
                _DetailMetaRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.activityTrackingDetailActor,
                        track: t,
                      ) ??
                      'Performed By',
                  value:
                      '${entry.actorDisplayName} (@${entry.actorUsername} • ${ActivityUiHelpers.titleCaseRole(entry.actorRoleName)})',
                ),
                if (entry.targetUsername != null &&
                    entry.targetUsername!.trim().isNotEmpty) ...[
                  const Divider(height: 16),
                  _DetailMetaRow(
                    label:
                        context.tr(
                          shared.LocaleKeys.activityTrackingDetailTarget,
                          track: t,
                        ) ??
                        'Affected Profile',
                    value: '@${entry.targetUsername}',
                  ),
                ],
                const Divider(height: 16),
                _DetailMetaRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.activityTrackingDetailModule,
                        track: t,
                      ) ??
                      'Module',
                  value: ActivityUiHelpers.moduleLabel(context, entry.module),
                ),
                const Divider(height: 16),
                _DetailMetaRow(
                  label:
                      context.tr(
                        shared.LocaleKeys.activityTrackingDetailEntity,
                        track: t,
                      ) ??
                      'Record / Entity',
                  value:
                      entry.entityId != null &&
                          entry.entityId!.trim().isNotEmpty
                      ? '${entry.entityType} (#${entry.entityId})'
                      : entry.entityType,
                  tabular: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr(
                  shared.LocaleKeys.activityTrackingChangesHeading,
                  track: t,
                ) ??
                'Field Changes (Before -> After)',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (entry.diffItems.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Text(
                context.tr(
                      shared.LocaleKeys.activityTrackingNoDiffDetails,
                      track: t,
                    ) ??
                    'No field-level diff details recorded for this operation.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < entry.diffItems.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 110,
                            child: Text(
                              entry.diffItems[i].field,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (entry.diffItems[i].before != null &&
                                    entry.diffItems[i].before!.isNotEmpty)
                                  Text(
                                    'Before: ${entry.diffItems[i].before}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.error,
                                    ),
                                  ),
                                if (entry.diffItems[i].after != null &&
                                    entry.diffItems[i].after!.isNotEmpty)
                                  Text(
                                    'After: ${entry.diffItems[i].after}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (canDeleteLogs && onDeleteRequested != null) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  onDeleteRequested?.call();
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.error,
                  side: BorderSide(
                    color: colorScheme.error.withValues(alpha: 0.55),
                  ),
                  minimumSize: const Size(0, 48),
                ),
                icon: const Icon(Icons.delete_outline_rounded),
                label: Text(
                  context.tr(
                        shared.LocaleKeys.activityTrackingDeleteBtn,
                        track: t,
                      ) ??
                      'Delete Entry',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailMetaRow extends StatelessWidget {
  const _DetailMetaRow({
    required this.label,
    required this.value,
    this.tabular = false,
  });

  final String label;
  final String value;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: tabular
                  ? const [FontFeature.tabularFigures()]
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
