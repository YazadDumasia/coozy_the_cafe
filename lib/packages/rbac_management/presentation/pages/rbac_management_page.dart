import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/rbac_models.dart';
import '../../domain/services/rbac_permission_catalog.dart';
import '../bloc/rbac_cubit.dart';
import '../bloc/rbac_state.dart';
import '../widgets/rbac_empty_state.dart';
import '../widgets/rbac_permission_checklist.dart';
import '../widgets/rbac_role_dialogs.dart';
import '../widgets/rbac_switch.dart';
import '../widgets/rbac_user_create_flow.dart';
import '../widgets/user_action_failure_view.dart';

enum RbacWorkspaceMode { users, roles }

enum _MobileDestination {
  directory,
  userSummary,
  userRoles,
  userPermissions,
  userHistory,
  roleSummary,
  rolePermissions,
}

/// Adaptive Users & Access Control console built with [shared.ResponsiveLayout]
/// and [OrientationBuilder]:
/// - Mobile Portrait (<550px): Uncrowded push stack (`Directory` -> `Summary` ->
///   dedicated `Permissions` or `Roles` screens).
/// - Tablet (`550..1199px`), Desktop (`>=1200px`), and Phone Landscape:
///   Master-Detail split workspace with inline profile, role toggles, and live
///   24-capability checklist.
class RbacManagementPage extends StatefulWidget {
  const RbacManagementPage({
    super.key,
    this.initialMode = RbacWorkspaceMode.users,
  });

  final RbacWorkspaceMode initialMode;

  @override
  State<RbacManagementPage> createState() => _RbacManagementPageState();
}

class _RbacManagementPageState extends State<RbacManagementPage> {
  late RbacWorkspaceMode _mode;
  _MobileDestination _mobileDest = _MobileDestination.directory;
  bool _showCreateFlow = false;
  RbacUserEntity? _editingUser;
  int? _historyFocusUserId;
  bool _desktopHistoryTabActive = false;

  final _userSearchController = TextEditingController();
  final _roleSearchController = TextEditingController();

  final _userDirScrollController = ScrollController();
  final _userInspectorScrollController = ScrollController();
  final _roleDirScrollController = ScrollController();
  final _roleInspectorScrollController = ScrollController();
  final _mobileDetailScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _userSearchController.dispose();
    _roleSearchController.dispose();
    _userDirScrollController.dispose();
    _userInspectorScrollController.dispose();
    _roleDirScrollController.dispose();
    _roleInspectorScrollController.dispose();
    _mobileDetailScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RbacCubit, RbacState>(
      listenWhen: (prev, curr) {
        if (curr is! RbacLoaded) return false;
        return curr.snackMessage != null &&
            (prev is! RbacLoaded || prev.snackMessage != curr.snackMessage);
      },
      listener: (context, state) {
        if (state is! RbacLoaded || state.snackMessage == null) return;
        if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
          context.read<RbacCubit>().clearSnack();
          return;
        }
        final msg = state.snackMessage!;
        if (state.isErrorSnack) {
          shared.SnackBarUtils.showError(context, message: msg);
        } else {
          shared.SnackBarUtils.showSuccess(context, message: msg);
        }
        context.read<RbacCubit>().clearSnack();
      },
      builder: (context, state) {
        if (state is RbacInitial || state is RbacLoading) {
          return Scaffold(
            appBar: AppBar(title: const Text('Users & Access Control')),
            body: const Center(child: CircularProgressIndicator.adaptive()),
          );
        }

        if (state is RbacError) {
          return shared.ErrorPage(
            errorMsg: state.message,
            onPressedRetryButton: () {
              context.read<RbacCubit>().loadWorkspace();
            },
          );
        }

        if (state is! RbacLoaded) {
          return const SizedBox.shrink();
        }

        if (_showCreateFlow || _editingUser != null) {
          final wasEditing = _editingUser != null;
          final editedId = _editingUser?.id;
          return RbacUserCreateFlow(
            existingUser: _editingUser,
            onClose: () {
              setState(() {
                _showCreateFlow = false;
                _editingUser = null;
                if (wasEditing && editedId != null) {
                  _historyFocusUserId = editedId;
                  _desktopHistoryTabActive = true;
                  _mobileDest = _MobileDestination.userHistory;
                }
              });
            },
            onReviewCreatedUser: (created) {
              context.read<RbacCubit>().selectUser(created.id);
              setState(() {
                _showCreateFlow = false;
                _editingUser = null;
                _historyFocusUserId = wasEditing ? created.id : null;
                _desktopHistoryTabActive = wasEditing;
                _mode = RbacWorkspaceMode.users;
                _mobileDest = wasEditing
                    ? _MobileDestination.userHistory
                    : _MobileDestination.userPermissions;
              });
            },
          );
        }

        if (state.actionFailure != null) {
          return UserActionFailureView(
            failure: state.actionFailure!,
            onRetry: () {
              context.read<RbacCubit>().clearOutcomeOverlays();
            },
            onDismiss: () {
              context.read<RbacCubit>().clearOutcomeOverlays();
            },
          );
        }

        _syncSearchControllers(state);

        return OrientationBuilder(
          builder: (context, orientation) {
            final isLandscape = orientation == Orientation.landscape;
            return shared.ResponsiveLayout(
              mobile: _buildMobileExperience(context, state, isLandscape),
              tablet: _buildSplitWorkspace(
                context,
                state,
                isLandscape: isLandscape,
                isDesktop: false,
              ),
              desktop: _buildSplitWorkspace(
                context,
                state,
                isLandscape: isLandscape,
                isDesktop: true,
              ),
            );
          },
        );
      },
    );
  }

  void _syncSearchControllers(RbacLoaded state) {
    if (_userSearchController.text != state.userSearch) {
      _userSearchController.value = TextEditingValue(
        text: state.userSearch,
        selection: TextSelection.collapsed(offset: state.userSearch.length),
      );
    }
    if (_roleSearchController.text != state.roleSearch) {
      _roleSearchController.value = TextEditingValue(
        text: state.roleSearch,
        selection: TextSelection.collapsed(offset: state.roleSearch.length),
      );
    }
  }

  void _openCreateFlow() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _editingUser = null;
      _showCreateFlow = true;
    });
  }

  void _openEditUser(RbacUserEntity user) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _showCreateFlow = false;
      _editingUser = user;
    });
  }

  void _switchMode(RbacWorkspaceMode nextMode) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _mode = nextMode;
      _mobileDest = _MobileDestination.directory;
    });
  }

  // ---------------------------------------------------------------------------
  // MOBILE PORTRAIT / COMPACT PUSH FLOW (< 550px)
  // ---------------------------------------------------------------------------

  Widget _buildMobileExperience(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final bool canPopRoute = _mobileDest == _MobileDestination.directory;

    return PopScope(
      canPop: canPopRoute,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _popMobileStep();
        }
      },
      child: KeyedSubtree(
        key: ValueKey(_mobileDest),
        child: switch (_mobileDest) {
          _MobileDestination.directory => _buildMobileDirectoryScreen(
            context,
            state,
            isLandscape,
          ),
          _MobileDestination.userSummary => _buildMobileUserSummaryScreen(
            context,
            state,
            isLandscape,
          ),
          _MobileDestination.userRoles => _buildMobileUserRolesScreen(
            context,
            state,
            isLandscape,
          ),
          _MobileDestination.userPermissions =>
            _buildMobileUserPermissionsScreen(context, state, isLandscape),
          _MobileDestination.userHistory => _buildMobileUserHistoryScreen(
            context,
            state,
            isLandscape,
          ),
          _MobileDestination.roleSummary => _buildMobileRoleSummaryScreen(
            context,
            state,
            isLandscape,
          ),
          _MobileDestination.rolePermissions =>
            _buildMobileRolePermissionsScreen(context, state, isLandscape),
        },
      ),
    );
  }

  void _popMobileStep() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      switch (_mobileDest) {
        case _MobileDestination.userHistory:
          _desktopHistoryTabActive = false;
          if (_historyFocusUserId == _currentSelectedUserId()) {
            _historyFocusUserId = null;
          }
          _mobileDest = _MobileDestination.userSummary;
        case _MobileDestination.userPermissions:
        case _MobileDestination.userRoles:
          _mobileDest = _MobileDestination.userSummary;
        case _MobileDestination.userSummary:
          _mobileDest = _MobileDestination.directory;
        case _MobileDestination.rolePermissions:
          _mobileDest = _MobileDestination.roleSummary;
        case _MobileDestination.roleSummary:
          _mobileDest = _MobileDestination.directory;
        case _MobileDestination.directory:
          break;
      }
    });
  }

  int? _currentSelectedUserId() {
    final st = context.read<RbacCubit>().state;
    return st is RbacLoaded ? st.selectedUser?.id : null;
  }

  Widget _buildMobileDirectoryScreen(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final isShort = isLandscape && context.safeHeight < 500;
    final caller = state.snapshot.caller;
    final controller = _mode == RbacWorkspaceMode.users
        ? _userDirScrollController
        : _roleDirScrollController;

    return PrimaryScrollController(
      controller: controller,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          title: Text(
            _mode == RbacWorkspaceMode.users
                ? 'Users & Access'
                : 'Role Templates',
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            _ModeTogglePill(mode: _mode, onChanged: _switchMode, compact: true),
            const SizedBox(width: 6),
            if (_mode == RbacWorkspaceMode.users && caller.canManageUsers)
              IconButton(
                tooltip: 'New User',
                icon: const Icon(Icons.person_add_alt_1_rounded),
                onPressed: _openCreateFlow,
              ),
            if (_mode == RbacWorkspaceMode.roles && caller.canEditRoleTemplates)
              IconButton(
                tooltip: 'New Custom Role',
                icon: const Icon(Icons.add_moderator_outlined),
                onPressed: () => showCreateOrEditRoleDialog(
                  context,
                  context.read<RbacCubit>(),
                ),
              ),
          ],
        ),
        floatingActionButton: _buildMobileFab(context, state),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: _mode == RbacWorkspaceMode.users
              ? _buildUserDirectoryPane(
                  context,
                  state,
                  onTapUser: (u) {
                    context.read<RbacCubit>().selectUser(u.id);
                    setState(
                      () => _mobileDest = _MobileDestination.userSummary,
                    );
                  },
                )
              : _buildRoleDirectoryPane(
                  context,
                  state,
                  onTapRole: (r) {
                    context.read<RbacCubit>().selectRole(r.id);
                    setState(
                      () => _mobileDest = _MobileDestination.roleSummary,
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget? _buildMobileFab(BuildContext context, RbacLoaded state) {
    final caller = state.snapshot.caller;
    if (_mode == RbacWorkspaceMode.users && caller.canManageUsers) {
      return FloatingActionButton.extended(
        onPressed: _openCreateFlow,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('New User'),
      );
    }
    if (_mode == RbacWorkspaceMode.roles && caller.canEditRoleTemplates) {
      return FloatingActionButton.extended(
        onPressed: () =>
            showCreateOrEditRoleDialog(context, context.read<RbacCubit>()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Role'),
      );
    }
    return null;
  }

  Widget _buildMobileUserSummaryScreen(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final user = state.selectedUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: const Text('User Summary'),
        ),
        body: RbacEmptyState(
          icon: Icons.person_off_outlined,
          title: 'Account unavailable',
          subtitle: 'Return to the users list or create a new user account.',
          primaryLabel: 'Back to Directory',
          onPrimaryTap: _popMobileStep,
        ),
      );
    }

    final caller = state.snapshot.caller;
    final canManageTarget = caller.canManageTargetUser(user);
    final totalScopes = state.snapshot.permissions
        .where(
          (p) => !RbacPermissionCatalog.excludedPermissions.contains(p.name),
        )
        .length;
    final enabledScopes = user.effectivePermissions
        .where((p) => !RbacPermissionCatalog.excludedPermissions.contains(p))
        .length;

    final isShort = isLandscape && context.safeHeight < 500;
    return PrimaryScrollController(
      controller: _mobileDetailScrollController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          leading: IconButton(
            tooltip: 'Back to users',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: Text(user.fullName, overflow: TextOverflow.ellipsis),
          actions: [
            if (canManageTarget)
              IconButton(
                tooltip: 'Edit Profile',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _openEditUser(user),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: Scrollbar(
            controller: _mobileDetailScrollController,
            child: ListView(
              controller: _mobileDetailScrollController,
              padding: const EdgeInsets.all(
                16,
              ).copyWith(bottom: shared.BottomPadding.of(context, minimum: 20)),
              children: [
                _UserIdentityCard(
                  user: user,
                  snapshot: state.snapshot,
                  onEditTap: canManageTarget ? () => _openEditUser(user) : null,
                  onToggleActive: (next) => context
                      .read<RbacCubit>()
                      .setUserStatus(userId: user.id, isActive: next),
                ),
                const SizedBox(height: 12),
                _NavigationDrillCard(
                  icon: Icons.verified_user_outlined,
                  title: 'App Permissions ($enabledScopes/$totalScopes)',
                  subtitle:
                      '${user.directOnlyCount} direct override(s) · Tap to inspect inherited vs disabled capabilities and switch direct grants.',
                  badge: 'Permissions Screen',
                  onTap: () => setState(
                    () => _mobileDest = _MobileDestination.userPermissions,
                  ),
                ),
                const SizedBox(height: 10),
                _NavigationDrillCard(
                  icon: Icons.history_rounded,
                  title:
                      context.tr(
                        shared.LocaleKeys.activityTrackingHistoryTabTitle,
                        track: shared.TrackConstants.activityTrackingPageTrack,
                      ) ??
                      'History',
                  subtitle: 'View selected permissions first and full AM/PM timeline of actions done by or on this account.',
                  badge: 'Audit Timeline',
                  onTap: () => setState(() {
                    _desktopHistoryTabActive = true;
                    _mobileDest = _MobileDestination.userHistory;
                  }),
                ),
                const SizedBox(height: 10),
                _NavigationDrillCard(
                  icon: Icons.badge_outlined,
                  title: 'Assigned Role Templates (${user.roles.length})',
                  subtitle: user.roles.isEmpty
                      ? 'No roles assigned — tap to choose 1–8 roles'
                      : 'Active roles: ${user.roles.join(', ')}',
                  badge: '${user.roles.length} active',
                  onTap: () => setState(
                    () => _mobileDest = _MobileDestination.userRoles,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileUserRolesScreen(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final user = state.selectedUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: const Text('Assign Roles'),
        ),
        body: RbacEmptyState(
          icon: Icons.badge_outlined,
          title: 'No account selected',
          subtitle: 'Return to User Summary to select an account.',
          primaryLabel: 'Go Back',
          onPrimaryTap: _popMobileStep,
        ),
      );
    }

    final isShort = isLandscape && context.safeHeight < 500;
    return PrimaryScrollController(
      controller: _userInspectorScrollController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          leading: IconButton(
            tooltip: 'Back to user summary',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: Text(
            'Roles · ${user.fullName}',
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            TextButton(
              onPressed: () => setState(
                () => _mobileDest = _MobileDestination.userPermissions,
              ),
              child: const Text('Permissions ->'),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: Scrollbar(
            controller: _userInspectorScrollController,
            child: ListView(
              controller: _userInspectorScrollController,
              padding: const EdgeInsets.all(
                16,
              ).copyWith(bottom: shared.BottomPadding.of(context, minimum: 20)),
              children: [
                _UserRolesPanel(
                  user: user,
                  snapshot: state.snapshot,
                  onToggleRole: (role) => context
                      .read<RbacCubit>()
                      .toggleUserRole(user: user, role: role),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileUserPermissionsScreen(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final user = state.selectedUser;
    final isShort = isLandscape && context.safeHeight < 500;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: const Text('Permissions'),
        ),
        body: RbacEmptyState(
          icon: Icons.verified_user_outlined,
          title: 'No account selected',
          subtitle: 'Return to User Summary to select an account.',
          primaryLabel: 'Go Back',
          onPrimaryTap: _popMobileStep,
        ),
      );
    }

    return PrimaryScrollController(
      controller: _userInspectorScrollController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          leading: IconButton(
            tooltip: 'Back to user summary',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: Text(
            'Permissions · ${user.fullName}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: _buildUserChecklist(
            context,
            state,
            user,
            scrollController: _userInspectorScrollController,
          ),
        ),
      ),
    );
  }

  Widget _buildMobileUserHistoryScreen(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final user = state.selectedUser;
    if (user == null) {
      return _buildMobileDirectoryScreen(context, state, isLandscape);
    }
    final isShort = isLandscape && context.safeHeight < 500;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: isShort ? 48 : null,
        leading: IconButton(
          tooltip: 'Back to user summary',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _popMobileStep,
        ),
        title: Text(
          '${context.tr(shared.LocaleKeys.activityTrackingHistoryTabTitle, track: shared.TrackConstants.activityTrackingPageTrack) ?? 'History'} · ${user.fullName}',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        left: isLandscape,
        right: isLandscape,
        child: UserActivityHistoryView(
          personUserId: user.id,
          personUsername: user.username,
          personAuthorityTier: user.authorityTier,
          onManagePermissionsTap: () => setState(() {
            _desktopHistoryTabActive = false;
            if (_historyFocusUserId == user.id) {
              _historyFocusUserId = null;
            }
            _mobileDest = _MobileDestination.userPermissions;
          }),
          onOpenFullTimelineTap: () => context.push(
            '${core.AppRoutePath.activityTimelineScreenRoute}?userId=${user.id}&username=${Uri.encodeComponent(user.username)}',
          ),
        ),
      ),
    );
  }

  Widget _buildMobileRoleSummaryScreen(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final role = state.selectedRole;
    final isShort = isLandscape && context.safeHeight < 500;
    if (role == null) {
      return Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: const Text('Role Template'),
        ),
        body: RbacEmptyState(
          icon: Icons.security_outlined,
          title: 'No role selected',
          subtitle: 'Choose a role from the templates list.',
          primaryLabel: 'Go Back',
          onPrimaryTap: _popMobileStep,
        ),
      );
    }

    final cubit = context.read<RbacCubit>();
    final caller = state.snapshot.caller;
    final assignedUsers = state.snapshot.users
        .where((u) => u.roles.contains(role.name))
        .toList();

    return PrimaryScrollController(
      controller: _mobileDetailScrollController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          leading: IconButton(
            tooltip: 'Back to roles',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: Text('Role · ${role.name}', overflow: TextOverflow.ellipsis),
          actions: [
            if (caller.canEditRoleTemplates && !role.isSystem) ...[
              IconButton(
                tooltip: 'Edit Role',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showCreateOrEditRoleDialog(
                  context,
                  cubit,
                  existingRole: role,
                ),
              ),
              IconButton(
                tooltip: 'Delete Role',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () =>
                    showDeleteCustomRoleDialog(context, cubit, role),
              ),
            ],
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: Scrollbar(
            controller: _mobileDetailScrollController,
            child: ListView(
              controller: _mobileDetailScrollController,
              padding: const EdgeInsets.all(
                16,
              ).copyWith(bottom: shared.BottomPadding.of(context, minimum: 20)),
              children: [
                _RoleSummaryCard(
                  role: role,
                  snapshot: state.snapshot,
                  assignedUsers: assignedUsers,
                  onTapUser: (u) {
                    cubit.selectUser(u.id);
                    setState(() {
                      _mode = RbacWorkspaceMode.users;
                      _mobileDest = _MobileDestination.userSummary;
                    });
                  },
                  onAddScope: caller.canEditRoleTemplates
                      ? () => showCreateCustomPermissionDialog(context, cubit)
                      : null,
                ),
                const SizedBox(height: 12),
                _NavigationDrillCard(
                  icon: Icons.checklist_rtl_rounded,
                  title: 'Configure & Inspect Permissions',
                  subtitle: role.isImmutable
                      ? 'Superuser retains all app scopes cleanly.'
                      : 'Open the full capability checklist with Coozy status switches.',
                  badge: 'Role Permissions',
                  onTap: () => setState(
                    () => _mobileDest = _MobileDestination.rolePermissions,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileRolePermissionsScreen(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final role = state.selectedRole;
    if (role == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: const Text('Role Permissions'),
        ),
        body: RbacEmptyState(
          icon: Icons.checklist_rtl_rounded,
          title: 'No role selected',
          subtitle: 'Go back and pick a role template.',
          primaryLabel: 'Go Back',
          onPrimaryTap: _popMobileStep,
        ),
      );
    }

    final isShort = isLandscape && context.safeHeight < 500;
    return PrimaryScrollController(
      controller: _roleInspectorScrollController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          leading: IconButton(
            tooltip: 'Back to role summary',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _popMobileStep,
          ),
          title: Text(
            'Permissions · ${role.name}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: _buildRoleChecklist(
            context,
            state,
            role,
            scrollController: _roleInspectorScrollController,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TABLET, DESKTOP & PHONE LANDSCAPE SPLIT WORKSPACE (>= 550px)
  // ---------------------------------------------------------------------------

  Widget _buildSplitWorkspace(
    BuildContext context,
    RbacLoaded state, {
    required bool isLandscape,
    required bool isDesktop,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final caller = state.snapshot.caller;
    final cubit = context.read<RbacCubit>();
    final isShortLandscape = isLandscape && context.safeHeight < 500;
    final isTablet = shared.ResponsiveLayout.isTablet(context);
    final double directoryWidth = isShortLandscape
        ? 256
        : (isDesktop ? 360 : 250);

    final activeInspectorController = _mode == RbacWorkspaceMode.users
        ? _userInspectorScrollController
        : _roleInspectorScrollController;

    final splitRow = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: directoryWidth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              border: Border(
                right: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: _mode == RbacWorkspaceMode.users
                ? _buildUserDirectoryPane(
                    context,
                    state,
                    onTapUser: (u) => cubit.selectUser(u.id),
                  )
                : _buildRoleDirectoryPane(
                    context,
                    state,
                    onTapRole: (r) => cubit.selectRole(r.id),
                  ),
          ),
        ),
        Expanded(
          child: _mode == RbacWorkspaceMode.users
              ? _buildUserInspectorPane(context, state, isDesktop: isDesktop)
              : _buildRoleInspectorPane(context, state),
        ),
      ],
    );

    return PrimaryScrollController(
      controller: activeInspectorController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShortLandscape ? 48 : null,
          titleSpacing: 12,
          title: Row(
            children: [
              Flexible(
                child: Text(
                  isDesktop ? 'Users & Access Control' : 'Access Control',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              _ModeTogglePill(
                mode: _mode,
                onChanged: _switchMode,
                compact: isShortLandscape || isTablet,
              ),
            ],
          ),
          actions: [
            if (!isShortLandscape && isDesktop)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Chip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.verified_user_outlined, size: 16),
                  label: Text(
                    caller.roleName.toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            if (_mode == RbacWorkspaceMode.users && caller.canManageUsers)
              FilledButton.icon(
                onPressed: _openCreateFlow,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: Text(
                  (isShortLandscape || isTablet) ? 'New User' : '+ New User',
                ),
              ),
            if (_mode == RbacWorkspaceMode.roles &&
                caller.canEditRoleTemplates) ...[
              if (isDesktop && !isShortLandscape) ...[
                OutlinedButton.icon(
                  onPressed: () =>
                      showCreateCustomPermissionDialog(context, cubit),
                  icon: const Icon(Icons.add_task_rounded, size: 18),
                  label: const Text('New Scope'),
                ),
                const SizedBox(width: 8),
              ],
              FilledButton.icon(
                onPressed: () => showCreateOrEditRoleDialog(context, cubit),
                icon: const Icon(Icons.add_moderator_outlined, size: 18),
                label: const Text('New Role'),
              ),
            ],
            const SizedBox(width: 10),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: isDesktop
              ? Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1440),
                    child: splitRow,
                  ),
                )
              : splitRow,
        ),
      ),
    );
  }

  Widget _buildUserDirectoryPane(
    BuildContext context,
    RbacLoaded state, {
    required ValueChanged<RbacUserEntity> onTapUser,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final cubit = context.read<RbacCubit>();
    final users = state.filteredUsers;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Column(
            children: [
              TextField(
                controller: _userSearchController,
                autocorrect: false,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search users, roles, email...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: state.userSearch.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _userSearchController.clear();
                            cubit.setUserSearch('');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onChanged: cubit.setUserSearch,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Include inactive',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  RbacSwitch(
                    value: state.includeInactive,
                    semanticLabel: 'Include inactive accounts',
                    onChanged: cubit.setIncludeInactive,
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    tooltip: state.groupedByTier
                        ? 'Grouped by authority tier'
                        : 'Flat user list',
                    onPressed: cubit.toggleGroupedByTier,
                    icon: Icon(
                      state.groupedByTier
                          ? Icons.account_tree_rounded
                          : Icons.view_list_rounded,
                      size: 18,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: users.isEmpty
              ? (state.snapshot.users.isEmpty
                    ? RbacEmptyState(
                        icon: Icons.group_add_outlined,
                        badge: '0 Accounts',
                        title: 'No staff accounts yet',
                        subtitle: 'Create the first cafe login account. Superuser, Owner, and Manager can activate staff immediately.',
                        primaryLabel: state.snapshot.caller.canManageUsers
                            ? '+ New User'
                            : null,
                        onPrimaryTap: state.snapshot.caller.canManageUsers
                            ? _openCreateFlow
                            : null,
                      )
                    : RbacEmptyState(
                        icon: Icons.person_search_outlined,
                        title: 'No matching users',
                        subtitle: 'Try clearing your search or enabling Inactive accounts.',
                        primaryLabel: 'Reset User Filters',
                        onPrimaryTap: () {
                          _userSearchController.clear();
                          cubit.resetUserFilters();
                        },
                      ))
              : _buildUserListContent(
                  context,
                  state,
                  users,
                  onTapUser: onTapUser,
                ),
        ),
      ],
    );
  }

  Widget _buildUserListContent(
    BuildContext context,
    RbacLoaded state,
    List<RbacUserEntity> users, {
    required ValueChanged<RbacUserEntity> onTapUser,
  }) {
    final selectedId = state.selectedUser?.id;

    if (!state.groupedByTier) {
      return Scrollbar(
        controller: _userDirScrollController,
        child: ListView.separated(
          controller: _userDirScrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(12)
              .copyWith(bottom: shared.BottomPadding.of(context, minimum: 20)),
          itemCount: users.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final u = users[index];
            return _UserDirectoryCard(
              user: u,
              selected: u.id == selectedId,
              onTap: () => onTapUser(u),
            );
          },
        ),
      );
    }

    final tier1 = users.where((u) => u.authorityTier == 1).toList();
    final tier2 = users.where((u) => u.authorityTier == 2).toList();
    final tier3 = users.where((u) => u.authorityTier == 3).toList();

    return Scrollbar(
      controller: _userDirScrollController,
      child: ListView(
        controller: _userDirScrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(12)
            .copyWith(bottom: shared.BottomPadding.of(context, minimum: 20)),
        children: [
          for (final group in [
            ('Tier 1 · Leadership (Superuser / Owner / Admin)', tier1),
            ('Tier 2 · Management & Custom Roles', tier2),
            ('Tier 3 · Floor & Kitchen Operations', tier3),
          ])
            if (group.$2.isNotEmpty) ...[
              _TierGroupHeader(label: group.$1, count: group.$2.length),
              const SizedBox(height: 6),
              for (final u in group.$2) ...[
                _UserDirectoryCard(
                  user: u,
                  selected: u.id == selectedId,
                  onTap: () => onTapUser(u),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 6),
            ],
        ],
      ),
    );
  }

  Widget _buildUserInspectorPane(
    BuildContext context,
    RbacLoaded state, {
    required bool isDesktop,
  }) {
    final user = state.selectedUser;
    if (user == null) {
      return RbacEmptyState(
        icon: Icons.manage_accounts_outlined,
        title: state.snapshot.users.isEmpty
            ? 'No accounts to inspect'
            : 'Select a user account',
        subtitle: state.snapshot.users.isEmpty
            ? 'Create a cafe user account to review roles and permissions immediately.'
            : 'Pick any staff account on the left to inspect or customize their roles and cafe permissions.',
        primaryLabel: state.snapshot.caller.canManageUsers
            ? '+ Create Active Account'
            : null,
        onPrimaryTap: state.snapshot.caller.canManageUsers
            ? _openCreateFlow
            : null,
      );
    }

    final canManageTarget = state.snapshot.caller.canManageTargetUser(user);
    final identityCard = _UserIdentityCard(
      user: user,
      snapshot: state.snapshot,
      onEditTap: canManageTarget ? () => _openEditUser(user) : null,
      onToggleActive: (next) => context.read<RbacCubit>().setUserStatus(
        userId: user.id,
        isActive: next,
      ),
    );
    final rolesCard = _UserRolesPanel(
      user: user,
      snapshot: state.snapshot,
      onToggleRole: (role) =>
          context.read<RbacCubit>().toggleUserRole(user: user, role: role),
    );

    final headerWidgets = isDesktop
        ? <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: identityCard),
                const SizedBox(width: 12),
                Expanded(flex: 5, child: rolesCard),
              ],
            ),
            const SizedBox(height: 12),
          ]
        : <Widget>[
            identityCard,
            const SizedBox(height: 12),
            rolesCard,
            const SizedBox(height: 12),
          ];

    final bool showHistoryView =
        _desktopHistoryTabActive || _historyFocusUserId == user.id;

    final tabSwitcherStrip = _RbacUserInspectorModeBar(
      showHistory: showHistoryView,
      onSelectHistory: (nextShowHistory) {
        setState(() {
          _desktopHistoryTabActive = nextShowHistory;
          if (_mode == RbacWorkspaceMode.users) {
            _mobileDest = nextShowHistory
                ? _MobileDestination.userHistory
                : _MobileDestination.userSummary;
          }
          if (!nextShowHistory && _historyFocusUserId == user.id) {
            _historyFocusUserId = null;
          }
        });
      },
    );

    if (showHistoryView) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: tabSwitcherStrip,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: UserActivityHistoryView(
              personUserId: user.id,
              personUsername: user.username,
              personAuthorityTier: user.authorityTier,
              onManagePermissionsTap: () {
                setState(() {
                  _desktopHistoryTabActive = false;
                  if (_historyFocusUserId == user.id) {
                    _historyFocusUserId = null;
                  }
                });
              },
              onOpenFullTimelineTap: () => context.push(
                '${core.AppRoutePath.activityTimelineScreenRoute}?userId=${user.id}&username=${Uri.encodeComponent(user.username)}',
              ),
            ),
          ),
        ],
      );
    }

    return _buildUserChecklist(
      context,
      state,
      user,
      scrollController: _userInspectorScrollController,
      headerWidgets: [
        tabSwitcherStrip,
        const SizedBox(height: 12),
        ...headerWidgets,
      ],
    );
  }

  Widget _buildUserChecklist(
    BuildContext context,
    RbacLoaded state,
    RbacUserEntity user, {
    required ScrollController scrollController,
    List<Widget> headerWidgets = const [],
  }) {
    final cubit = context.read<RbacCubit>();
    return RbacPermissionChecklist.forUser(
      key: ValueKey('user_perm_${user.id}'),
      permissions: state.snapshot.permissions,
      caller: state.snapshot.caller,
      effectivePermissions: user.effectivePermissions.toSet(),
      directPermissions: user.directPermissions.toSet(),
      inheritedFromRoles: user.inheritedFromRoles,
      filter: state.permFilter,
      searchQuery: state.permSearch,
      canEditUser: state.snapshot.caller.canManageTargetUser(user),
      scrollController: scrollController,
      headerWidgets: headerWidgets,
      onFilterChanged: cubit.setPermFilter,
      onSearchChanged: cubit.setPermSearch,
      onResetFilters: cubit.resetPermissionFilters,
      onClearDirect: () => cubit.clearUserDirectPermissions(user),
      onTogglePermission: (perm, _) async {
        await cubit.toggleUserDirectPermission(user: user, permission: perm);
      },
    );
  }

  Widget _buildRoleDirectoryPane(
    BuildContext context,
    RbacLoaded state, {
    required ValueChanged<RbacRoleEntity> onTapRole,
  }) {
    final cubit = context.read<RbacCubit>();
    final roles = state.filteredRoles;
    final selectedId = state.selectedRole?.id;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          child: TextField(
            controller: _roleSearchController,
            autocorrect: false,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Search role templates...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: state.roleSearch.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _roleSearchController.clear();
                        cubit.setRoleSearch('');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onChanged: cubit.setRoleSearch,
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: roles.isEmpty
              ? RbacEmptyState(
                  icon: Icons.security_outlined,
                  title: state.snapshot.roles.isEmpty
                      ? 'No role templates configured'
                      : 'No matching role templates',
                  subtitle: state.snapshot.roles.isEmpty
                      ? 'Superuser can create role templates to bundle cafe permissions.'
                      : 'No role template matches "${state.roleSearch.trim()}".',
                  primaryLabel: state.roleSearch.isNotEmpty
                      ? 'Clear Role Search'
                      : (state.snapshot.caller.canEditRoleTemplates
                            ? '+ New Custom Role'
                            : null),
                  onPrimaryTap: state.roleSearch.isNotEmpty
                      ? () {
                          _roleSearchController.clear();
                          cubit.setRoleSearch('');
                        }
                      : (state.snapshot.caller.canEditRoleTemplates
                            ? () => showCreateOrEditRoleDialog(context, cubit)
                            : null),
                )
              : Scrollbar(
                  controller: _roleDirScrollController,
                  child: ListView.separated(
                    controller: _roleDirScrollController,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(12).copyWith(
                      bottom: shared.BottomPadding.of(context, minimum: 20),
                    ),
                    itemCount: roles.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final role = roles[index];
                      return _RoleDirectoryCard(
                        role: role,
                        selected: role.id == selectedId,
                        onTap: () => onTapRole(role),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildRoleInspectorPane(BuildContext context, RbacLoaded state) {
    final role = state.selectedRole;
    if (role == null) {
      return const RbacEmptyState(
        icon: Icons.badge_outlined,
        title: 'Select a role template',
        subtitle: 'Choose a role template from the left to inspect its enabled and disabled app capabilities and assigned users.',
      );
    }

    final cubit = context.read<RbacCubit>();
    final caller = state.snapshot.caller;
    final assignedUsers = state.snapshot.users
        .where((u) => u.roles.contains(role.name))
        .toList();

    return _buildRoleChecklist(
      context,
      state,
      role,
      scrollController: _roleInspectorScrollController,
      headerWidgets: [
        _RoleSummaryCard(
          role: role,
          snapshot: state.snapshot,
          assignedUsers: assignedUsers,
          onTapUser: (u) {
            cubit.selectUser(u.id);
            setState(() => _mode = RbacWorkspaceMode.users);
          },
          onEditRole: (caller.canEditRoleTemplates && !role.isSystem)
              ? () => showCreateOrEditRoleDialog(
                  context,
                  cubit,
                  existingRole: role,
                )
              : null,
          onDeleteRole: (caller.canEditRoleTemplates && !role.isSystem)
              ? () => showDeleteCustomRoleDialog(context, cubit, role)
              : null,
          onAddScope: caller.canEditRoleTemplates
              ? () => showCreateCustomPermissionDialog(context, cubit)
              : null,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildRoleChecklist(
    BuildContext context,
    RbacLoaded state,
    RbacRoleEntity role, {
    required ScrollController scrollController,
    List<Widget> headerWidgets = const [],
  }) {
    final cubit = context.read<RbacCubit>();
    return RbacPermissionChecklist.forRole(
      key: ValueKey('role_perm_${role.id}'),
      permissions: state.snapshot.permissions,
      caller: state.snapshot.caller,
      roleName: role.name,
      isRoleImmutable: role.isImmutable,
      roleEnabledPermissions: role.permissionNames.toSet(),
      roleFilter: state.rolePermFilter,
      searchQuery: state.rolePermSearch,
      scrollController: scrollController,
      headerWidgets: headerWidgets,
      onRoleFilterChanged: cubit.setRolePermFilter,
      onSearchChanged: cubit.setRolePermSearch,
      onResetFilters: cubit.resetRoleFilters,
      onTogglePermission: (perm, _) async {
        await cubit.toggleRoleTemplatePermission(role: role, permission: perm);
      },
    );
  }
}

// =============================================================================
// SUB-COMPONENTS
// =============================================================================

class _ModeTogglePill extends StatelessWidget {
  const _ModeTogglePill({
    required this.mode,
    required this.onChanged,
    this.compact = false,
  });

  final RbacWorkspaceMode mode;
  final ValueChanged<RbacWorkspaceMode> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ModeChipButton(
            label: 'Users',
            selected: mode == RbacWorkspaceMode.users,
            compact: compact,
            onTap: () => onChanged(RbacWorkspaceMode.users),
          ),
          _ModeChipButton(
            label: 'Roles',
            selected: mode == RbacWorkspaceMode.roles,
            compact: compact,
            onTap: () => onChanged(RbacWorkspaceMode.roles),
          ),
        ],
      ),
    );
  }
}

class _ModeChipButton extends StatelessWidget {
  const _ModeChipButton({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: compact ? 5 : 6,
        ),
        decoration: BoxDecoration(
          color: selected ? colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: selected
                ? colorScheme.onPrimary
                : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _TierGroupHeader extends StatelessWidget {
  const _TierGroupHeader({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.primary,
              ),
            ),
          ),
          Text(
            '$count',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _UserDirectoryCard extends StatelessWidget {
  const _UserDirectoryCard({
    required this.user,
    required this.selected,
    required this.onTap,
  });

  final RbacUserEntity user;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final cleanPermCount = user.effectivePermissions
        .where((p) => !RbacPermissionCatalog.excludedPermissions.contains(p))
        .length;

    return Card(
      color: selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.42)
          : colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? colorScheme.primary : colorScheme.outlineVariant,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: user.isActive
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerHighest,
                child: Text(
                  user.initials,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: user.isActive
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.fullName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _StatusPill(isActive: user.isActive),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${user.username} · ${user.email}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final r in user.roles.take(2))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              r,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSecondaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (user.roles.length > 2)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '+${user.roles.length - 2} roles',
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$cleanPermCount scopes',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleDirectoryCard extends StatelessWidget {
  const _RoleDirectoryCard({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final RbacRoleEntity role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final cleanPermCount = role.permissionNames
        .where((p) => !RbacPermissionCatalog.excludedPermissions.contains(p))
        .length;

    return Card(
      color: selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.42)
          : colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? colorScheme.primary : colorScheme.outlineVariant,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      role.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: role.isSystem
                          ? colorScheme.secondaryContainer
                          : colorScheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      role.isImmutable
                          ? 'Immutable'
                          : (role.isSystem ? 'System' : 'Custom'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: role.isSystem
                            ? colorScheme.onSecondaryContainer
                            : colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              if (role.description.isUsable) ...[
                const SizedBox(height: 6),
                Text(
                  role.description!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _MiniBadge(label: 'Tier ${role.tier}'),
                  _MiniBadge(
                    label: role.isImmutable
                        ? 'All Scopes'
                        : '$cleanPermCount scopes',
                  ),
                  _MiniBadge(label: '${role.assignedUserCount} user(s)'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserIdentityCard extends StatelessWidget {
  const _UserIdentityCard({
    required this.user,
    required this.snapshot,
    required this.onToggleActive,
    this.onEditTap,
  });

  final RbacUserEntity user;
  final RbacWorkspaceSnapshot snapshot;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback? onEditTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final canManage = snapshot.caller.canManageTargetUser(user);
    final isQuorumLocked = snapshot.isLastActiveManager(user);
    final canToggleStatus = canManage && !isQuorumLocked;
    final lang = Localizations.localeOf(context).languageCode;

    final phoneLabel = user.phoneNumber.isUsable
        ? '${user.isoCode.orPlaceholder('+91')} ${user.phoneNumber!.trim()}'
        : '-';

    return Card(
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: user.isActive
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  child: Text(
                    user.initials,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: user.isActive
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.fullName,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '@${user.username} · ${user.email.orPlaceholder()}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onEditTap != null)
                  IconButton.outlined(
                    tooltip: 'Edit profile details',
                    onPressed: onEditTap,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Material(
              color: user.isActive
                  ? colorScheme.primaryContainer.withValues(alpha: 0.45)
                  : colorScheme.errorContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: canToggleStatus
                    ? () => onToggleActive(!user.isActive)
                    : () => shared.SnackBarUtils.showInfo(
                        context,
                        message: isQuorumLocked
                            ? 'Locked: At least one active user manager must remain.'
                            : 'Locked: This account exceeds your active scope ceiling.',
                      ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.isActive
                                  ? 'Account Status · Active'
                                  : 'Account Status · Deactivated',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              isQuorumLocked
                                  ? 'Locked: At least one active user manager must remain.'
                                  : (!canManage
                                        ? 'Locked: Outside your current scope ceiling.'
                                        : 'Toggle immediately to enable or suspend POS sign-in.'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      RbacSwitch(
                        value: user.isActive,
                        isLockedOn: isQuorumLocked && user.isActive,
                        semanticLabel: '${user.fullName} active status switch',
                        onChanged: canToggleStatus ? onToggleActive : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _InfoFieldChip(
                  icon: Icons.phone_outlined,
                  label: 'Phone',
                  value: phoneLabel,
                ),
                _InfoFieldChip(
                  icon: Icons.person_outline_rounded,
                  label: 'Gender',
                  value: user.gender.orPlaceholder(),
                ),
                _InfoFieldChip(
                  icon: Icons.admin_panel_settings_outlined,
                  label: 'Created by',
                  value: user.createdByUsername.orPlaceholder(),
                ),
                _InfoFieldChip(
                  icon: Icons.schedule_rounded,
                  label: 'Last login',
                  value: _formatDayOrDate(user.lastLoginAt, lang),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UserRolesPanel extends StatelessWidget {
  const _UserRolesPanel({
    required this.user,
    required this.snapshot,
    required this.onToggleRole,
  });

  final RbacUserEntity user;
  final RbacWorkspaceSnapshot snapshot;
  final Future<bool> Function(RbacRoleEntity role) onToggleRole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final caller = snapshot.caller;
    final canManageTarget = caller.canManageTargetUser(user);

    return Card(
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Assigned Role Templates (${user.roles.length}/8)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _MiniBadge(label: 'Tier ${user.authorityTier}'),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Multi-role templates combine additively. Removing a role immediately revokes permissions not held by remaining roles or direct grants.',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            if (snapshot.roles.isEmpty)
              const RbacEmptyState(
                icon: Icons.badge_outlined,
                title: 'No roles available',
                subtitle: 'No role templates exist in the workspace.',
              )
            else
              for (final role in snapshot.roles) ...[
                Builder(
                  builder: (context) {
                    final hasRole = user.roles.contains(role.name);
                    final canAssign = caller.canAssignRole(role);
                    final bool isLastRoleLock =
                        hasRole && user.roles.length <= 1;
                    final bool canSwitch =
                        canManageTarget && canAssign && !isLastRoleLock;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: hasRole
                            ? colorScheme.primaryContainer.withValues(
                                alpha: 0.32,
                              )
                            : colorScheme.surfaceContainerLow,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: hasRole
                                ? colorScheme.primary.withValues(alpha: 0.45)
                                : colorScheme.outlineVariant,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: canSwitch
                              ? () => onToggleRole(role)
                              : () => shared.SnackBarUtils.showInfo(
                                  context,
                                  message: !canManageTarget
                                      ? 'Locked: Target account exceeds your role ceiling.'
                                      : (!canAssign
                                            ? '"${role.name}" exceeds your current role ceiling.'
                                            : 'Every user account must retain at least 1 role template.'),
                                ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            role.name,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                          _MiniBadge(label: 'T${role.tier}'),
                                          if (!canAssign)
                                            _MiniBadge(label: 'Above Ceiling')
                                          else if (isLastRoleLock)
                                            _MiniBadge(label: 'Min 1 Role'),
                                        ],
                                      ),
                                      if (role.description.isUsable) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          role.description!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                RbacSwitch(
                                  value: hasRole,
                                  isLockedOn: hasRole && isLastRoleLock,
                                  semanticLabel:
                                      '${role.name} assignment switch',
                                  onChanged: canSwitch
                                      ? (_) => onToggleRole(role)
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _RoleSummaryCard extends StatelessWidget {
  const _RoleSummaryCard({
    required this.role,
    required this.snapshot,
    required this.assignedUsers,
    required this.onTapUser,
    this.onEditRole,
    this.onDeleteRole,
    this.onAddScope,
  });

  final RbacRoleEntity role;
  final RbacWorkspaceSnapshot snapshot;
  final List<RbacUserEntity> assignedUsers;
  final ValueChanged<RbacUserEntity> onTapUser;
  final VoidCallback? onEditRole;
  final VoidCallback? onDeleteRole;
  final VoidCallback? onAddScope;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final caller = snapshot.caller;

    return Card(
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  role.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                _MiniBadge(label: 'Tier ${role.tier}'),
                _MiniBadge(
                  label: role.isImmutable
                      ? 'Immutable · Superuser'
                      : (role.isSystem ? 'Built-in Template' : 'Custom Role'),
                ),
              ],
            ),
            if (role.description.isUsable) ...[
              const SizedBox(height: 6),
              Text(
                role.description!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (onAddScope != null ||
                onEditRole != null ||
                onDeleteRole != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (onAddScope != null)
                    OutlinedButton.icon(
                      onPressed: onAddScope,
                      icon: const Icon(Icons.add_task_rounded, size: 16),
                      label: const Text('Custom Scope'),
                    ),
                  if (onEditRole != null)
                    OutlinedButton.icon(
                      onPressed: onEditRole,
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit Role'),
                    ),
                  if (onDeleteRole != null)
                    OutlinedButton.icon(
                      onPressed: onDeleteRole,
                      icon: const Icon(Icons.delete_outline_rounded, size: 16),
                      label: const Text('Delete'),
                    ),
                ],
              ),
            ],
            if (!caller.canEditRoleTemplates) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Read-only inspection for ${caller.roleName.toUpperCase()}: you can inspect enabled vs disabled scopes and tap any assigned user below to review their access immediately.',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              'Assigned Accounts (${assignedUsers.length})',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            if (assignedUsers.isEmpty)
              const RbacEmptyState(
                icon: Icons.person_off_outlined,
                title: 'No staff assigned to this role',
                subtitle: 'Assign this role template to any user from the Users Directory.',
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final u in assignedUsers)
                    ActionChip(
                      avatar: CircleAvatar(
                        child: Text(
                          u.initials,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      label: Text('${u.fullName} (@${u.username})'),
                      onPressed: () => onTapUser(u),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _NavigationDrillCard extends StatelessWidget {
  const _NavigationDrillCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: colorScheme.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _MiniBadge(label: badge),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isActive
            ? colorScheme.primaryContainer
            : colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isActive ? 'Active' : 'Disabled',
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: isActive
              ? colorScheme.onPrimaryContainer
              : colorScheme.onErrorContainer,
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _InfoFieldChip extends StatelessWidget {
  const _InfoFieldChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDayOrDate(DateTime? dt, String languageCode) {
  if (dt == null) return 'Never signed in';
  final local = dt.toLocal();
  final now = DateTime.now();
  final yesterday = now.subtract(const Duration(days: 1));
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    return 'Today, ${DateFormat(core.DateUtil.timeFormat2, languageCode).format(local)}';
  }
  if (local.year == yesterday.year &&
      local.month == yesterday.month &&
      local.day == yesterday.day) {
    return 'Yesterday, ${DateFormat(core.DateUtil.timeFormat2, languageCode).format(local)}';
  }
  return DateFormat('d MMM yyyy', languageCode).format(local);
}

class _RbacUserInspectorModeBar extends StatelessWidget {
  const _RbacUserInspectorModeBar({
    required this.showHistory,
    required this.onSelectHistory,
  });

  final bool showHistory;
  final ValueChanged<bool> onSelectHistory;

  @override
  Widget build(BuildContext context) {
    const t = shared.TrackConstants.activityTrackingPageTrack;
    final fullPermLabel =
        context.tr(
          shared.LocaleKeys.activityTrackingRbacPermissionsTab,
          track: t,
        ) ??
        'Permissions & Roles';
    final historyLabel =
        context.tr(
          shared.LocaleKeys.activityTrackingHistoryTabTitle,
          track: t,
        ) ??
        'History';

    Widget buildSegmented({required bool compact}) {
      return Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            style: compact
                ? SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  )
                : null,
            segments: [
              ButtonSegment<bool>(
                value: false,
                icon: const Icon(Icons.verified_user_outlined, size: 17),
                label: Text(compact ? 'Access' : fullPermLabel),
              ),
              ButtonSegment<bool>(
                value: true,
                icon: const Icon(Icons.history_rounded, size: 17),
                label: Text(historyLabel),
              ),
            ],
            selected: {showHistory},
            onSelectionChanged: (sel) {
              if (sel.isNotEmpty) {
                onSelectHistory(sel.first);
              }
            },
          ),
        ),
      );
    }

    return shared.ResponsiveLayout(
      mobile: buildSegmented(compact: true),
      tablet: buildSegmented(compact: false),
      desktop: buildSegmented(compact: false),
    );
  }
}
