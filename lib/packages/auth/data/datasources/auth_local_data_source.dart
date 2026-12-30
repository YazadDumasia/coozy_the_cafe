import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../services/security_storage_service.dart';

abstract class AuthLocalDataSource {
  Future<void> saveLoginState(bool isLoggedIn);
  bool getLoginState();
  Future<void> saveUserRole(String role);
  String? getUserRole();

  Future<void> saveSuperUserFlag(bool isSuperUser);
  bool getSuperUserFlag();
  Future<void> saveActiveUserSession({
    int? userId,
    String? username,
    String? displayName,
  });
  int? getActiveUserId();
  String? getActiveUsername();
  String? getActiveUserDisplayName();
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
  Future<bool> verifyPasswordHash(String candidatePassword, String storedHash);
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
  Future<bool> verifyPasswordHash(
    String candidatePassword,
    String storedHash,
  ) => _securityStorageService.verifyPasswordHashAsync(
    candidatePassword,
    storedHash,
  );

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
  Future<void> saveActiveUserSession({
    int? userId,
    String? username,
    String? displayName,
  }) async {
    await shared.LocalManager.instance.setIntValue(
      key: shared.PreferencesKeys.activeUserId,
      value: userId ?? 0,
    );
    await shared.LocalManager.instance.setLocaleKeys(
      key: shared.PreferencesKeys.activeUsername,
      value: username?.trim() ?? '',
    );
    await shared.LocalManager.instance.setLocaleKeys(
      key: shared.PreferencesKeys.activeUserDisplayName,
      value: displayName?.trim() ?? '',
    );
  }

  @override
  int? getActiveUserId() {
    final value = shared.LocalManager.instance.getIntValue(
      key: shared.PreferencesKeys.activeUserId,
    );
    if (value == null || value <= 0) return null;
    return value;
  }

  @override
  String? getActiveUsername() {
    final value = shared.LocalManager.instance.getLocaleKeys(
      key: shared.PreferencesKeys.activeUsername,
    );
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  @override
  String? getActiveUserDisplayName() {
    final value = shared.LocalManager.instance.getLocaleKeys(
      key: shared.PreferencesKeys.activeUserDisplayName,
    );
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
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
    await shared.LocalManager.instance.setIntValue(
      key: shared.PreferencesKeys.activeUserId,
      value: 0,
    );
    await shared.LocalManager.instance.setLocaleKeys(
      key: shared.PreferencesKeys.activeUsername,
      value: '',
    );
    await shared.LocalManager.instance.setLocaleKeys(
      key: shared.PreferencesKeys.activeUserDisplayName,
      value: '',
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
