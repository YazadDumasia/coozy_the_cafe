import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Sleek studio sub-header bar sitting beneath the AppBar that exposes
/// active model status/picker and quick AI policy access without crowding
/// the AppBar title on narrow screens.
class AiContextStrip extends StatelessWidget {
  const AiContextStrip({
    super.key,
    required this.hasActiveModel,
    required this.modelLabel,
    required this.backendLabel,
    required this.onOpenModels,
    required this.onOpenPolicy,
    this.mcpEnabled = false,
    this.mcpConfigured = false,
    this.onOpenMcpSettings,
  });

  final bool hasActiveModel;
  final String? modelLabel;
  final String backendLabel;
  final VoidCallback onOpenModels;
  final VoidCallback onOpenPolicy;
  final bool mcpEnabled;
  final bool mcpConfigured;
  final VoidCallback? onOpenMcpSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasUsableModel = hasActiveModel && modelLabel.isUsable;
    final pillText = hasUsableModel
        ? '${modelLabel!.trim()} · $backendLabel'
        : (context.tr(
                shared.LocaleKeys.aiAssistantNoModelPill,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              'Select a model');

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Flexible(
                  child: Material(
                    color: colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(999),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        HapticFeedback.selectionClick();
                        onOpenModels();
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: hasUsableModel
                                    ? colorScheme.primary
                                    : colorScheme.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                pillText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (onOpenMcpSettings != null) ...[
                  const SizedBox(width: 8),
                  Material(
                    color: mcpEnabled
                        ? (mcpConfigured
                              ? colorScheme.tertiaryContainer.withValues(
                                  alpha: 0.65,
                                )
                              : colorScheme.surfaceContainerHighest)
                        : colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(999),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        HapticFeedback.selectionClick();
                        onOpenMcpSettings!();
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.75,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              mcpEnabled && mcpConfigured
                                  ? Icons.hub_outlined
                                  : Icons.cloud_off_outlined,
                              size: 15,
                              color: mcpEnabled && mcpConfigured
                                  ? colorScheme.onTertiaryContainer
                                  : colorScheme.onSurfaceVariant,
                            ),
                            if (!shared.ResponsiveLayout.isMobile(context)) ...[
                              const SizedBox(width: 5),
                              Text(
                                !mcpEnabled
                                    ? (context.tr(
                                            shared
                                                .LocaleKeys
                                                .aiAssistantMcpDisabledPill,
                                            track: shared
                                                .TrackConstants
                                                .aiAssistantPageTrack,
                                          ) ??
                                          'MCP Off')
                                    : (mcpConfigured
                                          ? (context.tr(
                                                  shared
                                                      .LocaleKeys
                                                      .aiAssistantMcpConfiguredPill,
                                                  track: shared
                                                      .TrackConstants
                                                      .aiAssistantPageTrack,
                                                ) ??
                                                'Global MCP Ready')
                                          : (context.tr(
                                                  shared
                                                      .LocaleKeys
                                                      .aiAssistantMcpUnconfiguredPill,
                                                  track: shared
                                                      .TrackConstants
                                                      .aiAssistantPageTrack,
                                                ) ??
                                                'MCP Setup Needed')),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: mcpEnabled && mcpConfigured
                                      ? colorScheme.onTertiaryContainer
                                      : colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Material(
                  type: MaterialType.transparency,
                  borderRadius: BorderRadius.circular(999),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      HapticFeedback.selectionClick();
                      onOpenPolicy();
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 16,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            context.tr(
                                  shared.LocaleKeys.aiAssistantPolicyToolbarBtn,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'AI Policy',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
