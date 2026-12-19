import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/coozy_auth.dart';
import '../../../auth/data/datasources/auth_local_data_source.dart';
import '../../../core/coozy_core.dart';
import '../../../synchronise/coozy_synchronise.dart';
import '../../domain/usecases/get_home_data_usecase.dart';

part 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final GetHomeDataUseCase getHomeDataUseCase;
  final AuthLocalDataSource? authLocalDataSource;
  final RegisterSuperUserUseCase? registerSuperUserUseCase;
  final SyncBloc? syncBloc;
  final AuthDeviceInfoService? deviceInfoService;
  final NetworkInfo? networkInfo;

  bool _postLoginSessionInitialized = false;

  String? _ipAddress;
  String? _platform;
  String? _buildMode;
  dynamic _ipInfo;

  String? get ipAddress => _ipAddress ?? deviceInfoService?.cachedIpAddress;
  String? get platform => _platform ?? deviceInfoService?.cachedPlatform;
  String? get buildMode => _buildMode ?? deviceInfoService?.cachedBuildMode;
  dynamic get ipInfo => _ipInfo ?? deviceInfoService?.cachedIpInfo;

  HomeCubit({
    required this.getHomeDataUseCase,
    this.authLocalDataSource,
    this.registerSuperUserUseCase,
    this.syncBloc,
    this.deviceInfoService,
    this.networkInfo,
  }) : super(HomeInitial());

  Future<void> fetchHomeData() async {
    emit(HomeLoading());
    try {
      final data = await getHomeDataUseCase.call();
      if (isClosed) return;
      emit(HomeLoaded(message: data.message));
      unawaited(_initializePostLoginSession());
    } catch (e) {
      if (isClosed) return;
      emit(HomeError(errorMessage: 'Failed to fetch home data.'));
    }
  }

  /// Synchronizes privileged DB permissions, resolves device/IP info, and
  /// triggers cloud sync in the background after landing on HomeScreen.
  Future<void> _initializePostLoginSession() async {
    if (_postLoginSessionInitialized || isClosed) return;
    _postLoginSessionInitialized = true;

    try {
      // Yield a frame so HomeScreen finishes rendering first before running DB/network work.
      await Future<void>.delayed(Duration.zero);
      if (isClosed) return;

      // Run device/IP info resolution in parallel so network timeouts never delay sync/DB setup.
      unawaited(_fetchDeviceInfoAndIp());

      final localDataSource = authLocalDataSource;
      final registerSuperUser = registerSuperUserUseCase;

      if (localDataSource != null && registerSuperUser != null) {
        final role = UserRole.fromString(localDataSource.getUserRole());
        final isPrivilegedRole =
            localDataSource.getSuperUserFlag() ||
            role == UserRole.superUser ||
            role == UserRole.owner ||
            role == UserRole.admin;

        if (isPrivilegedRole) {
          final storedEmail = await localDataSource.getStoredEmail();
          if (isClosed) return;
          final resolvedEmail = (storedEmail != null && storedEmail.isNotEmpty)
              ? storedEmail
              : (role == UserRole.superUser
                    ? LoginScreenCubit.defaultTestEmail
                    : null);

          if (resolvedEmail != null && resolvedEmail.isNotEmpty) {
            final firstName = resolvedEmail.split('@').first;
            await registerSuperUser(
              email: resolvedEmail,
              firstName: firstName,
              lastName: 'SuperUser',
            );
            PlatformUtils.debugLog(
              HomeCubit,
              'Privileged role synchronized in local database.',
            );
          }
        }
      }

      if (isClosed) return;
      final resolvedSyncBloc =
          syncBloc ?? (sl.isRegistered<SyncBloc>() ? sl<SyncBloc>() : null);
      resolvedSyncBloc?.add(const TriggerFullSyncEvent());
    } catch (e) {
      PlatformUtils.debugLog(
        HomeCubit,
        'Background post-login initialization error: $e',
      );
    }
  }

  /// Resolves platform, build mode, public IP address, and IP geolocation metadata
  /// on HomeScreen in the background (previously executed on LoginScreenCubit).
  Future<void> _fetchDeviceInfoAndIp() async {
    final service = deviceInfoService;
    if (service == null || isClosed) return;

    try {
      final cached = service.cachedDeviceInfo;
      if (cached != null) {
        _platform = cached['platform'] as String?;
        _buildMode = cached['buildMode'] as String?;
        _ipAddress = cached['ipAddress'] as String?;
        _ipInfo = cached['ipInfo'];
        await CurrencyFormatter.syncDefaultCurrencyFromIpInfo(_ipInfo);
        return;
      }

      final localResults = await Future.wait([
        service.getPlatform(),
        service.getBuildMode(),
      ]);
      if (isClosed) return;
      _platform = localResults[0];
      _buildMode = localResults[1];

      final bool isConnected = networkInfo != null
          ? await networkInfo!.isConnected
          : true;
      if (!isConnected || isClosed) return;

      final deviceInfo = await service.getDeviceInfo();
      if (isClosed) return;
      _platform = deviceInfo['platform'] as String?;
      _buildMode = deviceInfo['buildMode'] as String?;
      _ipAddress = deviceInfo['ipAddress'] as String?;
      _ipInfo = deviceInfo['ipInfo'];

      await CurrencyFormatter.syncDefaultCurrencyFromIpInfo(_ipInfo);
      if (isClosed) return;

      PlatformUtils.debugLog(
        HomeCubit,
        'Device info resolved on HomeScreen - Platform: $_platform, Build Mode: $_buildMode',
      );
    } catch (e) {
      PlatformUtils.debugLog(
        HomeCubit,
        'Failed to resolve device/IP info on HomeScreen: $e',
      );
    }
  }
}
