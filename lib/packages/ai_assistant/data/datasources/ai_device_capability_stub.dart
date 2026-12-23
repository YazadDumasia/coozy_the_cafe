import '../../domain/entities/ai_device_capability.dart';
import '../../domain/entities/ai_ram_tier.dart';
import '../../domain/services/ai_ram_catalog_service.dart';
import 'ai_device_capability_datasource.dart';

class _WebDeviceCapabilityDataSource implements AiDeviceCapabilityDataSource {
  @override
  Future<AiDeviceCapability> detectCapability() async {
    return const AiDeviceCapability(
      isSupportedPlatform: false,
      isWeb: true,
      unsupportedReasonKey: 'ai_assistant_unsupported_web',
      physicalRamMb: 0,
      detectedRamTier: AiRamTier.ram2Gb,
      supportsGpu: false,
      deviceSummary: 'Web Browser',
    );
  }
}

AiDeviceCapabilityDataSource createPlatformDeviceCapabilityDataSource(
  AiRamCatalogService ramCatalogService,
) => _WebDeviceCapabilityDataSource();
