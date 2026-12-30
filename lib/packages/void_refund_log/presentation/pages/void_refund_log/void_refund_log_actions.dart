import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../bloc/void_refund_log_cubit.dart';

class VoidRefundLogActions {
  VoidRefundLogActions._();

  static void handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(core.AppRoutePath.homeRoute);
    }
  }

  static Future<void> pickDateRange(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final state = context.read<VoidRefundLogCubit>().state;
    final initialRange = state is VoidRefundLogLoaded ? state.dateRange : null;
    final now = DateTime.now();

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now.add(const Duration(days: 1)),
      initialDateRange: initialRange,
    );

    if (picked != null && context.mounted) {
      context.read<VoidRefundLogCubit>().setDateRange(picked);
    }
  }
}
