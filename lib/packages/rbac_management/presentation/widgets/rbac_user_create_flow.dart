import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/rbac_models.dart';
import '../../domain/services/rbac_permission_catalog.dart';
import '../bloc/rbac_cubit.dart';
import '../bloc/rbac_state.dart';
import 'rbac_empty_state.dart';
import 'rbac_permission_checklist.dart';
import 'rbac_switch.dart';
import 'user_action_failure_view.dart';
import 'user_created_success_view.dart';

/// Responsive flow for creating a new active user (with immediate role &
/// permission review, zero approval delay) or editing an existing user profile.
///
/// Adapts via [shared.ResponsiveLayout] + [OrientationBuilder]:
/// - Mobile portrait (<550px): 3-step uncrowded push sequence (`Identity` ->
///   `Roles` -> dedicated `Permissions Screen`).
/// - Tablet / Desktop / Landscape (>=550px): 2-pane live workspace where role
///   switches immediately update the permission checklist on the right.
class RbacUserCreateFlow extends StatefulWidget {
  const RbacUserCreateFlow({
    super.key,
    this.existingUser,
    required this.onClose,
    this.onReviewCreatedUser,
  });

  final RbacUserEntity? existingUser;
  final VoidCallback onClose;
  final ValueChanged<RbacUserEntity>? onReviewCreatedUser;

  @override
  State<RbacUserCreateFlow> createState() => _RbacUserCreateFlowState();
}

class _RbacUserCreateFlowState extends State<RbacUserCreateFlow> {
  final _identityFormKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _isoCodeController;
  late final TextEditingController _phoneController;
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _selectedGender;
  bool _showPassword = false;
  int _mobileStep = 0;

  late Set<int> _selectedRoleIds;
  final Set<int> _selectedDirectPermissionIds = <int>{};
  bool _initializedDefaults = false;

  RbacPermissionFilter _previewFilter = RbacPermissionFilter.all;
  String _previewSearch = '';

  bool get _isEditing => widget.existingUser != null;

  static const List<String> _genderOptions = [
    'Male',
    'Female',
    'Non-binary',
    'Prefer not to say',
  ];

  static final List<TextInputFormatter> _nameInputFormatters = [
    FilteringTextInputFormatter.deny(RegExp('[0-9]')),
    FilteringTextInputFormatter.deny(RegExp(r'^\s')),
    FilteringTextInputFormatter.deny(RegExp(r'\s\s'), replacementString: ' '),
  ];

  @override
  void initState() {
    super.initState();
    final u = widget.existingUser;
    _firstNameController = TextEditingController(text: u?.firstName ?? '');
    _lastNameController = TextEditingController(text: u?.lastName ?? '');
    _usernameController = TextEditingController(text: u?.username ?? '');
    _emailController = TextEditingController(text: u?.email ?? '');
    _isoCodeController = TextEditingController(text: u?.isoCode ?? '+91');
    _phoneController = TextEditingController(text: u?.phoneNumber ?? '');
    _selectedGender = _genderOptions.contains(u?.gender) ? u?.gender : null;
    _selectedRoleIds = <int>{};
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedDefaults) return;
    final state = context.read<RbacCubit>().state;
    if (state is RbacLoaded && !_isEditing) {
      _initializedDefaults = true;
      final roles = state.snapshot.roles;
      final defaultRole = roles.where(
        (r) => r.name == 'waiter' && state.snapshot.caller.canAssignRole(r),
      );
      if (defaultRole.isNotEmpty) {
        _selectedRoleIds.add(defaultRole.first.id);
      } else {
        for (final r in roles) {
          if (state.snapshot.caller.canAssignRole(r)) {
            _selectedRoleIds.add(r.id);
            break;
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _isoCodeController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RbacCubit, RbacState>(
      listenWhen: (prev, curr) {
        final justSucceeded =
            curr is RbacLoaded &&
            curr.justCreatedUser != null &&
            (prev is! RbacLoaded || prev.justCreatedUser == null);
        return justSucceeded;
      },
      listener: (context, state) {
        TextInput.finishAutofillContext();
      },
      builder: (context, state) {
        if (state is! RbacLoaded) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }

        if (state.justCreatedUser != null) {
          final created = state.justCreatedUser!;
          return UserCreatedSuccessView(
            createdUser: created,
            totalPermissionsCount: state.snapshot.permissions
                .where(
                  (p) => !RbacPermissionCatalog.excludedPermissions.contains(
                    p.name,
                  ),
                )
                .length,
            onReviewPermissions: () {
              final cubit = context.read<RbacCubit>();
              cubit.selectUser(created.id);
              cubit.clearOutcomeOverlays();
              if (widget.onReviewCreatedUser != null) {
                widget.onReviewCreatedUser!(created);
              } else {
                widget.onClose();
              }
            },
            onDone: () {
              context.read<RbacCubit>().clearOutcomeOverlays();
              widget.onClose();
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
              widget.onClose();
            },
          );
        }

        return Stack(
          children: [
            if (_isEditing)
              _buildEditProfileScaffold(context, state)
            else
              _buildCreateFlowResponsive(context, state),
            if (state.isSubmitting)
              Positioned.fill(
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.scrim
                      .withValues(alpha: 0.35),
                  child: Center(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator.adaptive(),
                            const SizedBox(height: 14),
                            Text(
                              _isEditing
                                  ? 'Updating user profile...'
                                  : 'Creating active user account...',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCreateFlowResponsive(BuildContext context, RbacLoaded state) {
    return OrientationBuilder(
      builder: (context, orientation) {
        final isLandscape = orientation == Orientation.landscape;
        return shared.ResponsiveLayout(
          mobile: _buildMobileCreateScaffold(context, state, isLandscape),
          tablet: _buildWideCreateScaffold(context, state, isLandscape),
          desktop: _buildWideCreateScaffold(context, state, isLandscape),
        );
      },
    );
  }

  Widget _buildEditProfileScaffold(BuildContext context, RbacLoaded state) {
    final isLandscape = context.isLandscape;
    final isShort = isLandscape && context.safeHeight < 500;
    return PrimaryScrollController(
      controller: _scrollController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: widget.onClose,
          ),
          title: Text(
            'Edit · ${widget.existingUser!.fullName}',
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            FilledButton.icon(
              onPressed: () => _submitProfileUpdate(context),
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Save'),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: Scrollbar(
            controller: _scrollController,
            child: SingleChildScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(
                16,
              ).copyWith(bottom: shared.BottomPadding.of(context, minimum: 24)),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: _buildIdentityFormCard(
                    context,
                    state,
                    includePassword: false,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileCreateScaffold(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final isShort = isLandscape && context.safeHeight < 500;
    final stepTitles = const [
      'New User · Identity',
      'New User · Roles',
      'New User · Permissions',
    ];

    return PrimaryScrollController(
      controller: _scrollController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShort ? 48 : null,
          leading: IconButton(
            tooltip: _mobileStep == 0 ? 'Cancel' : 'Previous step',
            icon: Icon(
              _mobileStep == 0 ? Icons.close_rounded : Icons.arrow_back_rounded,
            ),
            onPressed: () {
              if (_mobileStep == 0) {
                widget.onClose();
              } else {
                setState(() => _mobileStep--);
              }
            },
          ),
          title: Text(stepTitles[_mobileStep]),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _StepIndicatorStrip(
                currentStep: _mobileStep,
                onSelectStep: (target) {
                  if (target < _mobileStep) {
                    setState(() => _mobileStep = target);
                  }
                },
              ),
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          left: isLandscape,
          right: isLandscape,
          child: switch (_mobileStep) {
            0 => Scrollbar(
              controller: _scrollController,
              child: ListView(
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(16).copyWith(
                  bottom: shared.BottomPadding.of(context, minimum: 16),
                ),
                children: [
                  _AutonomousNoteBanner(caller: state.snapshot.caller),
                  const SizedBox(height: 12),
                  _buildIdentityFormCard(context, state, includePassword: true),
                ],
              ),
            ),
            1 => Scrollbar(
              controller: _scrollController,
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(16).copyWith(
                  bottom: shared.BottomPadding.of(context, minimum: 16),
                ),
                children: [_buildRolePickerCard(context, state)],
              ),
            ),
            _ => _buildLivePermissionChecklist(
              context,
              state,
              headerWidgets: [
                _AutonomousNoteBanner(caller: state.snapshot.caller),
                const SizedBox(height: 10),
              ],
            ),
          },
        ),
        bottomNavigationBar: _MobileWizardBottomBar(
          step: _mobileStep,
          selectedRolesCount: _selectedRoleIds.length,
          onBack: _mobileStep == 0
              ? widget.onClose
              : () => setState(() => _mobileStep--),
          onNext: () => _handleMobileNext(context),
          onSubmit: () => _submitCreateUser(context),
        ),
      ),
    );
  }

  Widget _buildWideCreateScaffold(
    BuildContext context,
    RbacLoaded state,
    bool isLandscape,
  ) {
    final isShortLandscape = isLandscape && context.safeHeight < 500;
    final isDesktop = shared.ResponsiveLayout.isDesktop(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final splitRow = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 5,
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: Scrollbar(
              controller: _scrollController,
              child: ListView(
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(16).copyWith(
                  bottom: shared.BottomPadding.of(context, minimum: 20),
                ),
                children: [
                  _AutonomousNoteBanner(caller: state.snapshot.caller),
                  const SizedBox(height: 12),
                  _buildIdentityFormCard(context, state, includePassword: true),
                  const SizedBox(height: 14),
                  _buildRolePickerCard(context, state),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          flex: 6,
          child: _buildLivePermissionChecklist(
            context,
            state,
            headerWidgets: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Immediate Permission Review (Live Preview)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return PrimaryScrollController(
      controller: _scrollController,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: isShortLandscape ? 48 : null,
          leading: IconButton(
            tooltip: 'Back to users',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: widget.onClose,
          ),
          title: Text(
            isDesktop ? 'Create Active Staff Account' : 'New Active User',
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            FilledButton.icon(
              onPressed: () => _submitCreateUser(context),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: Text(
                isDesktop ? 'CREATE ACTIVE ACCOUNT' : 'Create Account',
              ),
            ),
            const SizedBox(width: 12),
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

  Widget _buildIdentityFormCard(
    BuildContext context,
    RbacLoaded state, {
    required bool includePassword,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      color: colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Form(
            key: _identityFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Account Identity',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final firstNameField = TextFormField(
                      controller: _firstNameController,
                      maxLength: 50,
                      inputFormatters: _nameInputFormatters,
                      textCapitalization: TextCapitalization.words,
                      keyboardType: TextInputType.name,
                      autofillHints: const [AutofillHints.givenName],
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'First name *',
                        counterText: '',
                      ),
                      validator: (v) {
                        if ((v ?? '').trim().isEmpty) {
                          return 'Enter first name';
                        }
                        return null;
                      },
                    );
                    final lastNameField = TextFormField(
                      controller: _lastNameController,
                      maxLength: 50,
                      inputFormatters: _nameInputFormatters,
                      textCapitalization: TextCapitalization.words,
                      keyboardType: TextInputType.name,
                      autofillHints: const [AutofillHints.familyName],
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Last name *',
                        counterText: '',
                      ),
                      validator: (v) {
                        if ((v ?? '').trim().isEmpty) {
                          return 'Enter last name';
                        }
                        return null;
                      },
                    );
                    final wideRow = Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: firstNameField),
                        const SizedBox(width: 12),
                        Expanded(child: lastNameField),
                      ],
                    );
                    return shared.ResponsiveLayout(
                      mobile: Column(
                        children: [
                          firstNameField,
                          const SizedBox(height: 12),
                          lastNameField,
                        ],
                      ),
                      tablet: wideRow,
                      desktop: wideRow,
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _usernameController,
                  maxLength: 100,
                  keyboardType: TextInputType.text,
                  autofillHints: const [AutofillHints.username],
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Username *',
                    hintText: 'e.g. aarav_floor',
                    counterText: '',
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().length < 3) {
                      return 'Username needs at least 3 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailController,
                  maxLength: 255,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Work email *',
                    hintText: 'e.g. aarav@coozycafe.in',
                    counterText: '',
                  ),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (!text.contains('@') || !text.contains('.')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 88,
                      child: TextFormField(
                        controller: _isoCodeController,
                        maxLength: 6,
                        keyboardType: TextInputType.phone,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Code',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _phoneController,
                        maxLength: 20,
                        keyboardType: TextInputType.phone,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        autocorrect: false,
                        textInputAction: includePassword
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: includePassword
                            ? null
                            : (_) => _submitProfileUpdate(context),
                        decoration: const InputDecoration(
                          labelText: 'Phone number',
                          hintText: 'Optional contact number',
                          counterText: '',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedGender,
                  decoration: const InputDecoration(
                    labelText: 'Gender (optional)',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Not specified'),
                    ),
                    for (final g in _genderOptions)
                      DropdownMenuItem<String?>(value: g, child: Text(g)),
                  ],
                  onChanged: (v) => setState(() => _selectedGender = v),
                ),
                if (includePassword) ...[
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: !_showPassword,
                    autocorrect: false,
                    maxLength: 128,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Initial password *',
                      helperText:
                          'Min 12 characters. Cannot equal username or email.',
                      helperMaxLines: 2,
                      counterText: '',
                      suffixIcon: IconButton(
                        tooltip: _showPassword
                            ? 'Hide password'
                            : 'Show password',
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                      ),
                    ),
                    validator: (v) {
                      if ((v ?? '').isEmpty) {
                        return 'Enter an initial password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: !_showPassword,
                    autocorrect: false,
                    maxLength: 128,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) {
                      if (!_isEditing &&
                          shared.ResponsiveLayout.isMobile(context)) {
                        _handleMobileNext(context);
                      } else {
                        _submitCreateUser(context);
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Confirm password *',
                      counterText: '',
                    ),
                    validator: (v) {
                      if (v != _passwordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRolePickerCard(BuildContext context, RbacLoaded state) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final roles = state.snapshot.roles;
    final caller = state.snapshot.caller;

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
                    'Assign Role Templates (1–8)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_selectedRoleIds.length}/8 selected',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Roles you can assign depend on your own scope ceiling (${caller.roleName.toUpperCase()}). Toggle one or more roles below.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            if (roles.isEmpty)
              const RbacEmptyState(
                icon: Icons.badge_outlined,
                title: 'No role templates available',
                subtitle: 'Create at least one role template first.',
              )
            else
              for (final role in roles) ...[
                _RoleAssignmentTile(
                  role: role,
                  selected: _selectedRoleIds.contains(role.id),
                  canAssign: caller.canAssignRole(role),
                  onChanged: (next) {
                    setState(() {
                      if (next) {
                        if (_selectedRoleIds.length >= 8) {
                          shared.SnackBarUtils.showWarning(
                            context,
                            message: 'Maximum 8 roles can be assigned to one account.',
                          );
                          return;
                        }
                        _selectedRoleIds.add(role.id);
                      } else {
                        _selectedRoleIds.remove(role.id);
                      }
                    });
                  },
                ),
                const SizedBox(height: 8),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildLivePermissionChecklist(
    BuildContext context,
    RbacLoaded state, {
    List<Widget> headerWidgets = const [],
  }) {
    final roleById = {for (final r in state.snapshot.roles) r.id: r};
    final permById = {for (final p in state.snapshot.permissions) p.id: p};

    final inherited = <String, List<String>>{};
    for (final rid in _selectedRoleIds) {
      final role = roleById[rid];
      if (role == null) continue;
      if (role.name == 'superuser') {
        for (final p in state.snapshot.permissions) {
          inherited.putIfAbsent(p.name, () => <String>[]).add(role.name);
        }
      } else {
        for (final pn in role.permissionNames) {
          inherited.putIfAbsent(pn, () => <String>[]).add(role.name);
        }
      }
    }

    final directNames = <String>{};
    for (final pid in _selectedDirectPermissionIds) {
      final perm = permById[pid];
      if (perm != null) directNames.add(perm.name);
    }

    final effective = <String>{...inherited.keys, ...directNames};

    return RbacPermissionChecklist.forUser(
      permissions: state.snapshot.permissions,
      caller: state.snapshot.caller,
      effectivePermissions: effective,
      directPermissions: directNames,
      inheritedFromRoles: inherited,
      filter: _previewFilter,
      searchQuery: _previewSearch,
      headerWidgets: headerWidgets,
      onFilterChanged: (f) => setState(() => _previewFilter = f),
      onSearchChanged: (q) => setState(() => _previewSearch = q),
      onResetFilters: () => setState(() {
        _previewFilter = RbacPermissionFilter.all;
        _previewSearch = '';
      }),
      onClearDirect: () => setState(() => _selectedDirectPermissionIds.clear()),
      onTogglePermission: (perm, next) async {
        setState(() {
          if (next) {
            _selectedDirectPermissionIds.add(perm.id);
          } else {
            _selectedDirectPermissionIds.remove(perm.id);
          }
        });
      },
    );
  }

  void _handleMobileNext(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_mobileStep == 0) {
      if (!(_identityFormKey.currentState?.validate() ?? false)) return;
      setState(() => _mobileStep = 1);
      return;
    }
    if (_mobileStep == 1) {
      if (_selectedRoleIds.isEmpty) {
        shared.SnackBarUtils.showWarning(
          context,
          message: 'Select at least 1 role template to review its permissions.',
        );
        return;
      }
      setState(() => _mobileStep = 2);
    }
  }

  Future<void> _submitCreateUser(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final formState = _identityFormKey.currentState;
    if (formState != null && !formState.validate()) {
      if (_mobileStep != 0) {
        setState(() => _mobileStep = 0);
      }
      return;
    }

    await context.read<RbacCubit>().createUser(
      CreateRbacUserInput(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        username: _usernameController.text.trim().toLowerCase(),
        email: _emailController.text.trim().toLowerCase(),
        isoCode: _isoCodeController.text.trim().isEmpty
            ? '+91'
            : _isoCodeController.text.trim(),
        phoneNumber: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        gender: _selectedGender,
        password: _passwordController.text,
        roleIds: _selectedRoleIds.toList(),
        directPermissionIds: _selectedDirectPermissionIds.toList(),
      ),
    );
  }

  Future<void> _submitProfileUpdate(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(_identityFormKey.currentState?.validate() ?? false)) return;
    final ok = await context.read<RbacCubit>().updateUserProfile(
      UpdateRbacUserInput(
        userId: widget.existingUser!.id,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        username: _usernameController.text.trim().toLowerCase(),
        email: _emailController.text.trim().toLowerCase(),
        isoCode: _isoCodeController.text.trim().isEmpty
            ? '+91'
            : _isoCodeController.text.trim(),
        phoneNumber: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        gender: _selectedGender,
      ),
    );
    if (ok && mounted) {
      widget.onClose();
    }
  }
}

class _AutonomousNoteBanner extends StatelessWidget {
  const _AutonomousNoteBanner({required this.caller});

  final RbacCallerContext caller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.bolt_rounded,
            size: 20,
            color: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Instant activation by ${caller.roleName.toUpperCase()} — new account starts Active with immediate permission review (no secondary approval required).',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepIndicatorStrip extends StatelessWidget {
  const _StepIndicatorStrip({
    required this.currentStep,
    required this.onSelectStep,
  });

  final int currentStep;
  final ValueChanged<int> onSelectStep;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    const labels = ['1. Identity', '2. Roles', '3. Permissions'];

    return Row(
      children: [
        for (int i = 0; i < labels.length; i++) ...[
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: i < currentStep ? () => onSelectStep(i) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  color: i == currentStep
                      ? colorScheme.primaryContainer
                      : (i < currentStep
                            ? colorScheme.secondaryContainer
                            : colorScheme.surfaceContainerHighest),
                  borderRadius: BorderRadius.circular(10),
                  border: i == currentStep
                      ? Border.all(color: colorScheme.primary)
                      : null,
                ),
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: i == currentStep
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          if (i < labels.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class _RoleAssignmentTile extends StatelessWidget {
  const _RoleAssignmentTile({
    required this.role,
    required this.selected,
    required this.canAssign,
    required this.onChanged,
  });

  final RbacRoleEntity role;
  final bool selected;
  final bool canAssign;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      color: selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.35)
          : colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? colorScheme.primary : colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: canAssign
            ? () => onChanged(!selected)
            : () => shared.SnackBarUtils.showInfo(
                context,
                message:
                    '"${role.name}" exceeds your current role scope ceiling.',
              ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          role.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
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
                            'Tier ${role.tier} · ${role.name == 'superuser' ? 'All' : role.permissionNames.length} scopes',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (!canAssign)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Ceiling Locked',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onErrorContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if ((role.description ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        role.description!.trim(),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              RbacSwitch(
                value: selected,
                isLockedOn: !canAssign,
                semanticLabel: '${role.name} role toggle',
                onChanged: canAssign ? onChanged : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileWizardBottomBar extends StatelessWidget {
  const _MobileWizardBottomBar({
    required this.step,
    required this.selectedRolesCount,
    required this.onBack,
    required this.onNext,
    required this.onSubmit,
  });

  final int step;
  final int selectedRolesCount;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLowest,
      elevation: 4,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          shared.BottomPadding.of(context, minimum: 12),
        ),
        child: Row(
          children: [
            OutlinedButton(
              onPressed: onBack,
              child: Text(step == 0 ? 'Cancel' : 'Back'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: step == 2 ? onSubmit : onNext,
                icon: Icon(
                  step == 2
                      ? Icons.check_circle_outline_rounded
                      : Icons.arrow_forward_rounded,
                  size: 18,
                ),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(switch (step) {
                    0 => 'Next: Assign Roles',
                    1 => 'Review Permissions ($selectedRolesCount)',
                    _ => 'CREATE ACTIVE ACCOUNT',
                  }, maxLines: 1),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
