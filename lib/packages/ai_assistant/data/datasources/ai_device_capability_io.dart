import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:memory_info/memory_info.dart';

import '../../domain/entities/ai_device_capability.dart';
import '../../domain/services/ai_ram_catalog_service.dart';
import 'ai_device_capability_datasource.dart';

class _IoDeviceCapabilityDataSource implements AiDeviceCapabilityDataSource {
  _IoDeviceCapabilityDataSource(this._ramCatalogService);

  final AiRamCatalogService _ramCatalogService;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  final MemoryInfoPlugin _memoryInfo = MemoryInfoPlugin();
  AiDeviceCapability? _cachedCapability;

  @override
  AiDeviceCapability? get cachedCapability => _cachedCapability;

  @override
  Future<AiDeviceCapability> detectCapability() async {
    final result = await _computeCapability();
    _cachedCapability = result;
    return result;
  }

  Future<({Memory? memory, DiskSpace? disk})> _readMobileMemoryAndDisk() async {
    Memory? mem;
    DiskSpace? disk;
    try {
      mem = await _memoryInfo.memoryInfo;
    } catch (_) {}
    try {
      disk = await _memoryInfo.diskSpace;
    } catch (_) {}
    return (memory: mem, disk: disk);
  }

  Future<AiDeviceCapability> _computeCapability() async {
    if (kIsWeb) {
      return AiDeviceCapability(
        isSupportedPlatform: false,
        isWeb: true,
        unsupportedReasonKey: 'ai_assistant_unsupported_web',
        physicalRamMb: 0,
        detectedRamTier: _ramCatalogService.snapRamMbToTier(0),
        supportsGpu: false,
        deviceSummary: 'Web',
      );
    }

    try {
      if (Platform.isAndroid) {
        final info = await _deviceInfo.androidInfo;
        final telemetry = await _readMobileMemoryAndDisk();
        final advertisedMb = telemetry.memory?.advertisedMem?.round();
        final totalMemMb = telemetry.memory?.totalMem?.round();
        final ramMb = (advertisedMb != null && advertisedMb > 0)
            ? advertisedMb
            : ((totalMemMb != null && totalMemMb > 0)
                  ? totalMemMb
                  : (info.physicalRamSize > 0 ? info.physicalRamSize : 2048));
        final rawFreeMemMb = telemetry.memory?.freeMem?.round();
        final availableRamMb = (rawFreeMemMb != null && rawFreeMemMb > 0)
            ? rawFreeMemMb
            : (info.availableRamSize > 0 ? info.availableRamSize : null);
        final freeDiskMb =
            telemetry.disk?.freeSpace?.round() ??
            (info.freeDiskSize > 0 ? info.freeDiskSize ~/ (1024 * 1024) : null);
        final totalDiskMb =
            telemetry.disk?.totalSpace?.round() ??
            (info.totalDiskSize > 0
                ? info.totalDiskSize ~/ (1024 * 1024)
                : null);
        final hasSdk30 = info.version.sdkInt >= 30;
        final hasArm64 = info.supported64BitAbis.contains('arm64-v8a');
        String? unsupportedKey;
        if (!hasSdk30) {
          unsupportedKey = 'ai_assistant_unsupported_android_sdk';
        } else if (!hasArm64) {
          unsupportedKey = 'ai_assistant_unsupported_cpu_abi';
        }
        return AiDeviceCapability(
          isSupportedPlatform: hasSdk30 && hasArm64,
          isWeb: false,
          unsupportedReasonKey: unsupportedKey,
          physicalRamMb: ramMb,
          detectedRamTier: _ramCatalogService.snapRamMbToTier(ramMb),
          supportsGpu: hasSdk30 && hasArm64 && !info.isLowRamDevice,
          deviceSummary:
              'Android ${info.version.release} (API ${info.version.sdkInt}) • ${info.model}',
          availableRamMb: availableRamMb,
          freeDiskSpaceMb: freeDiskMb,
          totalDiskSpaceMb: totalDiskMb,
          isLowMemoryNow:
              (telemetry.memory?.lowMemory ?? false) ||
              info.isLowRamDevice ||
              (availableRamMb != null &&
                  availableRamMb <= AiRamCatalogService.minFreeRamBufferMb),
        );
      }

      if (Platform.isIOS) {
        final info = await _deviceInfo.iosInfo;
        final telemetry = await _readMobileMemoryAndDisk();
        final totalMemMb = telemetry.memory?.totalMem?.round();
        final ramMb = (totalMemMb != null && totalMemMb > 0)
            ? totalMemMb
            : (info.physicalRamSize > 0 ? info.physicalRamSize : 4096);
        final appAvailMb = telemetry.memory?.appAvailableMem?.round();
        final freeMemMb = telemetry.memory?.freeMem?.round();
        final availableRamMb = (appAvailMb != null && appAvailMb > 0)
            ? appAvailMb
            : ((freeMemMb != null && freeMemMb > 0)
                  ? freeMemMb
                  : (info.availableRamSize > 0 ? info.availableRamSize : null));
        final freeDiskMb =
            telemetry.disk?.freeSpace?.round() ??
            (info.freeDiskSize > 0 ? info.freeDiskSize ~/ (1024 * 1024) : null);
        final totalDiskMb =
            telemetry.disk?.totalSpace?.round() ??
            (info.totalDiskSize > 0
                ? info.totalDiskSize ~/ (1024 * 1024)
                : null);
        return AiDeviceCapability(
          isSupportedPlatform: true,
          isWeb: false,
          physicalRamMb: ramMb,
          detectedRamTier: _ramCatalogService.snapRamMbToTier(ramMb),
          supportsGpu: info.isPhysicalDevice,
          deviceSummary: '${info.name} • iOS ${info.systemVersion}',
          availableRamMb: availableRamMb,
          freeDiskSpaceMb: freeDiskMb,
          totalDiskSpaceMb: totalDiskMb,
          isLowMemoryNow:
              (telemetry.memory?.lowMemory ?? false) ||
              (availableRamMb != null &&
                  availableRamMb <= AiRamCatalogService.minFreeRamBufferMb),
        );
      }

      if (Platform.isMacOS) {
        final info = await _deviceInfo.macOsInfo;
        final ramMb = info.memorySize > 0
            ? (info.memorySize ~/ (1024 * 1024))
            : 8192;
        return AiDeviceCapability(
          isSupportedPlatform: true,
          isWeb: false,
          physicalRamMb: ramMb,
          detectedRamTier: _ramCatalogService.snapRamMbToTier(ramMb),
          supportsGpu: true,
          deviceSummary: '${info.modelName} • macOS ${info.osRelease}',
        );
      }

      if (Platform.isWindows) {
        final info = await _deviceInfo.windowsInfo;
        final ramMb = info.systemMemoryInMegabytes > 0
            ? info.systemMemoryInMegabytes
            : 8192;
        final procArch = (Platform.environment['PROCESSOR_ARCHITECTURE'] ?? '')
            .toUpperCase();
        final wow64Arch = (Platform.environment['PROCESSOR_ARCHITEW6432'] ?? '')
            .toUpperCase();
        final isArm64 = procArch == 'ARM64' || wow64Arch == 'ARM64';
        return AiDeviceCapability(
          isSupportedPlatform: !isArm64,
          isWeb: false,
          unsupportedReasonKey: isArm64
              ? 'ai_assistant_unsupported_windows_arm64'
              : null,
          physicalRamMb: ramMb,
          detectedRamTier: _ramCatalogService.snapRamMbToTier(ramMb),
          supportsGpu: !isArm64,
          deviceSummary:
              'Windows ${info.displayVersion} • ${info.computerName}',
        );
      }

      if (Platform.isLinux) {
        final info = await _deviceInfo.linuxInfo;
        final memStats = await _readLinuxMemInfoMb();
        final ramMb = memStats.totalMb ?? 8192;
        return AiDeviceCapability(
          isSupportedPlatform: true,
          isWeb: false,
          physicalRamMb: ramMb,
          detectedRamTier: _ramCatalogService.snapRamMbToTier(ramMb),
          supportsGpu: true,
          deviceSummary: info.prettyName,
          availableRamMb: memStats.availableMb,
          isLowMemoryNow:
              memStats.availableMb != null &&
              memStats.availableMb! <= AiRamCatalogService.minFreeRamBufferMb,
        );
      }
    } catch (_) {
      // Fallback conservatively if platform metadata throws
    }

    return AiDeviceCapability(
      isSupportedPlatform: false,
      isWeb: false,
      unsupportedReasonKey: 'ai_assistant_unsupported_platform',
      physicalRamMb: 2048,
      detectedRamTier: _ramCatalogService.snapRamMbToTier(2048),
      supportsGpu: false,
      deviceSummary: Platform.operatingSystem,
    );
  }

  Future<({int? totalMb, int? availableMb})> _readLinuxMemInfoMb() async {
    int? totalMb;
    int? availableMb;
    try {
      final meminfo = File('/proc/meminfo');
      if (!await meminfo.exists()) return (totalMb: null, availableMb: null);
      final lines = await meminfo.readAsLines();
      for (final line in lines) {
        if (line.startsWith('MemTotal:')) {
          final match = RegExp(r'(\d+)').firstMatch(line);
          final kb = match != null ? int.tryParse(match.group(1)!) : null;
          if (kb != null && kb > 0) totalMb = kb ~/ 1024;
        } else if (line.startsWith('MemAvailable:')) {
          final match = RegExp(r'(\d+)').firstMatch(line);
          final kb = match != null ? int.tryParse(match.group(1)!) : null;
          if (kb != null && kb > 0) availableMb = kb ~/ 1024;
        }
      }
    } catch (_) {}
    return (totalMb: totalMb, availableMb: availableMb);
  }
}

AiDeviceCapabilityDataSource createPlatformDeviceCapabilityDataSource(
  AiRamCatalogService ramCatalogService,
) => _IoDeviceCapabilityDataSource(ramCatalogService);
