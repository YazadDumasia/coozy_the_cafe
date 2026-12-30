import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/activity_tracking_models.dart';
import 'activity_ui_helpers.dart';

class ActivityEventCard extends StatelessWidget {
  const ActivityEventCard({
    super.key,
    required this.entry,
    required this.canDeleteLogs,
    this.highlightedPersonUserId,
    this.highlightedPersonUsername,
    required this.onTap,
    this.onDeleteTap,
  });

  final UserActivityLogEntity entry;
  final bool canDeleteLogs;
  final int? highlightedPersonUserId;
  final String? highlightedPersonUsername;
  final VoidCallback onTap;
  final VoidCallback? onDeleteTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final opPalette = ActivityUiHelpers.operationColors(
      colorScheme,
      entry.operationType,
    );
    final opLabel = ActivityUiHelpers.operationLabel(
      context,
      entry.operationType,
    );
    final moduleLabel = ActivityUiHelpers.moduleLabel(context, entry.module);
    final timeAmPm = ActivityUiHelpers.formatTimeAmPm(entry.createdAt);

    final isTargetHighlight =
        (highlightedPersonUserId != null ||
            (highlightedPersonUsername?.isNotEmpty ?? false)) &&
        entry.isOnTargetPerson(
          userId: highlightedPersonUserId,
          username: highlightedPersonUsername,
        );

    final previewDiffs = entry.diffItems.take(2).toList(growable: false);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      timeAmPm,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: opPalette.bg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                ActivityUiHelpers.operationIcon(
                                  entry.operationType,
                                ),
                                size: 13,
                                color: opPalette.fg,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  opLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: opPalette.fg,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            moduleLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (isTargetHighlight)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.tertiaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              context.tr(
                                    shared
                                        .LocaleKeys
                                        .activityTrackingOnProfileBadge,
                                    track: shared
                                        .TrackConstants
                                        .activityTrackingPageTrack,
                                  ) ??
                                  'Profile Updated',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onTertiaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (canDeleteLogs && onDeleteTap != null)
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: IconButton(
                        tooltip:
                            context.tr(
                              shared.LocaleKeys.activityTrackingDeleteBtn,
                              track: shared
                                  .TrackConstants
                                  .activityTrackingPageTrack,
                            ) ??
                            'Delete Entry',
                        onPressed: onDeleteTap,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: colorScheme.error,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                entry.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (entry.summary.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  entry.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (previewDiffs.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...previewDiffs.map(
                      (diff) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.65,
                            ),
                          ),
                        ),
                        child: Text(
                          '${diff.field}: ${diff.before ?? '—'} -> ${diff.after ?? '—'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    if (entry.diffItems.length > previewDiffs.length)
                      Text(
                        '+${entry.diffItems.length - previewDiffs.length} more',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: colorScheme.primaryContainer,
                        child: Text(
                          ActivityUiHelpers.initials(entry.actorDisplayName),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${entry.actorDisplayName} (@${entry.actorUsername} • ${ActivityUiHelpers.titleCaseRole(entry.actorRoleName)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (entry.targetUsername != null &&
                      entry.targetUsername!.trim().isNotEmpty &&
                      entry.targetUsername!.trim().toLowerCase() !=
                          entry.actorUsername.trim().toLowerCase())
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '@${entry.targetUsername}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (entry.entityId != null &&
                      entry.entityId!.trim().isNotEmpty)
                    Text(
                      '#${entry.entityId}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
