import 'package:equatable/equatable.dart';

import 'ai_ram_tier.dart';

/// Catalog definition for an ungated `.litertlm` model preset.
class AiModelPreset extends Equatable {
  const AiModelPreset({
    required this.id,
    required this.displayName,
    required this.fileName,
    required this.downloadUrl,
    required this.catalogKey,
    required this.modelFamily,
    required this.sizeMb,
    required this.minRecommendedRamTier,
    required this.optimalRamTiers,
    required this.recommendedMaxTokens,
    required this.recommendedMaxOutputTokens,
    required this.supportsTools,
    required this.supportsThinking,
    required this.isSingleTurnToolModel,
    this.supportsImage = false,
    this.requiresGpuArtisanBuild = false,
    this.hfRepoForResolution,
    this.licenseLabel = '',
  });

  final String id;
  final String displayName;
  final String fileName;
  final String downloadUrl;
  final String catalogKey;
  final AiModelFamily modelFamily;
  final int sizeMb;
  final AiRamTier minRecommendedRamTier;
  final List<AiRamTier> optimalRamTiers;
  final int recommendedMaxTokens;
  final int recommendedMaxOutputTokens;
  final bool supportsTools;
  final bool supportsThinking;
  final bool isSingleTurnToolModel;
  final bool supportsImage;
  final bool requiresGpuArtisanBuild;
  final String? hfRepoForResolution;
  final String licenseLabel;

  @override
  List<Object?> get props => [
    id,
    displayName,
    fileName,
    downloadUrl,
    catalogKey,
    modelFamily,
    sizeMb,
    minRecommendedRamTier,
    optimalRamTiers,
    recommendedMaxTokens,
    recommendedMaxOutputTokens,
    supportsTools,
    supportsThinking,
    isSingleTurnToolModel,
    supportsImage,
    requiresGpuArtisanBuild,
    hfRepoForResolution,
    licenseLabel,
  ];
}

/// Catalog preset paired with device RAM compatibility and installation status.
class AiEvaluatedModelPreset extends Equatable {
  const AiEvaluatedModelPreset({
    required this.preset,
    required this.compatibility,
    required this.isInstalled,
    required this.isActive,
  });

  final AiModelPreset preset;
  final AiModelCompatibility compatibility;
  final bool isInstalled;
  final bool isActive;

  @override
  List<Object?> get props => [preset, compatibility, isInstalled, isActive];
}

/// Installed `.litertlm` model entry reported by the local inference runtime.
class AiInstalledModelInfo extends Equatable {
  const AiInstalledModelInfo({
    required this.id,
    required this.displayName,
    required this.isActive,
    this.sizeBytes,
    this.presetId,
    this.catalogVariant,
    this.files = const [],
    this.modelFamily = AiModelFamily.general,
  });

  final String id;
  final String displayName;
  final bool isActive;
  final int? sizeBytes;
  final String? presetId;
  final String? catalogVariant;
  final List<String> files;
  final AiModelFamily modelFamily;

  @override
  List<Object?> get props => [
    id,
    displayName,
    isActive,
    sizeBytes,
    presetId,
    catalogVariant,
    files,
    modelFamily,
  ];
}

/// Streaming progress update while installing a preset `.litertlm` model.
class AiModelDownloadProgress extends Equatable {
  const AiModelDownloadProgress({
    required this.modelId,
    required this.percent,
    this.isCompleted = false,
    this.isCancelled = false,
    this.errorMessage,
  });

  final String modelId;
  final int percent;
  final bool isCompleted;
  final bool isCancelled;
  final String? errorMessage;

  @override
  List<Object?> get props => [
    modelId,
    percent,
    isCompleted,
    isCancelled,
    errorMessage,
  ];
}

/// Optional localized text templates used for background download notifications.
class AiModelDownloadNotificationLabels extends Equatable {
  const AiModelDownloadNotificationLabels({
    this.channelName = 'AI Model Downloads',
    this.channelDescription =
        'Shows progress for background local AI model downloads',
    this.cancelLabel = 'Cancel',
    this.downloadingTitle = 'Downloading {name}',
    this.downloadingBody = '{pct}% complete',
    this.completedTitle = 'Model Ready',
    this.completedBody = '{name} finished downloading and is ready to use.',
    this.cancelledTitle = 'Download Cancelled',
    this.cancelledBody = 'Cancelled downloading {name}.',
    this.failedTitle = 'Download Failed',
    this.failedBody = 'Could not download {name}. Please try again.',
  });

  final String channelName;
  final String channelDescription;
  final String cancelLabel;
  final String downloadingTitle;
  final String downloadingBody;
  final String completedTitle;
  final String completedBody;
  final String cancelledTitle;
  final String cancelledBody;
  final String failedTitle;
  final String failedBody;

  String formatTitle(String modelName) =>
      downloadingTitle.replaceAll('{name}', modelName);

  String formatProgressBody(int pct) =>
      downloadingBody.replaceAll('{pct}', '$pct');

  String formatCompletedBody(String modelName) =>
      completedBody.replaceAll('{name}', modelName);

  String formatCancelledBody(String modelName) =>
      cancelledBody.replaceAll('{name}', modelName);

  String formatFailedBody(String modelName) =>
      failedBody.replaceAll('{name}', modelName);

  @override
  List<Object?> get props => [
    channelName,
    channelDescription,
    cancelLabel,
    downloadingTitle,
    downloadingBody,
    completedTitle,
    completedBody,
    cancelledTitle,
    cancelledBody,
    failedTitle,
    failedBody,
  ];
}
