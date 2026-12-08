part of 'checkout_bloc.dart';

class CheckoutState extends Equatable {
  final String? orderId;
  final int? lastCreatedInvoiceId;
  final bool isLoading;
  final bool isSubmittingPayment;
  final bool isOrderCompleted;
  final String? errorMessage;
  final List<CartItem> cartItems;
  final List<Tax> appliedTaxes;
  final List<Discount> appliedDiscounts;
  final List<ExtraCharge> appliedOtherCharges;
  final List<PaymentMethod> availablePaymentMethods;
  final PaymentMethod? selectedPaymentMethod;
  final CustomerDetails customerDetails;
  final bool isRoundOffEnabled;
  final double customTipAmount;
  final double? tipPercentage;
  final double paidSoFar;
  final List<PaymentTenderEntry> recordedPayments;
  final SplitBillSession? splitSession;
  final CheckoutSummary summary;

  const CheckoutState({
    this.orderId,
    this.lastCreatedInvoiceId,
    this.isLoading = false,
    this.isSubmittingPayment = false,
    this.isOrderCompleted = false,
    this.errorMessage,
    required this.cartItems,
    required this.appliedTaxes,
    required this.appliedDiscounts,
    required this.appliedOtherCharges,
    required this.availablePaymentMethods,
    this.selectedPaymentMethod,
    required this.customerDetails,
    required this.isRoundOffEnabled,
    this.customTipAmount = 0.0,
    this.tipPercentage,
    this.paidSoFar = 0.0,
    this.recordedPayments = const [],
    this.splitSession,
    required this.summary,
  });

  factory CheckoutState.initial() {
    final defaultMethods = [
      const PaymentMethod(
        id: 'cash',
        name: 'Cash',
        icon: Icons.payments,
        isEnabled: true,
      ),
      const PaymentMethod(
        id: 'debit_card',
        name: 'Debit Card',
        icon: Icons.credit_card,
        isEnabled: true,
      ),
      const PaymentMethod(
        id: 'credit_card',
        name: 'Credit Card',
        icon: Icons.credit_card,
        isEnabled: true,
      ),
      const PaymentMethod(
        id: 'credit',
        name: 'Credit',
        icon: Icons.account_balance_wallet,
        isEnabled: true,
      ),
      const PaymentMethod(
        id: 'upi',
        name: 'UPI',
        icon: Icons.qr_code,
        isEnabled: true,
      ),
      const PaymentMethod(
        id: 'bitcoin',
        name: 'Bitcoin',
        icon: Icons.currency_bitcoin,
        isEnabled: true,
      ),
    ];

    return CheckoutState(
      cartItems: const [],
      appliedTaxes: const [],
      appliedDiscounts: const [],
      appliedOtherCharges: const [],
      availablePaymentMethods: defaultMethods,
      selectedPaymentMethod: defaultMethods.first,
      customerDetails: const CustomerDetails(),
      isRoundOffEnabled: false,
      customTipAmount: 0.0,
      tipPercentage: null,
      paidSoFar: 0.0,
      recordedPayments: const [],
      splitSession: null,
      summary: CheckoutSummary.empty(),
    );
  }

  int get totalItemCount => cartItems.length;

  int get totalUnitCount {
    int total = 0;
    for (final item in cartItems) {
      total += item.quantity;
    }
    return total;
  }

  double get remainingDue {
    final diff = summary.grandTotal - paidSoFar;
    if (diff <= 0.009) return 0.0;
    return (diff * 100).round() / 100.0;
  }

  bool get hasPartialPayment => paidSoFar > 0.009;

  CheckoutState copyWith({
    String? orderId,
    int? lastCreatedInvoiceId,
    bool? isLoading,
    bool? isSubmittingPayment,
    bool? isOrderCompleted,
    String? errorMessage,
    List<CartItem>? cartItems,
    List<Tax>? appliedTaxes,
    List<Discount>? appliedDiscounts,
    List<ExtraCharge>? appliedOtherCharges,
    List<PaymentMethod>? availablePaymentMethods,
    PaymentMethod? selectedPaymentMethod,
    CustomerDetails? customerDetails,
    bool? isRoundOffEnabled,
    double? customTipAmount,
    double? tipPercentage,
    bool clearTipPercentage = false,
    double? paidSoFar,
    List<PaymentTenderEntry>? recordedPayments,
    SplitBillSession? splitSession,
    bool clearSplitSession = false,
    CheckoutSummary? summary,
  }) {
    return CheckoutState(
      orderId: orderId ?? this.orderId,
      lastCreatedInvoiceId: lastCreatedInvoiceId ?? this.lastCreatedInvoiceId,
      isLoading: isLoading ?? this.isLoading,
      isSubmittingPayment: isSubmittingPayment ?? this.isSubmittingPayment,
      isOrderCompleted: isOrderCompleted ?? this.isOrderCompleted,
      errorMessage: errorMessage,
      cartItems: cartItems ?? this.cartItems,
      appliedTaxes: appliedTaxes ?? this.appliedTaxes,
      appliedDiscounts: appliedDiscounts ?? this.appliedDiscounts,
      appliedOtherCharges: appliedOtherCharges ?? this.appliedOtherCharges,
      availablePaymentMethods:
          availablePaymentMethods ?? this.availablePaymentMethods,
      selectedPaymentMethod:
          selectedPaymentMethod ?? this.selectedPaymentMethod,
      customerDetails: customerDetails ?? this.customerDetails,
      isRoundOffEnabled: isRoundOffEnabled ?? this.isRoundOffEnabled,
      customTipAmount: customTipAmount ?? this.customTipAmount,
      tipPercentage: clearTipPercentage
          ? null
          : (tipPercentage ?? this.tipPercentage),
      paidSoFar: paidSoFar ?? this.paidSoFar,
      recordedPayments: recordedPayments ?? this.recordedPayments,
      splitSession: clearSplitSession
          ? null
          : (splitSession ?? this.splitSession),
      summary: summary ?? this.summary,
    );
  }

  @override
  List<Object?> get props => [
    orderId,
    lastCreatedInvoiceId,
    isLoading,
    isSubmittingPayment,
    isOrderCompleted,
    errorMessage,
    cartItems,
    appliedTaxes,
    appliedDiscounts,
    appliedOtherCharges,
    availablePaymentMethods,
    selectedPaymentMethod,
    customerDetails,
    isRoundOffEnabled,
    customTipAmount,
    tipPercentage,
    paidSoFar,
    recordedPayments,
    splitSession,
    summary,
  ];
}
