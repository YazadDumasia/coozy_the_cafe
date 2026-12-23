import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AiChatInputBar extends StatefulWidget {
  const AiChatInputBar({
    super.key,
    required this.isGenerating,
    required this.hasActiveModel,
    required this.onSend,
    required this.onStop,
    required this.onOpenModels,
    this.onOpenPolicy,
  });

  final bool isGenerating;
  final bool hasActiveModel;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;
  final VoidCallback onOpenModels;
  final VoidCallback? onOpenPolicy;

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
    _promptController = TextEditingController();
    _promptFocusNode = FocusNode();
  }

  @override
  void dispose() {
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
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + (bottomPadding > 0 ? bottomPadding : 4),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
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
                        decoration: InputDecoration(
                          hintText:
                              context.tr(
                                shared.LocaleKeys.aiAssistantInputHint,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'Ask about sales, stock alerts, menu, or orders...',
                          filled: true,
                          fillColor: colorScheme.surfaceContainerLow,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide(
                              color: colorScheme.outlineVariant.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (widget.isGenerating)
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: colorScheme.errorContainer,
                          foregroundColor: colorScheme.onErrorContainer,
                          minimumSize: const Size(48, 48),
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
                        icon: const Icon(Icons.stop_rounded),
                      )
                    else if (!widget.hasActiveModel)
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          widget.onOpenModels();
                        },
                        icon: const Icon(Icons.download_outlined),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.aiAssistantModelManagerBtn,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'Models & RAM',
                        ),
                      )
                    else
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _promptController,
                        builder: (context, value, _) {
                          final canSend = value.text.trim().isNotEmpty;
                          return IconButton.filled(
                            style: IconButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            tooltip:
                                context.tr(
                                  shared.LocaleKeys.aiAssistantSendTooltip,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Send message',
                            onPressed: canSend ? _handleSubmit : null,
                            icon: const Icon(Icons.send_rounded),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        context.tr(
                              shared.LocaleKeys.aiAssistantChatDisclaimerShort,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                            ) ??
                            'AI can make mistakes or give false figures. Verify with Verified Local DB cards and official Coozy reports.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (widget.onOpenPolicy != null) ...[
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: widget.onOpenPolicy,
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            context.tr(
                                  shared.LocaleKeys.aiAssistantPolicyToolbarBtn,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'AI Policy',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
