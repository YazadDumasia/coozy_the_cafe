import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/auth/data/repositories/auth_repository_impl.dart';
import 'package:coozy_the_cafe/packages/auth/data/services/security_storage_service.dart';
import 'package:coozy_the_cafe/packages/auth/domain/entities/user_role.dart'
    as auth_role;
import 'package:coozy_the_cafe/packages/auth/domain/services/otp_challenge_verifier.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemorySecureStorage extends Fake implements FlutterSecureStorage {
  final Map<String, String> _store = <String, String>{};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _store[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

void main() {
  group('SecurityStorageService', () {
    test('fails closed when no credentials are provisioned', () async {
      final storage = _InMemorySecureStorage();
      final service = SecurityStorageService(
        secureStorage: storage,
        pbkdf2Iterations: 10000,
      );

      expect(await service.hasCredentials(), isFalse);
      expect(await service.getStoredEmail(), isNull);
      expect(await service.verifyPassword('admin123'), isFalse);
      expect(await service.verifyPassword('Admin@123456'), isFalse);
    });

    test(
      'uses random salts with PBKDF2-HMAC-SHA256 and preserves whitespace',
      () async {
        final storage = _InMemorySecureStorage();
        final service = SecurityStorageService(
          secureStorage: storage,
          pbkdf2Iterations: 10000,
        );

        final hashA = service.hashPassword('  Secret@123  ');
        final hashB = service.hashPassword('  Secret@123  ');

        expect(hashA, startsWith('pbkdf2_sha256\$10000\$'));
        expect(hashA, isNot(equals(hashB)));
        expect(service.verifyPasswordHash('  Secret@123  ', hashA), isTrue);
        // Trimming passwords silently must not match a password with leading/trailing spaces
        expect(service.verifyPasswordHash('Secret@123', hashA), isFalse);
        expect(service.verifyPasswordHash('wrong', hashA), isFalse);
      },
    );

    test('password reset challenge enforces email binding, single-use, TTL, and attempt lockout', () async {
      DateTime now = DateTime.utc(2026, 1, 1, 12, 0);
      final storage = _InMemorySecureStorage();
      final service = SecurityStorageService(
        secureStorage: storage,
        pbkdf2Iterations: 10000,
        nowProvider: () => now,
      );

      await service.savePasswordResetChallenge(
        email: 'owner@cafe.local',
        token: 'TmpPass!99',
        ttl: const Duration(minutes: 15),
      );

      // Wrong email must fail
      expect(
        await service.verifyAndConsumePasswordResetChallenge(
          email: 'other@cafe.local',
          token: 'TmpPass!99',
        ),
        isFalse,
      );

      // Succeeds once with matching email and token, then cannot be replayed
      expect(
        await service.verifyAndConsumePasswordResetChallenge(
          email: 'OWNER@cafe.local',
          token: 'TmpPass!99',
        ),
        isTrue,
      );
      expect(
        await service.verifyAndConsumePasswordResetChallenge(
          email: 'owner@cafe.local',
          token: 'TmpPass!99',
        ),
        isFalse,
      );

      // Expiry check
      await service.savePasswordResetChallenge(
        email: 'owner@cafe.local',
        token: 'TmpPass!100',
        ttl: const Duration(minutes: 15),
      );
      now = now.add(const Duration(minutes: 16));
      expect(
        await service.verifyAndConsumePasswordResetChallenge(
          email: 'owner@cafe.local',
          token: 'TmpPass!100',
        ),
        isFalse,
      );

      // Attempt lockout after 5 wrong tries
      await service.savePasswordResetChallenge(
        email: 'owner@cafe.local',
        token: 'TmpPass!101',
        ttl: const Duration(minutes: 15),
      );
      for (int i = 0; i < 5; i++) {
        expect(
          await service.verifyAndConsumePasswordResetChallenge(
            email: 'owner@cafe.local',
            token: 'wrong-$i',
          ),
          isFalse,
        );
      }
      expect(
        await service.verifyAndConsumePasswordResetChallenge(
          email: 'owner@cafe.local',
          token: 'TmpPass!101',
        ),
        isFalse,
      );
    });
  });

  group('AuthRepositoryImpl', () {
    late CoozyDatabase db;
    late _InMemorySecureStorage secureStorage;
    late AuthRepositoryImpl repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await shared.LocalManager.preferencesInit();
      db = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
      secureStorage = _InMemorySecureStorage();
      final storageService = SecurityStorageService(
        secureStorage: secureStorage,
        pbkdf2Iterations: 10000,
      );
      repository = AuthRepositoryImpl(
        localDataSource: AuthLocalDataSourceImpl(
          securityStorageService: storageService,
        ),
        userLoginsDao: db.userLoginsDao,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'rejects unprovisioned login and legacy default credentials',
      () async {
        expect(
          await repository.login(
            email: 'admin@coozy.com',
            password: 'Admin@123456',
          ),
          isNull,
        );
        expect(
          await repository.login(
            email: 'admin@coozycafe.com',
            password: 'admin123',
          ),
          isNull,
        );
      },
    );

    test('assigns owner to first account, staff to subsequent account, never infers privilege from email substring', () async {
      final firstCreated = await repository.registerAccount(
        email: 'founder@cafe.local',
        password: 'StrongPassword#1',
        firstName: 'Ada',
      );
      expect(firstCreated, isTrue);

      final ownerLogin = await repository.login(
        email: 'founder@cafe.local',
        password: 'StrongPassword#1',
      );
      expect(ownerLogin?.role, auth_role.UserRole.owner);

      // Even if a subsequent account has "admin" or "owner" in email, it receives least-privilege staff role
      final secondCreated = await repository.registerAccount(
        email: 'fake.admin@cafe.local',
        password: 'StaffPassword#2',
        firstName: 'Bob',
      );
      expect(secondCreated, isTrue);

      final staffLogin = await repository.login(
        email: 'fake.admin@cafe.local',
        password: 'StaffPassword#2',
      );
      expect(staffLogin?.role, auth_role.UserRole.staff);

      final dbUser = await db.userLoginsDao.getUserByUsernameOrEmail(
        'fake.admin@cafe.local',
      );
      expect(dbUser?.passwordHash, startsWith('pbkdf2_sha256\$'));
      expect(dbUser?.passwordHash, isNot(contains('StaffPassword#2')));
    });

    test('resetPassword requires valid reset challenge and leaves original password intact on failure', () async {
      await repository.registerAccount(
        email: 'barista@cafe.local',
        password: 'OriginalPassword#1',
      );

      await repository.sendPasswordResetEmail(
        email: 'barista@cafe.local',
        temporaryPassword: 'OneTimeReset#2',
      );

      // Original password remains valid until challenge is redeemed
      expect(
        await repository.login(
          email: 'barista@cafe.local',
          password: 'OriginalPassword#1',
        ),
        isNotNull,
      );

      // Wrong temporary password fails
      expect(
        await repository.resetPassword(
          email: 'barista@cafe.local',
          temporaryPassword: 'WrongToken',
          newPassword: 'AttackerPassword#9',
        ),
        isFalse,
      );

      // Valid temporary password succeeds once and hashes DB password
      expect(
        await repository.resetPassword(
          email: 'barista@cafe.local',
          temporaryPassword: 'OneTimeReset#2',
          newPassword: 'NewSecurePassword#3',
        ),
        isTrue,
      );
      expect(
        await repository.resetPassword(
          email: 'barista@cafe.local',
          temporaryPassword: 'OneTimeReset#2',
          newPassword: 'ReplayPassword#4',
        ),
        isFalse,
      );
      expect(
        await repository.login(
          email: 'barista@cafe.local',
          password: 'NewSecurePassword#3',
        ),
        isNotNull,
      );

      final dbUser = await db.userLoginsDao.getUserByUsernameOrEmail(
        'barista@cafe.local',
      );
      expect(dbUser?.passwordHash, startsWith('pbkdf2_sha256\$'));
      expect(dbUser?.passwordHash, isNot(contains('NewSecurePassword#3')));
    });
  });

  group('OtpChallengeVerifier', () {
    test('enforces single-use, TTL expiry, and max attempt lockout', () {
      var now = DateTime.utc(2026, 1, 1, 10, 0);
      final verifier = OtpChallengeVerifier(
        ttl: const Duration(minutes: 5),
        maxAttempts: 5,
        initialOtp: '4829',
        issuedAt: now,
      );

      expect(verifier.verify('', now: now), OtpVerificationOutcome.emptyInput);
      expect(
        verifier.verify('0000', now: now),
        OtpVerificationOutcome.invalidCode,
      );
      expect(
        verifier.verify('4829', now: now),
        OtpVerificationOutcome.verified,
      );
      // Single-use invalidates challenge
      expect(
        verifier.verify('4829', now: now),
        OtpVerificationOutcome.noActiveChallenge,
      );

      // Lockout after 5 failures
      verifier.issueNewChallenge('9137', now: now);
      for (int i = 0; i < 4; i++) {
        expect(
          verifier.verify('111$i', now: now),
          OtpVerificationOutcome.invalidCode,
        );
      }
      expect(
        verifier.verify('1114', now: now),
        OtpVerificationOutcome.tooManyAttempts,
      );
      expect(
        verifier.verify('9137', now: now),
        OtpVerificationOutcome.noActiveChallenge,
      );

      // Expiration after 5 minutes
      verifier.issueNewChallenge('2468', now: now);
      now = now.add(const Duration(minutes: 6));
      expect(verifier.verify('2468', now: now), OtpVerificationOutcome.expired);
    });
  });

  group('AppRouter.evaluateRedirect', () {
    test('blocks unauthenticated access to protected routes and allows public auth routes', () {
      expect(
        AppRouter.evaluateRedirect(
          matchedLocation: AppRoutePath.homeRoute,
          isLoggedIn: false,
        ),
        AppRoutePath.loginRoute,
      );
      expect(
        AppRouter.evaluateRedirect(
          matchedLocation: AppRoutePath.settingsScreenRoute,
          isLoggedIn: false,
        ),
        AppRoutePath.loginRoute,
      );
      expect(
        AppRouter.evaluateRedirect(
          matchedLocation: AppRoutePath.loginRoute,
          isLoggedIn: false,
        ),
        isNull,
      );
      expect(
        AppRouter.evaluateRedirect(
          matchedLocation: AppRoutePath.registrationRoute,
          isLoggedIn: false,
        ),
        isNull,
      );
      expect(
        AppRouter.evaluateRedirect(
          matchedLocation: AppRoutePath.homeRoute,
          isLoggedIn: true,
        ),
        isNull,
      );
    });
  });
}
