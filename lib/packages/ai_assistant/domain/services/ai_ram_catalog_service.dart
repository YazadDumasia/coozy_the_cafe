import '../entities/ai_model_preset.dart';
import '../entities/ai_ram_tier.dart';

/// Maps physical device memory to RAM tiers and evaluates preset compatibility.
class AiRamCatalogService {
  const AiRamCatalogService();

  /// Reserve kept free for smooth OS + app operation (0.5 GB).
  static const int minFreeRamBufferMb = 512;

  /// Conservative peak RAM estimate in MB (weights + KV cache / runtime overhead).
  static int estimatedPeakRamMb(AiModelPreset preset) =>
      (preset.sizeMb * 1.25).ceil() + 256;

  /// Usable model memory budget in MB after reserving [minFreeRamBufferMb].
  static int? safeModelBudgetMb(int? availableRamMb) {
    if (availableRamMb == null) return null;
    final usable = availableRamMb - minFreeRamBufferMb;
    return usable > 0 ? usable : 0;
  }

  /// Snaps reported physical RAM (in MB) to the closest supported [AiRamTier],
  /// accounting for OS kernel reservation offsets.
  AiRamTier snapRamMbToTier(int physicalRamMb) {
    if (physicalRamMb >= 28000) return AiRamTier.ram32Gb;
    if (physicalRamMb >= 20000) return AiRamTier.ram24Gb;
    if (physicalRamMb >= 14000) return AiRamTier.ram16Gb;
    if (physicalRamMb >= 10500) return AiRamTier.ram12Gb;
    if (physicalRamMb >= 7000) return AiRamTier.ram8Gb;
    if (physicalRamMb >= 5000) return AiRamTier.ram6Gb;
    if (physicalRamMb >= 3500) return AiRamTier.ram4Gb;
    if (physicalRamMb >= 2500) return AiRamTier.ram3Gb;
    return AiRamTier.ram2Gb;
  }

  /// Scores and sorts [presets] for [targetTier] and optional live [availableRamMb].
  ///
  /// When [availableRamMb] is supplied, applies a [minFreeRamBufferMb] (512 MB)
  /// headroom reserve so `recommended` models must fit smoothly with peak RAM
  /// inside `availableRamMb - 512` and `compatible` models must fit file size
  /// within that budget. Standard builds (`!gpuArtisanEnabled`) never promote
  /// `requiresGpuArtisanBuild` presets as `recommended`.
  List<AiEvaluatedModelPreset> evaluatePresets({
    required List<AiModelPreset> presets,
    required AiRamTier targetTier,
    required Set<String> installedIds,
    required String? activeModelId,
    int? availableRamMb,
    bool gpuArtisanEnabled = false,
  }) {
    final usableBudgetMb = safeModelBudgetMb(availableRamMb);
    final evaluated = presets.map((preset) {
      final tierAllowedOptimal =
          preset.optimalRamTiers.contains(targetTier) &&
          (!preset.requiresGpuArtisanBuild || gpuArtisanEnabled);
      final tierAllowedCompatible =
          targetTier.index >= preset.minRecommendedRamTier.index;

      final AiModelCompatibility compatibility;
      if (usableBudgetMb != null) {
        final peakMb = estimatedPeakRamMb(preset);
        if (tierAllowedOptimal && peakMb <= usableBudgetMb) {
          compatibility = AiModelCompatibility.recommended;
        } else if (tierAllowedCompatible && preset.sizeMb <= usableBudgetMb) {
          compatibility = AiModelCompatibility.compatible;
        } else {
          compatibility = AiModelCompatibility.heavyWarning;
        }
      } else {
        if (tierAllowedOptimal) {
          compatibility = AiModelCompatibility.recommended;
        } else if (tierAllowedCompatible) {
          compatibility = AiModelCompatibility.compatible;
        } else {
          compatibility = AiModelCompatibility.heavyWarning;
        }
      }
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
