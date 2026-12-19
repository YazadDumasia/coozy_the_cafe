import '../../../core/coozy_core.dart' as core;
import '../usecases/get_current_user_ip_info_usecase.dart';
import '../usecases/get_ip_address_usecase.dart';

class AuthDeviceInfoService {
  final GetIpAddressUseCase getIpAddressUseCase;
  final GetCurrentUserIpInfoUseCase getCurrentUserIpInfoUseCase;

  Map<String, dynamic>? _cachedDeviceInfo;

  AuthDeviceInfoService({
    required this.getIpAddressUseCase,
    required this.getCurrentUserIpInfoUseCase,
  });

  Map<String, dynamic>? get cachedDeviceInfo => _cachedDeviceInfo;
  String? get cachedPlatform => _cachedDeviceInfo?['platform'] as String?;
  String? get cachedBuildMode => _cachedDeviceInfo?['buildMode'] as String?;
  String? get cachedIpAddress => _cachedDeviceInfo?['ipAddress'] as String?;
  dynamic get cachedIpInfo => _cachedDeviceInfo?['ipInfo'];

  Future<String> getPlatform() => core.PlatformUtils.getCurrentPlatform();

  Future<String> getBuildMode() =>
      core.PlatformUtils.getCurrentPlatformBuildMode();

  Future<String?> getIpAddress() => getIpAddressUseCase();

  Future<dynamic> getIpInfo() => getCurrentUserIpInfoUseCase();

  Future<Map<String, dynamic>> getDeviceInfo({
    bool forceRefresh = false,
  }) async {
    final cached = _cachedDeviceInfo;
    if (!forceRefresh && cached != null) {
      return cached;
    }

    final results = await Future.wait([
      getPlatform(),
      getBuildMode(),
      getIpAddress().then((value) => value ?? 'Unknown'),
      getIpInfo(),
    ]);

    final resolved = <String, dynamic>{
      'platform': results[0],
      'buildMode': results[1],
      'ipAddress': results[2],
      'ipInfo': results[3],
    };

    // Only cache when network-dependent fields actually resolved so offline retries still recover.
    if (results[2] != 'Unknown' && results[3] != null) {
      _cachedDeviceInfo = Map<String, dynamic>.unmodifiable(resolved);
    }

    return resolved;
  }
}
