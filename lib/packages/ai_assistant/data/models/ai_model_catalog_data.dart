import '../../domain/entities/ai_model_preset.dart';
import '../../domain/entities/ai_ram_tier.dart';

/// Verified ungated `.litertlm` presets mapped across 2 GB to 32 GB RAM tiers.
class AiModelCatalogData {
  const AiModelCatalogData._();

  static const List<AiModelPreset> defaultPresets = [
    AiModelPreset(
      id: 'functiongemma-270m-it',
      displayName: 'FunctionGemma 270M IT',
      fileName: 'functiongemma-270M-it.litertlm',
      downloadUrl:
          'https://huggingface.co/sasha-denisov/function-gemma-270M-it/resolve/5576af584d75618cdf0cd07b5e79c6fd9ac0ace5/functiongemma-270M-it.litertlm',
      catalogKey: 'functiongemma-270m-it/generic',
      modelFamily: AiModelFamily.functionGemma,
      sizeMb: 284,
      minRecommendedRamTier: AiRamTier.ram2Gb,
      optimalRamTiers: [AiRamTier.ram2Gb],
      recommendedMaxTokens: 1024,
      recommendedMaxOutputTokens: 256,
      supportsTools: true,
      supportsThinking: false,
      isSingleTurnToolModel: true,
    ),
    AiModelPreset(
      id: 'qwen3-0.6b-dynamic-int4',
      displayName: 'Qwen3 0.6B (Dynamic INT4)',
      fileName: 'Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm',
      downloadUrl:
          'https://huggingface.co/litert-community/Qwen3-0.6B/resolve/e6687177e00897731e7716267eebd4eba0dde7c2/Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm',
      catalogKey: 'qwen3-0.6b/dynamic-int4',
      modelFamily: AiModelFamily.qwen3,
      sizeMb: 345,
      minRecommendedRamTier: AiRamTier.ram3Gb,
      optimalRamTiers: [AiRamTier.ram3Gb, AiRamTier.ram4Gb],
      recommendedMaxTokens: 2048,
      recommendedMaxOutputTokens: 512,
      supportsTools: true,
      supportsThinking: true,
      isSingleTurnToolModel: false,
    ),
    AiModelPreset(
      id: 'qwen2.5-1.5b-instruct-q8',
      displayName: 'Qwen 2.5 1.5B Instruct (Q8)',
      fileName: 'Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
      downloadUrl:
          'https://huggingface.co/litert-community/Qwen2.5-1.5B-Instruct/resolve/5068b3fd9788a4ed5633dc868687f778143b73f3/Qwen2.5-1.5B-Instruct_multi-prefill-seq_q8_ekv4096.litertlm',
      catalogKey: 'qwen2.5-1.5b-instruct/q8-ekv4096',
      modelFamily: AiModelFamily.qwen,
      sizeMb: 1598,
      minRecommendedRamTier: AiRamTier.ram6Gb,
      optimalRamTiers: [AiRamTier.ram6Gb],
      recommendedMaxTokens: 4096,
      recommendedMaxOutputTokens: 768,
      supportsTools: true,
      supportsThinking: false,
      isSingleTurnToolModel: false,
    ),
    AiModelPreset(
      id: 'deepseek-r1-distill-qwen-1.5b',
      displayName: 'DeepSeek R1 Distill Qwen 1.5B (Q8)',
      fileName:
          'DeepSeek-R1-Distill-Qwen-1.5B_multi-prefill-seq_q8_ekv4096.litertlm',
      downloadUrl:
          'https://huggingface.co/litert-community/DeepSeek-R1-Distill-Qwen-1.5B/resolve/9fd875541bb0f277e4b3cefe7d9622c4c1de2fb5/DeepSeek-R1-Distill-Qwen-1.5B_multi-prefill-seq_q8_ekv4096.litertlm',
      catalogKey: 'deepseek-r1-distill-qwen-1.5b/q8-ekv4096',
      modelFamily: AiModelFamily.deepSeek,
      sizeMb: 1833,
      minRecommendedRamTier: AiRamTier.ram6Gb,
      optimalRamTiers: [AiRamTier.ram6Gb],
      recommendedMaxTokens: 4096,
      recommendedMaxOutputTokens: 768,
      supportsTools: true,
      supportsThinking: true,
      isSingleTurnToolModel: false,
    ),
    AiModelPreset(
      id: 'gemma-4-e2b-it',
      displayName: 'Gemma 4 E2B IT',
      fileName: 'gemma-4-E2B-it.litertlm',
      downloadUrl:
          'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/b3ca0d2f076785a8f4b2219ddbd2bdb99954eae1/gemma-4-E2B-it.litertlm',
      catalogKey: 'gemma-4-e2b-it/generic',
      modelFamily: AiModelFamily.gemma4,
      sizeMb: 2588,
      minRecommendedRamTier: AiRamTier.ram8Gb,
      optimalRamTiers: [AiRamTier.ram8Gb],
      recommendedMaxTokens: 4096,
      recommendedMaxOutputTokens: 768,
      supportsTools: true,
      supportsThinking: true,
      isSingleTurnToolModel: false,
    ),
    AiModelPreset(
      id: 'gemma-4-e4b-it',
      displayName: 'Gemma 4 E4B IT',
      fileName: 'gemma-4-E4B-it.litertlm',
      downloadUrl:
          'https://huggingface.co/litert-community/gemma-4-E4B-it-litert-lm/resolve/2eee7ac325f20eb8c9ac1d0e972f7c84663062da/gemma-4-E4B-it.litertlm',
      catalogKey: 'gemma-4-e4b-it/generic',
      modelFamily: AiModelFamily.gemma4,
      sizeMb: 3660,
      minRecommendedRamTier: AiRamTier.ram12Gb,
      optimalRamTiers: [AiRamTier.ram12Gb, AiRamTier.ram16Gb, AiRamTier.ram32Gb],
      recommendedMaxTokens: 4096,
      recommendedMaxOutputTokens: 1024,
      supportsTools: true,
      supportsThinking: true,
      isSingleTurnToolModel: false,
    ),
    AiModelPreset(
      id: 'phi-4-mini-instruct-q8',
      displayName: 'Phi-4 Mini Instruct (Q8)',
      fileName: 'Phi-4-mini-instruct_multi-prefill-seq_q8_ekv4096.litertlm',
      downloadUrl:
          'https://huggingface.co/litert-community/Phi-4-mini-instruct/resolve/edafb1440931b748aeb7d0ae767109903d3d6d8d/Phi-4-mini-instruct_multi-prefill-seq_q8_ekv4096.litertlm',
      catalogKey: 'phi-4-mini-instruct/q8-ekv4096',
      modelFamily: AiModelFamily.phi,
      sizeMb: 3910,
      minRecommendedRamTier: AiRamTier.ram12Gb,
      optimalRamTiers: [AiRamTier.ram16Gb],
      recommendedMaxTokens: 4096,
      recommendedMaxOutputTokens: 1024,
      supportsTools: true,
      supportsThinking: false,
      isSingleTurnToolModel: false,
    ),
    AiModelPreset(
      id: 'qwen3-4b-instruct-2507',
      displayName: 'Qwen3 4B Instruct (2507)',
      fileName: 'Qwen3-4B-Instruct-2507.litertlm',
      downloadUrl: 'https://huggingface.co/litert-community/Qwen3-4B-Instruct-2507',
      catalogKey: 'hf:litert-community/Qwen3-4B-Instruct-2507',
      modelFamily: AiModelFamily.qwen,
      sizeMb: 4200,
      minRecommendedRamTier: AiRamTier.ram16Gb,
      optimalRamTiers: [AiRamTier.ram16Gb, AiRamTier.ram32Gb],
      recommendedMaxTokens: 4096,
      recommendedMaxOutputTokens: 1024,
      supportsTools: true,
      supportsThinking: false,
      isSingleTurnToolModel: false,
      hfRepoForResolution: 'litert-community/Qwen3-4B-Instruct-2507',
    ),
    AiModelPreset(
      id: 'qwen2.5-1.5b-instruct-f32',
      displayName: 'Qwen 2.5 1.5B Instruct (F32 High-Precision)',
      fileName: 'Qwen2.5-1.5B-Instruct_multi-prefill-seq_f32_ekv4096.litertlm',
      downloadUrl:
          'https://huggingface.co/litert-community/Qwen2.5-1.5B-Instruct/resolve/5068b3fd9788a4ed5633dc868687f778143b73f3/Qwen2.5-1.5B-Instruct_multi-prefill-seq_f32_ekv4096.litertlm',
      catalogKey: 'qwen2.5-1.5b-instruct/f32-ekv4096',
      modelFamily: AiModelFamily.qwen,
      sizeMb: 6182,
      minRecommendedRamTier: AiRamTier.ram16Gb,
      optimalRamTiers: [AiRamTier.ram32Gb],
      recommendedMaxTokens: 4096,
      recommendedMaxOutputTokens: 1024,
      supportsTools: true,
      supportsThinking: false,
      isSingleTurnToolModel: false,
    ),
    AiModelPreset(
      id: 'gemma-4-26b-a4b-it-gpu',
      displayName: 'Gemma 4 26B A4B IT (GPU-Artisan Build)',
      fileName: 'gemma-4-26B-A4B-it-gpu.litertlm',
      downloadUrl:
          'https://huggingface.co/litert-community/gemma-4-26B-A4B-it-litert-lm/resolve/47cb26910fef6709504358c0f8129ccd1175a4d7/gemma-4-26B-A4B-it-gpu.litertlm',
      catalogKey: 'gemma-4-26b-a4b-it/gpu',
      modelFamily: AiModelFamily.gemma4,
      sizeMb: 16392,
      minRecommendedRamTier: AiRamTier.ram32Gb,
      optimalRamTiers: [AiRamTier.ram32Gb],
      recommendedMaxTokens: 8192,
      recommendedMaxOutputTokens: 1024,
      supportsTools: true,
      supportsThinking: true,
      isSingleTurnToolModel: false,
      requiresGpuArtisanBuild: true,
    ),
  ];

  static AiModelPreset? findByAnyKey(String keyOrFilename) {
    for (final preset in defaultPresets) {
      if (preset.id == keyOrFilename ||
          preset.fileName == keyOrFilename ||
          preset.catalogKey == keyOrFilename) {
        return preset;
      }
    }
    return null;
  }
}
