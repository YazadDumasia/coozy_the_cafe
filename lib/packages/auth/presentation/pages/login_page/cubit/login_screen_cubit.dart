import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../../core/coozy_core.dart';
import '../../../../coozy_auth.dart';
import '../../../../data/datasources/auth_local_data_source.dart';
import '../../../../../synchronise/coozy_synchronise.dart';

part 'login_screen_state.dart';

class LoginScreenCubit extends Cubit<LoginScreenState> {
  /// Default credentials for testing the app with full [UserRole.superUser] access.
  static const String defaultTestEmail = 'admin@coozy.com';
  static const String defaultTestPassword = 'Admin@123456';

  final LoginUseCase loginUseCase;
  final AuthDeviceInfoService deviceInfoService;
  final NetworkInfo networkInfo;
  final RegisterSuperUserUseCase registerSuperUserUseCase;
  final AuthLocalDataSource authLocalDataSource;

  LoginScreenCubit({
    required this.loginUseCase,
    required this.deviceInfoService,
    required this.networkInfo,
    required this.registerSuperUserUseCase,
    required this.authLocalDataSource,
  }) : super(LoginScreenInitialState()) {
    fetchInitialInfo();
  }

  Future<void> fetchInitialInfo() async {
    final bool isConnected = await networkInfo.isConnected;
    if (isClosed) return;
    emit(LoginScreenLoadingState());

    if (isConnected) {
      try {
        final deviceInfo = await deviceInfoService.getDeviceInfo();
        if (isClosed) return;
        _platform = deviceInfo['platform'];
        _buildMode = deviceInfo['buildMode'];
        _ipAddress = deviceInfo['ipAddress'];
        _ipInfo = deviceInfo['ipInfo'];

        PlatformUtils.debugLog(
          LoginScreenCubit,
          'Platform: $_platform, Build Mode: $_buildMode',
        );
      } catch (e) {
        PlatformUtils.debugLog(
          LoginScreenCubit,
          'Failed to fetch online device info: $e',
        );
      }
    }

    if (isClosed) return;
    emit(LoginScreenLoadedState());
  }

  String? _ipAddress;
  String? _platform;
  String? _buildMode;
  dynamic _ipInfo;

  String? get ipAddress => _ipAddress;
  String? get platform => _platform;
  String? get buildMode => _buildMode;
  dynamic get ipInfo => _ipInfo;

  //define controllers
  final BehaviorSubject<String> _userNameController =
      BehaviorSubject<String>.seeded(defaultTestEmail);
  final BehaviorSubject<String> _passwordController =
      BehaviorSubject<String>.seeded(defaultTestPassword);
  final BehaviorSubject<String> _captchaController = BehaviorSubject<String>();
  final BehaviorSubject<bool> _buttonLoading = BehaviorSubject<bool>();
  final BehaviorSubject<bool> _buttonRefreshing = BehaviorSubject<bool>();
  final BehaviorSubject<bool> _passwordObscureTextController =
      BehaviorSubject<bool>.seeded(true);

  //get data
  Stream<String> get userNameStream => _userNameController.stream;
  Stream<String> get passwordStream => _passwordController.stream;
  Stream<String> get captchaStream => _captchaController.stream;
  Stream<bool> get buttonLoadingStream => _buttonLoading.stream;
  Stream<bool> get buttonRefreshingStream => _buttonRefreshing.stream;
  Stream<bool> get passwordObscureTextStream =>
      _passwordObscureTextController.stream;

  //clear the data
  void dispose() {
    updateUserName('');
    updatePassword('');
    updateButtonLoading(false);
    updateButtonRefreshing(false);
    updatePasswordObscureText(true);
  }

  void updatePasswordObscureText(bool isObscure) {
    if (_passwordObscureTextController.isClosed) return;
    _passwordObscureTextController.sink.add(!isObscure);
  }

  //validation of UserName
  void updateUserName(String userName) {
    if (_userNameController.isClosed) return;
    const Pattern emailPattern =
        r'^(([^<>()[\]\\.,;:\s@\"]+(\.[^<>()[\]\\.,;:\s@\"]+)*)|(\".+\"))@((\[[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\])|(([a-zA-Z\-0-9]+\.)+[a-zA-Z]{2,}))$';
    final RegExp regexEmail = RegExp(emailPattern.toString());
    if (userName.isNotEmpty) {
      if (regexEmail.hasMatch(userName)) {
        _userNameController.sink.add(userName);
      } else {
        _userNameController.sink.addError('Please enter a valid email');
      }
    } else {
      _userNameController.sink.addError('Email is required.');
    }
  }

  //validation of Password
  void updatePassword(String password) {
    if (_passwordController.isClosed) return;
    if (password.isEmpty) {
      _passwordController.sink.addError('Please enter your password');
    } else if (password.length < 5) {
      _passwordController.sink.addError('Please enter more then 4 words');
    } else {
      _passwordController.sink.add(password);
    }
  }

  void updateButtonLoading(bool? isLoading) {
    if (_buttonLoading.isClosed) return;
    _buttonLoading.sink.add(isLoading ?? false);
  }

  void updateButtonRefreshing(bool? isRefreshing) {
    if (_buttonRefreshing.isClosed) return;
    _buttonRefreshing.sink.add(isRefreshing ?? false);
  }

  //check validation
  Stream<bool> get validateForm =>
      Rx.combineLatest2(userNameStream, passwordStream, (a, b) => true);

  Future<void> submitLogin({
    required String email,
    required String password,
    VoidCallback? onSuccess,
    void Function(String)? onError,
  }) async {
    updateButtonLoading(true);
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final isDefaultTestAttempt =
          normalizedEmail == defaultTestEmail &&
          password == defaultTestPassword;

      // Authenticate against stored credentials via domain use case (or provision
      // the default test superuser account when using the test credentials).
      final user = isDefaultTestAttempt
          ? await _authenticateDefaultTestSuperUser(
              email: normalizedEmail,
              password: password,
            )
          : await loginUseCase(email: email, password: password);
      if (isClosed) return;
      if (user == null) {
        updateButtonLoading(false);
        emit(LoginScreenFailureState('Invalid email or password'));
        onError?.call('Invalid email or password');
        return;
      }

      // Record environment and client details for audit logging without PII/IPs
      PlatformUtils.debugLog(
        LoginScreenCubit,
        'Post-login role: ${user.role.name}, Platform: $_platform, Build Mode: $_buildMode',
      );

      // Persist privileged account record only when authenticated user holds privileged role
      if (user.role == UserRole.superUser ||
          user.role == UserRole.owner ||
          user.role == UserRole.admin) {
        final firstName = user.email.split('@').first;
        await registerSuperUserUseCase(
          email: user.email,
          firstName: firstName,
          lastName: 'SuperUser',
        );
        PlatformUtils.debugLog(
          LoginScreenCubit,
          'Privileged role synchronized in local database.',
        );
      }

      await authLocalDataSource.saveLoginState(true);
      await authLocalDataSource.saveUserRole(user.role.name);

      // Trigger post-login full synchronization in background
      if (sl.isRegistered<SyncBloc>()) {
        sl<SyncBloc>().add(const TriggerFullSyncEvent());
      }

      if (isClosed) return;
      // Navigate directly to HomeScreen since Business Onboarding is removed
      updateButtonLoading(false);
      emit(LoginScreenSuccessState(email: user.email, role: user.role.name));
      onSuccess?.call();
    } catch (e) {
      if (isClosed) return;
      updateButtonLoading(false);
      emit(LoginScreenFailureState(e.toString()));
      onError?.call(e.toString());
    }
  }

  Future<User?> _authenticateDefaultTestSuperUser({
    required String email,
    required String password,
  }) async {
    try {
      final hasCreds = await authLocalDataSource.hasCredentials();
      final storedEmail = await authLocalDataSource.getStoredEmail();

      if (!hasCreds || storedEmail != email) {
        await authLocalDataSource.saveCredentials(
          email: email,
          password: password,
          role: UserRole.superUser.name,
        );
      }

      final user = await loginUseCase(email: email, password: password);
      if (user != null) {
        if (user.role != UserRole.superUser) {
          await authLocalDataSource.saveCredentials(
            email: email,
            password: password,
            role: UserRole.superUser.name,
          );
          return await loginUseCase(email: email, password: password);
        }
        return user;
      }
      return null;
    } catch (e) {
      // Allow testing if platform secure storage is unavailable
      // (e.g., Linux without an active keyring or Web on non-localhost HTTP).
      PlatformUtils.debugLog(
        LoginScreenCubit,
        'Secure storage unavailable; using default test session: $e',
      );
      return User(email: email, role: UserRole.superUser);
    }
  }

  @override
  void emit(LoginScreenState state) {
    if (isClosed) return;
    super.emit(state);
  }

  @override
  Future<void> close() {
    _userNameController.close();
    _passwordController.close();
    _captchaController.close();
    _buttonLoading.close();
    _buttonRefreshing.close();
    _passwordObscureTextController.close();
    return super.close();
  }
}
