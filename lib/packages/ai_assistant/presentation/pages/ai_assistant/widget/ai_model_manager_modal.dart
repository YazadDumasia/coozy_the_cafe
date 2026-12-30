import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../domain/entities/ai_ram_tier.dart';
import '../../../bloc/ai_assistant_bloc.dart';
import 'model_manager_catalog_card.dart';
import 'model_manager_download_banner.dart';
import 'model_manager_hardware_card.dart';
import 'model_manager_installed_section.dart';

/// Material Studio two-tab Local AI Model Manager modal (`Discover Catalog` and
/// `My Models`), adaptive across mobile, tablet, and desktop/web viewports.
class AiModelManagerModal extends StatefulWidget {
  const AiModelManagerModal({super.key});

  @override
  State<AiModelManagerModal> createState() => _AiModelManagerModalState();
}

class _AiModelManagerModalState extends State<AiModelManagerModal> {
  late final ValueNotifier<int> _activeTabNotifier;
  late final ScrollController _ramChipScrollController;
  late final List<GlobalKey> _tierChipKeys;

  @override
  void initState() {
    super.initState();
    _activeTabNotifier = ValueNotifier<int>(0);
    _ramChipScrollController = ScrollController();
    _tierChipKeys = List<GlobalKey>.generate(
      AiRamTier.values.length,
      (_) => GlobalKey(),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AiAssistantBloc>().state;
      if (state is AiAssistantLoaded) {
        _ensureTierVisible(state.selectedRamTier);
      }
    });
  }

  @override
  void dispose() {
    _activeTabNotifier.dispose();
    _ramChipScrollController.dispose();
    super.dispose();
  }

  void _ensureTierVisible(AiRamTier tier) {
    final index = tier.index;
    if (index < 0 || index >= _tierChipKeys.length) return;
    final chipContext = _tierChipKeys[index].currentContext;
    if (chipContext == null || !chipContext.mounted) return;
    Scrollable.ensureVisible(
      chipContext,
      alignment: 0.35,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AiAssistantBloc, AiAssistantState>(
      builder: (context, state) {
        if (state is! AiAssistantLoaded) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: shared.LoadingPage(isEmbedded: true),
          );
        }

        final isDownloading = state.downloadProgress != null;

        return ValueListenableBuilder<int>(
          valueListenable: _activeTabNotifier,
          builder: (context, activeTab, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _UnderlinedModelTabs(
                  activeTab: activeTab,
                  installedCount: state.installedModels.length,
                  onSelectTab: (index) {
                    HapticFeedback.selectionClick();
                    _activeTabNotifier.value = index;
                  },
                ),
                const SizedBox(height: 14),
                if (activeTab == 0)
                  _buildCatalogTab(context, state, isDownloading: isDownloading)
                else
                  _buildMyModelsTab(
                    context,
                    state,
                    isDownloading: isDownloading,
                  ),
                const shared.BottomPadding(),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildCatalogTab(
    BuildContext context,
    AiAssistantLoaded state, {
    required bool isDownloading,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ModelManagerHardwareCard(capability: state.capability),
        ),
        if (state.downloadProgress != null) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ModelManagerDownloadBanner(
              progress: state.downloadProgress!,
              evaluatedPresets: state.evaluatedPresets,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantRamTierLabel,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Browse by Device RAM Tier',
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _buildRamTierSelector(context, state),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantCatalogSection,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                  params: {'ram': state.selectedRamTier.label},
                ) ??
                'Recommended Catalog (${state.selectedRamTier.label} Tier)',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final item in state.evaluatedPresets)
                ModelManagerCatalogCard(
                  state: state,
                  item: item,
                  isDownloading: isDownloading,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRamTierSelector(BuildContext context, AiAssistantLoaded state) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final detectedBadge =
        context.tr(
          shared.LocaleKeys.aiAssistantDetectedBadge,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Detected';

    return SizedBox(
      height: 44,
      child: ShaderMask(
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            colorScheme.surface.withValues(alpha: 0),
            colorScheme.surface,
            colorScheme.surface,
            colorScheme.surface.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.03, 0.97, 1.0],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: ListView.separated(
          controller: _ramChipScrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: AiRamTier.values.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final tier = AiRamTier.values[index];
            final isSelected = state.selectedRamTier == tier;
            final isDetected = state.capability.detectedRamTier == tier;

            return KeyedSubtree(
              key: _tierChipKeys[index],
              child: ChoiceChip(
                selected: isSelected,
                showCheckmark: false,
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tier.label,
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                      ),
                    ),
                    if (isDetected) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.primary.withValues(alpha: 0.16)
                              : colorScheme.primaryContainer.withValues(
                                  alpha: 0.65,
                                ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          detectedBadge,
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? colorScheme.primary
                                : colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                onSelected: (selected) {
                  if (!selected) return;
                  HapticFeedback.selectionClick();
                  context.read<AiAssistantBloc>().add(
                    SelectAiRamTierEvent(tier),
                  );
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _ensureTierVisible(tier);
                  });
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMyModelsTab(
    BuildContext context,
    AiAssistantLoaded state, {
    required bool isDownloading,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ModelManagerHardwareCard(
            capability: state.capability,
            showDeviceDetails: true,
          ),
          if (state.downloadProgress != null) ...[
            const SizedBox(height: 12),
            ModelManagerDownloadBanner(
              progress: state.downloadProgress!,
              evaluatedPresets: state.evaluatedPresets,
            ),
          ],
          const SizedBox(height: 16),
          ModelManagerInstalledSection(
            state: state,
            isDownloading: isDownloading,
            onBrowseCatalog: () => _activeTabNotifier.value = 0,
          ),
        ],
      ),
    );
  }
}

class _UnderlinedModelTabs extends StatelessWidget {
  const _UnderlinedModelTabs({
    required this.activeTab,
    required this.installedCount,
    required this.onSelectTab,
  });

  final int activeTab;
  final int installedCount;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final catalogLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantCatalogTab,
          track: shared.TrackConstants.aiAssistantPageTrack,
        ) ??
        'Discover Catalog';
    final myModelsLabel =
        context.tr(
          shared.LocaleKeys.aiAssistantMyModelsTab,
          track: shared.TrackConstants.aiAssistantPageTrack,
          params: {'count': '$installedCount'},
        ) ??
        'My Models ($installedCount)';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: _TabCell(
                icon: Icons.explore_outlined,
                selectedIcon: Icons.explore_rounded,
                label: catalogLabel,
                isActive: activeTab == 0,
                onTap: () => onSelectTab(0),
              ),
            ),
            Expanded(
              child: _TabCell(
                icon: Icons.inventory_2_outlined,
                selectedIcon: Icons.inventory_2_rounded,
                label: myModelsLabel,
                isActive: activeTab == 1,
                onTap: () => onSelectTab(1),
              ),
            ),
          ],
        ),
        Divider(
          height: 1,
          thickness: 1,
          color: colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ],
    );
  }
}

class _TabCell extends StatelessWidget {
  const _TabCell({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final activeColor = colorScheme.primary;
    final mutedColor = colorScheme.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isActive ? selectedIcon : icon,
                    size: 18,
                    color: isActive ? activeColor : mutedColor,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive ? activeColor : mutedColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            height: 2.5,
            margin: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: isActive ? activeColor : activeColor.withValues(alpha: 0),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
