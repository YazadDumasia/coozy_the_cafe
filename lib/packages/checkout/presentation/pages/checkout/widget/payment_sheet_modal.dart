import 'dart:convert';

import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/database/coozy_database.dart' as db;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:coozy_the_cafe/packages/settings/coozy_settings.dart'
    as settings;
import 'package:coozy_the_cafe/packages/invoice_management/domain/entities/invoice_management_entity.dart';
import 'package:coozy_the_cafe/packages/customer/domain/entities/customer_loyalty_entity.dart';
import 'package:coozy_the_cafe/packages/customer/domain/usecases/customer_usecases.dart';
import 'package:coozy_the_cafe/packages/checkout/checkout.dart' as checkout;

import '../../../../domain/entities/payment_tender_entry.dart';
import '../../../bloc/checkout_bloc.dart';
import '../../../../domain/entities/customer_details.dart';
import '../../../utils/responsive_modal.dart';
import 'add_payment_method_dialog.dart';
import 'card_or_other_payment_view.dart';
import 'cash_payment_view.dart';
import 'multi_payment_view.dart';
import 'payment_settings_modal.dart';
import 'payment_success_view.dart';

enum _PaymentStep { details, cash, other, success }

class PaymentSheetModal extends StatefulWidget {
  final CheckoutBloc checkoutBloc;

  const PaymentSheetModal({super.key, required this.checkoutBloc});

  @override
  State<PaymentSheetModal> createState() => _PaymentSheetModalState();
}

class _PaymentSheetModalState extends State<PaymentSheetModal> {
  late final TextEditingController _mobileController;
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;

  late final FocusNode _mobileFocusNode;
  late final FocusNode _nameFocusNode;
  late final FocusNode _emailFocusNode;
  late final FocusNode _addressFocusNode;

  final ValueNotifier<bool> _isExpanderOpenNotifier = ValueNotifier<bool>(
    false,
  );
  final ValueNotifier<_PaymentStep> _activeStepNotifier =
      ValueNotifier<_PaymentStep>(_PaymentStep.details);
  final ValueNotifier<List<db.Customer>> _customerSuggestionsNotifier =
      ValueNotifier<List<db.Customer>>(const []);
  late final ValueNotifier<({String isoCode, int fieldKey})>
  _phoneConfigNotifier;
  final ValueNotifier<({CustomerLoyaltyEntity? loyalty, bool isApplied})>
  _loyaltyNotifier = ValueNotifier((loyalty: null, isApplied: false));
  final ValueNotifier<bool> _isMultiTenderNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    final initialCustomer = widget.checkoutBloc.state.customerDetails;
    _mobileController = TextEditingController(
      text: initialCustomer.mobileNumber,
    );
    _nameController = TextEditingController(text: initialCustomer.name);
    _emailController = TextEditingController(text: initialCustomer.email);
    _addressController = TextEditingController(text: initialCustomer.address);

    _mobileFocusNode = FocusNode();
    _nameFocusNode = FocusNode();
    _emailFocusNode = FocusNode();
    _addressFocusNode = FocusNode();

    var initialIso = 'IN';
    if (initialCustomer.isoCode != null &&
        initialCustomer.isoCode!.isNotEmpty) {
      initialIso = initialCustomer.isoCode!;
    } else if (initialCustomer.mobileNumber.isNotEmpty) {
      final phone = initialCustomer.mobileNumber;
      if (phone.startsWith('+')) {
        try {
          final parsed = shared.PhoneNumber.fromCompleteNumber(
            completeNumber: phone,
          );
          if (parsed.countryISOCode.isNotEmpty) {
            initialIso = parsed.countryISOCode.toUpperCase();
            _mobileController.text = parsed.number;
          }
        } catch (_) {}
      }
    }
    _phoneConfigNotifier = ValueNotifier((isoCode: initialIso, fieldKey: 0));

    _loadCustomerSuggestions();
  }

  Future<void> _loadCustomerSuggestions() async {
    try {
      final customersDao = core.sl<db.CustomersDao>();
      final list = await customersDao.searchCustomers(limit: 100);
      if (list != null && mounted) {
        _customerSuggestionsNotifier.value = list;
      }
    } catch (_) {}
  }

  Iterable<db.Customer> _searchCustomerSuggestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const Iterable<db.Customer>.empty();
    return _customerSuggestionsNotifier.value.where((db.Customer customer) {
      final name = (customer.name ?? '').toLowerCase();
      final phone = (customer.phoneNumber ?? '').toLowerCase();
      return name.contains(q) || phone.contains(q);
    });
  }

  void _selectCustomer(db.Customer selection) {
    if (selection.phoneNumber != null && selection.phoneNumber!.isNotEmpty) {
      _mobileController.text = selection.phoneNumber!;
      _mobileController.selection = TextSelection.collapsed(
        offset: _mobileController.text.length,
      );
    }
    if (selection.name != null && selection.name!.isNotEmpty) {
      _nameController.text = selection.name!;
      _nameController.selection = TextSelection.collapsed(
        offset: _nameController.text.length,
      );
    }
    String? targetIsoCode;
    if (selection.isoCode != null && selection.isoCode!.isNotEmpty) {
      final code = selection.isoCode!.trim();
      if (code.startsWith('+')) {
        try {
          final country = shared.CountryPickerUtils.getCountryByPhoneCode(
            code.replaceAll('+', ''),
          );
          targetIsoCode = country.isoCode.toUpperCase();
        } catch (_) {}
      } else {
        try {
          final country = shared.CountryPickerUtils.getCountryByIsoCode(code);
          targetIsoCode = country.isoCode.toUpperCase();
        } catch (_) {}
      }
    } else if (selection.phoneNumber != null &&
        selection.phoneNumber!.isNotEmpty) {
      try {
        final phone = selection.phoneNumber!;
        final parsed = shared.PhoneNumber.fromCompleteNumber(
          completeNumber: phone.startsWith('+') ? phone : '+$phone',
        );
        if (parsed.countryISOCode.isNotEmpty) {
          targetIsoCode = parsed.countryISOCode.toUpperCase();
        }
      } catch (_) {}
    }

    final currentPhone = _phoneConfigNotifier.value;
    if (targetIsoCode != null &&
        targetIsoCode.isNotEmpty &&
        targetIsoCode != currentPhone.isoCode) {
      _phoneConfigNotifier.value = (
        isoCode: targetIsoCode,
        fieldKey: currentPhone.fieldKey + 1,
      );
    }

    _fetchCustomerLoyalty(selection.id);

    _updateCustomer();
  }

  Future<void> _fetchCustomerLoyalty(int? customerId) async {
    final isLoyaltyEnabled = shared.LocalManager.instance.getBoolValue(
      key: shared.PreferencesKeys.enableCustomerLoyalty,
    );
    if (!isLoyaltyEnabled || customerId == null) {
      if (mounted) {
        _loyaltyNotifier.value = (loyalty: null, isApplied: false);
      }
      return;
    }
    try {
      final getLoyalty = core.sl<GetCustomerLoyaltyUseCase>();
      final loyalty = await getLoyalty(customerId);
      if (mounted) {
        _loyaltyNotifier.value = (
          loyalty: loyalty,
          isApplied: _loyaltyNotifier.value.isApplied,
        );
      }
    } catch (_) {}
  }

  String _formatCustomerPhone(db.Customer customer) {
    final phone = customer.phoneNumber ?? '';
    final iso = customer.isoCode;
    if (iso != null && iso.isNotEmpty) {
      return '$phone ($iso)';
    }
    return phone;
  }

  Widget _buildCustomerOptionsView(
    BuildContext context,
    AutocompleteOnSelected<db.Customer> onSelected,
    Iterable<db.Customer> options,
  ) {
    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(8),
        color: Theme.of(context).cardColor,
        child: Container(
          constraints: const BoxConstraints(maxHeight: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: ListView.separated(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: options.length,
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: true,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (BuildContext context, int index) {
              final db.Customer option = options.elementAt(index);
              return ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  child: Icon(
                    Icons.person,
                    size: 16,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
                title: Text(
                  option.name ?? 'Unknown Customer',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  _formatCustomerPhone(option),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
                onTap: () => onSelected(option),
              );
            },
          ),
        ),
      ),
    );
  }

  void _openCustomerSearchModal(BuildContext context) {
    showResponsiveModal(
      context: context,
      title:
          context.tr(
            shared.LocaleKeys.checkoutSearchCustomerTitle,
            track: shared.TrackConstants.checkoutPageTrack,
          ) ??
          'Search Customer',
      child: CustomerSearchDialog(
        customers: _customerSuggestionsNotifier.value,
        onCustomerSelected: (customer) {
          _selectCustomer(customer);
          Navigator.of(context).pop();
        },
      ),
    );
  }

  @override
  void dispose() {
    _mobileController.clear();
    _mobileController.dispose();
    _nameController.clear();
    _nameController.dispose();
    _emailController.clear();
    _emailController.dispose();
    _addressController.clear();
    _addressController.dispose();

    _mobileFocusNode.dispose();
    _nameFocusNode.dispose();
    _emailFocusNode.dispose();
    _addressFocusNode.dispose();
    _isExpanderOpenNotifier.dispose();
    _activeStepNotifier.dispose();
    _customerSuggestionsNotifier.dispose();
    _phoneConfigNotifier.dispose();
    _loyaltyNotifier.dispose();
    _isMultiTenderNotifier.dispose();
    super.dispose();
  }

  void _updateCustomer() {
    widget.checkoutBloc.add(
      CheckoutCustomerDetailsUpdated(
        CustomerDetails(
          mobileNumber: _mobileController.text.trim(),
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          address: _addressController.text.trim(),
          isoCode: _phoneConfigNotifier.value.isoCode,
        ),
      ),
    );
  }

  void _triggerAutoPrintCustomerReceipt(
    CheckoutState state, {
    String? paymentMethodOverride,
    List<PaymentTenderEntry>? entriesOverride,
  }) {
    Future.microtask(() async {
      try {
        final autoPrint = shared.LocalManager.instance.getBoolValue(
          key: shared.PreferencesKeys.autoPrintCustomerReceipt,
        );
        core.PlatformUtils.debugLog(
          PaymentSheetModal,
          '[AUTO-PRINT RECEIPT] Checked auto-print setting: isEnabled=$autoPrint',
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

        if (!hasConfiguredPrinter) {
          core.PlatformUtils.debugLog(
            PaymentSheetModal,
            '[AUTO-PRINT RECEIPT] No printer configured for customer receipts. Skipping.',
          );
          return;
        }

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

        final allEntries = [...state.recordedPayments, ...?entriesOverride];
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
            paymentMethodName:
                paymentMethodOverride ??
                state.selectedPaymentMethod?.name ??
                'Cash',
            paymentMethodDetails: jsonEncode({
              'tipAmount': state.summary.tipAmount,
            }),
          ),
          items: items,
          paymentTransactions: receiptTransactions,
          tableName: state.orderId != null ? 'Table ${state.orderId}' : null,
        );

        core.PlatformUtils.debugLog(
          PaymentSheetModal,
          '[AUTO-PRINT RECEIPT] Generating receipt bytes for Order #$orderIdInt ($invoiceHash)...',
        );

        final bytes =
            await settings.EscPosTicketBuilder.buildCustomerReceiptBytes(
              details: details,
              paperSize: printerConfig.paperSize,
            );

        final success = await settings.ThermalPrinterService.instance
            .printBytes(
              stationKey: shared.PreferencesKeys.customerReceiptPrinterConfig,
              bytes: bytes,
              jobName: 'Receipt $invoiceHash',
            );

        core.PlatformUtils.debugLog(
          PaymentSheetModal,
          '[AUTO-PRINT RECEIPT] Print job completed with success=$success',
        );
      } catch (e) {
        core.PlatformUtils.debugLog(
          PaymentSheetModal,
          'Auto print customer receipt error: $e',
        );
      }
    });
  }

  void _openPaymentSettings(BuildContext context) {
    showResponsiveModal(
      context: context,
      title:
          context.tr(
            shared.LocaleKeys.checkoutPaymentSettingsTitle,
            track: shared.TrackConstants.checkoutPageTrack,
          ) ??
          'Payment Settings',
      child: PaymentSettingsModal(
        onOpenAddNew: () {
          showResponsiveModal(
            context: context,
            title:
                context.tr(
                  shared.LocaleKeys.checkoutAddPaymentModeTitle,
                  track: shared.TrackConstants.checkoutPageTrack,
                ) ??
                'Add Payment Mode',
            child: AddPaymentMethodDialog(
              onPaymentMethodAdded: (newMethod) {
                widget.checkoutBloc.add(CheckoutPaymentMethodAdded(newMethod));
              },
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<CheckoutBloc, CheckoutState>(
      bloc: widget.checkoutBloc,
      builder: (context, state) {
        final enabledMethods = state.availablePaymentMethods
            .where((m) => m.isEnabled)
            .toList();
        final selectedMethod = state.selectedPaymentMethod;
        final amountDue = state.hasPartialPayment
            ? state.remainingDue
            : state.summary.grandTotal;

        return ValueListenableBuilder<_PaymentStep>(
          valueListenable: _activeStepNotifier,
          builder: (context, activeStep, _) {
            if (activeStep == _PaymentStep.success) {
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
                        color: theme.colorScheme.error,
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
                          _activeStepNotifier.value = _PaymentStep.details;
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
                        final invoiceId =
                            widget.checkoutBloc.state.lastCreatedInvoiceId!;
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop('receipt:$invoiceId');
                        }
                      },
                onNewSale: () {
                  widget.checkoutBloc.add(const CheckoutCleared());
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop('new_sale');
                  }
                },
              );
            }

            if (activeStep == _PaymentStep.cash) {
              return CashPaymentView(
                grandTotal: amountDue,
                onBack: () {
                  _activeStepNotifier.value = _PaymentStep.details;
                },
                onPaymentConfirmed:
                    ({required cashReceived, required changeAmount, note}) {
                      widget.checkoutBloc.add(
                        CheckoutPaymentConfirmed(
                          note: note,
                          cashReceived: cashReceived,
                          changeAmount: changeAmount,
                        ),
                      );
                      _triggerAutoPrintCustomerReceipt(state);
                      _activeStepNotifier.value = _PaymentStep.success;
                    },
              );
            }

            if (activeStep == _PaymentStep.other && selectedMethod != null) {
              return CardOrOtherPaymentView(
                paymentModeName: selectedMethod.name,
                grandTotal: amountDue,
                onBack: () {
                  _activeStepNotifier.value = _PaymentStep.details;
                },
                onPaymentConfirmed: (note) {
                  widget.checkoutBloc.add(CheckoutPaymentConfirmed(note: note));
                  _triggerAutoPrintCustomerReceipt(state);
                  _activeStepNotifier.value = _PaymentStep.success;
                },
              );
            }

            return Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Text(
                    context.tr(
                          shared.LocaleKeys.checkoutCustomerDetailsOptional,
                          track: shared.TrackConstants.checkoutPageTrack,
                        ) ??
                        'CUSTOMER DETAILS (OPTIONAL)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Customer Mobile Number
                  ValueListenableBuilder<({String isoCode, int fieldKey})>(
                    valueListenable: _phoneConfigNotifier,
                    builder: (context, phoneConfig, _) {
                      return RawAutocomplete<db.Customer>(
                        textEditingController: _mobileController,
                        focusNode: _mobileFocusNode,
                        displayStringForOption: (db.Customer option) =>
                            option.phoneNumber ?? '',
                        optionsBuilder: (TextEditingValue textEditingValue) {
                          return _searchCustomerSuggestions(
                            textEditingValue.text,
                          );
                        },
                        onSelected: _selectCustomer,
                        optionsViewBuilder: (context, onSelected, options) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 5.0),
                            child: _buildCustomerOptionsView(
                              context,
                              onSelected,
                              options,
                            ),
                          );
                        },
                        fieldViewBuilder:
                            (context, controller, focusNode, onFieldSubmitted) {
                              return shared.PhoneNumberTextFormField(
                                key: ValueKey(phoneConfig.fieldKey),
                                controller: controller,
                                focusNode: focusNode,
                                showDropdownIcon: true,
                                showCountryFlag: true,
                                initialCountryCode: phoneConfig.isoCode,
                                flagsButtonMargin: const EdgeInsets.all(10),
                                isCountryButtonPersistent: false,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText:
                                      context.tr(
                                        shared
                                            .LocaleKeys
                                            .commonPhoneNumberLabel,
                                        track:
                                            shared.TrackConstants.commonTrack,
                                      ) ??
                                      'Phone Number',
                                  hintText:
                                      context.tr(
                                        shared
                                            .LocaleKeys
                                            .commonPhoneNumberOptionalHint,
                                        track:
                                            shared.TrackConstants.commonTrack,
                                      ) ??
                                      'Phone Number (Optional)',
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.search),
                                    onPressed: () =>
                                        _openCustomerSearchModal(context),
                                  ),
                                  border: const OutlineInputBorder(),
                                ),
                                onCountryChanged: (shared.Country country) {
                                  _phoneConfigNotifier.value = (
                                    isoCode: country.isoCode,
                                    fieldKey:
                                        _phoneConfigNotifier.value.fieldKey,
                                  );
                                  _updateCustomer();
                                },
                                onChanged: (phone) {
                                  _updateCustomer();
                                },
                                onSubmitted: (value) {
                                  FocusScope.of(context)
                                      .requestFocus(_nameFocusNode);
                                },
                              );
                            },
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  // Customer Name
                  RawAutocomplete<db.Customer>(
                    textEditingController: _nameController,
                    focusNode: _nameFocusNode,
                    displayStringForOption: (db.Customer option) =>
                        option.name ?? '',
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      return _searchCustomerSuggestions(textEditingValue.text);
                    },
                    onSelected: _selectCustomer,
                    optionsViewBuilder: (context, onSelected, options) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 5.0),
                        child: _buildCustomerOptionsView(
                          context,
                          onSelected,
                          options,
                        ),
                      );
                    },
                    fieldViewBuilder:
                        (context, controller, focusNode, onFieldSubmitted) {
                          return TextFormField(
                            controller: controller,
                            focusNode: focusNode,
                            onChanged: (_) => _updateCustomer(),
                            decoration: InputDecoration(
                              labelText:
                                  context.tr(
                                    shared.LocaleKeys.commonName,
                                    track: shared.TrackConstants.commonTrack,
                                  ) ??
                                  'Customer Name',
                              border: const OutlineInputBorder(),
                            ),
                          );
                        },
                  ),
                  const SizedBox(height: 8),

                  // Expander Arrow Toggle & Expanded Fields
                  ValueListenableBuilder<bool>(
                    valueListenable: _isExpanderOpenNotifier,
                    builder: (context, isExpanderOpen, _) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: () {
                              _isExpanderOpenNotifier.value = !isExpanderOpen;
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    isExpanderOpen
                                        ? (context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .checkoutHideAdditionalDetails,
                                                track: shared
                                                    .TrackConstants
                                                    .checkoutPageTrack,
                                              ) ??
                                              'Hide Additional Details')
                                        : (context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .checkoutAddEmailAddress,
                                                track: shared
                                                    .TrackConstants
                                                    .checkoutPageTrack,
                                              ) ??
                                              'Add Email & Address'),
                                    style: TextStyle(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Icon(
                                    isExpanderOpen
                                        ? Icons.keyboard_arrow_up
                                        : Icons.keyboard_arrow_down,
                                    color: theme.colorScheme.primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (isExpanderOpen) ...[
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _emailController,
                              focusNode: _emailFocusNode,
                              keyboardType: TextInputType.emailAddress,
                              onChanged: (_) => _updateCustomer(),
                              decoration: InputDecoration(
                                labelText:
                                    context.tr(
                                      shared.LocaleKeys.commonEmailLabel,
                                      track: shared.TrackConstants.commonTrack,
                                    ) ??
                                    'Email Address',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _addressController,
                              focusNode: _addressFocusNode,
                              maxLines: 2,
                              onChanged: (_) => _updateCustomer(),
                              decoration: InputDecoration(
                                labelText:
                                    context.tr(
                                      shared
                                          .LocaleKeys
                                          .checkoutCustomerAddressLabel,
                                      track: shared
                                          .TrackConstants
                                          .checkoutPageTrack,
                                    ) ??
                                    'Customer Address',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),

                  // ── Loyalty Points Redemption Banner ────────────────────────
                  ValueListenableBuilder<
                    ({CustomerLoyaltyEntity? loyalty, bool isApplied})
                  >(
                    valueListenable: _loyaltyNotifier,
                    builder: (context, loyaltyState, _) {
                      final customerLoyalty = loyaltyState.loyalty;
                      final isLoyaltyPointsApplied = loyaltyState.isApplied;
                      if (customerLoyalty == null) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.25,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: theme.colorScheme.primary
                                    .withValues(alpha: 0.15),
                                child: Icon(
                                  Icons.stars_rounded,
                                  color: theme.colorScheme.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .checkoutLoyaltyMemberTier,
                                                track: shared
                                                    .TrackConstants
                                                    .checkoutPageTrack,
                                                params: {
                                                  'tier': customerLoyalty.tier,
                                                },
                                              ) ??
                                              '${customerLoyalty.tier} Member',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: theme.colorScheme.primary,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.primary
                                                .withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            context.tr(
                                                  shared
                                                      .LocaleKeys
                                                      .checkoutLoyaltyPointsValue,
                                                  track: shared
                                                      .TrackConstants
                                                      .checkoutPageTrack,
                                                  params: {
                                                    'points':
                                                        '${customerLoyalty.pointsBalance}',
                                                    'value':
                                                        core.CurrencyFormatter.format(
                                                          value: customerLoyalty
                                                              .discountValueInRupees,
                                                          decimalDigits: 0,
                                                        ),
                                                  },
                                                ) ??
                                                '${customerLoyalty.pointsBalance} pts (${core.CurrencyFormatter.format(value: customerLoyalty.discountValueInRupees, decimalDigits: 0)})',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: theme.colorScheme.primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isLoyaltyPointsApplied
                                          ? (context.tr(
                                                  shared
                                                      .LocaleKeys
                                                      .checkoutLoyaltyAppliedSubtitle,
                                                  track: shared
                                                      .TrackConstants
                                                      .checkoutPageTrack,
                                                ) ??
                                                'Loyalty discount applied to invoice!')
                                          : (context.tr(
                                                  shared
                                                      .LocaleKeys
                                                      .checkoutLoyaltyRedeemSubtitle,
                                                  track: shared
                                                      .TrackConstants
                                                      .checkoutPageTrack,
                                                ) ??
                                                'Redeem available points for discount'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: theme.textTheme.bodySmall?.color
                                            ?.withValues(alpha: 0.7),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (customerLoyalty.pointsBalance > 0 &&
                                  !state.hasPartialPayment)
                                TextButton(
                                  style: TextButton.styleFrom(
                                    backgroundColor: isLoyaltyPointsApplied
                                        ? Colors.red.withValues(alpha: 0.1)
                                        : theme.colorScheme.primary.withValues(
                                            alpha: 0.15,
                                          ),
                                    foregroundColor: isLoyaltyPointsApplied
                                        ? Colors.red
                                        : theme.colorScheme.primary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () {
                                    if (isLoyaltyPointsApplied) {
                                      widget.checkoutBloc.add(
                                        const CheckoutDiscountRemoved(
                                          'loyalty_rewards',
                                        ),
                                      );
                                      _loyaltyNotifier.value = (
                                        loyalty: customerLoyalty,
                                        isApplied: false,
                                      );
                                    } else {
                                      final discountVal =
                                          customerLoyalty.discountValueInRupees;
                                      if (discountVal > 0) {
                                        widget.checkoutBloc.add(
                                          CheckoutDiscountAdded(
                                            checkout.Discount(
                                              id: 'loyalty_rewards',
                                              name:
                                                  context.tr(
                                                    shared
                                                        .LocaleKeys
                                                        .checkoutLoyaltyRewardsName,
                                                    track: shared
                                                        .TrackConstants
                                                        .checkoutPageTrack,
                                                    params: {
                                                      'points':
                                                          '${customerLoyalty.pointsBalance}',
                                                    },
                                                  ) ??
                                                  'Loyalty Rewards (${customerLoyalty.pointsBalance} pts)',
                                              value: discountVal,
                                              isPercentage: false,
                                              isDefaultAdd: false,
                                            ),
                                          ),
                                        );
                                        _loyaltyNotifier.value = (
                                          loyalty: customerLoyalty,
                                          isApplied: true,
                                        );
                                      }
                                    }
                                  },
                                  child: Text(
                                    isLoyaltyPointsApplied
                                        ? (context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .checkoutLoyaltyRemoveBtn,
                                                track: shared
                                                    .TrackConstants
                                                    .checkoutPageTrack,
                                              ) ??
                                              'Remove')
                                        : (context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .checkoutLoyaltyRedeemBtn,
                                                track: shared
                                                    .TrackConstants
                                                    .checkoutPageTrack,
                                              ) ??
                                              'Redeem'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),

                  // Select Payment Mode Header
                  Text(
                    context.tr(
                          shared.LocaleKeys.checkoutSelectPaymentMode,
                          track: shared.TrackConstants.checkoutPageTrack,
                        ) ??
                        'SELECT PAYMENT MODE',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Toggle: Single Method vs Pay Multiple Ways
                  if (shared.LocalManager.instance.getBoolValue(
                    key: shared.PreferencesKeys.enableMultiTenderPayment,
                    defaultValue: true,
                  ))
                    ValueListenableBuilder<bool>(
                      valueListenable: _isMultiTenderNotifier,
                      builder: (context, isMultiTender, _) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SegmentedButton<bool>(
                              segments: [
                                ButtonSegment<bool>(
                                  value: false,
                                  icon: const Icon(Icons.payment, size: 18),
                                  label: Text(
                                    context.tr(
                                          shared
                                              .LocaleKeys
                                              .checkoutSinglePayTab,
                                          track: shared
                                              .TrackConstants
                                              .checkoutPageTrack,
                                        ) ??
                                        'Single Method',
                                  ),
                                ),
                                ButtonSegment<bool>(
                                  value: true,
                                  icon: const Icon(Icons.call_split, size: 18),
                                  label: Text(
                                    context.tr(
                                          shared.LocaleKeys.checkoutMultiPayTab,
                                          track: shared
                                              .TrackConstants
                                              .checkoutPageTrack,
                                        ) ??
                                        'Pay Multiple Ways',
                                  ),
                                ),
                              ],
                              selected: {isMultiTender},
                              onSelectionChanged: (selection) {
                                _isMultiTenderNotifier.value = selection.first;
                              },
                            ),
                            const SizedBox(height: 14),
                            if (isMultiTender)
                              MultiPaymentView(
                                totalDue: amountDue,
                                availableMethods: state.availablePaymentMethods,
                                onPaymentConfirmed: (result) {
                                  widget.checkoutBloc.add(
                                    CheckoutMultiPaymentConfirmed(
                                      entries: result.entries,
                                      note: result.note,
                                    ),
                                  );
                                  final methodLabel = result.entries
                                      .map((e) => e.methodName)
                                      .toSet()
                                      .join(' + ');
                                  _triggerAutoPrintCustomerReceipt(
                                    state,
                                    paymentMethodOverride: methodLabel,
                                    entriesOverride: result.entries,
                                  );
                                  _activeStepNotifier.value =
                                      _PaymentStep.success;
                                },
                              )
                            else ...[
                              // Responsive 2-column Grid of Payment Modes
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisExtent: 70,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                    ),
                                itemCount: enabledMethods.length + 1,
                                itemBuilder: (context, index) {
                                  // Special "+ Add New" Tile at the end
                                  if (index == enabledMethods.length) {
                                    return InkWell(
                                      onTap: () =>
                                          _openPaymentSettings(context),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: theme
                                              .colorScheme
                                              .surfaceContainerHighest
                                              .withValues(alpha: 0.4),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: theme
                                                .colorScheme
                                                .outlineVariant,
                                            style: BorderStyle.solid,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.add_circle_outline,
                                              color: theme.colorScheme.primary,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              context.tr(
                                                    shared
                                                        .LocaleKeys
                                                        .checkoutAddNew,
                                                    track: shared
                                                        .TrackConstants
                                                        .checkoutPageTrack,
                                                  ) ??
                                                  '+ Add New',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color:
                                                    theme.colorScheme.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }

                                  final method = enabledMethods[index];
                                  final isSelected =
                                      selectedMethod?.id == method.id;

                                  return InkWell(
                                    onTap: () {
                                      widget.checkoutBloc.add(
                                        CheckoutPaymentSelected(method),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(12),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? theme.colorScheme.primaryContainer
                                            : theme.colorScheme.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isSelected
                                              ? theme.colorScheme.primary
                                              : theme
                                                    .colorScheme
                                                    .outlineVariant,
                                          width: isSelected ? 2 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            method.icon,
                                            color: isSelected
                                                ? theme.colorScheme.primary
                                                : theme
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              method.name,
                                              style: TextStyle(
                                                fontWeight: isSelected
                                                    ? FontWeight.bold
                                                    : FontWeight.w500,
                                                color: isSelected
                                                    ? theme
                                                          .colorScheme
                                                          .onPrimaryContainer
                                                    : theme
                                                          .colorScheme
                                                          .onSurface,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (isSelected)
                                            Icon(
                                              Icons.check_circle,
                                              color: theme.colorScheme.primary,
                                              size: 20,
                                            ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 24),

                              // Final Confirm Payment Button
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.colorScheme.primary,
                                  foregroundColor: theme.colorScheme.onPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () {
                                  final method = selectedMethod;
                                  if (method == null) return;

                                  if (method.name.toLowerCase().contains(
                                    'cash',
                                  )) {
                                    _activeStepNotifier.value =
                                        _PaymentStep.cash;
                                  } else {
                                    _activeStepNotifier.value =
                                        _PaymentStep.other;
                                  }
                                },
                                child: Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .checkoutConfirmPayment,
                                        track: shared
                                            .TrackConstants
                                            .checkoutPageTrack,
                                        params: {
                                          'amount':
                                              core.CurrencyFormatter.format(
                                                value: amountDue,
                                              ),
                                        },
                                      ) ??
                                      'CONFIRM PAYMENT (${core.CurrencyFormatter.format(value: amountDue)})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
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
}

class CustomerSearchDialog extends StatefulWidget {
  final List<db.Customer> customers;
  final ValueChanged<db.Customer> onCustomerSelected;

  const CustomerSearchDialog({
    super.key,
    required this.customers,
    required this.onCustomerSelected,
  });

  @override
  State<CustomerSearchDialog> createState() => _CustomerSearchDialogState();
}

class _CustomerSearchDialogState extends State<CustomerSearchDialog> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final ValueNotifier<List<db.Customer>> _filteredListNotifier;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _filteredListNotifier = ValueNotifier<List<db.Customer>>(
      List.from(widget.customers),
    );
  }

  @override
  void dispose() {
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _filteredListNotifier.dispose();
    super.dispose();
  }

  Future<void> _onSearchChanged(String query) async {
    final q = query.trim();
    try {
      final customersDao = core.sl<db.CustomersDao>();
      final results = await customersDao.searchCustomers(search: q, limit: 50);
      if (mounted) {
        _filteredListNotifier.value = results ?? [];
      }
    } catch (_) {
      final qLower = q.toLowerCase();
      if (mounted) {
        _filteredListNotifier.value = widget.customers.where((c) {
          final name = (c.name ?? '').toLowerCase();
          final phone = (c.phoneNumber ?? '').toLowerCase();
          return name.contains(qLower) || phone.contains(qLower);
        }).toList();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, textValue, _) {
              return TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                autofocus: true,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText:
                      context.tr(
                        shared.LocaleKeys.checkoutSearchCustomerHint,
                        track: shared.TrackConstants.checkoutPageTrack,
                      ) ??
                      'Search by name or mobile number...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: textValue.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  border: const OutlineInputBorder(),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 300,
            child: ValueListenableBuilder<List<db.Customer>>(
              valueListenable: _filteredListNotifier,
              builder: (context, filteredList, _) {
                if (filteredList.isEmpty) {
                  return Center(
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.checkoutNoCustomersFound,
                            track: shared.TrackConstants.checkoutPageTrack,
                          ) ??
                          'No customers found',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  addAutomaticKeepAlives: false,
                  addRepaintBoundaries: true,
                  itemCount: filteredList.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final customer = filteredList[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          Icons.person,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      title: Text(
                        customer.name ?? 'Unknown Customer',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(customer.phoneNumber ?? 'No Phone'),
                      onTap: () => widget.onCustomerSelected(customer),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
