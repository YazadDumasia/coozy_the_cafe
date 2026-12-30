import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/rbac_models.dart';
import '../../domain/services/rbac_permission_catalog.dart';
import '../bloc/rbac_state.dart';
import 'rbac_empty_state.dart';
import 'rbac_switch.dart';

/// Unified grouped checklist rendering Coozy The Cafe app capabilities for:
/// - Existing user permission review (inherited vs direct vs disabled/locked),
/// - New user creation permission customization, and
/// - Role template scope inspection/editing.
class RbacPermissionChecklist extends StatefulWidget {
  const RbacPermissionChecklist.forUser({
    super.key,
    required this.permissions,
    required this.caller,
    required this.effectivePermissions,
    required this.directPermissions,
    required this.inheritedFromRoles,
    required this.filter,
    required this.searchQuery,
    required this.onFilterChanged,
    required this.onSearchChanged,
    required this.onResetFilters,
    required this.onTogglePermission,
    this.onClearDirect,
    this.canEditUser = true,
    this.scrollController,
    this.headerWidgets = const [],
  }) : _isRoleMode = false,
       roleFilter = RbacRolePermissionFilter.all,
       roleEnabledPermissions = const {},
       isRoleImmutable = false,
       roleName = null,
       onRoleFilterChanged = null;

  const RbacPermissionChecklist.forRole({
    super.key,
    required this.permissions,
    required this.caller,
    required this.roleName,
    required this.isRoleImmutable,
    required this.roleEnabledPermissions,
    required this.roleFilter,
    required this.searchQuery,
    required this.onRoleFilterChanged,
    required this.onSearchChanged,
    required this.onResetFilters,
    required this.onTogglePermission,
    this.canEditUser = true,
    this.scrollController,
    this.headerWidgets = const [],
  }) : _isRoleMode = true,
       effectivePermissions = const {},
       directPermissions = const {},
       inheritedFromRoles = const {},
       filter = RbacPermissionFilter.all,
       onFilterChanged = null,
       onClearDirect = null;

  final bool _isRoleMode;
  final List<RbacPermissionEntity> permissions;
  final RbacCallerContext caller;

  // User mode
  final Set<String> effectivePermissions;
  final Set<String> directPermissions;
  final Map<String, List<String>> inheritedFromRoles;
  final RbacPermissionFilter filter;
  final ValueChanged<RbacPermissionFilter>? onFilterChanged;
  final VoidCallback? onClearDirect;
  final bool canEditUser;

  // Role mode
  final String? roleName;
  final bool isRoleImmutable;
  final Set<String> roleEnabledPermissions;
  final RbacRolePermissionFilter roleFilter;
  final ValueChanged<RbacRolePermissionFilter>? onRoleFilterChanged;

  // Shared
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onResetFilters;
  final Future<void> Function(RbacPermissionEntity permission, bool nextValue)?
  onTogglePermission;
  final ScrollController? scrollController;
  final List<Widget> headerWidgets;

  @override
  State<RbacPermissionChecklist> createState() =>
      _RbacPermissionChecklistState();
}

class _RbacPermissionChecklistState extends State<RbacPermissionChecklist> {
  late final TextEditingController _searchController;
  late final ScrollController _internalController;
  bool _ownsController = false;

  ScrollController get _controller =>
      widget.scrollController ?? _internalController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
    if (widget.scrollController == null) {
      _internalController = ScrollController();
      _ownsController = true;
    }
  }

  @override
  void didUpdateWidget(covariant RbacPermissionChecklist oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _searchController.text) {
      _searchController.value = TextEditingValue(
        text: widget.searchQuery,
        selection: TextSelection.collapsed(offset: widget.searchQuery.length),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsController) {
      _internalController.dispose();
    }
    super.dispose();
  }

  List<RbacPermissionEntity> get _cleanPermissions => widget.permissions
      .where((p) => !RbacPermissionCatalog.excludedPermissions.contains(p.name))
      .toList();

  @override
  Widget build(BuildContext context) {
    final allPerms = _cleanPermissions;
    final filtered = _filterPermissions(allPerms);
    final grouped = _groupByCategory(filtered);

    return Scrollbar(
      controller: _controller,
      child: ListView(
        controller: _controller,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16,
        ).copyWith(bottom: shared.BottomPadding.of(context, minimum: 16)),
        children: [
          ...widget.headerWidgets,
          _buildFilterToolbar(context, allPerms),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            _buildEmptyState(allPerms.length)
          else
            for (final entry in grouped.entries) ...[
              _CategoryHeader(
                category: entry.key,
                enabledCount: entry.value.where(_isEnabled).length,
                totalCount: entry.value.length,
              ),
              const SizedBox(height: 8),
              for (final perm in entry.value) ...[
                _buildPermissionCard(context, perm),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  bool _isEnabled(RbacPermissionEntity perm) {
    if (widget._isRoleMode) {
      return widget.isRoleImmutable ||
          widget.roleEnabledPermissions.contains(perm.name);
    }
    return widget.effectivePermissions.contains(perm.name);
  }

  List<RbacPermissionEntity> _filterPermissions(
    List<RbacPermissionEntity> source,
  ) {
    final q = widget.searchQuery.trim().toLowerCase();
    return source.where((p) {
      if (widget._isRoleMode) {
        final enabled = _isEnabled(p);
        final matchesRoleFilter = switch (widget.roleFilter) {
          RbacRolePermissionFilter.all => true,
          RbacRolePermissionFilter.enabled => enabled,
          RbacRolePermissionFilter.disabled => !enabled,
        };
        if (!matchesRoleFilter) return false;
      } else {
        final enabled = widget.effectivePermissions.contains(p.name);
        final isDirectOnly =
            widget.directPermissions.contains(p.name) &&
            !widget.inheritedFromRoles.containsKey(p.name);
        final matchesUserFilter = switch (widget.filter) {
          RbacPermissionFilter.all => true,
          RbacPermissionFilter.enabled => enabled,
          RbacPermissionFilter.disabled => !enabled,
          RbacPermissionFilter.direct => isDirectOnly,
        };
        if (!matchesUserFilter) return false;
      }

      if (q.isEmpty) return true;
      return '${p.title} ${p.name} ${p.description} ${p.category.label}'
          .toLowerCase()
          .contains(q);
    }).toList();
  }

  Map<RbacPermissionCategory, List<RbacPermissionEntity>> _groupByCategory(
    List<RbacPermissionEntity> items,
  ) {
    final map = <RbacPermissionCategory, List<RbacPermissionEntity>>{};
    for (final cat in RbacPermissionCategory.values) {
      final bucket = items.where((p) => p.category == cat).toList();
      if (bucket.isNotEmpty) {
        map[cat] = bucket;
      }
    }
    return map;
  }

  Widget _buildFilterToolbar(
    BuildContext context,
    List<RbacPermissionEntity> allPerms,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final total = allPerms.length;
    final enabledCount = allPerms.where(_isEnabled).length;
    final disabledCount = total - enabledCount;
    final directOnlyCount = allPerms
        .where(
          (p) =>
              widget.directPermissions.contains(p.name) &&
              !widget.inheritedFromRoles.containsKey(p.name),
        )
        .length;

    return Card(
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _searchController,
              autocorrect: false,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search capabilities or scope key...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: widget.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          widget.onSearchChanged('');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: widget.onSearchChanged,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget._isRoleMode
                  ? [
                      _FilterCountChip(
                        label: 'All',
                        count: total,
                        selected:
                            widget.roleFilter == RbacRolePermissionFilter.all,
                        onSelected: () => widget.onRoleFilterChanged?.call(
                          RbacRolePermissionFilter.all,
                        ),
                      ),
                      _FilterCountChip(
                        label: 'Enabled',
                        count: enabledCount,
                        selected:
                            widget.roleFilter ==
                            RbacRolePermissionFilter.enabled,
                        onSelected: () => widget.onRoleFilterChanged?.call(
                          RbacRolePermissionFilter.enabled,
                        ),
                      ),
                      _FilterCountChip(
                        label: 'Disabled',
                        count: disabledCount,
                        selected:
                            widget.roleFilter ==
                            RbacRolePermissionFilter.disabled,
                        onSelected: () => widget.onRoleFilterChanged?.call(
                          RbacRolePermissionFilter.disabled,
                        ),
                      ),
                    ]
                  : [
                      _FilterCountChip(
                        label: 'All',
                        count: total,
                        selected: widget.filter == RbacPermissionFilter.all,
                        onSelected: () => widget.onFilterChanged?.call(
                          RbacPermissionFilter.all,
                        ),
                      ),
                      _FilterCountChip(
                        label: 'Enabled',
                        count: enabledCount,
                        selected: widget.filter == RbacPermissionFilter.enabled,
                        onSelected: () => widget.onFilterChanged?.call(
                          RbacPermissionFilter.enabled,
                        ),
                      ),
                      _FilterCountChip(
                        label: 'Disabled',
                        count: disabledCount,
                        selected:
                            widget.filter == RbacPermissionFilter.disabled,
                        onSelected: () => widget.onFilterChanged?.call(
                          RbacPermissionFilter.disabled,
                        ),
                      ),
                      _FilterCountChip(
                        label: 'Direct',
                        count: directOnlyCount,
                        selected: widget.filter == RbacPermissionFilter.direct,
                        onSelected: () => widget.onFilterChanged?.call(
                          RbacPermissionFilter.direct,
                        ),
                      ),
                      if (widget.onClearDirect != null &&
                          widget.directPermissions.isNotEmpty &&
                          widget.canEditUser)
                        ActionChip(
                          avatar: const Icon(
                            Icons.layers_clear_outlined,
                            size: 16,
                          ),
                          label: const Text('Clear Direct'),
                          onPressed: widget.onClearDirect,
                        ),
                    ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionCard(BuildContext context, RbacPermissionEntity perm) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final enabled = _isEnabled(perm);

    late final String statusLabel;
    late final Color statusBg;
    late final Color statusFg;
    late final bool isLockedOn;
    late final VoidCallback? lockedTapAction;

    if (widget._isRoleMode) {
      final canEditTemplate =
          widget.caller.canEditRoleTemplates && !widget.isRoleImmutable;
      isLockedOn = enabled && !canEditTemplate;
      final bool interactive =
          canEditTemplate && widget.onTogglePermission != null;
      statusLabel = widget.isRoleImmutable
          ? 'Locked · Full App Access'
          : (enabled ? 'Included in Role' : 'Disabled in Role');
      statusBg = enabled
          ? colorScheme.primaryContainer
          : colorScheme.surfaceContainerHighest;
      statusFg = enabled
          ? colorScheme.onPrimaryContainer
          : colorScheme.onSurfaceVariant;
      lockedTapAction = interactive
          ? null
          : () => _showLockedMessage(
              context,
              widget.isRoleImmutable
                  ? 'The superuser role automatically retains all app capabilities.'
                  : 'Only a Superuser can modify built-in or custom role templates.',
            );

      return _PermissionRowCard(
        perm: perm,
        enabled: enabled,
        statusLabel: statusLabel,
        statusBg: statusBg,
        statusFg: statusFg,
        isLocked: !interactive,
        isLockedOn: isLockedOn,
        onToggle: interactive
            ? (next) => widget.onTogglePermission!(perm, next)
            : null,
        onLockedTap: lockedTapAction,
      );
    }

    // User mode: handle Inherited vs Direct vs Disabled vs Scope Ceiling
    final inheritedRoles = widget.inheritedFromRoles[perm.name] ?? const [];
    final isInherited = inheritedRoles.isNotEmpty;
    final isDirect = widget.directPermissions.contains(perm.name);
    final withinCeiling = widget.caller.canGrantPermission(perm.name);

    final bool canToggleDirect =
        widget.canEditUser &&
        withinCeiling &&
        !isInherited &&
        widget.onTogglePermission != null;

    isLockedOn = isInherited;

    if (isInherited) {
      statusLabel = 'Enabled via ${inheritedRoles.join(', ')}';
      statusBg = colorScheme.primaryContainer;
      statusFg = colorScheme.onPrimaryContainer;
      lockedTapAction = () => _showLockedMessage(
        context,
        'Inherited from ${inheritedRoles.join(', ')}. Unassign that role to revoke this capability.',
      );
    } else if (isDirect) {
      statusLabel = 'Enabled · Direct Grant';
      statusBg = colorScheme.tertiaryContainer;
      statusFg = colorScheme.onTertiaryContainer;
      lockedTapAction = canToggleDirect
          ? null
          : () => _showLockedMessage(
              context,
              !withinCeiling
                  ? 'This capability is above your active role ceiling.'
                  : 'You do not have permission to edit this user.',
            );
    } else if (!withinCeiling) {
      statusLabel = 'Disabled · Above Your Scope';
      statusBg = colorScheme.errorContainer;
      statusFg = colorScheme.onErrorContainer;
      lockedTapAction = () => _showLockedMessage(
        context,
        'Your current role does not hold "${perm.title}", so you cannot grant it.',
      );
    } else {
      statusLabel = 'Disabled · Not Assigned';
      statusBg = colorScheme.surfaceContainerHighest;
      statusFg = colorScheme.onSurfaceVariant;
      lockedTapAction = canToggleDirect
          ? null
          : () => _showLockedMessage(
              context,
              'Switch to a user account you can manage to edit permissions.',
            );
    }

    return _PermissionRowCard(
      perm: perm,
      enabled: enabled,
      statusLabel: statusLabel,
      statusBg: statusBg,
      statusFg: statusFg,
      isLocked: !canToggleDirect,
      isLockedOn: isLockedOn,
      onToggle: canToggleDirect
          ? (next) => widget.onTogglePermission!(perm, next)
          : null,
      onLockedTap: lockedTapAction,
    );
  }

  void _showLockedMessage(BuildContext context, String message) {
    shared.SnackBarUtils.showInfo(context, message: message);
  }

  Widget _buildEmptyState(int totalCount) {
    if (totalCount == 0) {
      return const RbacEmptyState(
        icon: Icons.verified_user_outlined,
        title: 'No app permissions loaded',
        subtitle:
            'No RBAC capability definitions were found in the local catalog.',
      );
    }

    if (widget.searchQuery.trim().isNotEmpty) {
      return RbacEmptyState(
        icon: Icons.search_off_rounded,
        title: 'No matching permissions',
        subtitle:
            'No cafe capability matches "${widget.searchQuery.trim()}" under the active filter.',
        primaryLabel: 'Clear Search & Filter',
        onPrimaryTap: widget.onResetFilters,
      );
    }

    if (widget._isRoleMode) {
      return switch (widget.roleFilter) {
        RbacRolePermissionFilter.disabled => RbacEmptyState(
          icon: Icons.check_circle_outline_rounded,
          title: 'All app capabilities enabled',
          subtitle:
              'Every cafe permission is currently included in "${widget.roleName ?? 'this role'}".',
          primaryLabel: 'Show All Permissions',
          onPrimaryTap: widget.onResetFilters,
        ),
        RbacRolePermissionFilter.enabled => RbacEmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'No permissions enabled yet',
          subtitle:
              'Enable individual capabilities from All Permissions to define what "${widget.roleName ?? 'this role'}" can do.',
          primaryLabel: 'Show All Permissions',
          onPrimaryTap: widget.onResetFilters,
        ),
        RbacRolePermissionFilter.all => const RbacEmptyState(
          icon: Icons.verified_user_outlined,
          title: 'No permissions found',
          subtitle: 'Try resetting your filter selection.',
        ),
      };
    }

    return switch (widget.filter) {
      RbacPermissionFilter.direct => RbacEmptyState(
        icon: Icons.layers_outlined,
        title: 'No direct overrides yet',
        subtitle: 'This account currently relies strictly on permissions inherited from its assigned roles.',
        primaryLabel: 'Show All Capabilities',
        onPrimaryTap: widget.onResetFilters,
      ),
      RbacPermissionFilter.disabled => RbacEmptyState(
        icon: Icons.verified_outlined,
        title: 'No disabled permissions',
        subtitle: 'Every cafe capability in the catalog is currently active for this account.',
        primaryLabel: 'Show All Capabilities',
        onPrimaryTap: widget.onResetFilters,
      ),
      RbacPermissionFilter.enabled => RbacEmptyState(
        icon: Icons.gpp_maybe_outlined,
        title: 'No permissions enabled',
        subtitle: 'Assign a role template or toggle direct capability switches to grant cafe access.',
        primaryLabel: 'Show All Capabilities',
        onPrimaryTap: widget.onResetFilters,
      ),
      RbacPermissionFilter.all => RbacEmptyState(
        icon: Icons.verified_user_outlined,
        title: 'No permissions found',
        subtitle: 'Reset filters to view all cafe capabilities.',
        primaryLabel: 'Show All Capabilities',
        onPrimaryTap: widget.onResetFilters,
      ),
    };
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({
    required this.category,
    required this.enabledCount,
    required this.totalCount,
  });

  final RbacPermissionCategory category;
  final int enabledCount;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            category.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.primary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$enabledCount/$totalCount active',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterCountChip extends StatelessWidget {
  const _FilterCountChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onSelected(),
      label: Text(
        '$label ($count)',
        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
      ),
    );
  }
}

class _PermissionRowCard extends StatelessWidget {
  const _PermissionRowCard({
    required this.perm,
    required this.enabled,
    required this.statusLabel,
    required this.statusBg,
    required this.statusFg,
    required this.isLocked,
    required this.isLockedOn,
    required this.onToggle,
    required this.onLockedTap,
  });

  final RbacPermissionEntity perm;
  final bool enabled;
  final String statusLabel;
  final Color statusBg;
  final Color statusFg;
  final bool isLocked;
  final bool isLockedOn;
  final Future<void> Function(bool nextValue)? onToggle;
  final VoidCallback? onLockedTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      color: enabled
          ? colorScheme.surfaceContainerLowest
          : colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: enabled
              ? colorScheme.primary.withValues(alpha: 0.35)
              : colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onToggle != null ? () => onToggle!(!enabled) : onLockedTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            perm.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      perm.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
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
                            color: statusBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isLocked) ...[
                                Icon(
                                  Icons.lock_outline_rounded,
                                  size: 13,
                                  color: statusFg,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Flexible(
                                child: Text(
                                  statusLabel,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: statusFg,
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
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            perm.name,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFamily: 'monospace',
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (perm.isSensitive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Sensitive',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSecondaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: RbacSwitch(
                  value: enabled,
                  isLockedOn: isLockedOn,
                  semanticLabel: '${perm.title} permission switch',
                  onChanged: onToggle == null ? null : (v) => onToggle!(v),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
