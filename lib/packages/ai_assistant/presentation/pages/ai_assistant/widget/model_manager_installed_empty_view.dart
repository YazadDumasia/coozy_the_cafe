import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Empty-state card displayed inside the My Models tab when no local models
/// have been downloaded or imported yet.
class ModelManagerInstalledEmptyView extends StatelessWidget {
  const ModelManagerInstalledEmptyView({
    super.key,
    required this.onBrowseCatalog,
  });

  final VoidCallback onBrowseCatalog;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.layers_clear_outlined,
              size: 24,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantNoInstalledModelsTitle,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'No offline models yet',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
                  shared.LocaleKeys.aiAssistantNoInstalledModelsBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Download a preset from Discover Catalog or import a local .litertlm file below.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          FilledButton.tonalIcon(
            onPressed: () {
              HapticFeedback.selectionClick();
              onBrowseCatalog();
            },
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: Text(
              context.tr(
                    shared.LocaleKeys.aiAssistantBrowseCatalogBtn,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'Browse Model Catalog',
            ),
          ),
        ],
      ),
    );
  }
}
