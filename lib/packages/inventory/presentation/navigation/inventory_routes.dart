import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_routes.dart';
import '../bloc/inventroy_bloc/inventory_bloc.dart';
import '../pages/inventory_list/inventory_list_screen.dart';
import '../pages/add_edit_inventory/add_edit_inventory_screen.dart';
import '../pages/inventory_picker/inventory_picker_page.dart';
import '../bloc/inventory_picker_bloc/inventory_picker_bloc.dart';
import '../bloc/waste_shelf_count_cubit/waste_shelf_count_cubit.dart';
import '../pages/waste_and_shelf_count/waste_and_shelf_count_actions.dart';
import '../pages/waste_and_shelf_count/waste_and_shelf_count_page.dart';
import '../../domain/entities/inventory_item.dart';

class InventoryRoutes {
  static List<RouteBase> get routes => [
    GoRoute(
      path: AppRoutePath.inventoryListScreenRoute,
      name: AppRouteName.inventoryList,
      builder: (context, state) => BlocProvider<InventoryBloc>(
        create: (context) =>
            GetIt.instance<InventoryBloc>()..add(LoadInventoryItems()),
        child: const InventoryListScreen(),
      ),
      routes: [
        GoRoute(
          path: AppRoutePath.addNewInventoryScreenRoute,
          name: AppRouteName.inventoryAdd,
          builder: (context, state) => BlocProvider<InventoryBloc>(
            create: (context) => GetIt.instance<InventoryBloc>(),
            child: const AddEditInventoryScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutePath.updateInventoryScreenRoute,
          name: AppRouteName.inventoryUpdate,
          builder: (context, state) {
            final item = state.extra as InventoryItem?;
            return BlocProvider<InventoryBloc>(
              create: (context) => GetIt.instance<InventoryBloc>(),
              child: AddEditInventoryScreen(item: item),
            );
          },
        ),
        GoRoute(
          path: AppRoutePath.inventoryPickerPageRoute,
          name: AppRouteName.inventoryPicker,
          builder: (context, state) {
            return BlocProvider<InventoryPickerBloc>(
              create: (context) =>
                  GetIt.instance<InventoryPickerBloc>()
                    ..add(const LoadInventoryPickerItems(isRefresh: true)),
              child: const InventoryPickerPage(),
            );
          },
        ),
        GoRoute(
          path: AppRoutePath.wasteAndShelfCountScreenRoute,
          name: AppRouteName.wasteAndShelfCount,
          builder: (context, state) {
            final args = state.extra as WasteAndShelfCountArgs?;
            return BlocProvider<WasteShelfCountCubit>(
              create: (context) => GetIt.instance<WasteShelfCountCubit>()
                ..loadData(
                  initialSelectedInventoryId: args?.initialInventoryId,
                ),
              child: WasteAndShelfCountPage(
                initialTabIndex: args?.initialTabIndex ?? 0,
                initialInventoryId: args?.initialInventoryId,
              ),
            );
          },
        ),
      ],
    ),
  ];
}
