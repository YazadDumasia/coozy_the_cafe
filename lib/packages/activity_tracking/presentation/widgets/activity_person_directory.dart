import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/activity_tracking_models.dart';
import 'activity_ui_helpers.dart';

class ActivityPersonDirectorySidebar extends StatefulWidget {
  const ActivityPersonDirectorySidebar({
    super.key,
    required this.users,
    required this.selectedPerson,
    required this.onSelectPerson,
    this.compact = false,
  });

  final List<ActivityUserProfileSummary> users;
  final ActivityUserProfileSummary? selectedPerson;
  final ValueChanged<ActivityUserProfileSummary?> onSelectPerson;
  final bool compact;

  @override
  State<ActivityPersonDirectorySidebar> createState() =>
      _ActivityPersonDirectorySidebarState();
}

class _ActivityPersonDirectorySidebarState
    extends State<ActivityPersonDirectorySidebar> {
  late final TextEditingController _searchController;
  late final ValueNotifier<String> _queryNotifier;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _queryNotifier = ValueNotifier<String>('');
  }

  @override
  void dispose() {
    _searchController.dispose();
    _queryNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const t = shared.TrackConstants.activityTrackingPageTrack;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(14, widget.compact ? 10 : 14, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                        shared.LocaleKeys.activityTrackingPeopleHeader,
                        track: t,
                      ) ??
                      'Team Directory',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _searchController,
                  onChanged: (val) => _queryNotifier.value = val,
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    hintText:
                        context.tr(
                          shared.LocaleKeys.activityTrackingPeopleSearchHint,
                          track: t,
                        ) ??
                        'Search team member...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ValueListenableBuilder<String>(
              valueListenable: _queryNotifier,
              builder: (context, query, _) {
                final q = query.trim().toLowerCase();
                final filteredUsers = q.isEmpty
                    ? widget.users
                    : widget.users
                          .where(
                            (u) =>
                                u.displayName.toLowerCase().contains(q) ||
                                u.username.toLowerCase().contains(q) ||
                                u.primaryRoleName.toLowerCase().contains(q),
                          )
                          .toList(growable: false);

                return ListView(
                  padding: const EdgeInsets.all(8),
                  children: [
                    _PersonTile(
                      title:
                          context.tr(
                            shared.LocaleKeys.activityTrackingAllMembers,
                            track: t,
                          ) ??
                          'All Team Members',
                      subtitle: '${widget.users.length} accounts',
                      leadingIcon: Icons.groups_rounded,
                      selected: widget.selectedPerson == null,
                      onTap: () => widget.onSelectPerson(null),
                    ),
                    const SizedBox(height: 4),
                    for (final user in filteredUsers) ...[
                      _PersonTile(
                        title: user.displayName,
                        subtitle:
                            '${ActivityUiHelpers.titleCaseRole(user.primaryRoleName)} • ${user.effectivePermissions.length}/${user.totalPermissionCount} perms',
                        initials: ActivityUiHelpers.initials(user.displayName),
                        countBadge: user.activityCount,
                        isTierOne: user.authorityTier == 1,
                        selected: widget.selectedPerson?.userId == user.userId,
                        onTap: () => widget.onSelectPerson(user),
                      ),
                      const SizedBox(height: 4),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ActivityPersonHorizontalStrip extends StatelessWidget {
  const ActivityPersonHorizontalStrip({
    super.key,
    required this.users,
    required this.selectedPerson,
    required this.onSelectPerson,
  });

  final List<ActivityUserProfileSummary> users;
  final ActivityUserProfileSummary? selectedPerson;
  final ValueChanged<ActivityUserProfileSummary?> onSelectPerson;

  @override
  Widget build(BuildContext context) {
    const t = shared.TrackConstants.activityTrackingPageTrack;
    final allLabel =
        context.tr(shared.LocaleKeys.activityTrackingAllMembers, track: t) ??
        'All Team Members';

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              avatar: const Icon(Icons.groups_rounded, size: 17),
              label: Text(allLabel),
              selected: selectedPerson == null,
              onSelected: (_) => onSelectPerson(null),
            ),
          ),
          ...users.map((user) {
            final isSelected = selectedPerson?.userId == user.userId;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                avatar: CircleAvatar(
                  radius: 11,
                  child: Text(
                    ActivityUiHelpers.initials(user.displayName),
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
                label: Text('${user.displayName} (${user.activityCount})'),
                selected: isSelected,
                onSelected: (_) => onSelectPerson(user),
              ),
            );
          }),
        ],
      ),
    );
  }
}

typedef ActivityPersonPickResult = ({
  bool cleared,
  ActivityUserProfileSummary? user,
});

Future<ActivityPersonPickResult?> showActivityPersonPickerModal(
  BuildContext context, {
  required List<ActivityUserProfileSummary> users,
  required ActivityUserProfileSummary? selectedPerson,
}) {
  const t = shared.TrackConstants.activityTrackingPageTrack;
  return shared.showResponsiveModal<ActivityPersonPickResult>(
    context: context,
    title:
        context.tr(shared.LocaleKeys.activityTrackingPeopleHeader, track: t) ??
        'Team Directory',
    maxWidth: 520,
    child: SizedBox(
      height: 440,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: ActivityPersonDirectorySidebar(
          users: users,
          selectedPerson: selectedPerson,
          onSelectPerson: (picked) => Navigator.of(context)
              .pop<ActivityPersonPickResult>((
                cleared: picked == null,
                user: picked,
              )),
        ),
      ),
    ),
  );
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.leadingIcon,
    this.initials,
    this.countBadge,
    this.isTierOne = false,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final IconData? leadingIcon;
  final String? initials;
  final int? countBadge;
  final bool isTierOne;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.55)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: selected
                      ? colorScheme.primary
                      : (isTierOne
                            ? colorScheme.tertiaryContainer
                            : colorScheme.surfaceContainerHighest),
                  child: leadingIcon != null
                      ? Icon(
                          leadingIcon,
                          size: 18,
                          color: selected
                              ? colorScheme.onPrimary
                              : colorScheme.onSurfaceVariant,
                        )
                      : Text(
                          initials ?? '?',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: selected
                                ? colorScheme.onPrimary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (countBadge != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$countBadge',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
