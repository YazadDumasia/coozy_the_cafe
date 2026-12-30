import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/activity_tracking_models.dart';
import 'activity_ui_helpers.dart';

/// Displays the selected team member's identity, roles, and granted
/// permissions FIRST at the top of their timeline/history inspector.
class ActivitySelectedPersonPermissionsCard extends StatefulWidget {
  const ActivitySelectedPersonPermissionsCard({
    super.key,
    required this.person,
    this.initiallyExpanded = false,
    this.onManagePermissionsTap,
  });

  final ActivityUserProfileSummary person;
  final bool initiallyExpanded;
  final VoidCallback? onManagePermissionsTap;

  @override
  State<ActivitySelectedPersonPermissionsCard> createState() =>
      _ActivitySelectedPersonPermissionsCardState();
}

class _ActivitySelectedPersonPermissionsCardState
    extends State<ActivitySelectedPersonPermissionsCard> {
  late final ValueNotifier<bool> _expandedNotifier;

  @override
  void initState() {
    super.initState();
    _expandedNotifier = ValueNotifier<bool>(widget.initiallyExpanded);
  }

  @override
  void dispose() {
    _expandedNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final person = widget.person;
    final permCount = person.effectivePermissions.length;
    final totalCount = person.totalPermissionCount > 0
        ? person.totalPermissionCount
        : permCount;
    final ratio = totalCount == 0
        ? 0.0
        : (permCount / totalCount).clamp(0.0, 1.0);

    final statusLabel = person.isActive
        ? (context.tr(
                shared.LocaleKeys.activityTrackingStatusActive,
                track: shared.TrackConstants.activityTrackingPageTrack,
              ) ??
              'Active')
        : (context.tr(
                shared.LocaleKeys.activityTrackingStatusInactive,
                track: shared.TrackConstants.activityTrackingPageTrack,
              ) ??
              'Disabled');

    final grantedLabel =
        context.tr(
          shared.LocaleKeys.activityTrackingGrantedPermissionsLabel,
          track: shared.TrackConstants.activityTrackingPageTrack,
        ) ??
        'Granted Permissions';

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Builder(
          builder: (context) {
            final managePermissionsButton =
                widget.onManagePermissionsTap == null
                ? null
                : ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: OutlinedButton.icon(
                      onPressed: widget.onManagePermissionsTap,
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: Text(
                        context.tr(
                              shared
                                  .LocaleKeys
                                  .activityTrackingEditPermissionsBtn,
                              track: shared
                                  .TrackConstants
                                  .activityTrackingPageTrack,
                            ) ??
                            'Manage Permissions',
                      ),
                    ),
                  );

            final progressSection = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '$grantedLabel:',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$permCount / $totalCount',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                  ),
                ),
              ],
            );

            final toggleButton = ValueListenableBuilder<bool>(
              valueListenable: _expandedNotifier,
              builder: (context, expanded, _) {
                return TextButton.icon(
                  onPressed: () => _expandedNotifier.value = !expanded,
                  icon: Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 18,
                  ),
                  label: Text(
                    expanded
                        ? (context.tr(
                                shared
                                    .LocaleKeys
                                    .activityTrackingHidePermissions,
                                track: shared
                                    .TrackConstants
                                    .activityTrackingPageTrack,
                              ) ??
                              'Hide Permissions')
                        : (context.tr(
                                shared
                                    .LocaleKeys
                                    .activityTrackingShowPermissions,
                                track: shared
                                    .TrackConstants
                                    .activityTrackingPageTrack,
                              ) ??
                              'View Permissions'),
                  ),
                );
              },
            );

            Widget buildCardBody(bool isCompact) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: colorScheme.primaryContainer,
                        child: Text(
                          ActivityUiHelpers.initials(person.displayName),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  person.displayName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                _SmallBadge(
                                  label: ActivityUiHelpers.tierBadgeLabel(
                                    context,
                                    person.authorityTier,
                                  ),
                                  fg: person.authorityTier == 1
                                      ? colorScheme.tertiary
                                      : colorScheme.primary,
                                  bg: person.authorityTier == 1
                                      ? colorScheme.tertiaryContainer
                                            .withValues(alpha: 0.65)
                                      : colorScheme.primaryContainer.withValues(
                                          alpha: 0.65,
                                        ),
                                ),
                                _SmallBadge(
                                  label: statusLabel,
                                  fg: person.isActive
                                      ? colorScheme.primary
                                      : colorScheme.error,
                                  bg: person.isActive
                                      ? colorScheme.primaryContainer.withValues(
                                          alpha: 0.5,
                                        )
                                      : colorScheme.errorContainer.withValues(
                                          alpha: 0.65,
                                        ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              person.email.isNotEmpty
                                  ? '@${person.username} • ${person.email}'
                                  : '@${person.username}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (person.lastLoginAt != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Last sign-in: ${ActivityUiHelpers.formatDateTimeAmPm(person.lastLoginAt!)}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!isCompact && managePermissionsButton != null) ...[
                        const SizedBox(width: 8),
                        managePermissionsButton,
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (person.roles.isNotEmpty) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: person.roles
                          .map(
                            (r) => _SmallBadge(
                              label: ActivityUiHelpers.titleCaseRole(r),
                              fg: colorScheme.secondary,
                              bg: colorScheme.secondaryContainer.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (isCompact) ...[
                    progressSection,
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [?managePermissionsButton, toggleButton],
                    ),
                  ] else
                    Row(
                      children: [
                        Expanded(child: progressSection),
                        const SizedBox(width: 10),
                        toggleButton,
                      ],
                    ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _expandedNotifier,
                    builder: (context, expanded, _) {
                      if (!expanded) {
                        if (person.effectivePermissions.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        final preview = person.effectivePermissions
                            .take(5)
                            .toList();
                        final overflow =
                            person.effectivePermissions.length - preview.length;
                        return Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              ...preview.map(
                                (perm) => _PermissionChip(label: perm),
                              ),
                              if (overflow > 0)
                                _PermissionChip(label: '+$overflow more'),
                            ],
                          ),
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: person.effectivePermissions
                              .map((perm) => _PermissionChip(label: perm))
                              .toList(growable: false),
                        ),
                      );
                    },
                  ),
                ],
              );
            }

            final wideBody = buildCardBody(false);
            return shared.ResponsiveLayout(
              mobile: buildCardBody(true),
              tablet: wideBody,
              desktop: wideBody,
            );
          },
        ),
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  const _SmallBadge({required this.label, required this.fg, required this.bg});

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _PermissionChip extends StatelessWidget {
  const _PermissionChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurface,
        ),
      ),
    );
  }
}
