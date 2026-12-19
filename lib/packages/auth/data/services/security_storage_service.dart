import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'pbkdf2_core.dart';
import 'pbkdf2_platform_helper.dart';

/// Service for storing and verifying credentials with PBKDF2-HMAC-SHA256
/// password hashing and platform-level [FlutterSecureStorage].
class SecurityStorageService {
  static const String _storageKeyPasswordHash = 'auth_password_hash_v2';
  static const String _storageKeyUserEmail = 'auth_user_email';
  static const String _storageKeyUserRole = 'auth_user_role';
  static const String _storageKeyResetChallenge = 'auth_password_reset_v2';

  static const int defaultPbkdf2Iterations = 100000;
  static const int _minPbkdf2Iterations = 10000;
  static const int _saltLengthBytes = 16;
  static const int _derivedKeyLengthBytes = 32;
  static const int _maxResetVerifyAttempts = 5;

  static const AndroidOptions _defaultAndroidOptions = AndroidOptions(
    resetOnError: false,
  );
  static const IOSOptions _defaultIosOptions = IOSOptions(
    accessibility: KeychainAccessibility.unlocked_this_device,
  );
  static const MacOsOptions _defaultMacOsOptions = MacOsOptions(
    accessibility: KeychainAccessibility.unlocked_this_device,
  );

  final FlutterSecureStorage _secureStorage;
  final int _pbkdf2Iterations;
  final DateTime Function() _nowProvider;

  SecurityStorageService({
    FlutterSecureStorage? secureStorage,
    int pbkdf2Iterations = defaultPbkdf2Iterations,
    DateTime Function()? nowProvider,
  }) : _secureStorage =
           secureStorage ??
           const FlutterSecureStorage(
             aOptions: _defaultAndroidOptions,
             iOptions: _defaultIosOptions,
             mOptions: _defaultMacOsOptions,
           ),
       _pbkdf2Iterations = pbkdf2Iterations < _minPbkdf2Iterations
           ? _minPbkdf2Iterations
           : pbkdf2Iterations,
       _nowProvider = nowProvider ?? (() => DateTime.now().toUtc());

  /// Constant-time comparison of two byte sequences to prevent timing leaks.
  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  /// Constant-time comparison of two UTF-8 strings.
  static bool constantTimeStringEquals(String a, String b) {
    return constantTimeEquals(utf8.encode(a), utf8.encode(b));
  }

  /// Computes a salted PBKDF2-HMAC-SHA256 hash of [plainPassword].
  ///
  /// Format: `pbkdf2_sha256$<iterations>$<base64Salt>$<base64DerivedKey>`.
  String hashPassword(String plainPassword) {
    final salt = _generateSalt();
    final derived = derivePbkdf2HmacSha256Sync(
      passwordBytes: utf8.encode(plainPassword),
      salt: salt,
      iterations: _pbkdf2Iterations,
      keyLength: _derivedKeyLengthBytes,
    );
    return _formatHash(salt, derived);
  }

  /// Non-blocking version of [hashPassword] that uses WebCrypto on Web and a
  /// background isolate on native platforms.
  Future<String> hashPasswordAsync(String plainPassword) async {
    final salt = _generateSalt();
    final derived = await derivePbkdf2HmacSha256Async(
      passwordBytes: utf8.encode(plainPassword),
      salt: salt,
      iterations: _pbkdf2Iterations,
      keyLength: _derivedKeyLengthBytes,
    );
    return _formatHash(salt, derived);
  }

  Uint8List _generateSalt() {
    final rng = Random.secure();
    final salt = Uint8List(_saltLengthBytes);
    for (var i = 0; i < salt.length; i++) {
      salt[i] = rng.nextInt(256);
    }
    return salt;
  }

  String _formatHash(Uint8List salt, Uint8List derived) {
    return 'pbkdf2_sha256\$$_pbkdf2Iterations\$'
        '${base64Encode(salt)}\$${base64Encode(derived)}';
  }

  ({int iterations, Uint8List salt, Uint8List expectedKey})? _parseHash(
    String storedHash,
  ) {
    final parts = storedHash.split(r'$');
    if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') {
      return null;
    }
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations < _minPbkdf2Iterations) {
      return null;
    }
    try {
      final salt = base64Decode(parts[2]);
      final expectedKey = base64Decode(parts[3]);
      if (salt.length < 8 || expectedKey.length < 16) {
        return null;
      }
      return (iterations: iterations, salt: salt, expectedKey: expectedKey);
    } catch (_) {
      return null;
    }
  }

  /// Verifies [plainPassword] against a PBKDF2-HMAC-SHA256 [storedHash].
  bool verifyPasswordHash(String plainPassword, String storedHash) {
    final parsed = _parseHash(storedHash);
    if (parsed == null) return false;
    final candidateKey = derivePbkdf2HmacSha256Sync(
      passwordBytes: utf8.encode(plainPassword),
      salt: parsed.salt,
      iterations: parsed.iterations,
      keyLength: parsed.expectedKey.length,
    );
    return constantTimeEquals(candidateKey, parsed.expectedKey);
  }

  /// Non-blocking version of [verifyPasswordHash].
  Future<bool> verifyPasswordHashAsync(
    String plainPassword,
    String storedHash,
  ) async {
    final parsed = _parseHash(storedHash);
    if (parsed == null) return false;
    final candidateKey = await derivePbkdf2HmacSha256Async(
      passwordBytes: utf8.encode(plainPassword),
      salt: parsed.salt,
      iterations: parsed.iterations,
      keyLength: parsed.expectedKey.length,
    );
    return constantTimeEquals(candidateKey, parsed.expectedKey);
  }

  /// Returns `true` if a local user email and hashed password are stored.
  Future<bool> hasCredentials() async {
    try {
      final results = await Future.wait([
        _secureStorage.read(key: _storageKeyPasswordHash),
        _secureStorage.read(key: _storageKeyUserEmail),
      ]);
      final hash = results[0];
      final email = results[1];
      return hash != null &&
          hash.isNotEmpty &&
          email != null &&
          email.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Stores [email], hashed [password], and [role] in platform secure storage.
  Future<void> saveCredentials({
    required String email,
    required String password,
    String role = 'owner',
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw ArgumentError('Email and password must not be empty');
    }
    final hashed = await hashPasswordAsync(password);
    await Future.wait([
      _secureStorage.write(key: _storageKeyUserEmail, value: normalizedEmail),
      _secureStorage.write(key: _storageKeyPasswordHash, value: hashed),
      _secureStorage.write(key: _storageKeyUserRole, value: role),
    ]);
  }

  /// Computes a salted PBKDF2 hash of [newPlainPassword] and stores it.
  Future<void> savePassword(String newPlainPassword) async {
    if (newPlainPassword.isEmpty) {
      throw ArgumentError('Password must not be empty');
    }
    final hashed = await hashPasswordAsync(newPlainPassword);
    await _secureStorage.write(key: _storageKeyPasswordHash, value: hashed);
  }

  /// Verifies [candidatePassword] against the stored PBKDF2 password hash.
  ///
  /// Fails closed (`false`) if no credentials exist or storage cannot be read.
  Future<bool> verifyPassword(String candidatePassword) async {
    if (candidatePassword.isEmpty) return false;
    try {
      final storedHash = await _secureStorage.read(
        key: _storageKeyPasswordHash,
      );
      if (storedHash == null || storedHash.isEmpty) {
        return false;
      }
      return await verifyPasswordHashAsync(candidatePassword, storedHash);
    } catch (_) {
      return false;
    }
  }

  /// Reads stored email address from secure storage, or returns `null` if unset.
  Future<String?> getStoredEmail() async {
    try {
      final email = await _secureStorage.read(key: _storageKeyUserEmail);
      if (email == null || email.trim().isEmpty) return null;
      return email.trim().toLowerCase();
    } catch (_) {
      return null;
    }
  }

  /// Reads the stored role associated with the credentialed user, or `null`.
  Future<String?> getStoredRole() async {
    try {
      final role = await _secureStorage.read(key: _storageKeyUserRole);
      if (role == null || role.trim().isEmpty) return null;
      return role.trim();
    } catch (_) {
      return null;
    }
  }

  /// Stores a hashed, expiring, single-use password reset challenge for [email].
  Future<void> savePasswordResetChallenge({
    required String email,
    required String token,
    Duration ttl = const Duration(minutes: 15),
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || token.isEmpty) {
      throw ArgumentError('Reset challenge email and token must not be empty');
    }
    final expiresAtMs = _nowProvider().add(ttl).millisecondsSinceEpoch;
    final tokenHash = await hashPasswordAsync(token);
    final payload = jsonEncode({
      'email': normalizedEmail,
      'tokenHash': tokenHash,
      'expiresAtMs': expiresAtMs,
      'attempts': 0,
    });
    await _secureStorage.write(key: _storageKeyResetChallenge, value: payload);
  }

  /// Verifies and consumes the active reset challenge for [email] and [token].
  ///
  /// Enforces email binding, TTL expiration, max failed attempts, and
  /// single-use consumption.
  Future<bool> verifyAndConsumePasswordResetChallenge({
    required String email,
    required String token,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || token.isEmpty) {
      return false;
    }

    String? raw;
    try {
      raw = await _secureStorage.read(key: _storageKeyResetChallenge);
    } catch (_) {
      return false;
    }
    if (raw == null || raw.isEmpty) {
      return false;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        await _secureStorage.delete(key: _storageKeyResetChallenge);
        return false;
      }

      final storedEmail = (decoded['email'] as String?)?.trim().toLowerCase();
      final tokenHash = decoded['tokenHash'] as String?;
      final expiresAtMs = (decoded['expiresAtMs'] as num?)?.toInt();
      final attempts = (decoded['attempts'] as num?)?.toInt() ?? 0;

      if (storedEmail == null ||
          tokenHash == null ||
          expiresAtMs == null ||
          attempts >= _maxResetVerifyAttempts) {
        await _secureStorage.delete(key: _storageKeyResetChallenge);
        return false;
      }

      final nowMs = _nowProvider().millisecondsSinceEpoch;
      if (nowMs > expiresAtMs) {
        await _secureStorage.delete(key: _storageKeyResetChallenge);
        return false;
      }

      final emailMatches = constantTimeStringEquals(
        storedEmail,
        normalizedEmail,
      );
      final tokenMatches = await verifyPasswordHashAsync(token, tokenHash);

      if (emailMatches && tokenMatches) {
        await _secureStorage.delete(key: _storageKeyResetChallenge);
        return true;
      }

      final nextAttempts = attempts + 1;
      if (nextAttempts >= _maxResetVerifyAttempts) {
        await _secureStorage.delete(key: _storageKeyResetChallenge);
      } else {
        decoded['attempts'] = nextAttempts;
        await _secureStorage.write(
          key: _storageKeyResetChallenge,
          value: jsonEncode(decoded),
        );
      }
      return false;
    } catch (_) {
      try {
        await _secureStorage.delete(key: _storageKeyResetChallenge);
      } catch (_) {}
      return false;
    }
  }

  /// Removes stored credentials and reset state from secure storage.
  Future<void> clearCredentials() async {
    await Future.wait([
      _secureStorage.delete(key: _storageKeyPasswordHash),
      _secureStorage.delete(key: _storageKeyUserEmail),
      _secureStorage.delete(key: _storageKeyUserRole),
      _secureStorage.delete(key: _storageKeyResetChallenge),
    ]);
  }
}
