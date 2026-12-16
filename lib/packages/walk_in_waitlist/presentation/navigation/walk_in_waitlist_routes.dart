import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/walk_in_waitlist_cubit.dart';
import '../pages/walk_in_waitlist/walk_in_waitlist_page.dart';

class WalkInWaitlistRoutes {
  static List<RouteBase> get routes => [
    GoRoute(
      path: AppRoutePath.walkInWaitlistScreenRoute,
      name: AppRouteName.walkInWaitlist,
      builder: (context, state) => BlocProvider<WalkInWaitlistCubit>(
        create: (_) => sl<WalkInWaitlistCubit>()..startWatching(),
        child: const WalkInWaitlistPage(showAppBar: true),
      ),
    ),
  ];
}
