import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../bloc/order_management_bloc.dart';

import 'package:coozy_the_cafe/packages/invoice_management/invoice_management.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:coozy_the_cafe/packages/void_refund_log/coozy_void_refund_log.dart';

class OrderInfoScreenActions {
  OrderInfoScreenActions._();

  static Future<void> onUpdateStatus(
    BuildContext context, {
    required int orderId,
    required String status,
    String? tableLabel,
    double amountAffected = 0.0,
    int itemCount = 1,
  }) async {
    final lowerStatus = status.toLowerCase();
    if (lowerStatus == 'cancelled' || lowerStatus == 'canceled') {
      final result = await VoidReasonDialog.promptAndLog(
        context,
        eventType: VoidRefundEventType.orderCancel,
        referenceType: 'order',
        referenceId: orderId,
        orderId: orderId,
        tableLabel: tableLabel,
        quantity: itemCount > 0 ? itemCount : 1,
        amountAffected: amountAffected,
        contextSummary:
            context.tr(
              shared.LocaleKeys.voidRefundLogOrderCancelContext,
              track: shared.TrackConstants.voidRefundLogPageTrack,
              params: {'id': '$orderId'},
            ) ??
            'Cancelling Order #$orderId',
      );
      if (result == null || !context.mounted) return;
    }

    context.read<OrderManagementBloc>().add(
      UpdateOrderStatusEvent(orderId: orderId, status: status),
    );
    Navigator.of(context).pop();
  }

  static Future<void> onInvoiceInfo(
    BuildContext context, {
    required String orderHashId,
    int? orderId,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => GetIt.instance<InvoiceManagementBloc>(),
          child: InvoiceDetailScreen(orderHashId: orderHashId),
        ),
      ),
    );
    if (context.mounted && orderId != null) {
      context.read<OrderManagementBloc>().add(LoadOrderDetailsEvent(orderId));
    }
  }

  static void onShareOrder(BuildContext context, {required int orderId}) {
    // Action handler for Share Order functionality for later development
  }
}
