import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../bloc/checkout_bloc.dart';
import 'payment_sheet_modal.dart';
import 'split_bill_modal.dart';

class StickyChargeBar extends StatelessWidget {
  const StickyChargeBar({super.key});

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

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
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
                            if (context.mounted && result != 'receipt') {
                              final bloc = context.read<CheckoutBloc>();
                              if (bloc.state.cartItems.isEmpty ||
                                  bloc.state.isOrderCompleted) {
                                if (bloc.state.isOrderCompleted) {
                                  bloc.add(const CheckoutCleared());
                                }
                                context.go(core.AppRoutePath.homeRoute);
                              }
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
                            if (context.mounted && result != 'receipt') {
                              final bloc = context.read<CheckoutBloc>();
                              if (bloc.state.cartItems.isEmpty ||
                                  bloc.state.isOrderCompleted) {
                                if (bloc.state.isOrderCompleted) {
                                  bloc.add(const CheckoutCleared());
                                }
                                context.go(core.AppRoutePath.homeRoute);
                              }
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
