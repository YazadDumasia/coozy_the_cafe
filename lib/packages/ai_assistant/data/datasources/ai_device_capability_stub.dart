import '../../domain/entities/ai_device_capability.dart';
import '../../domain/entities/ai_ram_tier.dart';
import '../../domain/services/ai_ram_catalog_service.dart';
import 'ai_device_capability_datasource.dart';

class _WebDeviceCapabilityDataSource implements AiDeviceCapabilityDataSource {
  static const AiDeviceCapability _webCapability = AiDeviceCapability(
    isSupportedPlatform: false,
    isWeb: true,
    unsupportedReasonKey: 'ai_assistant_unsupported_web',
    physicalRamMb: 0,
    detectedRamTier: AiRamTier.ram2Gb,
    supportsGpu: false,
    deviceSummary: 'Web Browser',
  );

  @override
  AiDeviceCapability? get cachedCapability => _webCapability;

  @override
  Future<AiDeviceCapability> detectCapability() async => _webCapability;
}

AiDeviceCapabilityDataSource createPlatformDeviceCapabilityDataSource(
  AiRamCatalogService ramCatalogService,
) => _WebDeviceCapabilityDataSource();
