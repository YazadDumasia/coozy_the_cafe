import 'dart:io';

import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/auth/data/services/security_storage_service.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/rbac_management/coozy_rbac_management.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

  @override
  Future<bool> containsKey({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _store.containsKey(key);
  }

  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.clear();
  }
}

Future<
  ({
    CoozyDatabase db,
    AuthLocalDataSourceImpl authLocal,
    RbacLocalDataSourceImpl localDataSource,
    RbacRepositoryImpl repository,
  })
>
_createTestHarness({
  String activeRole = 'superuser',
  bool isSuperUser = true,
  String activeEmail = 'super@coozycafe.in',
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    shared.PreferencesKeys.isLoggedIn.name: true,
    shared.PreferencesKeys.userRole.name: activeRole,
    shared.PreferencesKeys.isSuperUser.name: isSuperUser,
  });
  await shared.LocalManager.preferencesInit();

  final secureStorage = _InMemorySecureStorage();
  final securityService = SecurityStorageService(secureStorage: secureStorage);
  final authLocal = AuthLocalDataSourceImpl(
    securityStorageService: securityService,
  );
  await authLocal.saveCredentials(
    email: activeEmail,
    password: 'TestPassword#2026!',
    role: activeRole,
  );
  await authLocal.saveUserRole(activeRole);
  await authLocal.saveSuperUserFlag(isSuperUser);

  final db = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
  await db.warmUp();

  final localDataSource = RbacLocalDataSourceImpl(
    database: db,
    authLocalDataSource: authLocal,
    securityStorageService: securityService,
  );
  final repository = RbacRepositoryImpl(localDataSource: localDataSource);

  return (
    db: db,
    authLocal: authLocal,
    localDataSource: localDataSource,
    repository: repository,
  );
}

RbacCubit _buildCubit(RbacRepository repository) {
  return RbacCubit(
    getWorkspaceUseCase: GetRbacWorkspaceUseCase(repository),
    createUserUseCase: CreateRbacUserUseCase(repository),
    updateUserProfileUseCase: UpdateRbacUserProfileUseCase(repository),
    setUserStatusUseCase: SetRbacUserStatusUseCase(repository),
    replaceUserRolesUseCase: ReplaceRbacUserRolesUseCase(repository),
    replaceUserDirectPermissionsUseCase:
        ReplaceRbacUserDirectPermissionsUseCase(repository),
    createRoleUseCase: CreateRbacRoleUseCase(repository),
    updateRoleUseCase: UpdateRbacRoleUseCase(repository),
    deleteRoleUseCase: DeleteRbacRoleUseCase(repository),
    replaceRolePermissionsUseCase: ReplaceRbacRolePermissionsUseCase(
      repository,
    ),
    createPermissionUseCase: CreateRbacPermissionUseCase(repository),
  );
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
}

Widget _wrapWithApp({required RbacCubit cubit}) {
  return MaterialApp(
    theme: ThemeData.light(useMaterial3: true),
    home: BlocProvider<RbacCubit>.value(
      value: cubit,
      child: const RbacManagementPage(),
    ),
  );
}

Future<int> _seedActorAccount(
  RbacRepositoryImpl repo, {
  required String firstName,
  required String lastName,
  required String username,
  required String email,
  required String roleName,
  String? callerRoleOverride = 'superuser',
}) async {
  final snapshot = await repo.loadWorkspace(callerRoleOverride: 'superuser');
  final role = snapshot.roles.firstWhere((r) => r.name == roleName);
  final user = await repo.createUser(
    CreateRbacUserInput(
      firstName: firstName,
      lastName: lastName,
      username: username,
      email: email,
      password: 'CoozyCafe#2026!',
      roleIds: [role.id],
    ),
    callerRoleOverride: callerRoleOverride,
  );
  return user.id;
}

/// Runs async Drift/Isolate mutations safely inside [WidgetTester]'s FakeAsync zone.
Future<void> _pumpAndRunRealAsync(
  WidgetTester tester,
  Future<void> Function() work,
) async {
  await tester.runAsync(work);
  await tester.pump(const Duration(milliseconds: 250));
}

Future<void> _waitForCubitIdle(WidgetTester tester, RbacCubit cubit) async {
  await tester.runAsync(() async {
    for (int i = 0; i < 60; i++) {
      final st = cubit.state;
      if (st is RbacLoaded && !st.isSubmitting) return;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
  });
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RBAC Drift Seeding & App Catalog Accuracy', () {
    test('seeds 30 canonical project permissions & 8 roles and purges api_keys:manage and system:admin', () async {
      final harness = await _createTestHarness();
      addTearDown(() async => harness.db.close());

      await harness.db.customStatement(
        "INSERT OR IGNORE INTO permissions (name, description, created_at) "
        "VALUES ('api_keys:manage', 'legacy', '2026-01-01T00:00:00Z'), "
        "('system:admin', 'legacy', '2026-01-01T00:00:00Z')",
      );
      final snapshot = await harness.repository.loadWorkspace();

      final permNames = snapshot.permissions.map((p) => p.name).toSet();
      expect(permNames.length, equals(30));
      expect(permNames.contains('api_keys:manage'), isFalse);
      expect(permNames.contains('system:admin'), isFalse);
      expect(
        permNames,
        containsAll(<String>[
          'users:manage',
          'staff:manage',
          'activity:read',
          'activity:delete',
          'tables:read',
          'tables:write',
          'reservations:write',
          'waitlist:write',
          'menu:read',
          'menu:write',
          'sold_out:write',
          'orders:read',
          'orders:write',
          'kitchen:read',
          'kitchen:write',
          'checkout:calculate',
          'invoices:read',
          'invoices:write',
          'customers:read',
          'customers:write',
          'reports:read',
          'expenditure:write',
          'inventory:read',
          'inventory:write',
          'settings:read',
          'settings:write',
          'notifications:read',
          'ai:use',
          'sync:read',
          'sync:write',
        ]),
      );

      final roleNames = snapshot.roles.map((r) => r.name).toSet();
      expect(
        roleNames,
        containsAll(<String>[
          'superuser',
          'admin',
          'owner',
          'manager',
          'waiter',
          'cashier',
          'chef',
          'staff',
        ]),
      );

      final superRole = snapshot.roles.firstWhere((r) => r.name == 'superuser');
      expect(superRole.permissionNames.contains('api_keys:manage'), isFalse);
      expect(superRole.permissionNames.contains('system:admin'), isFalse);
      expect(superRole.permissionNames.length, equals(30));

      final ownerRole = snapshot.roles.firstWhere((r) => r.name == 'owner');
      expect(ownerRole.permissionNames.length, equals(30));
      expect(ownerRole.permissionNames, contains('activity:delete'));

      final adminRole = snapshot.roles.firstWhere((r) => r.name == 'admin');
      expect(adminRole.permissionNames.length, equals(29));
      expect(adminRole.permissionNames.contains('activity:read'), isTrue);
      expect(adminRole.permissionNames.contains('activity:delete'), isFalse);

      final managerRole = snapshot.roles.firstWhere((r) => r.name == 'manager');
      expect(managerRole.permissionNames.length, equals(27));
      expect(managerRole.permissionNames.contains('activity:read'), isTrue);
      expect(managerRole.permissionNames.contains('ai:use'), isTrue);
      expect(managerRole.permissionNames.contains('expenditure:write'), isTrue);
      expect(managerRole.permissionNames.contains('activity:delete'), isFalse);
      expect(managerRole.permissionNames.contains('settings:write'), isFalse);
      expect(managerRole.permissionNames.contains('sync:write'), isFalse);

      final waiterRole = snapshot.roles.firstWhere((r) => r.name == 'waiter');
      expect(waiterRole.permissionNames, contains('reservations:write'));
      expect(waiterRole.permissionNames, contains('waitlist:write'));

      final chefRole = snapshot.roles.firstWhere((r) => r.name == 'chef');
      expect(chefRole.permissionNames, contains('sold_out:write'));
      expect(chefRole.permissionNames, contains('inventory:read'));
    });

    test('backfills 6 newly added project permissions onto existing built-in roles without overwriting custom removals', () async {
      final tempDir = Directory.systemTemp.createTempSync(
        'coozy_rbac_upgrade_',
      );
      addTearDown(() async {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/rbac_upgrade.sqlite');

      final db1 = CoozyDatabase.withQueryExecutor(NativeDatabase(dbFile));
      await db1.warmUp();

      final newListSql = DbConstants.backfillableNewPermissions
          .map((p) => "'$p'")
          .join(', ');
      await db1.customStatement(
        'DELETE FROM role_permissions WHERE permission_id IN '
        '(SELECT id FROM permissions WHERE name IN ($newListSql));',
      );
      await db1.customStatement(
        'DELETE FROM permissions WHERE name IN ($newListSql);',
      );
      // Simulate a custom operator edit: remove customers:write from waiter.
      await db1.customStatement(
        "DELETE FROM role_permissions "
        "WHERE role_id = (SELECT id FROM roles WHERE name = 'waiter') "
        "AND permission_id = (SELECT id FROM permissions WHERE name = 'customers:write');",
      );
      await db1.close();

      final db2 = CoozyDatabase.withQueryExecutor(NativeDatabase(dbFile));
      addTearDown(() async => db2.close());
      await db2.warmUp();

      Future<Set<String>> permsForRole(String roleName) async {
        final rows = await db2
            .customSelect(
              '''
          SELECT p.name AS perm_name
          FROM role_permissions rp
          INNER JOIN roles r ON r.id = rp.role_id
          INNER JOIN permissions p ON p.id = rp.permission_id
          WHERE r.name = ?
          ''',
              variables: [Variable<String>(roleName)],
            )
            .get();
        return rows.map((r) => r.read<String>('perm_name')).toSet();
      }

      final superPerms = await permsForRole('superuser');
      final ownerPerms = await permsForRole('owner');
      final adminPerms = await permsForRole('admin');
      final managerPerms = await permsForRole('manager');
      final waiterPerms = await permsForRole('waiter');
      final chefPerms = await permsForRole('chef');

      expect(superPerms.length, equals(30));
      expect(ownerPerms.length, equals(30));
      expect(ownerPerms, containsAll(DbConstants.backfillableNewPermissions));

      expect(adminPerms.length, equals(29));
      expect(adminPerms, contains('activity:read'));
      expect(adminPerms, contains('ai:use'));
      expect(adminPerms.contains('activity:delete'), isFalse);

      expect(managerPerms.length, equals(27));
      expect(managerPerms, contains('activity:read'));
      expect(managerPerms, contains('expenditure:write'));
      expect(managerPerms.contains('activity:delete'), isFalse);

      expect(waiterPerms, contains('reservations:write'));
      expect(waiterPerms.contains('customers:write'), isFalse);
      expect(chefPerms, contains('sold_out:write'));
    });

    test('ActivityActorResolver honors direct activity:read and activity:delete grants', () async {
      final harness = await _createTestHarness();
      addTearDown(() async => harness.db.close());
      final snapshot = await harness.repository.loadWorkspace();
      final waiterRole = snapshot.roles.firstWhere((r) => r.name == 'waiter');
      final activityRead = snapshot.permissions.firstWhere(
        (p) => p.name == DbConstants.permActivityRead,
      );
      final activityDelete = snapshot.permissions.firstWhere(
        (p) => p.name == DbConstants.permActivityDelete,
      );

      final waiterReadOnly = await harness.repository.createUser(
        CreateRbacUserInput(
          firstName: 'Dev',
          lastName: 'Rao',
          username: 'dev_read',
          email: 'dev@coozycafe.in',
          password: 'WaiterPass#2026!',
          roleIds: [waiterRole.id],
          directPermissionIds: [activityRead.id],
        ),
        callerRoleOverride: 'owner',
      );
      await harness.authLocal.saveLoginState(true);
      await harness.authLocal.saveUserRole('waiter');
      await harness.authLocal.saveActiveUserSession(
        userId: waiterReadOnly.id,
        username: waiterReadOnly.username,
        displayName: waiterReadOnly.fullName,
      );
      final resolver = ActivityActorResolver(
        database: harness.db,
        authLocalDataSource: harness.authLocal,
      );
      final readCtx = await resolver.resolveActiveActor();
      expect(readCtx.canViewActivity, isTrue);
      expect(readCtx.canDeleteLogs, isFalse);

      final waiterWithDelete = await harness.repository.createUser(
        CreateRbacUserInput(
          firstName: 'Zoya',
          lastName: 'Khan',
          username: 'zoya_audit',
          email: 'zoya@coozycafe.in',
          password: 'WaiterPass#2026!',
          roleIds: [waiterRole.id],
          directPermissionIds: [activityRead.id, activityDelete.id],
        ),
        callerRoleOverride: 'owner',
      );
      await harness.authLocal.saveActiveUserSession(
        userId: waiterWithDelete.id,
        username: waiterWithDelete.username,
        displayName: waiterWithDelete.fullName,
      );
      final deleteCtx = await resolver.resolveActiveActor();
      expect(deleteCtx.canViewActivity, isTrue);
      expect(deleteCtx.canDeleteLogs, isTrue);
    });
  });

  group('Autonomous Account Creation, Scope Ceilings & Provenance', () {
    test('Superuser, Owner, and Manager can immediately create active users and edit permissions without approval', () async {
      final harness = await _createTestHarness();
      addTearDown(() async => harness.db.close());
      final initial = await harness.repository.loadWorkspace();
      final roleByName = {for (final r in initial.roles) r.name: r};
      final permByName = {for (final p in initial.permissions) p.name: p};

      // 1. Superuser immediately creates an active Owner (no pending queue).
      final owner = await harness.repository.createUser(
        CreateRbacUserInput(
          firstName: 'Aarav',
          lastName: 'Mehta',
          username: 'aarav_owner',
          email: 'aarav@coozycafe.in',
          password: 'StrongPassword#2026',
          roleIds: [roleByName['owner']!.id],
        ),
        callerRoleOverride: 'superuser',
      );
      expect(owner.isActive, isTrue);
      expect(owner.roles, equals(['owner']));
      expect(owner.effectivePermissions.length, equals(30));

      // 2. Owner immediately creates an active Manager.
      final manager = await harness.repository.createUser(
        CreateRbacUserInput(
          firstName: 'Priya',
          lastName: 'Nair',
          username: 'priya_mgr',
          email: 'priya@coozycafe.in',
          password: 'ManagerPass#2026',
          roleIds: [roleByName['manager']!.id],
        ),
        callerRoleOverride: 'owner',
      );
      expect(manager.isActive, isTrue);
      expect(manager.roles, equals(['manager']));
      expect(manager.effectivePermissions.length, equals(27));

      // 3. Manager immediately creates an active floor Waiter+Chef + direct reports:read grant.
      final waiter = await harness.repository.createUser(
        CreateRbacUserInput(
          firstName: 'Rohan',
          lastName: 'Kapoor',
          username: 'rohan_waiter',
          email: 'rohan@coozycafe.in',
          password: 'WaiterPass#2026!',
          roleIds: [roleByName['waiter']!.id, roleByName['chef']!.id],
          directPermissionIds: [permByName['reports:read']!.id],
        ),
        callerRoleOverride: 'manager',
      );
      expect(waiter.isActive, isTrue);
      expect(waiter.roles, containsAll(['waiter', 'chef']));
      expect(waiter.effectivePermissions, contains('orders:write'));
      expect(waiter.effectivePermissions, contains('kitchen:write'));
      expect(waiter.effectivePermissions, contains('reports:read'));
      expect(waiter.directOnlyCount, equals(1));
      expect(waiter.inheritedFromRoles['orders:write'], equals(['waiter']));

      // Manager cannot assign Owner role or grant sync:write (above Manager scope ceiling).
      expect(
        () => harness.repository.createUser(
          CreateRbacUserInput(
            firstName: 'Blocked',
            lastName: 'Admin',
            username: 'blocked_admin',
            email: 'blocked@coozycafe.in',
            password: 'BlockedPass#2026!',
            roleIds: [roleByName['owner']!.id],
          ),
          callerRoleOverride: 'manager',
        ),
        throwsA(
          isA<RbacOperationException>().having(
            (e) => e.code,
            'code',
            'SCOPE_CEILING_EXCEEDED',
          ),
        ),
      );

      expect(
        () => harness.repository.replaceUserDirectPermissions(
          userId: waiter.id,
          permissionIds: [permByName['sync:write']!.id],
          callerRoleOverride: 'manager',
        ),
        throwsA(
          isA<RbacOperationException>().having(
            (e) => e.code,
            'code',
            'SCOPE_CEILING_EXCEEDED',
          ),
        ),
      );

      // Waiter cannot manage users or create accounts.
      expect(
        () => harness.repository.createUser(
          CreateRbacUserInput(
            firstName: 'Blocked',
            lastName: 'Staff',
            username: 'blocked_staff',
            email: 'blocked_staff@coozycafe.in',
            password: 'WaiterPass#2026!',
            roleIds: [roleByName['staff']!.id],
          ),
          callerRoleOverride: 'waiter',
        ),
        throwsA(isA<RbacOperationException>()),
      );
    });

    test('enforces last-active-manager quorum, min-1-role guard, duplicate email/username rejection, and Superuser role CRUD', () async {
      final harness = await _createTestHarness();
      addTearDown(() async => harness.db.close());

      final soloOwnerId = await _seedActorAccount(
        harness.repository,
        firstName: 'Solo',
        lastName: 'Owner',
        username: 'solo_owner',
        email: 'solo@coozycafe.in',
        roleName: 'owner',
      );

      await expectLater(
        () => harness.repository.setUserStatus(
          userId: soloOwnerId,
          isActive: false,
          callerRoleOverride: 'superuser',
        ),
        throwsA(
          isA<RbacOperationException>().having(
            (e) => e.code,
            'code',
            'LAST_MANAGER_LOCKOUT',
          ),
        ),
      );

      await expectLater(
        () => harness.repository.replaceUserRoles(
          userId: soloOwnerId,
          roleIds: const <int>[],
          callerRoleOverride: 'superuser',
        ),
        throwsA(
          isA<RbacOperationException>().having(
            (e) => e.code,
            'code',
            'VALIDATION_FAILED',
          ),
        ),
      );

      final snapshot = await harness.repository.loadWorkspace();
      final ownerRole = snapshot.roles.firstWhere((r) => r.name == 'owner');
      await expectLater(
        () => harness.repository.createUser(
          CreateRbacUserInput(
            firstName: 'Dup',
            lastName: 'Email',
            username: 'dup_user',
            email: 'solo@coozycafe.in',
            password: 'StrongPassword#2026',
            roleIds: [ownerRole.id],
          ),
          callerRoleOverride: 'superuser',
        ),
        throwsA(
          isA<RbacOperationException>().having(
            (e) => e.code,
            'code',
            'DUPLICATE_EMAIL',
          ),
        ),
      );

      await expectLater(
        () => harness.repository.createUser(
          CreateRbacUserInput(
            firstName: 'Dup',
            lastName: 'User',
            username: 'solo_owner',
            email: 'other@coozycafe.in',
            password: 'StrongPassword#2026',
            roleIds: [ownerRole.id],
          ),
          callerRoleOverride: 'superuser',
        ),
        throwsA(
          isA<RbacOperationException>().having(
            (e) => e.code,
            'code',
            'DUPLICATE_USERNAME',
          ),
        ),
      );

      final custom = await harness.repository.createRole(
        name: 'shift_lead',
        description: 'Opening and closing shift floor coordinator',
        callerRoleOverride: 'superuser',
      );
      expect(custom.isSystem, isFalse);

      final updatedCustom = await harness.repository.updateRole(
        roleId: custom.id,
        description: 'Handles opening checklists and table floor flow',
        callerRoleOverride: 'superuser',
      );
      expect(
        updatedCustom.description,
        equals('Handles opening checklists and table floor flow'),
      );

      final tablesWriteId = snapshot.permissions
          .firstWhere((p) => p.name == 'tables:write')
          .id;
      final withPerm = await harness.repository.replaceRolePermissions(
        roleId: custom.id,
        permissionIds: [tablesWriteId],
        callerRoleOverride: 'superuser',
      );
      expect(withPerm.permissionNames, equals(['tables:write']));

      final customPerm = await harness.repository.createPermission(
        name: 'coupons:write',
        description: 'Issue and redeem cafe promo coupons at checkout.',
        callerRoleOverride: 'superuser',
      );
      expect(customPerm.name, equals('coupons:write'));

      await expectLater(
        () => harness.repository.createPermission(
          name: 'api_keys:manage',
          callerRoleOverride: 'superuser',
        ),
        throwsA(
          isA<RbacOperationException>().having(
            (e) => e.code,
            'code',
            'VALIDATION_FAILED',
          ),
        ),
      );

      await harness.repository.deleteRole(
        roleId: custom.id,
        callerRoleOverride: 'superuser',
      );
      final afterDelete = await harness.repository.loadWorkspace();
      expect(afterDelete.roles.any((r) => r.id == custom.id), isFalse);
    });
  });

  group('Responsive UI, Switches, Empty States & Particle Outcomes', () {
    testWidgets(
      'Desktop (1366x800) & narrow Tablet (550x800) render 30 app permissions, green/red Coozy switches, and role templates with zero overflow',
      (tester) async {
        _setViewport(tester, const Size(1366, 800));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          AuthLocalDataSourceImpl authLocal,
          RbacLocalDataSourceImpl localDataSource,
          RbacRepositoryImpl repository,
        })
        harness;
        late RbacCubit cubit;

        await _pumpAndRunRealAsync(tester, () async {
          harness = await _createTestHarness();
          await _seedActorAccount(
            harness.repository,
            firstName: 'Neha',
            lastName: 'Sharma',
            username: 'neha_waiter',
            email: 'neha@coozycafe.in',
            roleName: 'waiter',
          );
          cubit = _buildCubit(harness.repository);
          await cubit.loadWorkspace();
        });
        addTearDown(() async {
          await cubit.close();
          await harness.db.close();
        });

        await tester.pumpWidget(_wrapWithApp(cubit: cubit));
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('Users & Access Control'), findsOneWidget);
        expect(find.text('Neha Sharma'), findsWidgets);

        await tester.scrollUntilVisible(
          find.text('Manage Login Accounts & Access'),
          250,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .last,
        );
        expect(find.text('Manage Login Accounts & Access'), findsOneWidget);
        expect(find.text('api_keys:manage'), findsNothing);
        expect(find.text('system:admin'), findsNothing);

        expect(find.byType(RbacSwitch), findsWidgets);
        final switches = tester
            .widgetList<Switch>(find.byType(Switch))
            .toList();
        expect(switches.any((s) => s.value == true), isTrue);
        expect(switches.any((s) => s.value == false), isTrue);
        for (final sw in switches) {
          final selectedIcon = sw.thumbIcon?.resolve({WidgetState.selected});
          final unselectedIcon = sw.thumbIcon?.resolve({});
          expect(selectedIcon?.icon, equals(Icons.check));
          expect(selectedIcon?.color, equals(Colors.green));
          expect(unselectedIcon?.icon, equals(Icons.close));
          expect(unselectedIcon?.color, equals(Colors.red));
        }

        await tester.tap(find.text('Roles'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Assigned Accounts (0)'), findsOneWidget);
        expect(find.text('No staff assigned to this role'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch viewport live to narrow Tablet boundary (550x800).
        _setViewport(tester, const Size(550, 800));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Access Control'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Mobile Portrait (390x844 & 320x640) uses uncrowded push flow to dedicated Permissions screen and shows Direct empty view',
      (tester) async {
        _setViewport(tester, const Size(390, 844));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          AuthLocalDataSourceImpl authLocal,
          RbacLocalDataSourceImpl localDataSource,
          RbacRepositoryImpl repository,
        })
        harness;
        late RbacCubit cubit;

        await _pumpAndRunRealAsync(tester, () async {
          harness = await _createTestHarness();
          await _seedActorAccount(
            harness.repository,
            firstName: 'Kiran',
            lastName: 'Das',
            username: 'kiran_cashier',
            email: 'kiran@coozycafe.in',
            roleName: 'cashier',
          );
          cubit = _buildCubit(harness.repository);
          await cubit.loadWorkspace();
        });
        addTearDown(() async {
          await cubit.close();
          await harness.db.close();
        });

        await tester.pumpWidget(_wrapWithApp(cubit: cubit));
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('Users & Access'), findsOneWidget);
        expect(find.text('Kiran Das'), findsOneWidget);
        expect(find.text('Manage Login Accounts & Access'), findsNothing);

        await tester.tap(find.text('Kiran Das'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Permissions Screen'), findsOneWidget);

        await tester.tap(find.text('Permissions Screen'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Permissions · Kiran Das'), findsOneWidget);
        expect(find.text('Manage Login Accounts & Access'), findsOneWidget);
        expect(find.text('Disabled · Not Assigned'), findsWidgets);

        await tester.tap(find.text('Direct (0)'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('No direct overrides yet'), findsOneWidget);
        expect(find.text('Show All Capabilities'), findsOneWidget);

        await tester.tap(find.text('Show All Capabilities'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Manage Login Accounts & Access'), findsOneWidget);

        // Verify narrow 320px phone also renders without overflow.
        _setViewport(tester, const Size(320, 640));
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Phone Landscape (812x375) compacts chrome cleanly without layout overflow & shows user directory empty views',
      (tester) async {
        _setViewport(tester, const Size(812, 375));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          AuthLocalDataSourceImpl authLocal,
          RbacLocalDataSourceImpl localDataSource,
          RbacRepositoryImpl repository,
        })
        harness;
        late RbacCubit cubit;

        await _pumpAndRunRealAsync(tester, () async {
          harness = await _createTestHarness();
          cubit = _buildCubit(harness.repository);
          await cubit.loadWorkspace();
        });
        addTearDown(() async {
          await cubit.close();
          await harness.db.close();
        });

        await tester.pumpWidget(_wrapWithApp(cubit: cubit));
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('No staff accounts yet'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _pumpAndRunRealAsync(tester, () async {
          await _seedActorAccount(
            harness.repository,
            firstName: 'Dev',
            lastName: 'Patel',
            username: 'dev_chef',
            email: 'dev@coozycafe.in',
            roleName: 'chef',
          );
          await cubit.loadWorkspace();
        });

        expect(find.text('Dev Patel'), findsWidgets);
        await tester.enterText(
          find.widgetWithText(TextField, 'Search users, roles, email...'),
          'zz_no_match',
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('No matching users'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Create User renders Checkout-style particle Success view on creation and Failure view on invalid password with retry preserving inputs',
      (tester) async {
        _setViewport(tester, const Size(1280, 860));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          AuthLocalDataSourceImpl authLocal,
          RbacLocalDataSourceImpl localDataSource,
          RbacRepositoryImpl repository,
        })
        harness;
        late RbacCubit cubit;

        await _pumpAndRunRealAsync(tester, () async {
          harness = await _createTestHarness();
          cubit = _buildCubit(harness.repository);
          await cubit.loadWorkspace();
        });
        addTearDown(() async {
          await cubit.close();
          await harness.db.close();
        });

        await tester.pumpWidget(_wrapWithApp(cubit: cubit));
        await tester.pump(const Duration(milliseconds: 250));

        await tester.tap(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('+ New User'),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Create Active Staff Account'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'First name *'),
          'Meera',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Last name *'),
          'Joshi',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username *'),
          'meera_pos',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Work email *'),
          'meera@coozycafe.in',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Initial password *'),
          'short',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Confirm password *'),
          'short',
        );

        await tester.tap(find.text('CREATE ACTIVE ACCOUNT'));
        await _waitForCubitIdle(tester, cubit);

        expect(find.byType(UserActionFailureView), findsOneWidget);
        expect(find.text('Password Too Short'), findsOneWidget);
        expect(find.text('VALIDATION_FAILED'), findsOneWidget);

        await tester.tap(find.text('FIX DETAILS & TRY AGAIN'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byType(UserActionFailureView), findsNothing);
        expect(find.text('Meera'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Initial password *'),
          'CoozyStrong#2026',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Confirm password *'),
          'CoozyStrong#2026',
        );
        await tester.tap(find.text('CREATE ACTIVE ACCOUNT'));
        await _waitForCubitIdle(tester, cubit);

        expect(find.byType(UserCreatedSuccessView), findsOneWidget);
        expect(
          find.text('Active Immediately · No Approval Required'),
          findsOneWidget,
        );
        expect(find.text('REVIEW USER PERMISSIONS'), findsOneWidget);
        expect(find.text('DONE · BACK TO USERS'), findsOneWidget);

        await tester.tap(find.text('REVIEW USER PERMISSIONS'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Meera Joshi'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Mobile Portrait (390x844) completes 3-step user creation flow (Identity -> Roles -> Permissions) cleanly',
      (tester) async {
        _setViewport(tester, const Size(390, 844));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          AuthLocalDataSourceImpl authLocal,
          RbacLocalDataSourceImpl localDataSource,
          RbacRepositoryImpl repository,
        })
        harness;
        late RbacCubit cubit;

        await _pumpAndRunRealAsync(tester, () async {
          harness = await _createTestHarness();
          cubit = _buildCubit(harness.repository);
          await cubit.loadWorkspace();
        });
        addTearDown(() async {
          await cubit.close();
          await harness.db.close();
        });

        await tester.pumpWidget(_wrapWithApp(cubit: cubit));
        await tester.pump(const Duration(milliseconds: 250));

        await tester.tap(find.byIcon(Icons.person_add_alt_1_rounded).first);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('New User · Identity'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'First name *'),
          'Sana',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Last name *'),
          'Verma',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username *'),
          'sana_barista',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Work email *'),
          'sana@coozycafe.in',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Initial password *'),
          'CoozyBarista#2026',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Confirm password *'),
          'CoozyBarista#2026',
        );

        await tester.tap(find.text('Next: Assign Roles'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('New User · Roles'), findsOneWidget);

        await tester.tap(find.textContaining('Review Permissions'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('New User · Permissions'), findsOneWidget);
        expect(find.text('Users & Staff'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('View Menu, Combos & Recipes'),
          250,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .last,
        );
        expect(find.text('View Menu, Combos & Recipes'), findsOneWidget);

        await tester.tap(find.text('CREATE ACTIVE ACCOUNT'));
        await _waitForCubitIdle(tester, cubit);
        expect(find.byType(UserCreatedSuccessView), findsOneWidget);

        await tester.tap(find.text('REVIEW USER PERMISSIONS'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Permissions · Sana Verma'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Manager UI renders scope-ceiling locks for sync:write/settings:write and allows instant Waiter role jump',
      (tester) async {
        _setViewport(tester, const Size(1280, 820));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          AuthLocalDataSourceImpl authLocal,
          RbacLocalDataSourceImpl localDataSource,
          RbacRepositoryImpl repository,
        })
        harness;
        late RbacCubit cubit;

        await _pumpAndRunRealAsync(tester, () async {
          harness = await _createTestHarness(
            activeRole: 'manager',
            isSuperUser: false,
            activeEmail: 'mgr@coozycafe.in',
          );
          await _seedActorAccount(
            harness.repository,
            firstName: 'Ananya',
            lastName: 'Rao',
            username: 'ananya_waiter',
            email: 'ananya@coozycafe.in',
            roleName: 'waiter',
            callerRoleOverride: 'superuser',
          );
          cubit = _buildCubit(harness.repository);
          await cubit.loadWorkspace();
        });
        addTearDown(() async {
          await cubit.close();
          await harness.db.close();
        });

        await tester.pumpWidget(_wrapWithApp(cubit: cubit));
        await tester.pump(const Duration(milliseconds: 250));

        await tester.scrollUntilVisible(
          find.text('Disabled · Above Your Scope'),
          250,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .last,
        );
        expect(find.text('Disabled · Above Your Scope'), findsWidgets);

        // Jump via Role Templates -> waiter role -> click Ananya Rao chip back to Users.
        await tester.tap(find.text('Roles'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.scrollUntilVisible(
          find.text('waiter'),
          200,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.tap(find.text('waiter').first);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Assigned Accounts (1)'), findsOneWidget);
        expect(find.text('Ananya Rao (@ananya_waiter)'), findsOneWidget);

        await tester.tap(find.text('Ananya Rao (@ananya_waiter)'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Users & Access Control'), findsOneWidget);
        expect(find.text('Ananya Rao'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Interactive direct permission toggle, Clear Direct chip, Quorum Failure View, Custom Role dialog inline error, and 320x568 Role Summary all respond cleanly with zero overflow',
      (tester) async {
        _setViewport(tester, const Size(1024, 768));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          AuthLocalDataSourceImpl authLocal,
          RbacLocalDataSourceImpl localDataSource,
          RbacRepositoryImpl repository,
        })
        harness;
        late RbacCubit cubit;

        await _pumpAndRunRealAsync(tester, () async {
          harness = await _createTestHarness();
          await _seedActorAccount(
            harness.repository,
            firstName: 'Kabir',
            lastName: 'Sen',
            username: 'kabir_lead',
            email: 'kabir@coozycafe.in',
            roleName: 'cashier',
          );
          cubit = _buildCubit(harness.repository);
          await cubit.loadWorkspace();
        });
        addTearDown(() async {
          await cubit.close();
          await harness.db.close();
        });

        await tester.pumpWidget(_wrapWithApp(cubit: cubit));
        await tester.pump(const Duration(milliseconds: 250));

        // 1. Toggle a disabled permission directly ON -> updates provenance badge + Clear Direct appears.
        final verticalScroll = find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .last;
        await tester.scrollUntilVisible(
          find.text('View Sales Reports & Profit Analytics'),
          250,
          scrollable: verticalScroll,
        );
        await tester.tap(find.text('View Sales Reports & Profit Analytics'));
        await _waitForCubitIdle(tester, cubit);
        expect(find.text('Enabled · Direct Grant'), findsWidgets);

        await tester.scrollUntilVisible(
          find.text('Clear Direct'),
          -250,
          scrollable: verticalScroll,
        );
        await tester.tap(find.text('Clear Direct'));
        await _waitForCubitIdle(tester, cubit);
        expect(find.text('Clear Direct'), findsNothing);
        // Allow Flushbar auto-dismiss timer to settle cleanly before pushing modal dialog.
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(milliseconds: 300));

        // 2. Custom Role Dialog inline validation/error response (e.g. reserved system role).
        await tester.tap(find.text('Roles'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('New Role'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Role Key (snake_case)'),
          'waiter',
        );
        await tester.tap(find.text('Create Role'));
        await _waitForCubitIdle(tester, cubit);
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining('cannot reuse a built-in role name'),
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Cancel'));
        await tester.pump(const Duration(milliseconds: 200));

        // 3. Test ultra-narrow 320x568 Role Summary & Mobile User Flow -> zero overflow.
        _setViewport(tester, const Size(320, 568));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.text('superuser').first);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Custom Scope'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Orientation rotation (Portrait 390x844 <-> Landscape 844x390) preserves User Create inputs and keeps History tab synced with zero overflow',
      (tester) async {
        _setViewport(tester, const Size(390, 844));
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        late ({
          CoozyDatabase db,
          AuthLocalDataSourceImpl authLocal,
          RbacLocalDataSourceImpl localDataSource,
          RbacRepositoryImpl repository,
        })
        harness;
        late RbacCubit cubit;

        await _pumpAndRunRealAsync(tester, () async {
          harness = await _createTestHarness();
          await _seedActorAccount(
            harness.repository,
            firstName: 'Tara',
            lastName: 'Gill',
            username: 'tara_cashier',
            email: 'tara@coozycafe.in',
            roleName: 'cashier',
          );
          cubit = _buildCubit(harness.repository);
          await cubit.loadWorkspace();
        });
        addTearDown(() async {
          await cubit.close();
          await harness.db.close();
        });

        await tester.pumpWidget(_wrapWithApp(cubit: cubit));
        await tester.pump(const Duration(milliseconds: 250));

        // 1. Open History in Phone Portrait, rotate to Phone Landscape -> History mode stays synced.
        await tester.tap(find.text('Tara Gill'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Audit Timeline'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('History · Tara Gill'), findsOneWidget);

        _setViewport(tester, const Size(844, 390));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Access Control'), findsOneWidget);
        expect(find.byType(UserActivityHistoryView), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Toggle back to Access tab in Landscape, then open + New User and verify typed form survives rotation.
        await tester.tap(find.text('Permissions & Roles'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('New User'),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('New Active User'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'First name *'),
          'Riya',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Username *'),
          'riya_bar',
        );

        // Rotate back to Portrait -> split form switches to 3-step Mobile view preserving typed fields!
        _setViewport(tester, const Size(390, 844));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('New User · Identity'), findsOneWidget);
        expect(find.text('Riya'), findsOneWidget);
        expect(find.text('riya_bar'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
