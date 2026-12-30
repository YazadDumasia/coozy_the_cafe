import 'dart:convert';

import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/auth/data/repositories/auth_repository_impl.dart';
import 'package:coozy_the_cafe/packages/auth/data/services/security_storage_service.dart';
import 'package:coozy_the_cafe/packages/auth/domain/entities/user_role.dart'
    as auth_role;
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/rbac_management/coozy_rbac_management.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/synchronise/coozy_synchronise.dart';
import 'package:coozy_the_cafe/packages/synchronise/data/repositories/sync_repository_impl.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class _OnlineNetworkInfo implements core.NetworkInfo {
  @override
  Future<bool> get isConnected async => true;

  @override
  Stream<InternetStatus> get onStatusChange =>
      const Stream<InternetStatus>.empty();
}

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
  }) async => _store[key];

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
  }) async => _store.remove(key);

  @override
  Future<bool> containsKey({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _store.containsKey(key);

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _store.clear();
}

Future<
  ({
    CoozyDatabase db,
    SharedPreferences prefs,
    AuthLocalDataSourceImpl authLocal,
    SecurityStorageService securityService,
    ActivityActorResolver actorResolver,
    ActivityRepositoryImpl activityRepo,
    RbacRepositoryImpl rbacRepo,
    AuthRepositoryImpl authRepo,
  })
>
_createHarness({
  String activeRole = 'owner',
  bool isSuperUser = false,
  String activeEmail = 'owner@coozycafe.in',
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    shared.PreferencesKeys.isLoggedIn.name: true,
    shared.PreferencesKeys.userRole.name: activeRole,
    shared.PreferencesKeys.isSuperUser.name: isSuperUser,
  });
  await shared.LocalManager.preferencesInit();
  final prefs = await SharedPreferences.getInstance();

  final secureStorage = _InMemorySecureStorage();
  final securityService = SecurityStorageService(
    secureStorage: secureStorage,
    pbkdf2Iterations: 10000,
  );
  final authLocal = AuthLocalDataSourceImpl(
    securityStorageService: securityService,
  );
  await authLocal.saveCredentials(
    email: activeEmail,
    password: 'StrongPassword#2026!',
    role: activeRole,
  );
  await authLocal.saveLoginState(true);
  await authLocal.saveUserRole(activeRole);
  await authLocal.saveSuperUserFlag(isSuperUser);

  final db = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
  await db.warmUp();

  final backendService = core.BackendConnectionService(
    sharedPreferences: prefs,
    secureStorage: secureStorage,
  );
  await backendService.initialize();

  final actorResolver = ActivityActorResolver(
    database: db,
    authLocalDataSource: authLocal,
  );
  final localDataSource = ActivityLocalDataSourceImpl(
    database: db,
    activityLogsDao: db.userActivityLogsDao,
  );
  final remoteDataSource = ActivityRemoteDataSourceImpl(
    connectionService: backendService,
    httpClient: MockClient((_) async => http.Response('{}', 200)),
  );
  final activityRepo = ActivityRepositoryImpl(
    localDataSource: localDataSource,
    remoteDataSource: remoteDataSource,
    actorResolver: actorResolver,
  );

  final rbacLocal = RbacLocalDataSourceImpl(
    database: db,
    authLocalDataSource: authLocal,
    securityStorageService: securityService,
  );
  final rbacRepo = RbacRepositoryImpl(localDataSource: rbacLocal);
  final authRepo = AuthRepositoryImpl(
    localDataSource: authLocal,
    userLoginsDao: db.userLoginsDao,
  );

  await core.sl.reset();
  core.sl.registerSingleton<CoozyDatabase>(db);
  core.sl.registerSingleton<AuthLocalDataSource>(authLocal);
  core.sl.registerSingleton<ActivityRepository>(activityRepo);
  core.sl.registerSingleton<RecordUserActivityUseCase>(
    RecordUserActivityUseCase(activityRepo),
  );
  core.sl.registerSingleton<ActivityTracker>(
    ActivityTracker(recordUserActivityUseCase: core.sl()),
  );
  core.sl.registerFactory<ActivityTimelineCubit>(
    () => _buildTimelineCubit(activityRepo),
  );

  return (
    db: db,
    prefs: prefs,
    authLocal: authLocal,
    securityService: securityService,
    actorResolver: actorResolver,
    activityRepo: activityRepo,
    rbacRepo: rbacRepo,
    authRepo: authRepo,
  );
}

ActivityTimelineCubit _buildTimelineCubit(ActivityRepository repo) {
  return ActivityTimelineCubit(
    watchTickerUseCase: WatchActivityTickerUseCase(repo),
    resolveActorUseCase: ResolveActivityActorUseCase(repo),
    getSelectableUsersUseCase: GetSelectableActivityUsersUseCase(repo),
    getLogsPageUseCase: GetActivityLogsPageUseCase(repo),
    deleteActivityLogUseCase: DeleteActivityLogUseCase(repo),
    purgeActivityLogsUseCase: PurgeActivityLogsUseCase(repo),
  );
}

Future<RbacUserEntity> _seedRbacUser(
  RbacRepositoryImpl rbacRepo, {
  required String firstName,
  required String lastName,
  required String username,
  required String email,
  required String roleName,
}) async {
  final snapshot = await rbacRepo.loadWorkspace(
    callerRoleOverride: 'superuser',
  );
  final role = snapshot.roles.firstWhere((r) => r.name == roleName);
  return rbacRepo.createUser(
    CreateRbacUserInput(
      firstName: firstName,
      lastName: lastName,
      username: username,
      email: email,
      password: 'CoozyUser#2026!',
      roleIds: [role.id],
    ),
    callerRoleOverride: 'superuser',
  );
}

Future<void> _pumpAsync(
  WidgetTester tester,
  Future<void> Function() work,
) async {
  await tester.runAsync(work);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _waitTimelineIdle(
  WidgetTester tester,
  ActivityTimelineCubit cubit, {
  bool Function(ActivityTimelineLoaded state)? readyWhen,
}) async {
  for (var i = 0; i < 80; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 25));
    final s = cubit.state;
    if (s is ActivityTimelineLoaded &&
        !s.isRefreshing &&
        !s.isMutatingDelete &&
        (readyWhen == null || readyWhen(s))) {
      return;
    }
    if (s is ActivityTimelineUnauthorized || s is ActivityTimelineError) {
      return;
    }
  }
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 80; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    if (finder.evaluate().isNotEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
  }
}

Future<void> _disposeTreeAndCloseDb(
  WidgetTester tester,
  CoozyDatabase db, {
  ActivityTimelineCubit? cubit,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 20));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
  }
  if (cubit != null && !cubit.isClosed) {
    await tester.runAsync(() => cubit.close());
  }
  await tester.runAsync(() => db.close());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  tearDown(() async {
    await core.sl.reset();
  });

  group('Schema, Indexing & Security Hygiene', () {
    test(
      'creates user_activity_logs table with all 9 composite & lookup indexes',
      () async {
        final h = await _createHarness();
        addTearDown(() async => h.db.close());

        final indexRows = await h.db
            .customSelect("PRAGMA index_list('user_activity_logs')")
            .get();
        final indexNames = indexRows.map((r) => r.read<String>('name')).toSet();

        expect(
          indexNames,
          containsAll(<String>[
            'idx_user_activity_logs_created',
            'idx_user_activity_logs_tier_created',
            'idx_user_activity_logs_day_created',
            'idx_user_activity_logs_day_tier_created',
            'idx_user_activity_logs_actor_created',
            'idx_user_activity_logs_target_created',
            'idx_user_activity_logs_op_created',
            'idx_user_activity_logs_module_created',
            'idx_user_activity_logs_dirty',
          ]),
        );
      },
    );

    test('ActivityTracker redacts sensitive diff fields and ignores unchanged pairs', () {
      final diffs = ActivityTracker.buildChangedDiff([
        (field: 'firstName', before: 'Riya', after: 'Riya'),
        (field: 'email', before: 'old@cafe.in', after: 'new@cafe.in'),
        (field: 'password', before: 'Secret123', after: 'Secret456'),
        (field: 'api_key', before: 'ak_old', after: 'ak_new'),
        (field: 'authToken', before: 'tok1', after: 'tok2'),
        (field: 'pairingPin', before: '1234', after: '5678'),
      ]);

      expect(diffs.any((d) => d.field == 'firstName'), isFalse);
      expect(
        diffs.firstWhere((d) => d.field == 'email'),
        const ActivityDiffItem(
          field: 'email',
          before: 'old@cafe.in',
          after: 'new@cafe.in',
        ),
      );
      for (final key in ['password', 'api_key', 'authToken', 'pairingPin']) {
        final item = diffs.firstWhere((d) => d.field == key);
        expect(item.before, '[REDACTED]');
        expect(item.after, '[REDACTED]');
      }
    });
  });

  group('Tier Visibility, Multi-User Auth & Owner/Superuser Deletion', () {
    test('enforces Tier 1 vs Tier 2 visibility, dual-direction filters, and strict owner/superuser delete permission (excluding admin)', () async {
      final h = await _createHarness();
      addTearDown(() async => h.db.close());

      final ownerUser = await _seedRbacUser(
        h.rbacRepo,
        firstName: 'Aarav',
        lastName: 'Mehta',
        username: 'aarav_owner',
        email: 'aarav@coozycafe.in',
        roleName: 'owner',
      );
      await _seedRbacUser(
        h.rbacRepo,
        firstName: 'Vikram',
        lastName: 'Jain',
        username: 'vikram_admin',
        email: 'vikram@coozycafe.in',
        roleName: 'admin',
      );
      final managerUser = await _seedRbacUser(
        h.rbacRepo,
        firstName: 'Riya',
        lastName: 'Shah',
        username: 'riya_mgr',
        email: 'riya@coozycafe.in',
        roleName: 'manager',
      );
      final waiterUser = await _seedRbacUser(
        h.rbacRepo,
        firstName: 'Ananya',
        lastName: 'Rao',
        username: 'ananya_waiter',
        email: 'ananya@coozycafe.in',
        roleName: 'waiter',
      );

      // Authenticate via multi-user DB login as Waiter, then Manager, and verify inactive rejection.
      final waiterLoggedIn = await h.authRepo.login(
        email: 'ananya_waiter',
        password: 'CoozyUser#2026!',
      );
      expect(waiterLoggedIn?.role, auth_role.UserRole.waiter);
      expect(h.authLocal.getActiveUserId(), waiterUser.id);
      expect(h.authLocal.getActiveUsername(), 'ananya_waiter');

      // Record an action done BY Waiter.
      await h.activityRepo.recordActivity(
        const RecordActivityInput(
          operationType: ActivityOperationType.create,
          module: 'orders',
          entityType: 'order',
          entityId: '101',
          title: 'Placed order #101',
          summary: 'Table T-04 • 2 Espresso',
        ),
      );

      // Switch session to Manager and update Waiter's profile -> logs ON Waiter BY Manager.
      final mgrLoggedIn = await h.authRepo.login(
        email: 'riya_mgr',
        password: 'CoozyUser#2026!',
      );
      expect(mgrLoggedIn?.role, auth_role.UserRole.manager);
      expect(h.authLocal.getActiveUserId(), managerUser.id);

      await h.rbacRepo.updateUserProfile(
        UpdateRbacUserInput(
          userId: waiterUser.id,
          firstName: 'Ananya',
          lastName: 'Rao-Patel',
          username: waiterUser.username,
          email: waiterUser.email,
        ),
      );

      // Record a Tier 1 Owner activity + Tier 1 Admin activity.
      await h.activityRepo.recordActivity(
        RecordActivityInput(
          operationType: ActivityOperationType.update,
          module: 'settings',
          entityType: 'tax_config',
          title: 'Owner changed GST rate',
          summary: '5% -> 12%',
          actorOverride: ActivityActorContext(
            actorUserId: ownerUser.id,
            actorUserHashId: ownerUser.hashId,
            actorUsername: ownerUser.username,
            actorDisplayName: ownerUser.fullName,
            actorRoleName: 'owner',
            actorTier: 1,
            canViewActivity: true,
            includeOwnerTier: true,
            canDeleteLogs: true,
          ),
        ),
      );

      // Manager visibility check: must NOT see Owner/Admin accounts or Owner events.
      final mgrActor = (await h.activityRepo.resolveActorContext()).getOrElse(
        () => throw StateError('missing actor'),
      );
      expect(mgrActor.actorTier, 2);
      expect(mgrActor.canViewActivity, isTrue);
      expect(mgrActor.includeOwnerTier, isFalse);
      expect(mgrActor.canDeleteLogs, isFalse);

      final mgrUsers = (await h.activityRepo.getSelectableUsers(
        viewer: mgrActor,
      )).getOrElse(() => const []);
      expect(
        mgrUsers.map((u) => u.username),
        containsAll(['riya_mgr', 'ananya_waiter']),
      );
      expect(mgrUsers.any((u) => u.authorityTier <= 1), isFalse);

      final mgrAllLogs = (await h.activityRepo.getLogsPage(
        filter: const ActivityFilter(),
        limit: 50,
        offset: 0,
      )).getOrElse(() => throw StateError('failed'));
      expect(mgrAllLogs.items.any((l) => l.actorTier <= 1), isFalse);
      expect(
        mgrAllLogs.items.any((l) => l.title.contains('Placed order #101')),
        isTrue,
      );

      // Waiter dual-direction filter check: by_user vs on_user vs all.
      final waiterByUser = (await h.activityRepo.getLogsPage(
        filter: ActivityFilter(
          personUserId: waiterUser.id,
          personUsername: waiterUser.username,
          direction: ActivityHistoryDirection.byUser,
        ),
        limit: 50,
        offset: 0,
      )).getOrElse(() => throw StateError('failed'));
      expect(
        waiterByUser.items.every((l) => l.actorUsername == 'ananya_waiter'),
        isTrue,
      );
      expect(
        waiterByUser.items.any((l) => l.title.contains('Placed order #101')),
        isTrue,
      );

      final waiterOnUser = (await h.activityRepo.getLogsPage(
        filter: ActivityFilter(
          personUserId: waiterUser.id,
          personUsername: waiterUser.username,
          direction: ActivityHistoryDirection.onUser,
        ),
        limit: 50,
        offset: 0,
      )).getOrElse(() => throw StateError('failed'));
      expect(
        waiterOnUser.items.any((l) => l.title.contains('Updated user profile')),
        isTrue,
      );

      // Manager CANNOT delete logs.
      final targetLog = waiterOnUser.items.first;
      final mgrDeleteRes = await h.activityRepo.deleteLog(
        id: targetLog.id,
        hashId: targetLog.hashId,
      );
      expect(mgrDeleteRes.isLeft(), isTrue);

      // Deactivate waiter -> waiter can no longer log in.
      await h.rbacRepo.setUserStatus(userId: waiterUser.id, isActive: false);
      expect(
        await h.authRepo.login(
          email: 'ananya_waiter',
          password: 'CoozyUser#2026!',
        ),
        isNull,
      );

      // Login as Admin (Tier 1) WITH isSuperUser flag true -> Admin still CANNOT delete!
      await h.authRepo.login(
        email: 'vikram_admin',
        password: 'CoozyUser#2026!',
      );
      final adminActor = (await h.activityRepo.resolveActorContext()).getOrElse(
        () => throw StateError('missing admin'),
      );
      expect(adminActor.includeOwnerTier, isTrue);
      expect(adminActor.canDeleteLogs, isFalse);
      final adminDeleteRes = await h.activityRepo.deleteLog(
        id: targetLog.id,
        hashId: targetLog.hashId,
      );
      expect(adminDeleteRes.isLeft(), isTrue);

      // Login as Owner -> sees ALL tiers including Owner event AND CAN delete & purge.
      await h.authRepo.login(email: 'aarav_owner', password: 'CoozyUser#2026!');
      final ownerLogs = (await h.activityRepo.getLogsPage(
        filter: const ActivityFilter(),
        limit: 50,
        offset: 0,
      )).getOrElse(() => throw StateError('failed'));
      expect(
        ownerLogs.items.any((l) => l.title == 'Owner changed GST rate'),
        isTrue,
      );

      final ownerDeleteRes = await h.activityRepo.deleteLog(
        id: targetLog.id,
        hashId: targetLog.hashId,
      );
      expect(ownerDeleteRes.isRight(), isTrue);

      final purgeRes = await h.activityRepo.purgeLogs(confirmAll: true);
      expect(purgeRes.isRight(), isTrue);
      final afterPurge = (await h.activityRepo.getLogsPage(
        filter: const ActivityFilter(),
        limit: 50,
        offset: 0,
      )).getOrElse(() => throw StateError('failed'));
      expect(afterPurge.items, isEmpty);
    });

    test('DatabaseJsonExportService exports and imports user_activity_logs cleanly and SyncActivityMapper skips recursion', () async {
      final h = await _createHarness();
      final db2 = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
      addTearDown(() async {
        await h.db.close();
        await db2.close();
      });

      await h.activityRepo.recordActivity(
        const RecordActivityInput(
          operationType: ActivityOperationType.update,
          module: 'menu',
          entityType: 'menu_item',
          entityId: '9',
          title: 'Updated Cappuccino price',
          summary: '160 -> 180',
          diffItems: [
            ActivityDiffItem(field: 'price', before: '160', after: '180'),
          ],
        ),
      );

      final exported = await DatabaseJsonExportService(h.db)
          .exportAllTablesToJson();
      expect(exported['user_activity_logs'], isA<List>());
      expect((exported['user_activity_logs'] as List).length, 1);

      await db2.warmUp();
      await DatabaseJsonExportService(db2)
          .importFromJsonString(jsonEncode(exported));
      final imported = await db2.userActivityLogsDao.getLogsPaged(
        includeOwnerTier: true,
      );
      expect(imported.length, 1);
      expect(imported.first.title, 'Updated Cappuccino price');

      // Verify SyncActivityMapper skips self & void_refund_logs without crashing.
      SyncActivityMapper.handleMutation(
        entityType: SyncEntityType.userActivityLogs.key,
        operation: SyncOperationType.create,
        payload: {'title': 'should_skip'},
      );
      SyncActivityMapper.handleMutation(
        entityType: SyncEntityType.voidRefundLogs.key,
        operation: SyncOperationType.voidOperation,
        payload: {'id': 1},
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final noRecursion = await h.db.userActivityLogsDao.getLogsPaged(
        includeOwnerTier: true,
      );
      expect(noRecursion.any((r) => r.title.contains('should_skip')), isFalse);
    });
  });

  group('Responsive UI, AM/PM Format, Orientation & Delete Dialogs', () {
    testWidgets(
      'Owner UI (1366x800 Desktop -> 390x844 Mobile -> 812x375 Landscape): selects person, shows Permissions first then History on top with AM/PM times and delete confirmation dialog',
      (tester) async {
        tester.view.physicalSize = const Size(1366, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          SharedPreferences prefs,
          AuthLocalDataSourceImpl authLocal,
          SecurityStorageService securityService,
          ActivityActorResolver actorResolver,
          ActivityRepositoryImpl activityRepo,
          RbacRepositoryImpl rbacRepo,
          AuthRepositoryImpl authRepo,
        })
        h;
        late RbacUserEntity waiter;

        late CoozyDatabase dbToClose;
        var closedDb = false;
        addTearDown(() async {
          if (!closedDb) await dbToClose.close();
        });

        await _pumpAsync(tester, () async {
          h = await _createHarness();
          dbToClose = h.db;
          await _seedRbacUser(
            h.rbacRepo,
            firstName: 'Aarav',
            lastName: 'Owner',
            username: 'owner_aarav',
            email: 'owner@coozycafe.in',
            roleName: 'owner',
          );
          waiter = await _seedRbacUser(
            h.rbacRepo,
            firstName: 'Ananya',
            lastName: 'Rao',
            username: 'ananya_waiter',
            email: 'ananya@coozycafe.in',
            roleName: 'waiter',
          );
          await h.activityRepo.recordActivity(
            RecordActivityInput(
              operationType: ActivityOperationType.update,
              module: 'orders',
              entityType: 'order',
              entityId: '55',
              title: 'Edited Table T-02 Order',
              summary: 'Added Oat Latte',
              actorOverride: ActivityActorContext(
                actorUserId: waiter.id,
                actorUserHashId: waiter.hashId,
                actorUsername: waiter.username,
                actorDisplayName: waiter.fullName,
                actorRoleName: 'waiter',
                actorTier: 3,
                canViewActivity: false,
                includeOwnerTier: false,
                canDeleteLogs: false,
              ),
              diffItems: const [
                ActivityDiffItem(field: 'itemsCount', before: '2', after: '3'),
              ],
            ),
          );
        });

        final cubit = _buildTimelineCubit(h.activityRepo);
        addTearDown(() async {
          if (!cubit.isClosed) await cubit.close();
        });
        await _pumpAsync(tester, () => cubit.initialize());

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: BlocProvider<ActivityTimelineCubit>.value(
              value: cubit,
              child: const ActivityTimelinePage(),
            ),
          ),
        );
        await _waitTimelineIdle(tester, cubit);

        // Verify AM/PM timestamp rendering via 12-hour clock format.
        expect(find.textContaining(RegExp(r'\b(AM|PM|am|pm)\b')), findsWidgets);
        expect(find.text('Edited Table T-02 Order'), findsOneWidget);

        // Select Ananya Rao in Team Directory -> Permissions card renders FIRST, then History on top.
        await tester.tap(find.text('Ananya Rao').first);
        await _waitTimelineIdle(tester, cubit);
        expect(
          find.byType(ActivitySelectedPersonPermissionsCard),
          findsOneWidget,
        );
        expect(find.textContaining('Granted Permissions'), findsOneWidget);

        final permY = tester
            .getTopLeft(find.byType(ActivitySelectedPersonPermissionsCard))
            .dy;
        final historyHeaderY = tester.getTopLeft(find.text('History')).dy;
        expect(permY, lessThan(historyHeaderY));

        // Scroll timeline card into view before tapping to open detail modal.
        final timelineScrollable = find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .last;
        await tester.scrollUntilVisible(
          find.text('Edited Table T-02 Order'),
          200,
          scrollable: timelineScrollable,
        );
        await tester.tap(find.text('Edited Table T-02 Order'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Activity Details'), findsOneWidget);
        expect(find.textContaining('Before: 2'), findsOneWidget);
        expect(find.textContaining('After: 3'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pump(const Duration(milliseconds: 250));

        // Switch to Mobile Portrait (390x844) & verify zero overflow + Delete confirmation dialog.
        tester.view.physicalSize = const Size(390, 844);
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);

        final targetCard = find.ancestor(
          of: find.text('Edited Table T-02 Order'),
          matching: find.byType(ActivityEventCard),
        );
        final targetDeleteBtn = find.descendant(
          of: targetCard,
          matching: find.byIcon(Icons.delete_outline_rounded),
        );

        await tester.scrollUntilVisible(
          targetDeleteBtn,
          200,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.tap(targetDeleteBtn);
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Delete Activity Log Entry?'), findsOneWidget);

        // Cancel preserves the entry.
        await tester.tap(find.text('Cancel'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Edited Table T-02 Order'), findsOneWidget);

        // Confirm Delete Entry permanently deletes it.
        await tester.tap(targetDeleteBtn);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.widgetWithText(FilledButton, 'Delete Entry'));
        await _waitTimelineIdle(
          tester,
          cubit,
          readyWhen: (s) =>
              s.logs.every((e) => e.title != 'Edited Table T-02 Order'),
        );
        expect(find.text('Edited Table T-02 Order'), findsNothing);

        // Switch to Phone Landscape (812x375) and Tablet Portrait (768x1024): zero overflow.
        tester.view.physicalSize = const Size(812, 375);
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);

        tester.view.physicalSize = const Size(768, 1024);
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);

        await _disposeTreeAndCloseDb(tester, h.db, cubit: cubit);
        closedDb = true;
      },
    );

    testWidgets(
      'Manager view hides Owner tier and delete buttons; Waiter sees UnauthorizedPage',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          SharedPreferences prefs,
          AuthLocalDataSourceImpl authLocal,
          SecurityStorageService securityService,
          ActivityActorResolver actorResolver,
          ActivityRepositoryImpl activityRepo,
          RbacRepositoryImpl rbacRepo,
          AuthRepositoryImpl authRepo,
        })
        h;

        late CoozyDatabase mgrDbToClose;
        var mgrDbClosed = false;
        addTearDown(() async {
          if (!mgrDbClosed) await mgrDbToClose.close();
        });

        await _pumpAsync(tester, () async {
          h = await _createHarness(
            activeRole: 'manager',
            isSuperUser: false,
            activeEmail: 'riya@coozycafe.in',
          );
          mgrDbToClose = h.db;
          await _seedRbacUser(
            h.rbacRepo,
            firstName: 'Aarav',
            lastName: 'Owner',
            username: 'owner_aarav',
            email: 'owner@coozycafe.in',
            roleName: 'owner',
          );
          final mgr = await _seedRbacUser(
            h.rbacRepo,
            firstName: 'Riya',
            lastName: 'Shah',
            username: 'riya_mgr',
            email: 'riya@coozycafe.in',
            roleName: 'manager',
          );
          await h.authRepo.login(
            email: 'riya_mgr',
            password: 'CoozyUser#2026!',
          );
          await h.activityRepo.recordActivity(
            RecordActivityInput(
              operationType: ActivityOperationType.update,
              module: 'menu',
              entityType: 'menu_item',
              title: 'Owner Secret Update',
              summary: 'Hidden from Manager',
              actorOverride: const ActivityActorContext(
                actorUsername: 'owner_aarav',
                actorDisplayName: 'Aarav Owner',
                actorRoleName: 'owner',
                actorTier: 1,
                canViewActivity: true,
                includeOwnerTier: true,
                canDeleteLogs: true,
              ),
            ),
          );
          await h.activityRepo.recordActivity(
            RecordActivityInput(
              operationType: ActivityOperationType.create,
              module: 'staff',
              entityType: 'staff',
              title: 'Manager Shift Created',
              summary: 'Below owner action',
              actorOverride: ActivityActorContext(
                actorUserId: mgr.id,
                actorUserHashId: mgr.hashId,
                actorUsername: mgr.username,
                actorDisplayName: mgr.fullName,
                actorRoleName: 'manager',
                actorTier: 2,
                canViewActivity: true,
                includeOwnerTier: false,
                canDeleteLogs: false,
              ),
            ),
          );
        });
        addTearDown(() async => h.db.close());

        final mgrCubit = _buildTimelineCubit(h.activityRepo);
        addTearDown(mgrCubit.close);
        await _pumpAsync(tester, () => mgrCubit.initialize());

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: BlocProvider<ActivityTimelineCubit>.value(
              value: mgrCubit,
              child: const ActivityTimelinePage(),
            ),
          ),
        );
        await _waitTimelineIdle(tester, mgrCubit);

        expect(
          find.text(
            'Manager view: showing below-owner tier users and operations only.',
          ),
          findsOneWidget,
        );
        expect(find.text('Manager Shift Created'), findsOneWidget);
        expect(find.text('Owner Secret Update'), findsNothing);
        expect(find.text('Aarav Owner'), findsNothing);
        expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
        expect(find.text('Purge Logs'), findsNothing);

        // Today filter vs Yesterday filter works cleanly.
        await tester.tap(find.text('Yesterday').first);
        await _waitTimelineIdle(tester, mgrCubit);
        expect(find.text('Manager Shift Created'), findsNothing);
        expect(find.text('No Matching Activity'), findsOneWidget);

        await tester.tap(find.text('Today').first);
        await _waitTimelineIdle(tester, mgrCubit);
        expect(find.text('Manager Shift Created'), findsOneWidget);

        // Waiter (Tier 3) sees UnauthorizedPage cleanly.
        await _pumpAsync(tester, () async {
          await _seedRbacUser(
            h.rbacRepo,
            firstName: 'Waiter',
            lastName: 'User',
            username: 'waiter_u',
            email: 'waiter@coozycafe.in',
            roleName: 'waiter',
          );
          await h.authRepo.login(
            email: 'waiter_u',
            password: 'CoozyUser#2026!',
          );
        });

        final waiterCubit = _buildTimelineCubit(h.activityRepo);
        addTearDown(waiterCubit.close);
        await _pumpAsync(tester, () => waiterCubit.initialize());

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: BlocProvider<ActivityTimelineCubit>.value(
              value: waiterCubit,
              child: const ActivityTimelinePage(),
            ),
          ),
        );
        await _waitTimelineIdle(tester, waiterCubit);
        expect(find.byType(shared.UnauthorizedPage), findsOneWidget);
        expect(
          DateFormat(core.DateUtil.timeFormat2).format(DateTime.now()),
          isNotEmpty,
        );

        await tester.runAsync(() => waiterCubit.close());
        await _disposeTreeAndCloseDb(tester, h.db, cubit: mgrCubit);
        mgrDbClosed = true;
      },
    );

    testWidgets(
      'UserActivityHistoryView inside RBAC shows Permissions first + History on top and locks Tier 1 profiles for Managers',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          SharedPreferences prefs,
          AuthLocalDataSourceImpl authLocal,
          SecurityStorageService securityService,
          ActivityActorResolver actorResolver,
          ActivityRepositoryImpl activityRepo,
          RbacRepositoryImpl rbacRepo,
          AuthRepositoryImpl authRepo,
        })
        h;
        late RbacUserEntity ownerUser;
        late RbacUserEntity waiterUser;

        late CoozyDatabase histDbToClose;
        var histDbClosed = false;
        addTearDown(() async {
          if (!histDbClosed) await histDbToClose.close();
        });

        await _pumpAsync(tester, () async {
          h = await _createHarness();
          histDbToClose = h.db;
          ownerUser = await _seedRbacUser(
            h.rbacRepo,
            firstName: 'Aarav',
            lastName: 'Owner',
            username: 'aarav_owner',
            email: 'aarav@coozycafe.in',
            roleName: 'owner',
          );
          waiterUser = await _seedRbacUser(
            h.rbacRepo,
            firstName: 'Ananya',
            lastName: 'Rao',
            username: 'ananya_waiter',
            email: 'ananya@coozycafe.in',
            roleName: 'waiter',
          );
          await h.rbacRepo.updateUserProfile(
            UpdateRbacUserInput(
              userId: waiterUser.id,
              firstName: 'Ananya',
              lastName: 'Rao-Edited',
              username: waiterUser.username,
              email: waiterUser.email,
            ),
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: Scaffold(
              body: UserActivityHistoryView(
                personUserId: waiterUser.id,
                personUsername: waiterUser.username,
                personAuthorityTier: 3,
              ),
            ),
          ),
        );
        await _pumpUntilFound(
          tester,
          find.text('Updated user profile: Ananya Rao-Edited'),
        );

        expect(
          find.byType(ActivitySelectedPersonPermissionsCard),
          findsOneWidget,
        );
        expect(
          find.text('Updated user profile: Ananya Rao-Edited'),
          findsOneWidget,
        );

        // Unmount before switching authenticated session & seeding Manager user.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );

        // Switch session to Manager & open Owner's embedded History -> must lock Tier 1 profile cleanly.
        await _pumpAsync(tester, () async {
          final mgr = await _seedRbacUser(
            h.rbacRepo,
            firstName: 'Riya',
            lastName: 'Shah',
            username: 'riya_mgr',
            email: 'riya@coozycafe.in',
            roleName: 'manager',
          );
          expect(mgr.authorityTier, 2);
          await h.authRepo.login(
            email: 'riya_mgr',
            password: 'CoozyUser#2026!',
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: Scaffold(
              body: UserActivityHistoryView(
                key: const ValueKey('owner_locked_view'),
                personUserId: ownerUser.id,
                personUsername: ownerUser.username,
                personAuthorityTier: 1,
              ),
            ),
          ),
        );
        await _pumpUntilFound(
          tester,
          find.text('Owner-Tier History Restricted'),
        );

        expect(find.text('Owner-Tier History Restricted'), findsOneWidget);

        // Dispose widget tree so UserActivityHistoryView cancels its Drift stream before db.close().
        await _disposeTreeAndCloseDb(tester, h.db);
        histDbClosed = true;
      },
    );
  });

  group('Chunked Backend Sync (activity_tracking & synchronise)', () {
    test('ActivityRepositoryImpl pushes 45 dirty logs in 20+20+5 chunks and pulls paginated chunks with tier isolation', () async {
      final h = await _createHarness(
        activeRole: 'manager',
        isSuperUser: false,
        activeEmail: 'mgr@coozycafe.in',
      );
      addTearDown(() async => h.db.close());

      final secureStorage = _InMemorySecureStorage();
      final conn = core.BackendConnectionService(
        sharedPreferences: h.prefs,
        secureStorage: secureStorage,
      );
      await conn.initialize();
      await conn.saveSettings(
        config: const core.BackendConnectionConfig(
          baseUrl: 'https://sync.coozycafe.example',
          authMode: core.BackendAuthMode.bearerToken,
          onlineSyncEnabled: true,
        ),
        credentialSecret: 'test-jwt-token',
        updateCredential: true,
      );

      final pushBatches = <Map<String, dynamic>>[];
      final pullRequests = <Uri>[];
      final remoteOwnerHash = const Uuid().v4();
      final remoteMgrHash = const Uuid().v4();
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
      final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now().toUtc());

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/activity-logs' &&
            request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          pushBatches.add(body);
          final items = (body['items'] as List).cast<Map<String, dynamic>>();
          final hashes = items
              .map((e) => e['hash_id'].toString())
              .toList(growable: false);
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'recorded_count': hashes.length,
                'hash_ids': hashes,
                'batch_session_id': body['batch_session_id'],
                'chunk_index': body['chunk_index'],
                'total_chunks': body['total_chunks'],
              },
            }),
            201,
          );
        }
        if (request.url.path == '/api/v1/activity-logs' &&
            request.method == 'GET') {
          pullRequests.add(request.url);
          final offset =
              int.tryParse(request.url.queryParameters['offset'] ?? '0') ?? 0;
          if (offset == 0) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'items': [
                    {
                      'hash_id': remoteOwnerHash,
                      'actor_username': 'owner_secret',
                      'actor_display_name': 'Owner Secret',
                      'actor_role_name': 'owner',
                      'actor_tier': 1,
                      'operation_type': 'update',
                      'module': 'settings',
                      'entity_type': 'tax',
                      'title': 'Secret Owner Edit',
                      'summary': 'Should be filtered on client too',
                      'before_after': [],
                      'day_key': todayKey,
                      'created_at_ms': nowMs,
                      'created_at': nowIso,
                    },
                  ],
                  'has_more': true,
                  'can_delete': false,
                  'include_owner_tier': false,
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'items': [
                  {
                    'hash_id': remoteMgrHash,
                    'actor_username': 'mgr_riya',
                    'actor_display_name': 'Riya Shah',
                    'actor_role_name': 'manager',
                    'actor_tier': 2,
                    'operation_type': 'create',
                    'module': 'orders',
                    'entity_type': 'order',
                    'title': 'Pulled Chunk 2 Entry',
                    'summary': 'Synced across paginated chunk 2',
                    'before_after': [],
                    'day_key': todayKey,
                    'created_at_ms': nowMs + 1,
                    'created_at': nowIso,
                  },
                ],
                'has_more': false,
                'can_delete': false,
                'include_owner_tier': false,
              },
            }),
            200,
          );
        }
        return http.Response('{"success":true,"data":{}}', 200);
      });

      final localDs = ActivityLocalDataSourceImpl(
        database: h.db,
        activityLogsDao: h.db.userActivityLogsDao,
      );
      final remoteDs = ActivityRemoteDataSourceImpl(
        connectionService: conn,
        httpClient: mockClient,
      );
      final repo = ActivityRepositoryImpl(
        localDataSource: localDs,
        remoteDataSource: remoteDs,
        actorResolver: h.actorResolver,
      );

      for (int i = 0; i < 45; i++) {
        await repo.recordActivity(
          RecordActivityInput(
            operationType: ActivityOperationType.update,
            module: 'orders',
            entityType: 'order',
            entityId: '${100 + i}',
            title: 'Chunk Activity #$i',
            summary: 'Order update #$i',
          ),
        );
      }

      expect((await localDs.getDirtyLogs(limit: 100)).length, 45);

      final pageRes = await repo.getLogsPage(
        filter: const ActivityFilter(),
        limit: 50,
        offset: 0,
        syncFromRemote: true,
      );
      expect(pageRes.isRight(), isTrue);

      // Push verified: 45 dirty logs pushed across 3 chunks: 20, 20, 5.
      expect(pushBatches.length, 3);
      expect((pushBatches[0]['items'] as List).length, 20);
      expect((pushBatches[1]['items'] as List).length, 20);
      expect((pushBatches[2]['items'] as List).length, 5);
      expect(pushBatches[0]['chunk_index'], 1);
      expect(pushBatches[1]['chunk_index'], 2);
      expect(pushBatches[2]['chunk_index'], 3);
      expect(pushBatches[0]['total_chunks'], 3);
      expect(
        pushBatches[0]['batch_session_id'],
        pushBatches[2]['batch_session_id'],
      );
      expect(await localDs.getDirtyLogs(limit: 100), isEmpty);

      // Pull verified: 2 chunked pages fetched, Tier 2 entry saved, Tier 1 entry excluded.
      expect(pullRequests.length, 2);
      expect(pullRequests[0].queryParameters['offset'], '0');
      expect(pullRequests[1].queryParameters['offset'], '50');
      expect(
        await h.db.userActivityLogsDao.getByHashId(remoteMgrHash),
        isNotNull,
      );
      expect(
        await h.db.userActivityLogsDao.getByHashId(remoteOwnerHash),
        isNull,
      );
    });

    test('SyncRepositoryImpl flushes 45 queued activity mutations to /sync/activity-logs/batch in 20+20+5 chunks and pulls chunked deltas with tombstones', () async {
      final h = await _createHarness(
        activeRole: 'owner',
        isSuperUser: false,
        activeEmail: 'owner@coozycafe.in',
      );
      addTearDown(() async => h.db.close());

      final batchCalls = <Map<String, dynamic>>[];
      final pullCalls = <Uri>[];
      final toTombstoneHash = const Uuid().v4();
      final pulledDeltaHash1 = const Uuid().v4();
      final pulledDeltaHash2 = const Uuid().v4();
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
      final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now().toUtc());

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/v1/sync/activity-logs/batch' &&
            request.method == 'POST') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          batchCalls.add(body);
          final mutationIds = (body['mutationIds'] as List)
              .map((e) => (e as num).toInt())
              .toList();
          final records = (body['activityLogs'] as List)
              .cast<Map<String, dynamic>>();
          final hashIds = records
              .map((e) => e['hashId'].toString())
              .toList(growable: false);
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'batchSessionId': body['batchSessionId'],
                'chunkIndex': body['chunkIndex'],
                'committedCount': records.length,
                'successCount': mutationIds.length,
                'failureCount': 0,
                'processedMutationIds': mutationIds,
                'processedActivityLogHashIds': hashIds,
                'failures': const [],
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/sync/snapshot') {
          return http.Response(
            jsonEncode(<String, dynamic>{'success': true, 'data': {}}),
            200,
          );
        }
        if (request.url.path == '/api/v1/sync/pull') {
          pullCalls.add(request.url);
          final cursorId = request.url.queryParameters['cursor_id'];
          if (cursorId == null) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'items': [
                    {
                      'id': 11,
                      'entity_type': 'user_activity_logs',
                      'operation': 'UPSERT',
                      'record_hash_id': pulledDeltaHash1,
                      'payload': {
                        'hashId': pulledDeltaHash1,
                        'actorUsername': 'owner',
                        'actorDisplayName': 'Owner',
                        'actorRoleName': 'owner',
                        'actorTier': 1,
                        'operationType': 'update',
                        'module': 'menu',
                        'entityType': 'menu_item',
                        'title': 'Delta Chunk 1 Item',
                        'summary': 'Updated tax code',
                        'beforeAfter': [
                          {
                            'field': 'password_hash',
                            'before': 'old',
                            'after': 'new',
                          },
                        ],
                        'dayKey': todayKey,
                        'createdAtMs': nowMs,
                        'createdAt': nowIso,
                      },
                    },
                  ],
                  'tombstones': [
                    {
                      'entity_type': 'user_activity_logs',
                      'record_hash_id': toTombstoneHash,
                      'deleted_at': nowIso,
                    },
                  ],
                  'has_more': true,
                  'cursor': nowIso,
                  'next_cursor_id': 11,
                  'server_time': nowIso,
                },
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'items': [
                  {
                    'id': 12,
                    'entity_type': 'user_activity_logs',
                    'operation': 'UPSERT',
                    'record_hash_id': pulledDeltaHash2,
                    'payload': {
                      'hashId': pulledDeltaHash2,
                      'actorUsername': 'mgr',
                      'actorDisplayName': 'Manager',
                      'actorRoleName': 'manager',
                      'actorTier': 2,
                      'operationType': 'create',
                      'module': 'orders',
                      'entityType': 'order',
                      'title': 'Delta Chunk 2 Item',
                      'summary': 'Created takeaway order',
                      'beforeAfter': [],
                      'dayKey': todayKey,
                      'createdAtMs': nowMs + 5,
                      'createdAt': nowIso,
                    },
                  },
                ],
                'tombstones': const [],
                'has_more': false,
                'cursor': nowIso,
                'next_cursor_id': 12,
                'server_time': nowIso,
              },
            }),
            200,
          );
        }
        return http.Response('{"success":true,"data":{}}', 200);
      });

      final syncLocal = SyncLocalDataSource(h.db);
      final syncRemote = SyncRemoteDataSourceImpl(
        client: mockHttp,
        baseUrl: 'https://sync.coozycafe.example',
        getAuthToken: () => 'test-jwt',
      );
      final syncRepo = SyncRepositoryImpl(
        localDataSource: syncLocal,
        remoteDataSource: syncRemote,
        networkInfo: _OnlineNetworkInfo(),
        sharedPreferences: h.prefs,
      );
      addTearDown(syncRepo.dispose);

      // Seed 1 row that should be deleted by pulled tombstone.
      await h.db.userActivityLogsDao.insertLog(
        UserActivityLogsTableCompanion(
          hashId: drift.Value(toTombstoneHash),
          actorUsername: const drift.Value('owner'),
          actorDisplayName: const drift.Value('Owner'),
          actorRoleName: const drift.Value('owner'),
          actorTier: const drift.Value(1),
          operationType: const drift.Value('update'),
          module: const drift.Value('menu'),
          entityType: const drift.Value('menu_item'),
          title: const drift.Value('Should Be Deleted By Tombstone'),
          summary: const drift.Value('Removed remotely'),
          dayKey: drift.Value(todayKey),
          createdAtMs: drift.Value(nowMs),
          createdAt: drift.Value(nowIso),
          updatedAt: drift.Value(nowIso),
          isDirty: const drift.Value(false),
        ),
      );

      // Enqueue 45 dirty activity logs in local DB + SyncQueue.
      for (int i = 0; i < 45; i++) {
        final hashId = const Uuid().v4();
        await h.db.userActivityLogsDao.insertLog(
          UserActivityLogsTableCompanion(
            hashId: drift.Value(hashId),
            actorUsername: const drift.Value('mgr'),
            actorDisplayName: const drift.Value('Manager'),
            actorRoleName: const drift.Value('manager'),
            actorTier: const drift.Value(2),
            operationType: const drift.Value('update'),
            module: const drift.Value('orders'),
            entityType: const drift.Value('order'),
            title: drift.Value('Outbox Chunked #$i'),
            summary: drift.Value('Summary #$i'),
            dayKey: drift.Value(todayKey),
            createdAtMs: drift.Value(nowMs + i),
            createdAt: drift.Value(nowIso),
            updatedAt: drift.Value(nowIso),
            isDirty: const drift.Value(true),
          ),
        );
        await syncLocal.enqueueMutation(
          entityType: SyncEntityType.userActivityLogs.key,
          operation: 'CREATE',
          recordHashId: hashId,
          payload: {
            'hashId': hashId,
            'actorUsername': 'mgr',
            'actorDisplayName': 'Manager',
            'actorRoleName': 'manager',
            'actorTier': 2,
            'operationType': 'update',
            'module': 'orders',
            'entityType': 'order',
            'title': 'Outbox Chunked #$i',
            'summary': 'Summary #$i',
            'dayKey': todayKey,
            'createdAtMs': nowMs + i,
            'createdAt': nowIso,
          },
        );
      }

      final flushRes = await syncRepo.flushSyncQueue();
      expect(flushRes.isRight(), isTrue);
      expect(batchCalls.length, 3);
      expect((batchCalls[0]['activityLogs'] as List).length, 20);
      expect((batchCalls[1]['activityLogs'] as List).length, 20);
      expect((batchCalls[2]['activityLogs'] as List).length, 5);
      expect(batchCalls[0]['chunkIndex'], 1);
      expect(batchCalls[1]['chunkIndex'], 2);
      expect(batchCalls[2]['chunkIndex'], 3);
      expect(batchCalls[0]['totalChunks'], 3);
      expect(await syncLocal.getPendingCount(), 0);
      expect(
        await (h.db.select(
          h.db.userActivityLogsTable,
        )..where((t) => t.isDirty.equals(true))).get(),
        isEmpty,
      );

      final snapshotRes = await syncRepo.performFullSnapshotSync();
      expect(snapshotRes.isRight(), isTrue);
      expect(pullCalls.length, 2);
      expect(pullCalls[1].queryParameters['cursor_id'], '11');
      expect(
        await h.db.userActivityLogsDao.getByHashId(toTombstoneHash),
        isNull,
      );

      final row1 = await h.db.userActivityLogsDao.getByHashId(pulledDeltaHash1);
      expect(row1, isNotNull);
      expect(row1!.beforeAfterJson, contains('[REDACTED]'));
      expect(
        await h.db.userActivityLogsDao.getByHashId(pulledDeltaHash2),
        isNotNull,
      );
    });
  });
}
