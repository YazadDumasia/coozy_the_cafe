import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/entities/ai_chat_models.dart';
import 'ai_image_preview.dart';

class AiChatMessageBubble extends StatelessWidget {
  const AiChatMessageBubble({
    super.key,
    required this.role,
    required this.content,
    required this.createdAt,
    this.imagePath,
    this.toolSummaries = const [],
    this.thinkingContent,
    this.isError = false,
    this.isStreaming = false,
    this.runningToolName,
  });

  final AiMessageRole role;
  final String content;
  final DateTime createdAt;
  final String? imagePath;
  final List<AiToolExecutionSummary> toolSummaries;
  final String? thinkingContent;
  final bool isError;
  final bool isStreaming;
  final String? runningToolName;

  bool get _hasThinking => thinkingContent.isUsable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isUser = role == AiMessageRole.user;
    final isDesktop = shared.ResponsiveLayout.isDesktop(context);
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final maxBubbleWidth = isDesktop
        ? 720.0
        : (isMobile ? MediaQuery.sizeOf(context).width * 0.88 : 580.0);

    final bubbleColor = isUser
        ? colorScheme.primaryContainer
        : (isError
              ? colorScheme.errorContainer
              : colorScheme.surfaceContainerLow);

    final textColor = isUser
        ? colorScheme.onPrimaryContainer
        : (isError ? colorScheme.onErrorContainer : colorScheme.onSurface);

    final formattedTime =
        core.DateUtil.localFormatDateTime(createdAt, 'hh:mm a') ?? '';

    final displayContent = content.isUsable ? content.trim() : '';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: EdgeInsets.all(isMobile ? 12.0 : 14.0),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isUser ? 16 : 4),
              bottomRight: Radius.circular(isUser ? 4 : 16),
            ),
            border: isUser
                ? null
                : Border.all(
                    color: isError
                        ? colorScheme.error.withValues(alpha: 0.35)
                        : colorScheme.outlineVariant.withValues(alpha: 0.65),
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    isUser ? Icons.person_outline : Icons.auto_awesome_outlined,
                    size: 16,
                    color: isUser
                        ? colorScheme.onPrimaryContainer
                        : (isError ? colorScheme.error : colorScheme.primary),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isUser
                          ? (context.tr(
                                  shared.LocaleKeys.aiAssistantRoleYou,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'You')
                          : (context.tr(
                                  shared.LocaleKeys.aiAssistantRoleAssistant,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Coozy AI'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (formattedTime.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Text(
                      formattedTime,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: textColor.withValues(alpha: 0.7),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                  if (!isUser && !isStreaming && displayContent.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      padding: EdgeInsets.zero,
                      tooltip:
                          context.tr(
                            shared.LocaleKeys.aiAssistantCopyTooltip,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                          ) ??
                          'Copy response',
                      icon: Icon(
                        Icons.copy_outlined,
                        size: 16,
                        color: textColor.withValues(alpha: 0.75),
                      ),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: displayContent));
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              context.tr(
                                    shared.LocaleKeys.aiAssistantCopiedMsg,
                                    track: shared
                                        .TrackConstants
                                        .aiAssistantPageTrack,
                                  ) ??
                                  'Copied response to clipboard',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
              if (isUser && !kIsWeb && imagePath.isUsable) ...[
                const SizedBox(height: 8),
                buildAiImageFilePreview(
                  imagePath: imagePath!.trim(),
                  maxWidth: isMobile ? 220 : 280,
                  maxHeight: 220,
                ),
              ],
              if (!isUser && toolSummaries.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (toolSummaries.any((s) => !s.isRemoteMcp))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.aiAssistantToolVerifiedBadge,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'Verified Local DB',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    if (toolSummaries.any((s) => s.isRemoteMcp))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.tertiary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.aiAssistantToolMcpBadge,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'Verified Global MCP',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.tertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (isStreaming &&
                  runningToolName != null &&
                  runningToolName!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.aiAssistantToolRunning,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                                params: {'tool': runningToolName!},
                              ) ??
                              'Querying $runningToolName...',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!isUser && toolSummaries.isNotEmpty) ...[
                const SizedBox(height: 10),
                ...toolSummaries.map(
                  (summary) => _ToolSummaryCard(summary: summary),
                ),
              ],
              if (!isUser && _hasThinking) ...[
                const SizedBox(height: 6),
                Theme(
                  data: theme.copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 6),
                    dense: true,
                    initiallyExpanded: isStreaming && displayContent.isEmpty,
                    leading: Icon(
                      Icons.psychology_outlined,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    title: Text(
                      isStreaming
                          ? (context.tr(
                                  shared
                                      .LocaleKeys
                                      .aiAssistantThinkingStreaming,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Thinking...')
                          : (context.tr(
                                  shared.LocaleKeys.aiAssistantThinkingLabel,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Model reasoning'),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHigh.withValues(
                            alpha: 0.65,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          thinkingContent!.trim(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (displayContent.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  displayContent,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: textColor,
                    height: 1.45,
                  ),
                ),
              ] else if (isStreaming &&
                  runningToolName == null &&
                  !_hasThinking) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      context.tr(
                            shared.LocaleKeys.aiAssistantGeneratingStatus,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                          ) ??
                          'Generating response...',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolSummaryCard extends StatelessWidget {
  const _ToolSummaryCard({required this.summary});

  final AiToolExecutionSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final title = summary.title.isUsable ? summary.title : summary.toolName;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  summary.isRemoteMcp
                      ? Icons.cloud_done_outlined
                      : Icons.analytics_outlined,
                  size: 16,
                  color: summary.isRemoteMcp
                      ? colorScheme.tertiary
                      : colorScheme.primary,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          if (summary.metrics.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: summary.metrics
                  .where((m) => m.label.isUsable && m.value.isUsable)
                  .map(
                    (metric) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            metric.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            metric.value,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (summary.highlights.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...summary.highlights
                .where((h) => h.isUsable)
                .map(
                  (line) => Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '• ',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            line,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
