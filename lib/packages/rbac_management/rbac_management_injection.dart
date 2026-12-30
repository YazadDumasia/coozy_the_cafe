import 'package:coozy_the_cafe/packages/auth/data/datasources/auth_local_data_source.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:get_it/get_it.dart';

import 'data/datasources/rbac_local_data_source.dart';
import 'data/repositories/rbac_repository_impl.dart';
import 'domain/repositories/rbac_repository.dart';
import 'domain/usecases/rbac_usecases.dart';
import 'presentation/bloc/rbac_cubit.dart';

void registerRbacManagementDependencies(GetIt sl) {
  if (!sl.isRegistered<RbacLocalDataSource>()) {
    sl.registerLazySingleton<RbacLocalDataSource>(
      () => RbacLocalDataSourceImpl(
        database: sl<CoozyDatabase>(),
        authLocalDataSource: sl<AuthLocalDataSource>(),
      ),
    );
  }

  if (!sl.isRegistered<RbacRepository>()) {
    sl.registerLazySingleton<RbacRepository>(
      () => RbacRepositoryImpl(localDataSource: sl<RbacLocalDataSource>()),
    );
  }

  if (!sl.isRegistered<GetRbacWorkspaceUseCase>()) {
    sl.registerLazySingleton(() => GetRbacWorkspaceUseCase(sl()));
  }
  if (!sl.isRegistered<CreateRbacUserUseCase>()) {
    sl.registerLazySingleton(() => CreateRbacUserUseCase(sl()));
  }
  if (!sl.isRegistered<UpdateRbacUserProfileUseCase>()) {
    sl.registerLazySingleton(() => UpdateRbacUserProfileUseCase(sl()));
  }
  if (!sl.isRegistered<SetRbacUserStatusUseCase>()) {
    sl.registerLazySingleton(() => SetRbacUserStatusUseCase(sl()));
  }
  if (!sl.isRegistered<ReplaceRbacUserRolesUseCase>()) {
    sl.registerLazySingleton(() => ReplaceRbacUserRolesUseCase(sl()));
  }
  if (!sl.isRegistered<ReplaceRbacUserDirectPermissionsUseCase>()) {
    sl.registerLazySingleton(
      () => ReplaceRbacUserDirectPermissionsUseCase(sl()),
    );
  }
  if (!sl.isRegistered<CreateRbacRoleUseCase>()) {
    sl.registerLazySingleton(() => CreateRbacRoleUseCase(sl()));
  }
  if (!sl.isRegistered<UpdateRbacRoleUseCase>()) {
    sl.registerLazySingleton(() => UpdateRbacRoleUseCase(sl()));
  }
  if (!sl.isRegistered<DeleteRbacRoleUseCase>()) {
    sl.registerLazySingleton(() => DeleteRbacRoleUseCase(sl()));
  }
  if (!sl.isRegistered<ReplaceRbacRolePermissionsUseCase>()) {
    sl.registerLazySingleton(() => ReplaceRbacRolePermissionsUseCase(sl()));
  }
  if (!sl.isRegistered<CreateRbacPermissionUseCase>()) {
    sl.registerLazySingleton(() => CreateRbacPermissionUseCase(sl()));
  }

  sl.registerFactory(
    () => RbacCubit(
      getWorkspaceUseCase: sl(),
      createUserUseCase: sl(),
      updateUserProfileUseCase: sl(),
      setUserStatusUseCase: sl(),
      replaceUserRolesUseCase: sl(),
      replaceUserDirectPermissionsUseCase: sl(),
      createRoleUseCase: sl(),
      updateRoleUseCase: sl(),
      deleteRoleUseCase: sl(),
      replaceRolePermissionsUseCase: sl(),
      createPermissionUseCase: sl(),
    ),
  );
}
