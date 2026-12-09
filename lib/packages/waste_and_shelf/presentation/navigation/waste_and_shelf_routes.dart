import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_routes.dart';
import '../bloc/waste_shelf_count_cubit/waste_shelf_count_cubit.dart';
import '../pages/waste_and_shelf_count/waste_and_shelf_count_actions.dart';
import '../pages/waste_and_shelf_count/waste_and_shelf_count_page.dart';

class WasteAndShelfRoutes {
  static int resolveTabIndex({String? queryTab, WasteAndShelfCountArgs? args}) {
    final tabParam = (queryTab ?? '').trim().toLowerCase();
    if (tabParam == '1' || tabParam == 'shelf' || tabParam == 'shelf-count') {
      return 1;
    }
    if (tabParam == '0' || tabParam == 'waste') {
      return 0;
    }
    final fallback = args?.initialTabIndex ?? 0;
    return fallback.clamp(0, 1);
  }

  static int? resolveInventoryId({
    String? queryItemId,
    WasteAndShelfCountArgs? args,
  }) {
    if (queryItemId != null && queryItemId.isNotEmpty) {
      return int.tryParse(queryItemId);
    }
    return args?.initialInventoryId;
  }

  static GoRoute _buildRoute({required String path, required String name}) {
    return GoRoute(
      path: path,
      name: name,
      builder: (context, state) {
        final args = state.extra is WasteAndShelfCountArgs
            ? state.extra as WasteAndShelfCountArgs
            : null;
        final initialTabIndex = resolveTabIndex(
          queryTab: state.uri.queryParameters['tab'],
          args: args,
        );
        final initialInventoryId = resolveInventoryId(
          queryItemId: state.uri.queryParameters['itemId'],
          args: args,
        );
        return BlocProvider<WasteShelfCountCubit>(
          create: (context) =>
              GetIt.instance<WasteShelfCountCubit>()
                ..loadData(initialSelectedInventoryId: initialInventoryId),
          child: WasteAndShelfCountPage(
            initialTabIndex: initialTabIndex,
            initialInventoryId: initialInventoryId,
          ),
        );
      },
    );
  }

  static List<RouteBase> get routes => [
    _buildRoute(
      path: AppRoutePath.wasteAndShelfCountScreenRoute,
      name: AppRouteName.wasteAndShelfCount,
    ),
    GoRoute(
      path: '${AppRoutePath.inventoryListScreenRoute}/waste-shelf-count',
      redirect: (context, state) => Uri(
        path: AppRoutePath.wasteAndShelfCountScreenRoute,
        queryParameters: state.uri.queryParameters.isEmpty
            ? null
            : state.uri.queryParameters,
      ).toString(),
    ),
  ];
}
