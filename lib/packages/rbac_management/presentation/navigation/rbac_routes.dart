import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/rbac_cubit.dart';
import '../pages/rbac_management_page.dart';

/// GoRouter routes exposed by the `rbac_management` package.
class RbacRoutes {
  const RbacRoutes._();

  static List<RouteBase> get routes => [
    GoRoute(
      path: AppRoutePath.rbacManagementScreenRoute,
      name: AppRouteName.rbacManagement,
      builder: (context, state) {
        final modeParam = state.uri.queryParameters['mode'];
        final initialMode = modeParam == 'roles'
            ? RbacWorkspaceMode.roles
            : RbacWorkspaceMode.users;
        return BlocProvider<RbacCubit>(
          create: (_) => sl<RbacCubit>()..loadWorkspace(),
          child: RbacManagementPage(initialMode: initialMode),
        );
      },
    ),
  ];
}
