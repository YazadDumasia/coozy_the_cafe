import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../bloc/checkout_bloc.dart';
import 'payment_sheet_modal.dart';
import 'split_bill_modal.dart';

class StickyChargeBar extends StatelessWidget {
  const StickyChargeBar({super.key});

  void _handlePostModalNavigation(BuildContext context, dynamic result) {
    if (!context.mounted) return;
    final router = GoRouter.of(context);
    final bloc = context.read<CheckoutBloc>();

    if (result is String && result.startsWith('receipt:')) {
      final invoiceId = result.substring('receipt:'.length);
      if (invoiceId.isNotEmpty) {
        router.go(
          core.AppRoutePath.invoiceDetailRoute(invoiceId, fromCheckout: true),
        );
        return;
      }
    }

    if (result == 'new_sale' ||
        bloc.state.cartItems.isEmpty ||
        bloc.state.isOrderCompleted) {
      if (bloc.state.isOrderCompleted) {
        bloc.add(const CheckoutCleared());
      }
      router.go(core.AppRoutePath.homeRoute);
    }
  }

  Future<void> _confirmAndClearOrder(BuildContext context) async {
    final checkoutBloc = context.read<CheckoutBloc>();
    final router = GoRouter.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          dialogContext.tr(
                shared.LocaleKeys.checkoutClearOrderTitle,
                track: shared.TrackConstants.checkoutPageTrack,
              ) ??
              'Clear Order?',
        ),
        content: Text(
          dialogContext.tr(
                shared.LocaleKeys.checkoutClearOrderMessage,
                track: shared.TrackConstants.checkoutPageTrack,
              ) ??
              'Do you want to delete this record?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              dialogContext.tr(
                    shared.LocaleKeys.checkoutClearOrderCancel,
                    track: shared.TrackConstants.checkoutPageTrack,
                  ) ??
                  'Cancel',
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              dialogContext.tr(
                    shared.LocaleKeys.checkoutClearOrderConfirm,
                    track: shared.TrackConstants.checkoutPageTrack,
                  ) ??
                  'Delete Permanently',
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      checkoutBloc.add(const CheckoutOrderDeleted());
      router.go(core.AppRoutePath.homeRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDesktop = shared.ResponsiveLayout.isDesktop(context);

    return BlocBuilder<CheckoutBloc, CheckoutState>(
      builder: (context, state) {
        final hasItems = state.cartItems.isNotEmpty;
        final amountToCharge = state.hasPartialPayment
            ? state.remainingDue
            : state.summary.grandTotal;
        final formattedAmount = core.CurrencyFormatter.format(
          value: amountToCharge,
        );

        final chargeLabel = state.hasPartialPayment
            ? (context.tr(
                    shared.LocaleKeys.checkoutChargeRemaining,
                    track: shared.TrackConstants.checkoutPageTrack,
                    params: {'amount': formattedAmount},
                  ) ??
                  'Charge Remaining: $formattedAmount')
            : (context.tr(
                    shared.LocaleKeys.checkoutChargeLabel,
                    track: shared.TrackConstants.checkoutPageTrack,
                    params: {'amount': formattedAmount},
                  ) ??
                  'Charge: $formattedAmount');

        final hasOrder = state.orderId != null && state.orderId!.isNotEmpty;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(
                      color: hasOrder
                          ? colorScheme.error
                          : colorScheme.outlineVariant,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 18,
                      horizontal: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: Text(
                    context.tr(
                          shared.LocaleKeys.checkoutClearOrderBtn,
                          track: shared.TrackConstants.checkoutPageTrack,
                        ) ??
                        'Clear',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: hasOrder
                          ? colorScheme.error
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  onPressed: (!hasOrder || state.isSubmittingPayment)
                      ? null
                      : () => _confirmAndClearOrder(context),
                ),
                const SizedBox(width: 10),
                if (shared.LocalManager.instance.getBoolValue(
                  key: shared.PreferencesKeys.enableSplitBill,
                  defaultValue: true,
                )) ...[
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.call_split),
                    label: Text(
                      context.tr(
                            shared.LocaleKeys.checkoutSplitBillBtn,
                            track: shared.TrackConstants.checkoutPageTrack,
                          ) ??
                          'Split Bill',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: !hasItems
                        ? null
                        : () async {
                            final checkoutBloc = context.read<CheckoutBloc>();
                            final result = await shared
                                .showResponsiveModal<dynamic>(
                                  context: context,
                                  fullScreenOnMobile: true,
                                  title:
                                      context.tr(
                                        shared
                                            .LocaleKeys
                                            .checkoutSplitBillTitle,
                                        track: shared
                                            .TrackConstants
                                            .checkoutPageTrack,
                                      ) ??
                                      'Split Bill',
                                  maxWidth: isDesktop ? 760.0 : 620.0,
                                  child: SplitBillModal(
                                    checkoutBloc: checkoutBloc,
                                  ),
                                );
                            if (context.mounted) {
                              _handlePostModalNavigation(context, result);
                            }
                          },
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 18,
                        horizontal: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: !hasItems
                        ? null
                        : () async {
                            final checkoutBloc = context.read<CheckoutBloc>();
                            final result = await shared
                                .showResponsiveModal<dynamic>(
                                  context: context,
                                  title:
                                      context.tr(
                                        shared.LocaleKeys.checkoutPaymentTitle,
                                        track: shared
                                            .TrackConstants
                                            .checkoutPageTrack,
                                      ) ??
                                      'PAYMENT',
                                  child: PaymentSheetModal(
                                    checkoutBloc: checkoutBloc,
                                  ),
                                );
                            if (context.mounted) {
                              _handlePostModalNavigation(context, result);
                            }
                          },
                    child: Text(
                      chargeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: hasItems
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
