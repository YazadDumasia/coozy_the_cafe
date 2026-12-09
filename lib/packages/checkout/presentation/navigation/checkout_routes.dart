import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../bloc/checkout_bloc.dart';
import '../pages/checkout/checkout_screen.dart';

class CheckoutRoutes {
  static const String checkoutRoute = AppRoutePath.checkoutScreenRoute;

  static String resolveOrderId({
    String? pathOrderId,
    Object? extra,
    String? queryOrderId,
  }) {
    if (pathOrderId != null && pathOrderId.isNotEmpty) {
      return pathOrderId;
    }
    if (extra is String) {
      return extra;
    }
    if (extra is int) {
      return extra.toString();
    }
    if (extra is Map<String, dynamic>) {
      return extra['orderId']?.toString() ?? '';
    }
    return queryOrderId ?? '';
  }

  static String extractOrderId(GoRouterState state) => resolveOrderId(
    pathOrderId: state.pathParameters['orderId'],
    extra: state.extra,
    queryOrderId: state.uri.queryParameters['orderId'],
  );

  static BlocProvider<CheckoutBloc> _buildCheckoutScreen(GoRouterState state) {
    return BlocProvider<CheckoutBloc>(
      create: (_) => sl<CheckoutBloc>(),
      child: CheckoutScreen(orderId: extractOrderId(state)),
    );
  }

  static final List<RouteBase> routes = [
    GoRoute(
      path: checkoutRoute,
      name: AppRouteName.checkout,
      builder: (context, state) => _buildCheckoutScreen(state),
      routes: [
        GoRoute(
          path: ':orderId',
          name: AppRouteName.checkoutOrder,
          builder: (context, state) => _buildCheckoutScreen(state),
        ),
      ],
    ),
  ];
}
