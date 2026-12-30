import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/navigation/app_routes.dart';

import '../../domain/entities/report_category.dart';
import '../bloc/reports_cubit/reports_cubit.dart';
import '../pages/report_detail/report_detail_page.dart';
import '../pages/reports_main/reports_main_page.dart';
import '../utils/report_category_catalog.dart';

class ReportsRoutes {
  static ReportCategory resolveCategoryFromState(
    BuildContext context,
    GoRouterState state,
  ) {
    final extra = state.extra;
    if (extra is ReportCategory) {
      return extra;
    }

    final rawType =
        state.pathParameters['type'] ?? state.uri.queryParameters['type'];
    final resolvedType = ReportType.fromSlug(rawType) ?? ReportType.salesTrends;
    final itemName = state.uri.queryParameters['item'];

    return ReportCategoryCatalog.resolveCategory(
      context,
      type: resolvedType,
      itemName: itemName,
    );
  }

  static List<RouteBase> get routes => [
    GoRoute(
      path: AppRoutePath.reportScreenRoute,
      name: AppRouteName.reportScreen,
      builder: (context, state) => BlocProvider<ReportsCubit>(
        create: (_) => GetIt.instance<ReportsCubit>()..loadBusinessOverview(),
        child: const ReportsMainPage(),
      ),
      routes: [
        GoRoute(
          path: AppRoutePath.reportDetailScreenRoute,
          name: '${AppRouteName.reportDetail}-query',
          builder: (context, state) {
            final category = resolveCategoryFromState(context, state);
            final initialRange = state.extra is DateTimeRange
                ? state.extra as DateTimeRange
                : null;
            return BlocProvider<ReportsCubit>(
              create: (_) => GetIt.instance<ReportsCubit>(),
              child: ReportDetailPage(
                category: category,
                initialRange: initialRange,
              ),
            );
          },
        ),
        GoRoute(
          path: '${AppRoutePath.reportDetailScreenRoute}/:type',
          name: AppRouteName.reportDetail,
          builder: (context, state) {
            final category = resolveCategoryFromState(context, state);
            final initialRange = state.extra is DateTimeRange
                ? state.extra as DateTimeRange
                : null;
            return BlocProvider<ReportsCubit>(
              create: (_) => GetIt.instance<ReportsCubit>(),
              child: ReportDetailPage(
                category: category,
                initialRange: initialRange,
              ),
            );
          },
        ),
      ],
    ),
  ];
}
