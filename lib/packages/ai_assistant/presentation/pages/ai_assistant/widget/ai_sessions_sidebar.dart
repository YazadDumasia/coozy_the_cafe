import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/entities/ai_chat_models.dart';

class AiSessionsSidebar extends StatefulWidget {
  const AiSessionsSidebar({
    super.key,
    required this.sessions,
    required this.activeSessionId,
    required this.onSelectSession,
    required this.onCreateNewSession,
    required this.onDeleteSession,
  });

  final List<AiChatSession> sessions;
  final int? activeSessionId;
  final ValueChanged<int> onSelectSession;
  final VoidCallback onCreateNewSession;
  final ValueChanged<int> onDeleteSession;

  @override
  State<AiSessionsSidebar> createState() => _AiSessionsSidebarState();
}

class _AiSessionsSidebarState extends State<AiSessionsSidebar> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AiChatSession session,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          context.tr(
                shared.LocaleKeys.aiAssistantDeleteSessionTitle,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              'Delete Chat',
        ),
        content: Text(
          context.tr(
                shared.LocaleKeys.aiAssistantDeleteSessionConfirm,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              'Delete this conversation permanently from local storage?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              context.tr(
                    shared.LocaleKeys.aiAssistantCancelBtn,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'Cancel',
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              context.tr(
                    shared.LocaleKeys.aiAssistantDeleteBtn,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'Delete',
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.onDeleteSession(session.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      color: colorScheme.surfaceContainerLowest,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantSessionsHeader,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'Conversations',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    widget.onCreateNewSession();
                  },
                  icon: const Icon(Icons.add_comment_outlined, size: 18),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantNewChatBtn,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'New Chat',
                  ),
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
          Expanded(
            child: widget.sessions.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.forum_outlined,
                            size: 36,
                            color: colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.55,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            context.tr(
                                  shared.LocaleKeys.aiAssistantNoSessions,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'No conversations yet',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : Scrollbar(
                    controller: _scrollController,
                    child: ListView.builder(
                      controller: _scrollController,
                      addAutomaticKeepAlives: false,
                      addRepaintBoundaries: true,
                      padding: EdgeInsets.fromLTRB(
                        10,
                        10,
                        10,
                        12 + MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      itemCount: widget.sessions.length,
                      itemBuilder: (context, index) {
                        final session = widget.sessions[index];
                        final isSelected = session.id == widget.activeSessionId;
                        final dateStr =
                            core.DateUtil.localFormatDateTime(
                              session.updatedAt,
                              'MMM d, hh:mm a',
                            ) ??
                            '';
                        final title =
                            (session.title.trim().isNotEmpty &&
                                session.title != 'null')
                            ? session.title
                            : (context.tr(
                                    shared.LocaleKeys.aiAssistantNewChatBtn,
                                    track: shared
                                        .TrackConstants
                                        .aiAssistantPageTrack,
                                  ) ??
                                  'New Chat');

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Material(
                            color: isSelected
                                ? colorScheme.primaryContainer.withValues(
                                    alpha: 0.55,
                                  )
                                : colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onSelectSession(session.id);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? colorScheme.primary.withValues(
                                            alpha: 0.55,
                                          )
                                        : colorScheme.outlineVariant.withValues(
                                            alpha: 0.45,
                                          ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 18,
                                      color: isSelected
                                          ? colorScheme.primary
                                          : colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  fontWeight: isSelected
                                                      ? FontWeight.w600
                                                      : FontWeight.w500,
                                                  color: isSelected
                                                      ? colorScheme
                                                            .onPrimaryContainer
                                                      : colorScheme.onSurface,
                                                ),
                                          ),
                                          if (dateStr.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              dateStr,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures(),
                                                    ],
                                                  ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      padding: EdgeInsets.zero,
                                      tooltip:
                                          context.tr(
                                            shared
                                                .LocaleKeys
                                                .aiAssistantDeleteSessionTooltip,
                                            track: shared
                                                .TrackConstants
                                                .aiAssistantPageTrack,
                                          ) ??
                                          'Delete conversation',
                                      icon: Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                      onPressed: () =>
                                          _confirmDelete(context, session),
                                    ),
                                  ],
                                ),
                              ),
                            ).inMartialInkwell(radius: BorderRadius.circular(12)),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
