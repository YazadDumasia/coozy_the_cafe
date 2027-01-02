import '../../domain/entities/ai_device_capability.dart';
import '../../domain/services/ai_ram_catalog_service.dart';
import 'ai_device_capability_stub.dart'
    if (dart.library.io) 'ai_device_capability_io.dart'
    if (dart.library.js_interop) 'ai_device_capability_web.dart';

/// Platform abstraction for resolving device RAM and LiteRT-LM compatibility.
abstract interface class AiDeviceCapabilityDataSource {
  AiDeviceCapability? get cachedCapability;
  Future<AiDeviceCapability> detectCapability();
}

AiDeviceCapabilityDataSource createAiDeviceCapabilityDataSource(
  AiRamCatalogService ramCatalogService,
) => createPlatformDeviceCapabilityDataSource(ramCatalogService);
