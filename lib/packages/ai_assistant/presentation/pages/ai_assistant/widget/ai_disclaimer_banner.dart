import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';

/// Compact, calm accuracy reminder banner shown once at the start of an active
/// conversation and dismissed manually or upon scrolling.
class AiDisclaimerBanner extends StatelessWidget {
  const AiDisclaimerBanner({
    super.key,
    required this.onOpenPolicy,
    required this.onDismiss,
  });

  final VoidCallback onOpenPolicy;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.fromLTRB(
            isMobile ? 12 : 16,
            8,
            isMobile ? 12 : 16,
            4,
          ),
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.75),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantChatDisclaimerShort,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                      ) ??
                      'AI can make mistakes or give false figures. Verify with Verified Local DB cards and official Coozy reports.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                visualDensity: VisualDensity.compact,
                tooltip:
                    context.tr(
                      shared.LocaleKeys.aiAssistantErrorDismiss,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Dismiss',
                onPressed: onDismiss,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
