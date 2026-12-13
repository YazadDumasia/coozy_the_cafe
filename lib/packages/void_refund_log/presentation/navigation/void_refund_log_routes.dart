import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/void_refund_log_cubit.dart';
import '../pages/void_refund_log/void_refund_log_page.dart';

class VoidRefundLogRoutes {
  static List<RouteBase> get routes => [
    GoRoute(
      path: AppRoutePath.voidRefundLogScreenRoute,
      name: AppRouteName.voidRefundLog,
      builder: (context, state) => BlocProvider<VoidRefundLogCubit>(
        create: (_) => sl<VoidRefundLogCubit>()..startWatching(),
        child: const VoidRefundLogPage(),
      ),
    ),
  ];
}
