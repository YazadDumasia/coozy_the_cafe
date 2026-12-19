import '../../domain/repositories/ip_location_repository.dart';
import '../datasources/ip_location_remote_data_source.dart';

class IpLocationRepositoryImpl implements IpLocationRepository {
  final IpLocationRemoteDataSource remoteDataSource;

  static const Duration _cacheTtl = Duration(minutes: 5);

  Future<String?>? _inFlightIpFuture;
  Future<dynamic>? _inFlightIpInfoFuture;
  String? _cachedIp;
  DateTime? _cachedIpAt;
  dynamic _cachedIpInfo;
  DateTime? _cachedIpInfoAt;

  IpLocationRepositoryImpl({required this.remoteDataSource});

  bool _isFresh(DateTime? timestamp) =>
      timestamp != null && DateTime.now().difference(timestamp) < _cacheTtl;

  @override
  Future<String?> getCountryIsoCode3FromIp() async {
    final info = await getCurrentUserIpInfo();
    if (info is Map) {
      final iso3 = info['country_code_iso3'] as String?;
      if (iso3 != null && iso3.isNotEmpty) {
        return iso3;
      }
    }
    return null;
  }

  @override
  Future<dynamic> getCurrentUserIpInfo() {
    if (_cachedIpInfo != null && _isFresh(_cachedIpInfoAt)) {
      return Future.value(_cachedIpInfo);
    }
    final existing = _inFlightIpInfoFuture;
    if (existing != null) return existing;

    final future = _fetchCurrentUserIpInfo();
    _inFlightIpInfoFuture = future;
    return future.whenComplete(() {
      if (identical(_inFlightIpInfoFuture, future)) {
        _inFlightIpInfoFuture = null;
      }
    });
  }

  Future<dynamic> _fetchCurrentUserIpInfo() async {
    final String? ip = await getIpAddress();
    if (ip != null) {
      final info = await remoteDataSource.getIpInfo(ip);
      if (info != null) {
        _cachedIpInfo = info;
        _cachedIpInfoAt = DateTime.now();
      }
      return info;
    }
    return null;
  }

  @override
  Future<String?> getIpAddress() {
    if (_cachedIp != null && _isFresh(_cachedIpAt)) {
      return Future.value(_cachedIp);
    }
    final existing = _inFlightIpFuture;
    if (existing != null) return existing;

    final future = _fetchIpAddress();
    _inFlightIpFuture = future;
    return future.whenComplete(() {
      if (identical(_inFlightIpFuture, future)) {
        _inFlightIpFuture = null;
      }
    });
  }

  Future<String?> _fetchIpAddress() async {
    String? ip = await remoteDataSource.getPublicIp4();
    ip ??= await remoteDataSource.getPublicIp6();
    if (ip != null && ip.isNotEmpty) {
      _cachedIp = ip;
      _cachedIpAt = DateTime.now();
    }
    return ip;
  }
}
