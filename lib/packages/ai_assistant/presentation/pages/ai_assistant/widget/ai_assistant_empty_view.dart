import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../bloc/ai_assistant_bloc.dart';

/// Studio minimalist empty view displaying Coozy offline AI framing, optional
/// model-setup spotlight when no model is installed, and clickable prompt rows.
class AiAssistantEmptyView extends StatefulWidget {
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
  State<AiAssistantEmptyView> createState() => _AiAssistantEmptyViewState();
}

class _AiAssistantEmptyViewState extends State<AiAssistantEmptyView> {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);
    final state = widget.state;

    final starterPrompts = [
      (
        icon: Icons.trending_up_rounded,
        label:
            context.tr(
              shared.LocaleKeys.aiAssistantStarterSales,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            "Today's sales vs yesterday",
      ),
      (
        icon: Icons.inventory_2_outlined,
        label:
            context.tr(
              shared.LocaleKeys.aiAssistantStarterStock,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Low stock alerts',
      ),
      (
        icon: Icons.local_cafe_outlined,
        label:
            context.tr(
              shared.LocaleKeys.aiAssistantStarterTopItems,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Top 5 menu items this week',
      ),
      (
        icon: Icons.schedule_outlined,
        label:
            context.tr(
              shared.LocaleKeys.aiAssistantStarterKitchen,
              track: shared.TrackConstants.aiAssistantPageTrack,
            ) ??
            'Live kitchen & waitlist status',
      ),
    ];

    final hasModel = state.hasInstalledModel && state.activeModelId != null;

    return PrimaryScrollController(
      controller: _scrollController,
      child: Scrollbar(
        controller: _scrollController,
        child: Center(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.fromLTRB(
              isMobile ? 18.0 : 32.0,
              isMobile ? 22.0 : 36.0,
              isMobile ? 18.0 : 32.0,
              shared.BottomPadding.of(context, minimum: isMobile ? 20.0 : 28.0),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          (context.tr(
                                    shared.LocaleKeys.aiAssistantStudioEyebrow,
                                    track: shared
                                        .TrackConstants
                                        .aiAssistantPageTrack,
                                  ) ??
                                  'Coozy Offline AI')
                              .toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantStudioGreeting,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'What would you like to check?',
                    style:
                        (isMobile
                                ? theme.textTheme.titleLarge
                                : theme.textTheme.headlineSmall)
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantStudioSubtitle,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'Verify figures with Verified Local DB cards. Data stays 100% on this device.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  if (!hasModel) ...[
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainer,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.85,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.download_for_offline_outlined,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .aiAssistantSetupBannerTitle,
                                        track: shared
                                            .TrackConstants
                                            .aiAssistantPageTrack,
                                      ) ??
                                      'Download an offline model',
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .aiAssistantDetectedRamSummary,
                                        track: shared
                                            .TrackConstants
                                            .aiAssistantPageTrack,
                                        params: {
                                          'ram': state
                                              .capability
                                              .detectedRamTier
                                              .label,
                                        },
                                      ) ??
                                      'Sized for ${state.capability.detectedRamTier.label} device RAM',
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              shape: const StadiumBorder(),
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                            ),
                            onPressed: () {
                              FocusManager.instance.primaryFocus?.unfocus();
                              HapticFeedback.lightImpact();
                              widget.onOpenModelManager();
                            },
                            child: Text(
                              context.tr(
                                    shared
                                        .LocaleKeys
                                        .aiAssistantBrowseModelsBtn,
                                    track: shared
                                        .TrackConstants
                                        .aiAssistantPageTrack,
                                  ) ??
                                  'Browse',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Container(
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.85,
                        ),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0; i < starterPrompts.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: colorScheme.outlineVariant.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                            InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                if (hasModel) {
                                  widget.onSelectStarterPrompt(
                                    starterPrompts[i].label,
                                  );
                                } else {
                                  FocusManager.instance.primaryFocus?.unfocus();
                                  widget.onOpenModelManager();
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      starterPrompts[i].icon,
                                      size: 18,
                                      color: colorScheme.primary,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        starterPrompts[i].label,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w500,
                                              color: colorScheme.onSurface,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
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
