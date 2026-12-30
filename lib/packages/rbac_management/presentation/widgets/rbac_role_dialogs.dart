import 'package:material_ui/material_ui.dart';

import '../../domain/entities/rbac_models.dart';
import '../../domain/services/rbac_permission_catalog.dart';
import '../bloc/rbac_cubit.dart';

final RegExp _roleSlugPattern = RegExp(r'^[a-z][a-z0-9_]{1,40}$');
final RegExp _permSlugPattern = RegExp(
  r'^[a-z][a-z0-9_]{1,24}:[a-z][a-z0-9_]{1,24}$',
);

/// Opens a Superuser dialog to create or rename/describe a custom RBAC role template.
Future<void> showCreateOrEditRoleDialog(
  BuildContext context,
  RbacCubit cubit, {
  RbacRoleEntity? existingRole,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) =>
        _RoleFormDialog(cubit: cubit, existingRole: existingRole),
  );
}

/// Confirms deletion of an unassigned custom RBAC role template.
Future<void> showDeleteCustomRoleDialog(
  BuildContext context,
  RbacCubit cubit,
  RbacRoleEntity role,
) async {
  FocusManager.instance.primaryFocus?.unfocus();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.delete_outline_rounded),
      title: Text('Delete "${role.name}"?'),
      content: Text(
        role.assignedUserCount > 0
            ? '${role.assignedUserCount} account(s) currently hold this role. Unassign those users first before deleting "${role.name}".'
            : 'This permanently deletes the custom role template "${role.name}". This cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        if (role.assignedUserCount == 0)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete Role'),
          ),
      ],
    ),
  );

  if (confirmed == true) {
    await cubit.deleteCustomRole(role);
  }
}

/// Opens a Superuser dialog to add a custom `resource:action` capability scope.
Future<void> showCreateCustomPermissionDialog(
  BuildContext context,
  RbacCubit cubit,
) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => _CustomPermissionDialog(cubit: cubit),
  );
}

class _RoleFormDialog extends StatefulWidget {
  const _RoleFormDialog({required this.cubit, this.existingRole});

  final RbacCubit cubit;
  final RbacRoleEntity? existingRole;

  @override
  State<_RoleFormDialog> createState() => _RoleFormDialogState();
}

class _RoleFormDialogState extends State<_RoleFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  bool _submitting = false;
  String? _errorText;

  bool get _isEditing => widget.existingRole != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingRole?.name ?? '',
    );
    _descController = TextEditingController(
      text: widget.existingRole?.description ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    final name = _nameController.text.trim().toLowerCase();
    final desc = _descController.text.trim();

    final ok = _isEditing
        ? await widget.cubit.updateCustomRole(
            roleId: widget.existingRole!.id,
            name: name,
            description: desc,
            suppressErrorSnack: true,
          )
        : await widget.cubit.createCustomRole(
            name: name,
            description: desc,
            suppressErrorSnack: true,
          );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _submitting = false;
      _errorText = widget.cubit.lastError ?? 'Could not save role template.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool canEditName = !(widget.existingRole?.isSystem ?? false);

    return AlertDialog(
      title: Text(_isEditing ? 'Edit Role Template' : 'New Custom Role'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _nameController,
                  enabled: canEditName && !_submitting,
                  autocorrect: false,
                  maxLength: 40,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Role Key (snake_case)',
                    hintText: 'e.g. shift_lead or barista_lead',
                    counterText: '',
                  ),
                  validator: (value) {
                    final v = (value ?? '').trim().toLowerCase();
                    if (!_roleSlugPattern.hasMatch(v)) {
                      return 'Use 2-40 lowercase letters, numbers, or _ starting with a letter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  enabled: !_submitting,
                  maxLength: 140,
                  minLines: 2,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Role Description',
                    hintText: 'Describe what shifts or station duties this role handles.',
                    counterText: '',
                  ),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  _DialogErrorBanner(message: _errorText!),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(
            _submitting
                ? 'Saving...'
                : (_isEditing ? 'Save Changes' : 'Create Role'),
          ),
        ),
      ],
    );
  }
}

class _CustomPermissionDialog extends StatefulWidget {
  const _CustomPermissionDialog({required this.cubit});

  final RbacCubit cubit;

  @override
  State<_CustomPermissionDialog> createState() =>
      _CustomPermissionDialogState();
}

class _CustomPermissionDialogState extends State<_CustomPermissionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    final ok = await widget.cubit.createCustomPermission(
      name: _nameController.text.trim().toLowerCase(),
      description: _descController.text.trim(),
      suppressErrorSnack: true,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _submitting = false;
      _errorText =
          widget.cubit.lastError ?? 'Could not create permission scope.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New App Capability Scope'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  enabled: !_submitting,
                  autocorrect: false,
                  maxLength: 50,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Scope Key (resource:action)',
                    hintText: 'e.g. coupons:write',
                    counterText: '',
                  ),
                  validator: (value) {
                    final v = (value ?? '').trim().toLowerCase();
                    if (RbacPermissionCatalog.excludedPermissions.contains(v)) {
                      return 'That backend-only scope is excluded from the app.';
                    }
                    if (!_permSlugPattern.hasMatch(v)) {
                      return 'Use resource:action format (e.g. coupons:write).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descController,
                  enabled: !_submitting,
                  maxLength: 160,
                  minLines: 2,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    labelText: 'Plain-English Description',
                    hintText: 'Explain clearly what in-app action this grants.',
                    counterText: '',
                  ),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  _DialogErrorBanner(message: _errorText!),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Creating...' : 'Create Scope'),
        ),
      ],
    );
  }
}

class _DialogErrorBanner extends StatelessWidget {
  const _DialogErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: colorScheme.onErrorContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
