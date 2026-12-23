import 'package:equatable/equatable.dart';

import 'ai_ram_tier.dart';

/// Runtime platform and hardware capabilities resolved for local AI execution.
class AiDeviceCapability extends Equatable {
  const AiDeviceCapability({
    required this.isSupportedPlatform,
    required this.isWeb,
    this.unsupportedReasonKey,
    required this.physicalRamMb,
    required this.detectedRamTier,
    required this.supportsGpu,
    required this.deviceSummary,
    this.availableRamMb,
    this.freeDiskSpaceMb,
    this.totalDiskSpaceMb,
    this.isLowMemoryNow = false,
  });

  final bool isSupportedPlatform;
  final bool isWeb;
  final String? unsupportedReasonKey;
  final int physicalRamMb;
  final AiRamTier detectedRamTier;
  final bool supportsGpu;
  final String deviceSummary;
  final int? availableRamMb;
  final int? freeDiskSpaceMb;
  final int? totalDiskSpaceMb;
  final bool isLowMemoryNow;

  @override
  List<Object?> get props => [
    isSupportedPlatform,
    isWeb,
    unsupportedReasonKey,
    physicalRamMb,
    detectedRamTier,
    supportsGpu,
    deviceSummary,
    availableRamMb,
    freeDiskSpaceMb,
    totalDiskSpaceMb,
    isLowMemoryNow,
  ];
}
