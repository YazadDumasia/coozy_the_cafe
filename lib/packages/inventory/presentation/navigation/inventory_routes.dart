import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_routes.dart';
import '../bloc/inventroy_bloc/inventory_bloc.dart';
import '../pages/inventory_list/inventory_list_screen.dart';
import '../pages/add_edit_inventory/add_edit_inventory_screen.dart';
import '../pages/inventory_picker/inventory_picker_page.dart';
import '../bloc/inventory_picker_bloc/inventory_picker_bloc.dart';
import '../../domain/entities/inventory_item.dart';
import '../../domain/repositories/inventory_repository.dart';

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
            final item = state.extra is InventoryItem
                ? state.extra as InventoryItem
                : null;
            final pathId = int.tryParse(state.pathParameters['id'] ?? '');
            return BlocProvider<InventoryBloc>(
              create: (context) => GetIt.instance<InventoryBloc>(),
              child: item != null || pathId == null
                  ? AddEditInventoryScreen(item: item)
                  : shared.RouteEntityLoader<InventoryItem>(
                      loader: () => GetIt.instance<InventoryRepository>()
                          .getInventoryItemById(pathId),
                      builder: (context, loadedItem) =>
                          AddEditInventoryScreen(item: loadedItem),
                    ),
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
      ],
    ),
  ];
}
