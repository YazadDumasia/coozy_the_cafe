import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../bloc/ai_assistant_bloc.dart';

class AiAssistantEmptyView extends StatelessWidget {
  const AiAssistantEmptyView({
    super.key,
    required this.state,
    required this.onSelectStarterPrompt,
    required this.onOpenModelManager,
  });

  final AiAssistantLoaded state;
  final ValueChanged<String> onSelectStarterPrompt;
  final VoidCallback onOpenModelManager;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);

    final starterPrompts = [
      context.tr(
            shared.LocaleKeys.aiAssistantStarterSales,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          "Today's sales vs yesterday",
      context.tr(
            shared.LocaleKeys.aiAssistantStarterStock,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Low stock alerts',
      context.tr(
            shared.LocaleKeys.aiAssistantStarterTopItems,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Top 5 menu items this week',
      context.tr(
            shared.LocaleKeys.aiAssistantStarterKitchen,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Live kitchen & waitlist status',
    ];

    final hasModel = state.hasInstalledModel && state.activeModelId != null;
    final modelName =
        (state.activeModelLabel != null &&
            state.activeModelLabel!.trim().isNotEmpty &&
            state.activeModelLabel != 'null')
        ? state.activeModelLabel!
        : (state.activeModelId ?? '');

    return Center(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          isMobile ? 20.0 : 32.0,
          isMobile ? 20.0 : 32.0,
          isMobile ? 20.0 : 32.0,
          (isMobile ? 20.0 : 32.0) + MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_awesome_outlined,
                  size: isMobile ? 42 : 52,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantEmptyTitle,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Offline Cafe Insights Ready',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantEmptySubtitle,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    "Ask questions about today's cafe sales, stock alerts, top menu items, reservations, and kitchen status — 100% offline on this device.",
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.65,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 15,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        context.tr(
                              shared.LocaleKeys.aiAssistantReadOnlyBadge,
                              track: shared.TrackConstants.aiAssistantPageTrack,
                            ) ??
                            '100% Offline • Read-Only Cafe Data',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: hasModel
                      ? colorScheme.secondaryContainer.withValues(alpha: 0.45)
                      : colorScheme.tertiaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hasModel
                        ? colorScheme.secondary.withValues(alpha: 0.3)
                        : colorScheme.tertiary.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          hasModel
                              ? Icons.memory_outlined
                              : Icons.download_for_offline_outlined,
                          size: 20,
                          color: hasModel
                              ? colorScheme.onSecondaryContainer
                              : colorScheme.onTertiaryContainer,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          hasModel
                              ? (context.tr(
                                      shared
                                          .LocaleKeys
                                          .aiAssistantModelReadyBanner,
                                      track: shared
                                          .TrackConstants
                                          .aiAssistantPageTrack,
                                      params: {
                                        'model': modelName,
                                        'ram': state
                                            .capability
                                            .detectedRamTier
                                            .label,
                                      },
                                    ) ??
                                    'Ready with $modelName on ${state.capability.detectedRamTier.label} detected RAM')
                              : (context.tr(
                                      shared
                                          .LocaleKeys
                                          .aiAssistantMissingModelBanner,
                                      track: shared
                                          .TrackConstants
                                          .aiAssistantPageTrack,
                                    ) ??
                                    'No offline AI model installed yet. Open Model Manager to download a recommended model for your device RAM.'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: hasModel
                                ? colorScheme.onSecondaryContainer
                                : colorScheme.onTertiaryContainer,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ).inExpandedRow(),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonalIcon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          onOpenModelManager();
                        },
                        icon: const Icon(Icons.tune_outlined, size: 18),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.aiAssistantOpenModelsBtn,
                                track: shared
                                    .TrackConstants
                                    .aiAssistantPageTrack,
                              ) ??
                              'Download / Select Model',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantWelcomePromptHint,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'Tap a quick question or type your own below',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: starterPrompts
                    .map(
                      (prompt) => ActionChip(
                        avatar: Icon(
                          Icons.bolt_outlined,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                        label: Text(
                          prompt,
                          style: theme.textTheme.labelLarge,
                        ),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          if (hasModel) {
                            onSelectStarterPrompt(prompt);
                          } else {
                            onOpenModelManager();
                          }
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
