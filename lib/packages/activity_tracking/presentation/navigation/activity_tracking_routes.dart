import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/activity_timeline_cubit.dart';
import '../pages/activity_timeline/activity_timeline_page.dart';

class ActivityTrackingRoutes {
  ActivityTrackingRoutes._();

  static final List<RouteBase> routes = [
    GoRoute(
      path: AppRoutePath.activityTimelineScreenRoute,
      name: AppRouteName.activityTimeline,
      builder: (context, state) {
        final userIdParam = int.tryParse(
          state.uri.queryParameters['userId'] ?? '',
        );
        final usernameParam = state.uri.queryParameters['username'];
        return BlocProvider<ActivityTimelineCubit>(
          create: (_) => sl<ActivityTimelineCubit>()
            ..initialize(
              initialPersonUserId: userIdParam,
              initialPersonUsername: usernameParam,
              isEmbedded: false,
            ),
          child: const ActivityTimelinePage(),
        );
      },
    ),
  ];
}
