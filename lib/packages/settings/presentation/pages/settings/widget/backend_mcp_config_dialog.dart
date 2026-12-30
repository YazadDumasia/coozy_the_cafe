import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../../../../ai_assistant/data/datasources/mcp_backend_data_source.dart';
import '../../../../../core/coozy_core.dart' as core;
import '../../../../../shared/coozy_shared.dart' as shared;

/// Configures the runtime Rust backend URL, authentication credentials, cloud
/// sync routing, and Streamable HTTP MCP connectivity without any hardcoded
/// server URLs or secrets.
class BackendMcpConfigDialog extends StatefulWidget {
  const BackendMcpConfigDialog({super.key});

  static Future<void> show(BuildContext context) {
    final isDesktop = shared.ResponsiveLayout.isDesktop(context);
    final isTablet = shared.ResponsiveLayout.isTablet(context);
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 24,
            vertical: isMobile ? 16 : 32,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isDesktop ? 640 : (isTablet ? 560 : double.infinity),
              maxHeight:
                  MediaQuery.sizeOf(dialogContext).height *
                  (isMobile ? 0.92 : 0.86),
            ),
            child: const BackendMcpConfigDialog(),
          ),
        );
      },
    );
  }

  @override
  State<BackendMcpConfigDialog> createState() => _BackendMcpConfigDialogState();
}

class _BackendMcpConfigDialogState extends State<BackendMcpConfigDialog> {
  late final core.BackendConnectionService _connectionService;
  McpBackendDataSource? _mcpDataSource;

  late final TextEditingController _baseUrlController;
  late final TextEditingController _mcpPathController;
  late final TextEditingController _secretController;

  late final FocusNode _baseUrlFocus;
  late final FocusNode _mcpPathFocus;
  late final FocusNode _secretFocus;

  late final ValueNotifier<core.BackendAuthMode> _authModeNotifier;
  late final ValueNotifier<bool> _onlineSyncNotifier;
  late final ValueNotifier<bool> _allowLocalHttpNotifier;
  late final ValueNotifier<bool> _obscureSecretNotifier;
  late final ValueNotifier<bool> _clearSecretOnSaveNotifier;
  late final ValueNotifier<bool> _isBusyNotifier;
  late final ValueNotifier<McpConnectionTestResult?> _testResultNotifier;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _connectionService = GetIt.I<core.BackendConnectionService>();
    _mcpDataSource = GetIt.I.isRegistered<McpBackendDataSource>()
        ? GetIt.I<McpBackendDataSource>()
        : null;

    final config = _connectionService.currentConfig;
    _baseUrlController = TextEditingController(text: config.baseUrl);
    _mcpPathController = TextEditingController(
      text: config.mcpPath.isEmpty ? '/api/v1/mcp' : config.mcpPath,
    );
    _secretController = TextEditingController();

    _baseUrlFocus = FocusNode();
    _mcpPathFocus = FocusNode();
    _secretFocus = FocusNode();

    _authModeNotifier = ValueNotifier(config.authMode);
    _onlineSyncNotifier = ValueNotifier(config.onlineSyncEnabled);
    _allowLocalHttpNotifier = ValueNotifier(config.allowLocalHttp);
    _obscureSecretNotifier = ValueNotifier(true);
    _clearSecretOnSaveNotifier = ValueNotifier(false);
    _isBusyNotifier = ValueNotifier(false);
    _testResultNotifier = ValueNotifier(null);
  }

  @override
  void dispose() {
    _baseUrlController.clear();
    _baseUrlController.dispose();
    _mcpPathController.clear();
    _mcpPathController.dispose();
    _secretController.clear();
    _secretController.dispose();

    _baseUrlFocus.dispose();
    _mcpPathFocus.dispose();
    _secretFocus.dispose();

    _authModeNotifier.dispose();
    _onlineSyncNotifier.dispose();
    _allowLocalHttpNotifier.dispose();
    _obscureSecretNotifier.dispose();
    _clearSecretOnSaveNotifier.dispose();
    _isBusyNotifier.dispose();
    _testResultNotifier.dispose();
    super.dispose();
  }

  String _tr(BuildContext context, String key, String fallback) {
    return context.tr(key, track: shared.TrackConstants.settingsPageTrack) ??
        fallback;
  }

  core.BackendConnectionConfig _buildDraftConfig() {
    return core.BackendConnectionConfig(
      baseUrl: _baseUrlController.text.trim(),
      mcpPath: _mcpPathController.text.trim().isEmpty
          ? '/api/v1/mcp'
          : _mcpPathController.text.trim(),
      authMode: _authModeNotifier.value,
      onlineSyncEnabled: _onlineSyncNotifier.value,
      allowLocalHttp: _allowLocalHttpNotifier.value,
    );
  }

  Future<void> _saveSettings({required bool testAfter}) async {
    if (_isBusyNotifier.value) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    _isBusyNotifier.value = true;
    try {
      final draft = _buildDraftConfig();
      final enteredSecret = _secretController.text.trim();
      final shouldClear = _clearSecretOnSaveNotifier.value;
      final updateCredential = shouldClear || enteredSecret.isNotEmpty;

      await _connectionService.saveSettings(
        config: draft,
        credentialSecret: shouldClear ? '' : enteredSecret,
        updateCredential: updateCredential,
      );

      _clearSecretOnSaveNotifier.value = false;
      if (enteredSecret.isNotEmpty) {
        _secretController.clear();
      }

      if (testAfter) {
        final mcp = _mcpDataSource;
        if (mcp == null) {
          _testResultNotifier.value = McpConnectionTestResult(
            success: false,
            isFlagDisabled: !core.FeatureFlags.isOnlineMcpEnabled,
            message: 'MCP client is not registered in this build.',
          );
          return;
        }
        final result = await mcp.testConnection();
        if (!mounted) return;
        _testResultNotifier.value = result;
        HapticFeedback.lightImpact();
        return;
      }

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              context,
              shared.LocaleKeys.settingsBackendMcpSavedMsg,
              'Backend & MCP settings saved',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        _isBusyNotifier.value = false;
      }
    }
  }

  Future<void> _clearAllConfig() async {
    if (_isBusyNotifier.value) return;
    _isBusyNotifier.value = true;
    try {
      await _connectionService.clearAll();
      if (!mounted) return;
      _baseUrlController.clear();
      _mcpPathController.text = '/api/v1/mcp';
      _secretController.clear();
      _authModeNotifier.value = core.BackendAuthMode.bearerToken;
      _onlineSyncNotifier.value = false;
      _allowLocalHttpNotifier.value = false;
      _clearSecretOnSaveNotifier.value = false;
      _testResultNotifier.value = null;

      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            _tr(
              context,
              shared.LocaleKeys.settingsBackendMcpClearedMsg,
              'Backend configuration and saved credentials cleared',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        _isBusyNotifier.value = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final mcpEnabled = core.FeatureFlags.isOnlineMcpEnabled;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.hub_outlined, color: colorScheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tr(
                          context,
                          shared.LocaleKeys.settingsBackendMcpDialogTitle,
                          'Backend & MCP Configuration',
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _tr(
                          context,
                          shared.LocaleKeys.settingsBackendMcpDialogSubtitle,
                          'Configure your Rust backend server URL and credentials for global sync and online MCP tools.',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: mcpEnabled
                          ? colorScheme.primaryContainer.withValues(alpha: 0.55)
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: mcpEnabled
                            ? colorScheme.primary.withValues(alpha: 0.45)
                            : colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          mcpEnabled
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_off_outlined,
                          size: 18,
                          color: mcpEnabled
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            mcpEnabled
                                ? _tr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .settingsBackendMcpFlagOnBanner,
                                    'Online MCP AI calls are ENABLED when a valid backend URL and credential are configured.',
                                  )
                                : _tr(
                                    context,
                                    shared
                                        .LocaleKeys
                                        .settingsBackendMcpFlagOffBanner,
                                    'Online MCP AI calls are currently OFF (feature flag = false). Local on-device AI and local database remain primary.',
                                  ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: mcpEnabled
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<bool>(
                    valueListenable: _allowLocalHttpNotifier,
                    builder: (context, allowLocalHttp, _) {
                      return TextFormField(
                        controller: _baseUrlController,
                        focusNode: _baseUrlFocus,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        onFieldSubmitted: (_) => _mcpPathFocus.requestFocus(),
                        decoration: InputDecoration(
                          labelText: _tr(
                            context,
                            shared.LocaleKeys.settingsBackendMcpBaseUrlLabel,
                            'Backend Base URL',
                          ),
                          hintText: _tr(
                            context,
                            shared.LocaleKeys.settingsBackendMcpBaseUrlHint,
                            'e.g. https://api.your-cafe-domain.com',
                          ),
                          prefixIcon: const Icon(Icons.dns_outlined),
                          border: const OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) return null;
                          if (!core.BackendConnectionConfig.isAllowedBackendUrl(
                            trimmed,
                            allowLocalHttp: allowLocalHttp,
                          )) {
                            return _tr(
                              context,
                              shared
                                  .LocaleKeys
                                  .settingsBackendMcpBaseUrlInvalid,
                              'Enter a valid https:// URL (or enable LAN HTTP for private servers)',
                            );
                          }
                          return null;
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _mcpPathController,
                    focusNode: _mcpPathFocus,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.next,
                    onFieldSubmitted: (_) => _secretFocus.requestFocus(),
                    decoration: InputDecoration(
                      labelText: _tr(
                        context,
                        shared.LocaleKeys.settingsBackendMcpMcpPathLabel,
                        'MCP Streamable HTTP Path',
                      ),
                      hintText: _tr(
                        context,
                        shared.LocaleKeys.settingsBackendMcpMcpPathHint,
                        '/api/v1/mcp',
                      ),
                      prefixIcon: const Icon(Icons.route_outlined),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _tr(
                      context,
                      shared.LocaleKeys.settingsBackendMcpAuthModeLabel,
                      'Authentication Mode',
                    ),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder<core.BackendAuthMode>(
                    valueListenable: _authModeNotifier,
                    builder: (context, authMode, _) {
                      return SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<core.BackendAuthMode>(
                          segments: [
                            ButtonSegment<core.BackendAuthMode>(
                              value: core.BackendAuthMode.bearerToken,
                              icon: const Icon(Icons.key_outlined, size: 16),
                              label: Text(
                                _tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .settingsBackendMcpAuthBearer,
                                  'Bearer Token',
                                ),
                              ),
                            ),
                            ButtonSegment<core.BackendAuthMode>(
                              value: core.BackendAuthMode.apiKey,
                              icon: const Icon(
                                Icons.vpn_key_outlined,
                                size: 16,
                              ),
                              label: Text(
                                _tr(
                                  context,
                                  shared
                                      .LocaleKeys
                                      .settingsBackendMcpAuthApiKey,
                                  'API Key',
                                ),
                              ),
                            ),
                          ],
                          selected: {authMode},
                          onSelectionChanged: (selection) {
                            if (selection.isNotEmpty) {
                              _authModeNotifier.value = selection.first;
                              _clearSecretOnSaveNotifier.value = false;
                            }
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  ValueListenableBuilder<bool>(
                    valueListenable: _obscureSecretNotifier,
                    builder: (context, obscure, _) {
                      return ValueListenableBuilder<bool>(
                        valueListenable: _clearSecretOnSaveNotifier,
                        builder: (context, willClear, _) {
                          final hasSaved =
                              _connectionService.hasCredential && !willClear;
                          return TextFormField(
                            controller: _secretController,
                            focusNode: _secretFocus,
                            obscureText: obscure,
                            enableSuggestions: false,
                            autocorrect: false,
                            decoration: InputDecoration(
                              labelText: _tr(
                                context,
                                shared.LocaleKeys.settingsBackendMcpSecretLabel,
                                'Auth Credential (Token / API Key)',
                              ),
                              hintText: hasSaved
                                  ? _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsBackendMcpSecretSavedHint,
                                      'Credential saved securely on device (leave blank to keep)',
                                    )
                                  : _tr(
                                      context,
                                      shared
                                          .LocaleKeys
                                          .settingsBackendMcpSecretHint,
                                      'Enter JWT Bearer token or X-Api-Key',
                                    ),
                              prefixIcon: const Icon(Icons.lock_outline),
                              border: const OutlineInputBorder(),
                              suffixIcon: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hasSaved)
                                    IconButton(
                                      tooltip: _tr(
                                        context,
                                        shared
                                            .LocaleKeys
                                            .settingsBackendMcpClearBtn,
                                        'Clear Config',
                                      ),
                                      onPressed: () {
                                        _secretController.clear();
                                        _clearSecretOnSaveNotifier.value = true;
                                      },
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  IconButton(
                                    onPressed: () {
                                      _obscureSecretNotifier.value = !obscure;
                                    },
                                    icon: Icon(
                                      obscure
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  ValueListenableBuilder<bool>(
                    valueListenable: _allowLocalHttpNotifier,
                    builder: (context, allowLocalHttp, _) {
                      return SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _tr(
                            context,
                            shared.LocaleKeys.settingsBackendMcpAllowHttpLabel,
                            'Allow HTTP for LAN / Dev Hosts',
                          ),
                        ),
                        subtitle: Text(
                          _tr(
                            context,
                            shared
                                .LocaleKeys
                                .settingsBackendMcpAllowHttpSubtitle,
                            'HTTPS and localhost loopback always work; enable this only for trusted local-network servers',
                          ),
                        ),
                        value: allowLocalHttp,
                        onChanged: (val) {
                          _allowLocalHttpNotifier.value = val;
                          _formKey.currentState?.validate();
                        },
                      );
                    },
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _onlineSyncNotifier,
                    builder: (context, onlineSync, _) {
                      return SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _tr(
                            context,
                            shared.LocaleKeys.settingsBackendMcpOnlineSyncLabel,
                            'Use Live Backend Sync When Configured',
                          ),
                        ),
                        subtitle: Text(
                          _tr(
                            context,
                            shared
                                .LocaleKeys
                                .settingsBackendMcpOnlineSyncSubtitle,
                            'Route Cloud Sync to your configured server instead of offline mock sync',
                          ),
                        ),
                        value: onlineSync,
                        onChanged: (val) {
                          _onlineSyncNotifier.value = val;
                        },
                      );
                    },
                  ),
                  ValueListenableBuilder<McpConnectionTestResult?>(
                    valueListenable: _testResultNotifier,
                    builder: (context, result, _) {
                      if (result == null) return const SizedBox.shrink();
                      final ok = result.success;
                      final bgColor = ok
                          ? colorScheme.primaryContainer.withValues(alpha: 0.45)
                          : colorScheme.errorContainer.withValues(alpha: 0.65);
                      final fgColor = ok
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onErrorContainer;
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: ok
                                ? colorScheme.primary.withValues(alpha: 0.4)
                                : colorScheme.error.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  ok
                                      ? Icons.check_circle_outline
                                      : Icons.error_outline,
                                  size: 18,
                                  color: fgColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    result.message,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: fgColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (result.toolNames.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                result.toolNames.join(', '),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: fgColor.withValues(alpha: 0.9),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              border: Border(
                top: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
            ),
            child: ValueListenableBuilder<bool>(
              valueListenable: _isBusyNotifier,
              builder: (context, isBusy, _) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: isBusy ? null : _clearAllConfig,
                      icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                      label: Text(
                        _tr(
                          context,
                          shared.LocaleKeys.settingsBackendMcpClearBtn,
                          'Clear Config',
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: isBusy
                          ? null
                          : () => _saveSettings(testAfter: true),
                      icon: isBusy
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.wifi_find_outlined, size: 18),
                      label: Text(
                        _tr(
                          context,
                          shared.LocaleKeys.settingsBackendMcpTestBtn,
                          'Test MCP Connection',
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: isBusy
                          ? null
                          : () => _saveSettings(testAfter: false),
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: Text(
                        _tr(
                          context,
                          shared.LocaleKeys.settingsBackendMcpSaveBtn,
                          'Save Configuration',
                        ),
                      ),
                    ),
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
