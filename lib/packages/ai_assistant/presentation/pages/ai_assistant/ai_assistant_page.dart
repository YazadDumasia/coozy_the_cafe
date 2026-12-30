import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../settings/presentation/pages/settings/widget/backend_mcp_config_dialog.dart';
import '../../../domain/entities/ai_chat_models.dart';
import '../../../domain/entities/ai_model_preset.dart';
import '../../../domain/entities/ai_policy_consent.dart';
import '../../../domain/entities/ai_ram_tier.dart';
import '../../bloc/ai_assistant_bloc.dart';
import 'ai_assistant_actions.dart';
import 'widget/ai_assistant_empty_view.dart';
import 'widget/ai_chat_input_bar.dart';
import 'widget/ai_chat_message_bubble.dart';
import 'widget/ai_context_strip.dart';
import 'widget/ai_disclaimer_banner.dart';
import 'widget/ai_policy_consent_view.dart';
import 'widget/ai_sessions_sidebar.dart';

class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key, this.initialPrompt});

  final String? initialPrompt;

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  late final ScrollController _chatScrollController;
  late final ValueNotifier<bool> _showInitialDisclaimerBanner;
  bool _dispatchedInitialPrompt = false;

  @override
  void initState() {
    super.initState();
    _chatScrollController = ScrollController();
    _showInitialDisclaimerBanner = ValueNotifier<bool>(true);
  }

  @override
  void dispose() {
    _chatScrollController.dispose();
    _showInitialDisclaimerBanner.dispose();
    super.dispose();
  }

  void _dismissDisclaimerBanner() {
    if (_showInitialDisclaimerBanner.value) {
      _showInitialDisclaimerBanner.value = false;
    }
  }

  void _scrollToBottom({required bool force}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_chatScrollController.hasClients) return;
      final position = _chatScrollController.position;
      final distanceFromBottom = position.maxScrollExtent - position.pixels;
      if (!force && distanceFromBottom > 140) return;
      if (force) {
        _chatScrollController.animateTo(
          position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      } else {
        _chatScrollController.jumpTo(position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AiAssistantBloc, AiAssistantState>(
      listenWhen: (previous, current) {
        if (current is! AiAssistantLoaded) return false;
        if (previous is! AiAssistantLoaded) return true;
        return previous.messages.length != current.messages.length ||
            previous.streamingText.length != current.streamingText.length ||
            previous.isGenerating != current.isGenerating;
      },
      listener: (context, state) {
        if (state is AiAssistantLoaded) {
          final seed = widget.initialPrompt?.trim();
          if (!_dispatchedInitialPrompt &&
              seed != null &&
              seed.isNotEmpty &&
              state.hasInstalledModel &&
              state.activeModelId != null &&
              !state.isGenerating) {
            _dispatchedInitialPrompt = true;
            context.read<AiAssistantBloc>().add(
              SendAiPromptEvent(seed, startNewSession: true),
            );
          }
          if (state.messages.isNotEmpty || state.isGenerating) {
            _scrollToBottom(
              force: !state.isGenerating || state.streamingText.isEmpty,
            );
          }
        }
      },
      builder: (context, state) {
        if (state is AiAssistantInitial || state is AiAssistantLoading) {
          return const shared.LoadingPage();
        }

        if (state is AiAssistantUnsupported) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;
          final reason =
              context.tr(
                state.reasonKey,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              (context.tr(
                    shared.LocaleKeys.aiAssistantUnsupportedPlatform,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'Local AI Assistant is not supported on this device or platform.');

          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => AiAssistantActions.handleBack(context),
              ),
              title: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantFeatureUnavailableTitle,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'AI Assistant Unavailable',
              ),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: colorScheme.errorContainer.withValues(
                            alpha: 0.45,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.block_outlined,
                          size: 48,
                          color: colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        reason,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => AiAssistantActions.handleBack(context),
                        icon: const Icon(Icons.dashboard_outlined),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.aiAssistantBackHomeBtn,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'Back to Dashboard',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (state is AiAssistantConsentRequired) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => AiAssistantActions.handleBack(context),
              ),
              title: Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantPolicyTitle,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'AI Assistant Policy & Consent',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            body: AiPolicyConsentView(
              consentStatus: state.consentStatus,
              errorMessage: state.errorMessage,
              onDecline: () => AiAssistantActions.handleBack(context),
              onAccept: () => context.read<AiAssistantBloc>().add(
                const AcceptAiPolicyConsentEvent(),
              ),
            ),
          );
        }

        if (state is! AiAssistantLoaded) {
          return shared.ErrorPage(
            onPressedRetryButton: () => context.read<AiAssistantBloc>().add(
              const InitializeAiAssistantEvent(),
            ),
          );
        }

        final isDesktop = shared.ResponsiveLayout.isDesktop(context);
        final activePreset = _resolveActivePreset(state);

        return Scaffold(
          appBar: _buildAppBar(context, state, isDesktop: isDesktop),
          body: shared.ResponsiveLayout(
            mobile: _buildChatColumn(
              context,
              state,
              activePreset: activePreset,
            ),
            tablet: MediaQuery.sizeOf(context).width >= 900
                ? Row(
                    children: [
                      SizedBox(
                        width: 256,
                        child: AiSessionsSidebar(
                          sessions: state.sessions,
                          activeSessionId: state.activeSessionId,
                          onSelectSession: (id) => context
                              .read<AiAssistantBloc>()
                              .add(SelectAiSessionEvent(id)),
                          onCreateNewSession: () => context
                              .read<AiAssistantBloc>()
                              .add(const CreateNewAiSessionEvent()),
                          onDeleteSession: (id) => context
                              .read<AiAssistantBloc>()
                              .add(DeleteAiSessionEvent(id)),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: _buildChatColumn(
                          context,
                          state,
                          activePreset: activePreset,
                        ),
                      ),
                    ],
                  )
                : _buildChatColumn(context, state, activePreset: activePreset),
            desktop: Row(
              children: [
                SizedBox(
                  width: 296,
                  child: AiSessionsSidebar(
                    sessions: state.sessions,
                    activeSessionId: state.activeSessionId,
                    onSelectSession: (id) => context
                        .read<AiAssistantBloc>()
                        .add(SelectAiSessionEvent(id)),
                    onCreateNewSession: () => context
                        .read<AiAssistantBloc>()
                        .add(const CreateNewAiSessionEvent()),
                    onDeleteSession: (id) => context
                        .read<AiAssistantBloc>()
                        .add(DeleteAiSessionEvent(id)),
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: _buildChatColumn(
                    context,
                    state,
                    activePreset: activePreset,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    AiAssistantLoaded state, {
    required bool isDesktop,
  }) {
    final showHistoryIcon =
        !isDesktop && MediaQuery.sizeOf(context).width < 900;

    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () => AiAssistantActions.handleBack(context),
      ),
      title: Text(
        context.tr(
              shared.LocaleKeys.aiAssistantPageTitle,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'AI Assistant',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        if (showHistoryIcon) ...[
          IconButton(
            tooltip:
                context.tr(
                  shared.LocaleKeys.aiAssistantHistoryTooltip,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Chat History',
            icon: const Icon(Icons.history_outlined),
            onPressed: () => AiAssistantActions.openSessionsSheet(context),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              tooltip:
                  context.tr(
                    shared.LocaleKeys.aiAssistantNewChatBtn,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'New Chat',
              icon: const Icon(Icons.add_comment_outlined),
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                HapticFeedback.lightImpact();
                context.read<AiAssistantBloc>().add(
                  const CreateNewAiSessionEvent(),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildChatColumn(
    BuildContext context,
    AiAssistantLoaded state, {
    required AiModelPreset? activePreset,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasActiveModel =
        state.hasInstalledModel && state.activeModelId != null;
    final activeModelLabel = state.activeModelLabel.isUsable
        ? state.activeModelLabel
        : state.activeModelId;
    final backendLabel = _localizedBackendLabel(
      context,
      state.preferredBackend,
    );
    final consentStatus =
        state.consentStatus ??
        const AiPolicyConsentStatus(
          hasAcceptedCurrentVersion: true,
          currentPolicyVersion: AiPolicyConstants.currentPolicyVersion,
        );

    final backendService = GetIt.I.isRegistered<core.BackendConnectionService>()
        ? GetIt.I<core.BackendConnectionService>()
        : null;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          if (backendService != null)
            ValueListenableBuilder<core.BackendConnectionConfig>(
              valueListenable: backendService.configNotifier,
              builder: (context, _, _) {
                return AiContextStrip(
                  hasActiveModel: hasActiveModel,
                  modelLabel: activeModelLabel,
                  backendLabel: backendLabel,
                  mcpEnabled: core.FeatureFlags.isOnlineMcpEnabled,
                  mcpConfigured: backendService.isMcpReady,
                  onOpenMcpSettings: () => BackendMcpConfigDialog.show(context),
                  onOpenModels: () =>
                      AiAssistantActions.openModelManager(context),
                  onOpenPolicy: () => AiAssistantActions.openPolicyModal(
                    context,
                    consentStatus,
                  ),
                );
              },
            )
          else
            AiContextStrip(
              hasActiveModel: hasActiveModel,
              modelLabel: activeModelLabel,
              backendLabel: backendLabel,
              onOpenModels: () => AiAssistantActions.openModelManager(context),
              onOpenPolicy: () =>
                  AiAssistantActions.openPolicyModal(context, consentStatus),
            ),
          if (state.errorMessage.isUsable)
            Container(
              width: double.infinity,
              color: colorScheme.errorContainer,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 18,
                    color: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.errorMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.read<AiAssistantBloc>().add(
                      const DismissAiErrorEvent(),
                    ),
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.aiAssistantErrorDismiss,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                          ) ??
                          'Dismiss',
                      style: TextStyle(color: colorScheme.onErrorContainer),
                    ),
                  ),
                ],
              ),
            ),
          if (activePreset != null && activePreset.isSingleTurnToolModel)
            Container(
              width: double.infinity,
              color: colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.45,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 15,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.tr(
                                shared
                                    .LocaleKeys
                                    .aiAssistantModelSingleTurnHint,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'Single-turn tool model: context resets automatically on new questions.',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ValueListenableBuilder<bool>(
            valueListenable: _showInitialDisclaimerBanner,
            builder: (context, showBanner, _) {
              final shouldShow = showBanner && state.messages.isNotEmpty;
              return AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                child: shouldShow
                    ? AiDisclaimerBanner(
                        onOpenPolicy: () => AiAssistantActions.openPolicyModal(
                          context,
                          consentStatus,
                        ),
                        onDismiss: _dismissDisclaimerBanner,
                      )
                    : const SizedBox.shrink(),
              );
            },
          ),
          Expanded(
            child: NotificationListener<UserScrollNotification>(
              onNotification: (notification) {
                if (notification.direction != ScrollDirection.idle) {
                  _dismissDisclaimerBanner();
                }
                return false;
              },
              child: state.messages.isEmpty && !state.isGenerating
                  ? AiAssistantEmptyView(
                      state: state,
                      onSelectStarterPrompt: (prompt) => context
                          .read<AiAssistantBloc>()
                          .add(SendAiPromptEvent(prompt)),
                      onOpenModelManager: () =>
                          AiAssistantActions.openModelManager(context),
                    )
                  : PrimaryScrollController(
                      controller: _chatScrollController,
                      child: Scrollbar(
                        controller: _chatScrollController,
                        thumbVisibility: true,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 920),
                            child: SelectionArea(
                              child: ListView.builder(
                                controller: _chatScrollController,
                                addAutomaticKeepAlives: false,
                                addRepaintBoundaries: true,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                itemCount:
                                    state.messages.length +
                                    (state.isGenerating ? 1 : 0),
                                itemBuilder: (context, index) {
                                  if (index < state.messages.length) {
                                    final message = state.messages[index];
                                    return AiChatMessageBubble(
                                      key: ValueKey<String>(message.hashId),
                                      role: message.role,
                                      content: message.content,
                                      createdAt: message.createdAt,
                                      imagePath: message.imagePath,
                                      toolSummaries: message.toolSummaries,
                                      thinkingContent: message.thinkingContent,
                                      isError: message.isError,
                                    );
                                  }
                                  return AiChatMessageBubble(
                                    key: const ValueKey<String>(
                                      'streaming_turn',
                                    ),
                                    role: AiMessageRole.assistant,
                                    content: state.streamingText,
                                    createdAt: DateTime.now().toUtc(),
                                    toolSummaries: state.streamingToolSummaries,
                                    thinkingContent: state.streamingThinking,
                                    isStreaming: true,
                                    runningToolName: state.runningToolName,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          AiChatInputBar(
            isGenerating: state.isGenerating,
            hasActiveModel: hasActiveModel,
            supportsImage: activePreset?.supportsImage ?? false,
            initialPrompt: hasActiveModel ? null : widget.initialPrompt,
            onSend: (prompt, {imageBytes}) => context
                .read<AiAssistantBloc>()
                .add(SendAiPromptEvent(prompt, imageBytes: imageBytes)),
            onStop: () => context.read<AiAssistantBloc>().add(
              const StopAiGenerationEvent(),
            ),
            onOpenModels: () => AiAssistantActions.openModelManager(context),
          ),
        ],
      ),
    );
  }

  String _localizedBackendLabel(
    BuildContext context,
    AiInferenceBackend backend,
  ) {
    switch (backend) {
      case AiInferenceBackend.auto:
        return context.tr(
              shared.LocaleKeys.aiAssistantBackendAuto,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Auto';
      case AiInferenceBackend.gpu:
        return context.tr(
              shared.LocaleKeys.aiAssistantBackendGpu,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'GPU';
      case AiInferenceBackend.cpu:
        return context.tr(
              shared.LocaleKeys.aiAssistantBackendCpu,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'CPU';
    }
  }

  AiModelPreset? _resolveActivePreset(AiAssistantLoaded state) {
    final candidateKeys = <String>{
      if (state.activePresetId != null) state.activePresetId!,
      if (state.activeModelId != null) state.activeModelId!,
      if (state.activeModelLabel != null) state.activeModelLabel!,
    };
    if (candidateKeys.isEmpty) return null;
    for (final item in state.evaluatedPresets) {
      if (candidateKeys.contains(item.preset.id) ||
          candidateKeys.contains(item.preset.catalogKey) ||
          candidateKeys.contains(item.preset.displayName)) {
        return item.preset;
      }
    }
    return null;
  }
}
