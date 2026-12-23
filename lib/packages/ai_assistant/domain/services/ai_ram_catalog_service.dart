import '../entities/ai_model_preset.dart';
import '../entities/ai_ram_tier.dart';

/// Maps physical device memory to RAM tiers and evaluates preset compatibility.
class AiRamCatalogService {
  const AiRamCatalogService();

  /// Snaps reported physical RAM (in MB) to the closest supported [AiRamTier],
  /// accounting for OS kernel reservation offsets.
  AiRamTier snapRamMbToTier(int physicalRamMb) {
    if (physicalRamMb >= 28000) return AiRamTier.ram32Gb;
    if (physicalRamMb >= 14000) return AiRamTier.ram16Gb;
    if (physicalRamMb >= 10500) return AiRamTier.ram12Gb;
    if (physicalRamMb >= 7000) return AiRamTier.ram8Gb;
    if (physicalRamMb >= 5000) return AiRamTier.ram6Gb;
    if (physicalRamMb >= 3500) return AiRamTier.ram4Gb;
    if (physicalRamMb >= 2500) return AiRamTier.ram3Gb;
    return AiRamTier.ram2Gb;
  }

  /// Scores and sorts [presets] for [targetTier]:
  /// `recommended` first, then `compatible`, then `heavyWarning`.
  List<AiEvaluatedModelPreset> evaluatePresets({
    required List<AiModelPreset> presets,
    required AiRamTier targetTier,
    required Set<String> installedIds,
    required String? activeModelId,
  }) {
    final evaluated = presets.map((preset) {
      final compatibility = preset.optimalRamTiers.contains(targetTier)
          ? AiModelCompatibility.recommended
          : (targetTier.index >= preset.minRecommendedRamTier.index
                ? AiModelCompatibility.compatible
                : AiModelCompatibility.heavyWarning);
      final isInstalled =
          installedIds.contains(preset.fileName) ||
          installedIds.contains(preset.id) ||
          installedIds.contains(preset.catalogKey);
      final isActive =
          activeModelId != null &&
          (activeModelId == preset.fileName ||
              activeModelId == preset.id ||
              activeModelId == preset.catalogKey);
      return AiEvaluatedModelPreset(
        preset: preset,
        compatibility: compatibility,
        isInstalled: isInstalled,
        isActive: isActive,
      );
    }).toList();

    evaluated.sort((a, b) {
      final cmp = a.compatibility.index.compareTo(b.compatibility.index);
      if (cmp != 0) return cmp;
      return a.preset.sizeMb.compareTo(b.preset.sizeMb);
    });
    return evaluated;
  }
}
