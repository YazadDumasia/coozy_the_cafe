import 'dart:convert';

import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart' as db;
import 'package:coozy_the_cafe/packages/invoice_management/domain/entities/invoice_management_entity.dart';
import 'package:coozy_the_cafe/packages/settings/coozy_settings.dart'
    as settings;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/entities/payment_method.dart';
import '../../../../domain/entities/payment_tender_entry.dart';
import '../../../../domain/entities/split_bill_models.dart';
import '../../../bloc/checkout_bloc.dart';
import 'card_or_other_payment_view.dart';
import 'cash_payment_view.dart';
import 'multi_payment_view.dart';
import 'payment_success_view.dart';
import 'split_bill_by_items_view.dart';
import 'split_bill_equal_view.dart';

enum _SplitModalStep { overview, choosePayment, cash, other, multi, success }

class SplitBillModal extends StatefulWidget {
  final CheckoutBloc checkoutBloc;

  const SplitBillModal({super.key, required this.checkoutBloc});

  @override
  State<SplitBillModal> createState() => _SplitBillModalState();
}

class _SplitBillModalState extends State<SplitBillModal> {
  final ValueNotifier<_SplitModalStep> _stepNotifier =
      ValueNotifier<_SplitModalStep>(_SplitModalStep.overview);
  final ValueNotifier<int?> _payingGuestIndexNotifier = ValueNotifier<int?>(
    null,
  );
  final ValueNotifier<PaymentMethod?> _selectedMethodNotifier =
      ValueNotifier<PaymentMethod?>(null);

  @override
  void initState() {
    super.initState();
    final state = widget.checkoutBloc.state;
    if (state.splitSession == null) {
      widget.checkoutBloc.add(
        const CheckoutSplitSessionStarted(mode: SplitMode.equal, guestCount: 2),
      );
    }
    _selectedMethodNotifier.value =
        state.selectedPaymentMethod ??
        state.availablePaymentMethods.firstWhere(
          (m) => m.isEnabled,
          orElse: () => state.availablePaymentMethods.first,
        );
  }

  @override
  void dispose() {
    _stepNotifier.dispose();
    _payingGuestIndexNotifier.dispose();
    _selectedMethodNotifier.dispose();
    super.dispose();
  }

  void _triggerAutoPrintCustomerReceipt(
    CheckoutState state, {
    String? paymentMethodOverride,
    List<PaymentTenderEntry>? entriesOverride,
  }) {
    final splitFallbackLabel =
        context.tr(
          shared.LocaleKeys.checkoutSplitPaymentDefaultMethod,
          track: shared.TrackConstants.checkoutPageTrack,
        ) ??
        'Split';
    Future.microtask(() async {
      try {
        final autoPrint = shared.LocalManager.instance.getBoolValue(
          key: shared.PreferencesKeys.autoPrintCustomerReceipt,
        );
        if (!autoPrint) return;

        final printerConfig = await settings.ThermalPrinterService.instance
            .getPrinterConfig(
              stationKey: shared.PreferencesKeys.customerReceiptPrinterConfig,
            );
        final hasConfiguredPrinter =
            (printerConfig.type == settings.ThermalPrinterType.network &&
                printerConfig.ipAddress.isNotEmpty) ||
            (printerConfig.type == settings.ThermalPrinterType.bluetooth &&
                printerConfig.bluetoothAddress.isNotEmpty) ||
            (printerConfig.type == settings.ThermalPrinterType.usb &&
                (printerConfig.usbName.isNotEmpty ||
                    printerConfig.usbVendorId.isNotEmpty)) ||
            (printerConfig.type == settings.ThermalPrinterType.systemSpooler);
        if (!hasConfiguredPrinter) return;

        final orderIdInt = int.tryParse(state.orderId ?? '') ?? 0;
        final invoiceHash =
            'INV-${DateTime.now().millisecondsSinceEpoch % 100000}';
        final items = state.cartItems
            .map(
              (item) => InvoiceItemEntity(
                id: 0,
                invoiceId: 0,
                itemId: int.tryParse(
                  item.id.replaceAll('var_', '').replaceAll('item_', ''),
                ),
                itemName: item.name,
                quantity: item.quantity,
                unitPrice: item.unitPrice,
                totalPrice: item.lineTotal,
              ),
            )
            .toList();

        final methodLabel =
            paymentMethodOverride ??
            state.recordedPayments.map((e) => e.methodName).toSet().join(' + ');

        final allEntries = [
          ...state.recordedPayments,
          ...?entriesOverride,
        ];
        final receiptTransactions = allEntries
            .asMap()
            .entries
            .map(
              (entry) => db.PaymentTransaction(
                id: entry.key + 1,
                isDirty: false,
                invoiceId: orderIdInt,
                paymentMethodName: entry.value.methodName,
                amount: entry.value.appliedAmount,
                transactionReference: entry.value.note,
                paymentStatus: 'completed',
              ),
            )
            .toList();

        final details = InvoiceDetailsEntity(
          invoice: InvoiceEntity(
            id: orderIdInt,
            orderId: orderIdInt,
            hashId: invoiceHash,
            totalCost: state.summary.subtotal,
            taxCost: state.summary.totalTaxes,
            discountAmount: state.summary.totalDiscounts,
            netPaymentAmount: state.summary.grandTotal,
            customerName: state.customerDetails.name.isNotEmpty
                ? state.customerDetails.name
                : null,
            phoneNumber: state.customerDetails.mobileNumber.isNotEmpty
                ? state.customerDetails.mobileNumber
                : null,
            createdDate: DateTime.now().toIso8601String(),
            paymentMethodName: methodLabel.isNotEmpty
                ? methodLabel
                : splitFallbackLabel,
            paymentMethodDetails: jsonEncode({
              'tipAmount': state.summary.tipAmount,
            }),
          ),
          items: items,
          paymentTransactions: receiptTransactions,
          tableName: state.orderId != null ? 'Table ${state.orderId}' : null,
        );

        final bytes =
            await settings.EscPosTicketBuilder.buildCustomerReceiptBytes(
              details: details,
              paperSize: printerConfig.paperSize,
            );
        await settings.ThermalPrinterService.instance.printBytes(
          stationKey: shared.PreferencesKeys.customerReceiptPrinterConfig,
          bytes: bytes,
          jobName: 'Receipt $invoiceHash',
        );
      } catch (_) {}
    });
  }

  void _handleGuestPaymentSubmitted(
    CheckoutState state,
    int guestIndex,
    List<PaymentTenderEntry> entries,
    String? note,
  ) {
    final session = state.splitSession;
    final newEntriesTotal = entries.fold<double>(
      0.0,
      (sum, e) => sum + e.appliedAmount,
    );
    final willFinishAll =
        (session != null &&
            session.shares
                .where((s) => !s.isPaid && s.guestIndex != guestIndex)
                .isEmpty) ||
        (state.summary.grandTotal - (state.paidSoFar + newEntriesTotal)) <=
            0.005;

    widget.checkoutBloc.add(
      CheckoutSplitGuestPaymentConfirmed(
        guestIndex: guestIndex,
        entries: entries,
        note: note,
      ),
    );

    if (willFinishAll) {
      final combinedNames = {
        ...state.recordedPayments.map((e) => e.methodName),
        ...entries.map((e) => e.methodName),
      }.where((n) => n.trim().isNotEmpty).join(' + ');
      _triggerAutoPrintCustomerReceipt(
        state,
        paymentMethodOverride: combinedNames.isNotEmpty ? combinedNames : null,
        entriesOverride: entries,
      );
      _stepNotifier.value = _SplitModalStep.success;
    } else {
      _payingGuestIndexNotifier.value = null;
      _stepNotifier.value = _SplitModalStep.overview;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocBuilder<CheckoutBloc, CheckoutState>(
      bloc: widget.checkoutBloc,
      builder: (context, state) {
        return ValueListenableBuilder<_SplitModalStep>(
          valueListenable: _stepNotifier,
          builder: (context, step, _) {
            final session = state.splitSession;

            if (step == _SplitModalStep.success ||
                state.isOrderCompleted ||
                (session != null && session.allSharesPaid)) {
              if (state.isSubmittingPayment) {
                return const Padding(
                  padding: EdgeInsets.all(40.0),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (state.errorMessage != null && !state.isOrderCompleted) {
                return Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: colorScheme.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        state.errorMessage!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          _payingGuestIndexNotifier.value = null;
                          _stepNotifier.value = _SplitModalStep.overview;
                        },
                        child: Text(
                          context.tr(
                                shared.LocaleKeys.commonBack,
                                track: shared.TrackConstants.commonTrack,
                              ) ??
                              'Back',
                        ),
                      ),
                    ],
                  ),
                );
              }
              return PaymentSuccessView(
                grandTotal: state.summary.grandTotal,
                itemCount: state.totalItemCount,
                receiptId: state.orderId != null
                    ? 'EN-${state.orderId}'
                    : 'EN-11196',
                onGetReceipt: state.lastCreatedInvoiceId == null
                    ? null
                    : () {
                        final latestState = widget.checkoutBloc.state;
                        final invoiceId = latestState.lastCreatedInvoiceId!;
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop('receipt');
                        }
                        context.push(
                          core.AppRoutePath.invoiceDetailRoute(
                            invoiceId,
                            fromCheckout: true,
                          ),
                        );
                      },
                onNewSale: () {
                  widget.checkoutBloc.add(const CheckoutCleared());
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  }
                  context.go(core.AppRoutePath.homeRoute);
                },
              );
            }

            if (session == null) {
              return const Padding(
                padding: EdgeInsets.all(24.0),
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final guestIdx = _payingGuestIndexNotifier.value;
            final activeShare =
                (guestIdx != null &&
                    guestIdx >= 0 &&
                    guestIdx < session.shares.length)
                ? session.shares[guestIdx]
                : null;

            if (step == _SplitModalStep.cash && activeShare != null) {
              return CashPaymentView(
                grandTotal: activeShare.allocatedTotal,
                onBack: () =>
                    _stepNotifier.value = _SplitModalStep.choosePayment,
                onPaymentConfirmed:
                    ({required cashReceived, required changeAmount, note}) {
                      final method =
                          _selectedMethodNotifier.value ??
                          state.availablePaymentMethods.first;
                      _handleGuestPaymentSubmitted(
                        state,
                        activeShare.guestIndex,
                        [
                          PaymentTenderEntry(
                            id: 'split_cash_${DateTime.now().microsecondsSinceEpoch}',
                            methodId: method.id,
                            methodName: method.name,
                            appliedAmount: activeShare.allocatedTotal,
                            cashReceived: cashReceived,
                            changeAmount: changeAmount,
                            note: note,
                          ),
                        ],
                        note,
                      );
                    },
              );
            }

            if (step == _SplitModalStep.other && activeShare != null) {
              final method =
                  _selectedMethodNotifier.value ??
                  state.availablePaymentMethods.first;
              return CardOrOtherPaymentView(
                paymentModeName: method.name,
                grandTotal: activeShare.allocatedTotal,
                onBack: () =>
                    _stepNotifier.value = _SplitModalStep.choosePayment,
                onPaymentConfirmed: (note) {
                  _handleGuestPaymentSubmitted(state, activeShare.guestIndex, [
                    PaymentTenderEntry(
                      id: 'split_other_${DateTime.now().microsecondsSinceEpoch}',
                      methodId: method.id,
                      methodName: method.name,
                      appliedAmount: activeShare.allocatedTotal,
                      note: note,
                    ),
                  ], note);
                },
              );
            }

            if (step == _SplitModalStep.multi && activeShare != null) {
              return MultiPaymentView(
                totalDue: activeShare.allocatedTotal,
                availableMethods: state.availablePaymentMethods,
                titleOverride:
                    context.tr(
                      shared.LocaleKeys.checkoutSplitPayingForGuest,
                      track: shared.TrackConstants.checkoutPageTrack,
                      params: {'index': '${activeShare.guestIndex + 1}'},
                    ) ??
                    'Paying for Guest ${activeShare.guestIndex + 1}',
                onBack: () =>
                    _stepNotifier.value = _SplitModalStep.choosePayment,
                onPaymentConfirmed: (result) {
                  _handleGuestPaymentSubmitted(
                    state,
                    activeShare.guestIndex,
                    result.entries,
                    result.note,
                  );
                },
              );
            }

            if (step == _SplitModalStep.choosePayment && activeShare != null) {
              return _buildGuestMethodPicker(
                context,
                state: state,
                share: activeShare,
              );
            }

            // Overview step: Split Evenly or Split By Items
            final isMobile = shared.ResponsiveLayout.isMobile(context);
            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 16.0 : 20.0,
                vertical: isMobile ? 12.0 : 20.0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr(
                                    shared.LocaleKeys.checkoutSplitBillTitle,
                                    track:
                                        shared.TrackConstants.checkoutPageTrack,
                                  ) ??
                                  'Split Bill',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              context.tr(
                                    shared
                                        .LocaleKeys
                                        .checkoutSplitProgressLabel,
                                    track:
                                        shared.TrackConstants.checkoutPageTrack,
                                    params: {
                                      'paid': '${session.paidCount}',
                                      'total': '${session.guestCount}',
                                    },
                                  ) ??
                                  '${session.paidCount} of ${session.guestCount} guests paid',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        core.CurrencyFormatter.format(
                          value: state.summary.grandTotal,
                        ),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  SegmentedButton<SplitMode>(
                    segments: [
                      ButtonSegment<SplitMode>(
                        value: SplitMode.equal,
                        icon: const Icon(Icons.group_outlined, size: 18),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.checkoutSplitEqualTab,
                                track: shared.TrackConstants.checkoutPageTrack,
                              ) ??
                              'Split Evenly',
                        ),
                      ),
                      ButtonSegment<SplitMode>(
                        value: SplitMode.byItems,
                        icon: const Icon(Icons.receipt_long_outlined, size: 18),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.checkoutSplitByItemsTab,
                                track: shared.TrackConstants.checkoutPageTrack,
                              ) ??
                              'By Items',
                        ),
                      ),
                    ],
                    selected: {session.mode},
                    onSelectionChanged: session.hasAnyPaidShare
                        ? null
                        : (selection) {
                            widget.checkoutBloc.add(
                              CheckoutSplitModeChanged(selection.first),
                            );
                          },
                  ),

                  const SizedBox(height: 16),

                  if (session.mode == SplitMode.equal)
                    SplitBillEqualView(
                      session: session,
                      onGuestCountChanged: (count) {
                        widget.checkoutBloc.add(
                          CheckoutSplitGuestCountChanged(count),
                        );
                      },
                      onPayGuest: (guestIndex) {
                        _payingGuestIndexNotifier.value = guestIndex;
                        _stepNotifier.value = _SplitModalStep.choosePayment;
                      },
                    )
                  else
                    SplitBillByItemsView(
                      cartItems: state.cartItems,
                      session: session,
                      calculator: widget.checkoutBloc.splitCalculator,
                      onGuestCountChanged: (count) {
                        widget.checkoutBloc.add(
                          CheckoutSplitGuestCountChanged(count),
                        );
                      },
                      onQuantityUpdated: (guestIdx, itemId, qty) {
                        widget.checkoutBloc.add(
                          CheckoutSplitItemQuantityUpdated(
                            guestIndex: guestIdx,
                            cartItemId: itemId,
                            quantity: qty,
                          ),
                        );
                      },
                      onAssignRemainingToGuest: (guestIdx) {
                        widget.checkoutBloc.add(
                          CheckoutSplitAssignRemainingToGuest(guestIdx),
                        );
                      },
                      onPayGuest: (guestIndex) {
                        _payingGuestIndexNotifier.value = guestIndex;
                        _stepNotifier.value = _SplitModalStep.choosePayment;
                      },
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGuestMethodPicker(
    BuildContext context, {
    required CheckoutState state,
    required SplitGuestShare share,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final enabledMethods = state.availablePaymentMethods
        .where((m) => m.isEnabled)
        .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          color: colorScheme.primary,
          child: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
                onPressed: () {
                  _payingGuestIndexNotifier.value = null;
                  _stepNotifier.value = _SplitModalStep.overview;
                },
                tooltip:
                    context.tr(
                      shared.LocaleKeys.commonBack,
                      track: shared.TrackConstants.commonTrack,
                    ) ??
                    'Back',
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(
                        shared.LocaleKeys.checkoutSplitPayingForGuest,
                        track: shared.TrackConstants.checkoutPageTrack,
                        params: {'index': '${share.guestIndex + 1}'},
                      ) ??
                      'Paying for Guest ${share.guestIndex + 1}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                core.CurrencyFormatter.format(value: share.allocatedTotal),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20.0),
          child: ValueListenableBuilder<PaymentMethod?>(
            valueListenable: _selectedMethodNotifier,
            builder: (context, selectedMethod, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        _stepNotifier.value = _SplitModalStep.multi,
                    icon: const Icon(Icons.call_split),
                    label: Text(
                      context.tr(
                            shared.LocaleKeys.checkoutMultiPayTab,
                            track: shared.TrackConstants.checkoutPageTrack,
                          ) ??
                          'Pay Multiple Ways',
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.tr(
                          shared.LocaleKeys.checkoutSelectPaymentMode,
                          track: shared.TrackConstants.checkoutPageTrack,
                        ) ??
                        'SELECT PAYMENT MODE',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: true,
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount:
                              MediaQuery.of(context).size.width < 380 ? 1 : 2,
                          mainAxisExtent: 66,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: enabledMethods.length,
                    itemBuilder: (context, index) {
                      final method = enabledMethods[index];
                      final isSelected = selectedMethod?.id == method.id;

                      return InkWell(
                        onTap: () => _selectedMethodNotifier.value = method,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colorScheme.primaryContainer
                                : colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? colorScheme.primary
                                  : colorScheme.outlineVariant,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                method.icon,
                                color: isSelected
                                    ? colorScheme.primary
                                    : colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  method.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Icon(
                                  Icons.check_circle,
                                  size: 18,
                                  color: colorScheme.primary,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: selectedMethod == null
                        ? null
                        : () {
                            if (selectedMethod.name.toLowerCase().contains(
                              'cash',
                            )) {
                              _stepNotifier.value = _SplitModalStep.cash;
                            } else {
                              _stepNotifier.value = _SplitModalStep.other;
                            }
                          },
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.checkoutPayAmount,
                            track: shared.TrackConstants.checkoutPageTrack,
                            params: {
                              'amount': core.CurrencyFormatter.format(
                                value: share.allocatedTotal,
                              ),
                            },
                          ) ??
                          'Pay ${core.CurrencyFormatter.format(value: share.allocatedTotal)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
