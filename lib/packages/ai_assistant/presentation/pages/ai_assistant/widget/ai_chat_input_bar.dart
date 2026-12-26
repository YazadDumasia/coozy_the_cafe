import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Floating stadium-capsule message composer paired with quick model-manager
/// access and a contextual send / setup / stop action button.
class AiChatInputBar extends StatefulWidget {
  const AiChatInputBar({
    super.key,
    required this.isGenerating,
    required this.hasActiveModel,
    required this.onSend,
    required this.onStop,
    required this.onOpenModels,
    this.initialPrompt,
  });

  final bool isGenerating;
  final bool hasActiveModel;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;
  final VoidCallback onOpenModels;
  final String? initialPrompt;

  @override
  State<AiChatInputBar> createState() => _AiChatInputBarState();
}

class _AiChatInputBarState extends State<AiChatInputBar> {
  late final TextEditingController _promptController;
  late final FocusNode _promptFocusNode;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController(text: widget.initialPrompt ?? '');
    _promptFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _promptController.clear();
    _promptController.dispose();
    _promptFocusNode.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (widget.isGenerating) return;
    if (!widget.hasActiveModel) {
      FocusManager.instance.primaryFocus?.unfocus();
      widget.onOpenModels();
      return;
    }
    final text = _promptController.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    _promptController.clear();
    widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      color: colorScheme.surface,
      padding: EdgeInsets.fromLTRB(
        isMobile ? 12 : 20,
        8,
        isMobile ? 12 : 20,
        bottomInset > 10 ? bottomInset : 10,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Form(
            key: _formKey,
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.85),
                ),
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow.withValues(
                      alpha: isDark ? 0.28 : 0.06,
                    ),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton.filledTonal(
                    style: IconButton.styleFrom(
                      backgroundColor: colorScheme.surfaceContainerHigh,
                      foregroundColor: colorScheme.onSurfaceVariant,
                      minimumSize: const Size(40, 40),
                      padding: EdgeInsets.zero,
                    ),
                    tooltip:
                        context.tr(
                          shared.LocaleKeys.aiAssistantModelManagerBtn,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'Models & RAM',
                    onPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      HapticFeedback.selectionClick();
                      widget.onOpenModels();
                    },
                    icon: const Icon(Icons.tune_rounded, size: 20),
                  ),
                  Expanded(
                    child: TextFormField(
                      controller: _promptController,
                      focusNode: _promptFocusNode,
                      autofocus: false,
                      enabled: !widget.isGenerating,
                      textInputAction: TextInputAction.send,
                      keyboardType: TextInputType.text,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      buildCounter: (
                        _, {
                        required currentLength,
                        required isFocused,
                        required maxLength,
                      }) => null,
                      onFieldSubmitted: (_) => _handleSubmit(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText:
                            context.tr(
                              shared.LocaleKeys.aiAssistantComposerHint,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                            ) ??
                            'Message Coozy AI...',
                        hintMaxLines: 1,
                        hintStyle: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        filled: false,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (widget.isGenerating)
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: colorScheme.errorContainer,
                        foregroundColor: colorScheme.onErrorContainer,
                        minimumSize: const Size(40, 40),
                        padding: EdgeInsets.zero,
                      ),
                      tooltip:
                          context.tr(
                            shared.LocaleKeys.aiAssistantStopTooltip,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                          ) ??
                          'Stop generating',
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        widget.onStop();
                      },
                      icon: const Icon(Icons.stop_rounded, size: 20),
                    )
                  else if (!widget.hasActiveModel)
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: colorScheme.surfaceContainerHighest,
                        foregroundColor: colorScheme.primary,
                        minimumSize: const Size(40, 40),
                        padding: EdgeInsets.zero,
                      ),
                      tooltip:
                          context.tr(
                            shared.LocaleKeys.aiAssistantModelManagerBtn,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                          ) ??
                          'Models & RAM',
                      onPressed: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        HapticFeedback.lightImpact();
                        widget.onOpenModels();
                      },
                      icon: const Icon(Icons.download_outlined, size: 20),
                    )
                  else
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _promptController,
                      builder: (context, value, _) {
                        final canSend = value.text.trim().isNotEmpty;
                        return IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: canSend
                                ? colorScheme.primary
                                : colorScheme.surfaceContainerHighest,
                            foregroundColor: canSend
                                ? colorScheme.onPrimary
                                : colorScheme.onSurfaceVariant,
                            disabledBackgroundColor:
                                colorScheme.surfaceContainerHighest,
                            disabledForegroundColor:
                                colorScheme.onSurfaceVariant,
                            minimumSize: const Size(40, 40),
                            padding: EdgeInsets.zero,
                          ),
                          tooltip:
                              context.tr(
                                shared.LocaleKeys.aiAssistantSendTooltip,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'Send message',
                          onPressed: canSend ? _handleSubmit : null,
                          icon: const Icon(
                            Icons.arrow_upward_rounded,
                            size: 20,
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
