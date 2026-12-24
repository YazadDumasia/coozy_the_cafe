import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';

/// Top warning notify banner shown once when a conversation starts.
///
/// Automatically dismissed by the parent page when the user scrolls,
/// or manually when the user taps the close button.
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

    final backgroundColor = colorScheme.tertiaryContainer.withValues(
      alpha: theme.brightness == Brightness.dark ? 0.35 : 0.65,
    );
    final borderColor = colorScheme.tertiary.withValues(alpha: 0.45);
    final accentColor = colorScheme.onTertiaryContainer;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: Container(
          width: double.infinity,
          margin: EdgeInsets.fromLTRB(16, 10, 16, isMobile ? 4 : 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.tertiary.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .aiAssistantDisclaimerWarningLabel,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Warning',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: onOpenPolicy,
                          borderRadius: BorderRadius.circular(8),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Center(
                                widthFactor: 1,
                                child: Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .aiAssistantPolicyToolbarBtn,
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
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.tr(
                            shared.LocaleKeys.aiAssistantChatDisclaimerShort,
                            track: shared.TrackConstants.aiAssistantPageTrack,
                          ) ??
                          'AI can make mistakes or give false figures. Verify with Verified Local DB cards and official Coozy reports.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: accentColor,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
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
                  color: accentColor.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
