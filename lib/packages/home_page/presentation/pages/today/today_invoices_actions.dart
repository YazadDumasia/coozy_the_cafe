import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/invoice_management/invoice_management.dart';

import '../../cubit/today_invoices_cubit.dart';

class TodayInvoicesActions {
  const TodayInvoicesActions._();

  static Future<void> pickAnchorDate(
    BuildContext context, {
    required String currentDayKey,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final initial = InvoiceDateKeys.parseDayKey(currentDayKey) ?? now;
    final clampedInitial = initial.isAfter(now) ? now : initial;

    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDate: clampedInitial,
    );
    if (picked != null && context.mounted) {
      await context.read<TodayInvoicesCubit>().selectAnchorDay(
        InvoiceDateKeys.toLocalDayKey(picked),
      );
    }
  }

  static Future<void> onInvoiceTapped(
    BuildContext context,
    InvoiceEntity invoice,
  ) async {
    final cubit = context.read<TodayInvoicesCubit>();
    await context.push(
      core.AppRoutePath.invoiceDetailRoute(
        invoice.hashId.isNotEmpty ? invoice.hashId : invoice.id,
      ),
      extra: invoice,
    );
    if (context.mounted) {
      await cubit.silentRefresh(
        affectedInvoiceId: invoice.id,
        affectedDayKey: invoice.dayKey,
      );
    }
  }
}
