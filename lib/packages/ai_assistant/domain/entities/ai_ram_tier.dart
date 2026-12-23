/// Supported device physical RAM tiers used to recommend `.litertlm` models.
enum AiRamTier {
  ram2Gb(2, '2 GB'),
  ram3Gb(3, '3 GB'),
  ram4Gb(4, '4 GB'),
  ram6Gb(6, '6 GB'),
  ram8Gb(8, '8 GB'),
  ram12Gb(12, '12 GB'),
  ram16Gb(16, '16 GB'),
  ram24Gb(24, '24 GB'),
  ram32Gb(32, '32 GB');

  const AiRamTier(this.gigabytes, this.label);

  final int gigabytes;
  final String label;
}

/// Compatibility rating of a model preset against a target device RAM tier.
enum AiModelCompatibility { recommended, compatible, heavyWarning }

/// Preferred hardware execution backend for LiteRT-LM inference.
enum AiInferenceBackend { auto, gpu, cpu }

/// Model prompt/template family supported by the LiteRT-LM runtime.
enum AiModelFamily {
  functionGemma,
  qwen3,
  qwen,
  deepSeek,
  gemma4,
  phi,
  gemmaIt,
  general,
}
