import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../services/security_storage_service.dart';

abstract class AuthLocalDataSource {
  Future<void> saveLoginState(bool isLoggedIn);
  bool getLoginState();
  Future<void> saveUserRole(String role);
  String? getUserRole();

  Future<void> saveSuperUserFlag(bool isSuperUser);
  bool getSuperUserFlag();
  Future<void> clear();

  Future<bool> hasCredentials();
  Future<void> saveCredentials({
    required String email,
    required String password,
    String role = 'owner',
  });
  String hashPassword(String plainPassword);
  Future<String> hashPasswordAsync(String plainPassword);
  Future<bool> verifyPassword(String candidatePassword);
  Future<void> savePassword(String newPassword);
  Future<String?> getStoredEmail();
  Future<String?> getStoredAccountRole();
  Future<void> savePasswordResetChallenge({
    required String email,
    required String token,
  });
  Future<bool> verifyAndConsumePasswordResetChallenge({
    required String email,
    required String token,
  });
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final SecurityStorageService _securityStorageService;

  AuthLocalDataSourceImpl({SecurityStorageService? securityStorageService})
    : _securityStorageService =
          securityStorageService ?? SecurityStorageService();

  @override
  Future<bool> hasCredentials() => _securityStorageService.hasCredentials();

  @override
  Future<void> saveCredentials({
    required String email,
    required String password,
    String role = 'owner',
  }) => _securityStorageService.saveCredentials(
    email: email,
    password: password,
    role: role,
  );

  @override
  String hashPassword(String plainPassword) =>
      _securityStorageService.hashPassword(plainPassword);

  @override
  Future<String> hashPasswordAsync(String plainPassword) =>
      _securityStorageService.hashPasswordAsync(plainPassword);

  @override
  Future<bool> verifyPassword(String candidatePassword) =>
      _securityStorageService.verifyPassword(candidatePassword);

  @override
  Future<void> savePassword(String newPassword) =>
      _securityStorageService.savePassword(newPassword);

  @override
  Future<String?> getStoredEmail() => _securityStorageService.getStoredEmail();

  @override
  Future<String?> getStoredAccountRole() =>
      _securityStorageService.getStoredRole();

  @override
  Future<void> savePasswordResetChallenge({
    required String email,
    required String token,
  }) => _securityStorageService.savePasswordResetChallenge(
    email: email,
    token: token,
  );

  @override
  Future<bool> verifyAndConsumePasswordResetChallenge({
    required String email,
    required String token,
  }) => _securityStorageService.verifyAndConsumePasswordResetChallenge(
    email: email,
    token: token,
  );

  @override
  Future<void> saveLoginState(bool isLoggedIn) async {
    await shared.LocalManager.instance.setBoolValue(
      key: shared.PreferencesKeys.isLoggedIn,
      value: isLoggedIn,
    );
  }

  @override
  bool getLoginState() {
    return shared.LocalManager.instance.getBoolValue(
      key: shared.PreferencesKeys.isLoggedIn,
    );
  }

  @override
  Future<void> saveUserRole(String role) async {
    await shared.LocalManager.instance.setLocaleKeys(
      key: shared.PreferencesKeys.userRole,
      value: role,
    );
  }

  @override
  String? getUserRole() {
    return shared.LocalManager.instance.getLocaleKeys(
      key: shared.PreferencesKeys.userRole,
    );
  }

  @override
  Future<void> saveSuperUserFlag(bool isSuperUser) async {
    await shared.LocalManager.instance.setBoolValue(
      key: shared.PreferencesKeys.isSuperUser,
      value: isSuperUser,
    );
  }

  @override
  bool getSuperUserFlag() {
    return shared.LocalManager.instance.getBoolValue(
      key: shared.PreferencesKeys.isSuperUser,
    );
  }

  @override
  Future<void> clear() async {
    await shared.LocalManager.instance.setBoolValue(
      key: shared.PreferencesKeys.isLoggedIn,
      value: false,
    );
    await shared.LocalManager.instance.setLocaleKeys(
      key: shared.PreferencesKeys.userRole,
      value: '',
    );
    await shared.LocalManager.instance.setBoolValue(
      key: shared.PreferencesKeys.businessOnboardingCompleted,
      value: false,
    );
    await shared.LocalManager.instance.setBoolValue(
      key: shared.PreferencesKeys.isSuperUser,
      value: false,
    );
    await shared.LocalManager.instance.setLocaleKeys(
      key: shared.PreferencesKeys.aiPolicyConsentVersion,
      value: '',
    );
    await shared.LocalManager.instance.setLocaleKeys(
      key: shared.PreferencesKeys.aiPolicyConsentedAt,
      value: '',
    );
  }
}
