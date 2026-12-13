import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/sold_out_board_cubit.dart';
import '../pages/sold_out_board/sold_out_board_page.dart';

class SoldOutBoardRoutes {
  static List<RouteBase> get routes => [
    GoRoute(
      path: AppRoutePath.soldOutBoardScreenRoute,
      name: AppRouteName.soldOutBoard,
      builder: (context, state) => BlocProvider<SoldOutBoardCubit>(
        create: (_) => sl<SoldOutBoardCubit>()..loadBoard(),
        child: const SoldOutBoardPage(),
      ),
    ),
  ];
}
