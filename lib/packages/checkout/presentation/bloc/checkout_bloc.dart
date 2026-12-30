import 'dart:async';
import 'dart:convert';

import 'package:coozy_the_cafe/packages/activity_tracking/coozy_activity_tracking.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/entities/cart_item.dart';
import '../../domain/entities/checkout_summary.dart';
import '../../domain/entities/customer_details.dart';
import '../../domain/entities/discount.dart';
import '../../domain/entities/extra_charge.dart';
import '../../domain/entities/payment_method.dart';
import '../../domain/entities/payment_tender_entry.dart';
import '../../domain/entities/split_bill_models.dart';
import '../../domain/entities/tax.dart';
import '../../domain/usecases/checkout_calculator.dart';
import '../../domain/usecases/get_order_checkout_data.dart';
import '../../domain/usecases/split_bill_calculator.dart';

import 'package:drift/drift.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/customer/domain/usecases/customer_usecases.dart';

part 'checkout_event.dart';
part 'checkout_state.dart';

class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  final CheckoutCalculator calculator;
  final SplitBillCalculator splitCalculator;
  final GetOrderCheckoutData? getOrderCheckoutData;

  CheckoutBloc({
    this.calculator = const CheckoutCalculator(),
    this.splitCalculator = const SplitBillCalculator(),
    this.getOrderCheckoutData,
  }) : super(CheckoutState.initial()) {
    on<CheckoutStarted>(_onStarted);
    on<CheckoutFetchStarted>(_onFetchStarted);
    on<CheckoutItemAdded>(_onItemAdded);

    on<CheckoutItemUpdated>(_onItemUpdated);
    on<CheckoutItemRemoved>(_onItemRemoved);
    on<CheckoutTaxAdded>(_onTaxAdded);
    on<CheckoutTaxRemoved>(_onTaxRemoved);
    on<CheckoutDiscountAdded>(_onDiscountAdded);
    on<CheckoutDiscountRemoved>(_onDiscountRemoved);
    on<CheckoutOtherChargeAdded>(_onOtherChargeAdded);
    on<CheckoutOtherChargeRemoved>(_onOtherChargeRemoved);
    on<CheckoutRoundOffToggled>(_onRoundOffToggled);
    on<CheckoutTipUpdated>(_onTipUpdated);
    on<CheckoutCleared>(_onCleared);
    on<CheckoutOrderDeleted>(_onOrderDeleted);
    on<CheckoutCustomerDetailsUpdated>(_onCustomerDetailsUpdated);
    on<CheckoutPaymentMethodAdded>(_onPaymentMethodAdded);
    on<CheckoutPaymentMethodToggled>(_onPaymentMethodToggled);
    on<CheckoutPaymentSelected>(_onPaymentSelected);
    on<CheckoutPaymentConfirmed>(_onPaymentConfirmed);
    on<CheckoutMultiPaymentConfirmed>(_onMultiPaymentConfirmed);
    on<CheckoutSplitSessionStarted>(_onSplitSessionStarted);
    on<CheckoutSplitModeChanged>(_onSplitModeChanged);
    on<CheckoutSplitGuestCountChanged>(_onSplitGuestCountChanged);
    on<CheckoutSplitItemQuantityUpdated>(_onSplitItemQuantityUpdated);
    on<CheckoutSplitAssignRemainingToGuest>(_onSplitAssignRemainingToGuest);
    on<CheckoutSplitGuestPaymentConfirmed>(_onSplitGuestPaymentConfirmed);
    on<CheckoutSplitSessionCleared>(_onSplitSessionCleared);
  }

  void _onStarted(CheckoutStarted event, Emitter<CheckoutState> emit) {
    _recalculateAndEmit(emit, state);
  }

  Future<void> _onFetchStarted(
    CheckoutFetchStarted event,
    Emitter<CheckoutState> emit,
  ) async {
    emit(
      state.copyWith(
        isLoading: true,
        isSubmittingPayment: false,
        isOrderCompleted: false,
        orderId: event.orderId,
        errorMessage: null,
      ),
    );

    // Load default taxes, discounts, and extra charges from DB
    List<Tax> defaultTaxes = [];
    List<Discount> defaultDiscounts = [];
    List<ExtraCharge> defaultExtraCharges = [];

    try {
      final db = sl<CoozyDatabase>();
      final dbTaxes = await (db.select(
        db.taxesTable,
      )..where((t) => t.isDefaultAdd.equals(true))).get();
      defaultTaxes = dbTaxes
          .map(
            (t) => Tax(
              id: t.id.toString(),
              name: t.name,
              ratePercent: t.ratePercent,
              isDefaultAdd: t.isDefaultAdd,
            ),
          )
          .toList();

      final dbDiscounts = await (db.select(
        db.discountsTable,
      )..where((d) => d.isDefaultAdd.equals(true))).get();
      defaultDiscounts = dbDiscounts
          .map(
            (d) => Discount(
              id: d.id.toString(),
              name: d.name,
              value: d.value,
              isPercentage: d.isPercentage,
              isDefaultAdd: d.isDefaultAdd,
            ),
          )
          .toList();

      final dbCharges = await (db.select(
        db.extraChargesTable,
      )..where((c) => c.isDefaultAdd.equals(true))).get();
      defaultExtraCharges = dbCharges
          .map(
            (c) => ExtraCharge(
              id: c.id.toString(),
              name: c.name,
              value: c.value,
              isPercentage: c.isPercentage,
              isDefaultAdd: c.isDefaultAdd,
            ),
          )
          .toList();
    } catch (_) {}

    if (getOrderCheckoutData == null) {
      // Fallback if no remote/local repository provided
      emit(
        state.copyWith(
          isLoading: false,
          appliedTaxes: defaultTaxes.isNotEmpty
              ? defaultTaxes
              : state.appliedTaxes,
          appliedDiscounts: defaultDiscounts.isNotEmpty
              ? defaultDiscounts
              : state.appliedDiscounts,
          appliedOtherCharges: defaultExtraCharges.isNotEmpty
              ? defaultExtraCharges
              : state.appliedOtherCharges,
        ),
      );
      _recalculateAndEmit(emit, state);
      return;
    }

    final result = await getOrderCheckoutData!.call(event.orderId);

    // Check if this order already has partial payment / split bill progress saved
    double restoredTipAmount = 0.0;
    double? restoredTipPercentage;
    bool? restoredRoundOff;
    List<Tax>? restoredTaxes;
    List<Discount>? restoredDiscounts;
    List<ExtraCharge>? restoredCharges;
    double restoredPaidSoFar = 0.0;
    List<PaymentTenderEntry> restoredRecordedPayments = const [];
    SplitBillSession? restoredSplitSession;
    int? existingInvoiceId;

    final parsedOrderId = int.tryParse(event.orderId);
    if (parsedOrderId != null) {
      try {
        final db = sl<CoozyDatabase>();
        final existingOrder = await (db.select(
          db.ordersTable,
        )..where((t) => t.id.equals(parsedOrderId))).getSingleOrNull();
        final existingInv = await db.invoicesDao.getInvoiceByOrderId(
          parsedOrderId,
        );
        if (existingOrder != null &&
            existingInv != null &&
            (existingOrder.status ?? '').toLowerCase() != 'completed') {
          existingInvoiceId = existingInv.id;
          final txRows = await db.invoicesDao.getPaymentTransactionsByInvoiceId(
            existingInv.id,
          );
          if (txRows.isNotEmpty) {
            restoredRecordedPayments = txRows
                .map(
                  (tx) => PaymentTenderEntry(
                    id: 'tx_${tx.id}',
                    methodId: (tx.paymentMethodName ?? 'cash')
                        .toLowerCase()
                        .replaceAll(' ', '_'),
                    methodName: tx.paymentMethodName ?? 'Cash',
                    appliedAmount: tx.amount ?? 0.0,
                    note: tx.transactionReference,
                  ),
                )
                .toList();
            restoredPaidSoFar = restoredRecordedPayments.fold(
              0.0,
              (sum, e) => sum + e.appliedAmount,
            );
          }

          if (existingInv.paymentMethodDetails != null &&
              existingInv.paymentMethodDetails!.trim().isNotEmpty) {
            final decoded = jsonDecode(existingInv.paymentMethodDetails!);
            if (decoded is Map<String, dynamic>) {
              restoredTipAmount =
                  (decoded['tipAmount'] as num?)?.toDouble() ?? 0.0;
              restoredTipPercentage = (decoded['tipPercentage'] as num?)
                  ?.toDouble();
              if (decoded['roundingAmount'] != null &&
                  ((decoded['roundingAmount'] as num).toDouble()).abs() >
                      0.0001) {
                restoredRoundOff = true;
              }
              if (decoded['taxDetails'] is List) {
                restoredTaxes = (decoded['taxDetails'] as List)
                    .whereType<Map>()
                    .map(
                      (t) => Tax(
                        id: 'restored_tax_${t['name']}',
                        name: t['name']?.toString() ?? 'Tax',
                        ratePercent:
                            (t['ratePercent'] as num?)?.toDouble() ?? 0.0,
                      ),
                    )
                    .toList();
              }
              if (decoded['discountDetails'] is List) {
                restoredDiscounts = (decoded['discountDetails'] as List)
                    .whereType<Map>()
                    .map(
                      (d) => Discount(
                        id: 'restored_disc_${d['name']}',
                        name: d['name']?.toString() ?? 'Discount',
                        value: (d['amount'] as num?)?.toDouble() ?? 0.0,
                        isPercentage: false,
                      ),
                    )
                    .toList();
              }
              if (decoded['chargeDetails'] is List) {
                restoredCharges = (decoded['chargeDetails'] as List)
                    .whereType<Map>()
                    .map(
                      (c) => ExtraCharge(
                        id: 'restored_chg_${c['name']}',
                        name: c['name']?.toString() ?? 'Charge',
                        value: (c['amount'] as num?)?.toDouble() ?? 0.0,
                        isPercentage: false,
                      ),
                    )
                    .toList();
              }
              if (decoded['paymentSplits'] is List &&
                  (decoded['paymentSplits'] as List).isNotEmpty) {
                restoredRecordedPayments = (decoded['paymentSplits'] as List)
                    .whereType<Map>()
                    .map(
                      (p) => PaymentTenderEntry.fromJson(
                        Map<String, dynamic>.from(p),
                      ),
                    )
                    .toList();
                restoredPaidSoFar = restoredRecordedPayments.fold(
                  0.0,
                  (sum, e) => sum + e.appliedAmount,
                );
              }
              if (decoded['splitBillSession'] is Map) {
                restoredSplitSession = SplitBillSession.fromJson(
                  Map<String, dynamic>.from(decoded['splitBillSession'] as Map),
                );
              }
            }
          }
        }
      } catch (_) {}
    }

    result.fold(
      (failure) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: failure.message,
            appliedTaxes: defaultTaxes.isNotEmpty
                ? defaultTaxes
                : state.appliedTaxes,
            appliedDiscounts: defaultDiscounts.isNotEmpty
                ? defaultDiscounts
                : state.appliedDiscounts,
            appliedOtherCharges: defaultExtraCharges.isNotEmpty
                ? defaultExtraCharges
                : state.appliedOtherCharges,
          ),
        );
      },
      (data) {
        final newState = state.copyWith(
          isLoading: false,
          lastCreatedInvoiceId: existingInvoiceId ?? state.lastCreatedInvoiceId,
          cartItems: data.items,
          customerDetails: data.customerDetails,
          appliedTaxes:
              restoredTaxes ??
              (defaultTaxes.isNotEmpty ? defaultTaxes : state.appliedTaxes),
          appliedDiscounts:
              restoredDiscounts ??
              (defaultDiscounts.isNotEmpty
                  ? defaultDiscounts
                  : state.appliedDiscounts),
          appliedOtherCharges:
              restoredCharges ??
              (defaultExtraCharges.isNotEmpty
                  ? defaultExtraCharges
                  : state.appliedOtherCharges),
          isRoundOffEnabled: restoredRoundOff ?? state.isRoundOffEnabled,
          customTipAmount: restoredTipAmount,
          tipPercentage: restoredTipPercentage,
          clearTipPercentage: restoredTipPercentage == null,
          paidSoFar: (restoredPaidSoFar * 100).round() / 100.0,
          recordedPayments: restoredRecordedPayments,
          splitSession: restoredSplitSession,
          clearSplitSession: restoredSplitSession == null,
        );
        _recalculateAndEmit(emit, newState);
      },
    );
  }

  void _onItemAdded(CheckoutItemAdded event, Emitter<CheckoutState> emit) {
    if (state.hasPartialPayment) return;
    final updatedCart = List<CartItem>.from(state.cartItems);
    final index = updatedCart.indexWhere((i) => i.id == event.item.id);
    if (index >= 0) {
      final existing = updatedCart[index];
      updatedCart[index] = existing.copyWith(
        quantity: existing.quantity + event.item.quantity,
      );
    } else {
      updatedCart.add(event.item);
    }
    _recalculateAndEmit(emit, state.copyWith(cartItems: updatedCart));
    _persistOrderCart(state.orderId, updatedCart);
  }

  void _onItemUpdated(CheckoutItemUpdated event, Emitter<CheckoutState> emit) {
    if (state.hasPartialPayment) return;
    final updatedCart = List<CartItem>.from(state.cartItems);
    final index = updatedCart.indexWhere((i) => i.id == event.item.id);
    if (index >= 0) {
      if (event.item.quantity <= 0) {
        updatedCart.removeAt(index);
      } else {
        updatedCart[index] = event.item;
      }
      _recalculateAndEmit(emit, state.copyWith(cartItems: updatedCart));
      _persistOrderCart(state.orderId, updatedCart);
    }
  }

  void _onItemRemoved(CheckoutItemRemoved event, Emitter<CheckoutState> emit) {
    if (state.hasPartialPayment) return;
    final updatedCart = state.cartItems
        .where((i) => i.id != event.itemId)
        .toList();
    _recalculateAndEmit(emit, state.copyWith(cartItems: updatedCart));
    _persistOrderCart(state.orderId, updatedCart);
  }

  Future<void> _persistOrderCart(
    String? orderIdStr,
    List<CartItem> cartItems,
  ) async {
    if (orderIdStr == null || orderIdStr.isEmpty) return;
    final orderId = int.tryParse(orderIdStr);
    if (orderId == null) return;

    try {
      final db = sl<CoozyDatabase>();
      await db.transaction(() async {
        await (db.delete(
          db.orderItemsTable,
        )..where((t) => t.orderId.equals(orderId))).go();

        for (final cartItem in cartItems) {
          final isVar = cartItem.id.startsWith('var_');
          final rawIdStr = cartItem.id
              .replaceAll('var_', '')
              .replaceAll('item_', '');
          final idInt = int.tryParse(rawIdStr);

          await db
              .into(db.orderItemsTable)
              .insert(
                OrderItemsTableCompanion.insert(
                  orderId: Value(orderId),
                  itemId: Value(idInt),
                  menuItemId: Value(isVar ? null : idInt),
                  selectedVariationId: Value(isVar ? idInt : null),
                  isMenuItem: Value(!isVar),
                  quantity: Value(cartItem.quantity),
                  sellingPrice: Value(cartItem.unitPrice),
                  status: const Value('newOrder'),
                  creationDate: Value(DateTime.now().toUtc().toIso8601String()),
                ),
              );
        }
      });
    } catch (_) {}
  }

  Future<void> _onTaxAdded(
    CheckoutTaxAdded event,
    Emitter<CheckoutState> emit,
  ) async {
    final updated = List<Tax>.from(state.appliedTaxes)..add(event.tax);
    _recalculateAndEmit(emit, state.copyWith(appliedTaxes: updated));

    try {
      final db = sl<CoozyDatabase>();
      final existing = await (db.select(
        db.taxesTable,
      )..where((t) => t.name.equals(event.tax.name))).getSingleOrNull();

      if (existing != null) {
        await (db.update(
          db.taxesTable,
        )..where((t) => t.id.equals(existing.id))).write(
          TaxesTableCompanion(
            ratePercent: Value(event.tax.ratePercent),
            isDefaultAdd: Value(event.tax.isDefaultAdd),
          ),
        );
      } else {
        await db
            .into(db.taxesTable)
            .insert(
              TaxesTableCompanion.insert(
                name: event.tax.name,
                ratePercent: event.tax.ratePercent,
                isDefaultAdd: Value(event.tax.isDefaultAdd),
              ),
            );
      }
    } catch (_) {}
  }

  Future<void> _onTaxRemoved(
    CheckoutTaxRemoved event,
    Emitter<CheckoutState> emit,
  ) async {
    final removedTax = state.appliedTaxes.firstWhere(
      (t) => t.id == event.taxId,
      orElse: () => const Tax(id: '', name: '', ratePercent: 0),
    );
    final updated = state.appliedTaxes
        .where((t) => t.id != event.taxId)
        .toList();
    _recalculateAndEmit(emit, state.copyWith(appliedTaxes: updated));

    if (removedTax.name.isNotEmpty) {
      try {
        final db = sl<CoozyDatabase>();
        await (db.update(db.taxesTable)
              ..where((t) => t.name.equals(removedTax.name)))
            .write(const TaxesTableCompanion(isDefaultAdd: Value(false)));
      } catch (_) {}
    }
  }

  Future<void> _onDiscountAdded(
    CheckoutDiscountAdded event,
    Emitter<CheckoutState> emit,
  ) async {
    final updated = List<Discount>.from(state.appliedDiscounts)
      ..add(event.discount);
    _recalculateAndEmit(emit, state.copyWith(appliedDiscounts: updated));

    try {
      final db = sl<CoozyDatabase>();
      final existing = await (db.select(
        db.discountsTable,
      )..where((d) => d.name.equals(event.discount.name))).getSingleOrNull();

      if (existing != null) {
        await (db.update(
          db.discountsTable,
        )..where((d) => d.id.equals(existing.id))).write(
          DiscountsTableCompanion(
            value: Value(event.discount.value),
            isPercentage: Value(event.discount.isPercentage),
            isDefaultAdd: Value(event.discount.isDefaultAdd),
          ),
        );
      } else {
        await db
            .into(db.discountsTable)
            .insert(
              DiscountsTableCompanion.insert(
                name: event.discount.name,
                value: event.discount.value,
                isPercentage: Value(event.discount.isPercentage),
                isDefaultAdd: Value(event.discount.isDefaultAdd),
              ),
            );
      }
    } catch (_) {}
  }

  Future<void> _onDiscountRemoved(
    CheckoutDiscountRemoved event,
    Emitter<CheckoutState> emit,
  ) async {
    final removedDiscount = state.appliedDiscounts.firstWhere(
      (d) => d.id == event.discountId,
      orElse: () => const Discount(id: '', name: '', value: 0),
    );
    final updated = state.appliedDiscounts
        .where((d) => d.id != event.discountId)
        .toList();
    _recalculateAndEmit(emit, state.copyWith(appliedDiscounts: updated));

    if (removedDiscount.name.isNotEmpty) {
      try {
        final db = sl<CoozyDatabase>();
        await (db.update(db.discountsTable)
              ..where((d) => d.name.equals(removedDiscount.name)))
            .write(const DiscountsTableCompanion(isDefaultAdd: Value(false)));
      } catch (_) {}
    }
  }

  Future<void> _onOtherChargeAdded(
    CheckoutOtherChargeAdded event,
    Emitter<CheckoutState> emit,
  ) async {
    final updated = List<ExtraCharge>.from(state.appliedOtherCharges)
      ..add(event.extraCharge);
    _recalculateAndEmit(emit, state.copyWith(appliedOtherCharges: updated));

    try {
      final db = sl<CoozyDatabase>();
      final existing = await (db.select(
        db.extraChargesTable,
      )..where((c) => c.name.equals(event.extraCharge.name))).getSingleOrNull();

      if (existing != null) {
        await (db.update(
          db.extraChargesTable,
        )..where((c) => c.id.equals(existing.id))).write(
          ExtraChargesTableCompanion(
            value: Value(event.extraCharge.value),
            isPercentage: Value(event.extraCharge.isPercentage),
            isDefaultAdd: Value(event.extraCharge.isDefaultAdd),
          ),
        );
      } else {
        await db
            .into(db.extraChargesTable)
            .insert(
              ExtraChargesTableCompanion.insert(
                name: event.extraCharge.name,
                value: event.extraCharge.value,
                isPercentage: Value(event.extraCharge.isPercentage),
                isDefaultAdd: Value(event.extraCharge.isDefaultAdd),
              ),
            );
      }
    } catch (_) {}
  }

  Future<void> _onOtherChargeRemoved(
    CheckoutOtherChargeRemoved event,
    Emitter<CheckoutState> emit,
  ) async {
    final removedCharge = state.appliedOtherCharges.firstWhere(
      (c) => c.id == event.chargeId,
      orElse: () => const ExtraCharge(id: '', name: '', value: 0),
    );
    final updated = state.appliedOtherCharges
        .where((c) => c.id != event.chargeId)
        .toList();
    _recalculateAndEmit(emit, state.copyWith(appliedOtherCharges: updated));

    if (removedCharge.name.isNotEmpty) {
      try {
        final db = sl<CoozyDatabase>();
        await (db.update(
          db.extraChargesTable,
        )..where((c) => c.name.equals(removedCharge.name))).write(
          const ExtraChargesTableCompanion(isDefaultAdd: Value(false)),
        );
      } catch (_) {}
    }
  }

  void _onRoundOffToggled(
    CheckoutRoundOffToggled event,
    Emitter<CheckoutState> emit,
  ) {
    final newValue = !state.isRoundOffEnabled;
    _recalculateAndEmit(emit, state.copyWith(isRoundOffEnabled: newValue));
  }

  void _onTipUpdated(CheckoutTipUpdated event, Emitter<CheckoutState> emit) {
    if (state.hasPartialPayment) return;
    if (event.clearTip) {
      _recalculateAndEmit(
        emit,
        state.copyWith(customTipAmount: 0.0, clearTipPercentage: true),
      );
      return;
    }

    if (event.tipPercentage != null) {
      _recalculateAndEmit(
        emit,
        state.copyWith(
          customTipAmount: 0.0,
          tipPercentage: event.tipPercentage,
        ),
      );
      return;
    }

    final safeCustom = (event.customTipAmount ?? 0.0) > 0
        ? event.customTipAmount!
        : 0.0;
    _recalculateAndEmit(
      emit,
      state.copyWith(customTipAmount: safeCustom, clearTipPercentage: true),
    );
  }

  void _onCleared(CheckoutCleared event, Emitter<CheckoutState> emit) {
    _recalculateAndEmit(
      emit,
      state.copyWith(
        cartItems: [],
        appliedTaxes: [],
        appliedDiscounts: [],
        appliedOtherCharges: [],
        isRoundOffEnabled: false,
        customTipAmount: 0.0,
        clearTipPercentage: true,
        paidSoFar: 0.0,
        recordedPayments: const [],
        isSubmittingPayment: false,
        isOrderCompleted: false,
        clearSplitSession: true,
      ),
    );
  }

  Future<void> _onOrderDeleted(
    CheckoutOrderDeleted event,
    Emitter<CheckoutState> emit,
  ) async {
    final orderIdStr = state.orderId;
    final orderId = orderIdStr != null ? int.tryParse(orderIdStr) : null;
    if (orderId != null) {
      try {
        final db = sl<CoozyDatabase>();
        await db.ordersDao.permanentlyDeleteOrder(orderId);
        unawaited(
          ActivityTracker.recordBestEffort(
            operationType: ActivityOperationType.delete,
            module: ActivityModule.checkout.dbKey,
            entityType: 'order',
            entityId: '$orderId',
            title: 'Deleted order at checkout (#$orderId)',
            summary: 'Order #$orderId permanently removed from checkout.',
          ),
        );
      } catch (_) {}
    }

    _recalculateAndEmit(
      emit,
      state.copyWith(
        cartItems: [],
        appliedTaxes: [],
        appliedDiscounts: [],
        appliedOtherCharges: [],
        isRoundOffEnabled: false,
        customTipAmount: 0.0,
        clearTipPercentage: true,
        paidSoFar: 0.0,
        recordedPayments: const [],
        isSubmittingPayment: false,
        isOrderCompleted: true,
        clearSplitSession: true,
      ),
    );
  }

  void _onCustomerDetailsUpdated(
    CheckoutCustomerDetailsUpdated event,
    Emitter<CheckoutState> emit,
  ) {
    emit(state.copyWith(customerDetails: event.customerDetails));
  }

  void _onPaymentMethodAdded(
    CheckoutPaymentMethodAdded event,
    Emitter<CheckoutState> emit,
  ) {
    final updatedMethods = List<PaymentMethod>.from(
      state.availablePaymentMethods,
    )..add(event.method);
    emit(state.copyWith(availablePaymentMethods: updatedMethods));
  }

  void _onPaymentMethodToggled(
    CheckoutPaymentMethodToggled event,
    Emitter<CheckoutState> emit,
  ) {
    final updatedMethods = state.availablePaymentMethods.map((m) {
      if (m.id == event.methodId) {
        return m.copyWith(isEnabled: !m.isEnabled);
      }
      return m;
    }).toList();

    PaymentMethod? currentSelected = state.selectedPaymentMethod;
    if (currentSelected != null && currentSelected.id == event.methodId) {
      final updatedSel = updatedMethods.firstWhere(
        (m) => m.id == event.methodId,
      );
      if (!updatedSel.isEnabled) {
        currentSelected = updatedMethods.firstWhere(
          (m) => m.isEnabled,
          orElse: () => updatedMethods.first,
        );
      }
    }

    emit(
      state.copyWith(
        availablePaymentMethods: updatedMethods,
        selectedPaymentMethod: currentSelected,
      ),
    );
  }

  void _onPaymentSelected(
    CheckoutPaymentSelected event,
    Emitter<CheckoutState> emit,
  ) {
    emit(state.copyWith(selectedPaymentMethod: event.method));
  }

  Future<void> _onPaymentConfirmed(
    CheckoutPaymentConfirmed event,
    Emitter<CheckoutState> emit,
  ) async {
    final paymentMethod = state.selectedPaymentMethod;
    final paymentName = paymentMethod?.name ?? 'Cash';
    final methodId = paymentMethod?.id ?? 'cash';
    final amountToApply = state.hasPartialPayment
        ? state.remainingDue
        : state.summary.grandTotal;
    final cashReceived = event.cashReceived ?? 0.0;
    final changeAmount = event.changeAmount ?? 0.0;

    final entry = PaymentTenderEntry(
      id: 'tender_${DateTime.now().microsecondsSinceEpoch}',
      methodId: methodId,
      methodName: paymentName,
      appliedAmount: amountToApply,
      cashReceived: cashReceived,
      changeAmount: changeAmount,
      note: event.note,
    );

    await _persistCheckoutPayments(
      emit: emit,
      newEntries: [entry],
      forceComplete: true,
      note: event.note,
    );
  }

  Future<void> _onMultiPaymentConfirmed(
    CheckoutMultiPaymentConfirmed event,
    Emitter<CheckoutState> emit,
  ) async {
    if (event.entries.isEmpty) return;
    await _persistCheckoutPayments(
      emit: emit,
      newEntries: event.entries,
      forceComplete: true,
      note: event.note,
    );
  }

  void _onSplitSessionStarted(
    CheckoutSplitSessionStarted event,
    Emitter<CheckoutState> emit,
  ) {
    final existing = state.splitSession;
    if (state.hasPartialPayment ||
        (existing != null && existing.hasAnyPaidShare)) {
      return;
    }

    final session = event.mode == SplitMode.equal
        ? splitCalculator.buildEqualSession(
            grandTotal: state.summary.grandTotal,
            guestCount: event.guestCount,
          )
        : splitCalculator.recalculateByItemsSession(
            cartItems: state.cartItems,
            summary: state.summary,
            guestCount: event.guestCount,
            currentShares: const [],
          );
    emit(state.copyWith(splitSession: session));
  }

  void _onSplitModeChanged(
    CheckoutSplitModeChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final current = state.splitSession;
    if (current != null && current.hasAnyPaidShare) return;

    final guestCount = current?.guestCount ?? 2;
    final session = event.mode == SplitMode.equal
        ? splitCalculator.buildEqualSession(
            grandTotal: state.summary.grandTotal,
            guestCount: guestCount,
          )
        : splitCalculator.recalculateByItemsSession(
            cartItems: state.cartItems,
            summary: state.summary,
            guestCount: guestCount,
            currentShares: const [],
          );
    emit(state.copyWith(splitSession: session));
  }

  void _onSplitGuestCountChanged(
    CheckoutSplitGuestCountChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final current = state.splitSession;
    if (current == null) return;
    int lastPaidIndex = -1;
    for (int i = 0; i < current.shares.length; i++) {
      if (current.shares[i].isPaid) {
        lastPaidIndex = i;
      }
    }
    final minCount = (lastPaidIndex + 1) > 2 ? (lastPaidIndex + 1) : 2;
    final targetCount = event.guestCount < minCount
        ? minCount
        : event.guestCount;

    if (current.mode == SplitMode.equal) {
      if (current.hasAnyPaidShare) return;
      final session = splitCalculator.buildEqualSession(
        grandTotal: state.summary.grandTotal,
        guestCount: targetCount,
      );
      emit(state.copyWith(splitSession: session));
    } else {
      final session = splitCalculator.recalculateByItemsSession(
        cartItems: state.cartItems,
        summary: state.summary,
        guestCount: targetCount,
        currentShares: current.shares,
      );
      emit(state.copyWith(splitSession: session));
    }
  }

  void _onSplitItemQuantityUpdated(
    CheckoutSplitItemQuantityUpdated event,
    Emitter<CheckoutState> emit,
  ) {
    final current = state.splitSession;
    if (current == null || current.mode != SplitMode.byItems) return;
    if (event.guestIndex < 0 || event.guestIndex >= current.shares.length) {
      return;
    }
    if (current.shares[event.guestIndex].isPaid) return;

    final cartItem = state.cartItems.cast<CartItem?>().firstWhere(
      (i) => i?.id == event.cartItemId,
      orElse: () => null,
    );
    if (cartItem == null) return;

    int usedByOthers = 0;
    for (int i = 0; i < current.shares.length; i++) {
      if (i == event.guestIndex) continue;
      usedByOthers +=
          current.shares[i].assignedQuantities[event.cartItemId] ?? 0;
    }
    final maxAllowed = (cartItem.quantity - usedByOthers).clamp(
      0,
      cartItem.quantity,
    );
    final clampedQty = event.quantity.clamp(0, maxAllowed);

    final updatedShares = List<SplitGuestShare>.from(current.shares);
    final targetShare = updatedShares[event.guestIndex];
    final updatedQtyMap = Map<String, int>.from(targetShare.assignedQuantities);
    if (clampedQty <= 0) {
      updatedQtyMap.remove(event.cartItemId);
    } else {
      updatedQtyMap[event.cartItemId] = clampedQty;
    }
    updatedShares[event.guestIndex] = targetShare.copyWith(
      assignedQuantities: updatedQtyMap,
    );

    final recalculated = splitCalculator.recalculateByItemsSession(
      cartItems: state.cartItems,
      summary: state.summary,
      guestCount: current.guestCount,
      currentShares: updatedShares,
    );
    emit(state.copyWith(splitSession: recalculated));
  }

  void _onSplitAssignRemainingToGuest(
    CheckoutSplitAssignRemainingToGuest event,
    Emitter<CheckoutState> emit,
  ) {
    final current = state.splitSession;
    if (current == null || current.mode != SplitMode.byItems) return;
    if (event.guestIndex < 0 || event.guestIndex >= current.shares.length) {
      return;
    }
    if (current.shares[event.guestIndex].isPaid) return;

    final updatedShares = List<SplitGuestShare>.from(current.shares);
    final targetShare = updatedShares[event.guestIndex];
    final updatedQtyMap = Map<String, int>.from(targetShare.assignedQuantities);

    for (final item in state.cartItems) {
      final unassigned = splitCalculator.unassignedQuantityForItem(
        current,
        item,
      );
      if (unassigned > 0) {
        updatedQtyMap[item.id] = (updatedQtyMap[item.id] ?? 0) + unassigned;
      }
    }

    updatedShares[event.guestIndex] = targetShare.copyWith(
      assignedQuantities: updatedQtyMap,
    );

    final recalculated = splitCalculator.recalculateByItemsSession(
      cartItems: state.cartItems,
      summary: state.summary,
      guestCount: current.guestCount,
      currentShares: updatedShares,
    );
    emit(state.copyWith(splitSession: recalculated));
  }

  Future<void> _onSplitGuestPaymentConfirmed(
    CheckoutSplitGuestPaymentConfirmed event,
    Emitter<CheckoutState> emit,
  ) async {
    final current = state.splitSession;
    if (current == null ||
        event.guestIndex < 0 ||
        event.guestIndex >= current.shares.length) {
      return;
    }
    final targetShare = current.shares[event.guestIndex];
    if (targetShare.isPaid || event.entries.isEmpty) return;

    final newEntriesTotal = event.entries.fold<double>(
      0.0,
      (sum, entry) => sum + entry.appliedAmount,
    );
    final coversOrderTotal =
        (state.summary.grandTotal - (state.paidSoFar + newEntriesTotal)) <=
        0.005;

    final updatedShares = List<SplitGuestShare>.from(current.shares);
    updatedShares[event.guestIndex] = targetShare.copyWith(
      isPaid: true,
      paymentEntries: event.entries,
    );
    if (coversOrderTotal) {
      for (int i = 0; i < updatedShares.length; i++) {
        if (!updatedShares[i].isPaid &&
            updatedShares[i].allocatedTotal <= 0.005) {
          updatedShares[i] = updatedShares[i].copyWith(isPaid: true);
        }
      }
    }
    final updatedSession = current.copyWith(shares: updatedShares);

    final splitEntries = event.entries.map((e) {
      final prefix =
          'Split Guest ${event.guestIndex + 1}/${current.guestCount}';
      final combinedNote = [
        prefix,
        if (event.note != null && event.note!.trim().isNotEmpty)
          event.note!.trim(),
        if (e.note != null && e.note!.trim().isNotEmpty) e.note!.trim(),
      ].join(' - ');
      return e.copyWith(note: combinedNote);
    }).toList();

    final allPaid = updatedSession.allSharesPaid || coversOrderTotal;
    await _persistCheckoutPayments(
      emit: emit,
      newEntries: splitEntries,
      forceComplete: allPaid,
      updatedSplitSession: updatedSession,
      note: event.note,
    );
  }

  void _onSplitSessionCleared(
    CheckoutSplitSessionCleared event,
    Emitter<CheckoutState> emit,
  ) {
    final current = state.splitSession;
    if (current != null && current.hasAnyPaidShare) return;
    emit(state.copyWith(clearSplitSession: true));
  }

  Future<void> _persistCheckoutPayments({
    required Emitter<CheckoutState> emit,
    required List<PaymentTenderEntry> newEntries,
    required bool forceComplete,
    SplitBillSession? updatedSplitSession,
    String? note,
  }) async {
    final orderIdStr = state.orderId;
    if (orderIdStr == null || orderIdStr.isEmpty) return;
    final orderId = int.tryParse(orderIdStr);
    if (orderId == null) return;

    emit(state.copyWith(isSubmittingPayment: true));

    try {
      final db = sl<CoozyDatabase>();
      final summary = state.summary;
      final currentDate = DateTime.now().toUtc().toIso8601String();

      final allRecorded = List<PaymentTenderEntry>.from(state.recordedPayments)
        ..addAll(newEntries);

      double newPaidSoFar = 0.0;
      double totalCashReceived = 0.0;
      double totalChange = 0.0;
      for (final entry in allRecorded) {
        newPaidSoFar += entry.appliedAmount;
        if (entry.isCash) {
          totalCashReceived += entry.cashReceived > 0
              ? entry.cashReceived
              : entry.appliedAmount;
          totalChange += entry.changeAmount;
        }
      }
      newPaidSoFar = (newPaidSoFar * 100).round() / 100.0;

      final isFullyPaid =
          forceComplete || (summary.grandTotal - newPaidSoFar) <= 0.01;

      final uniqueMethodNames = allRecorded
          .map((e) => e.methodName.trim())
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();
      final paymentName = uniqueMethodNames.isNotEmpty
          ? uniqueMethodNames.join(' + ')
          : (state.selectedPaymentMethod?.name ?? 'Cash');

      final effectiveSplitSession =
          updatedSplitSession ??
          ((forceComplete && isFullyPaid) ? null : state.splitSession);

      final breakdownDetails = jsonEncode({
        'taxDetails': summary.taxDetails
            .map(
              (t) => {
                'name': t.name,
                'ratePercent': t.ratePercent,
                'amount': t.calculatedAmount,
              },
            )
            .toList(),
        'discountDetails': summary.discountDetails
            .map((d) => {'name': d.name, 'amount': d.calculatedAmount})
            .toList(),
        'chargeDetails': summary.chargeDetails
            .map((c) => {'name': c.name, 'amount': c.calculatedAmount})
            .toList(),
        'tipAmount': summary.tipAmount,
        'tipPercentage': state.tipPercentage,
        'roundingAmount': summary.roundingAmount,
        'cashReceived': totalCashReceived,
        'changeAmount': totalChange,
        'note': note,
        'paymentSplits': allRecorded.map((e) => e.toJson()).toList(),
        if (effectiveSplitSession != null)
          'splitBillSession': effectiveSplitSession.toJson(),
      });

      int? targetInvoiceId;

      await db.transaction(() async {
        final existingOrder = await (db.select(
          db.ordersTable,
        )..where((t) => t.id.equals(orderId))).getSingleOrNull();

        if (isFullyPaid) {
          await db.ordersDao.markOrderCompleted(orderId);
        }

        final cust = state.customerDetails;
        final customerName = cust.name.trim().isNotEmpty
            ? cust.name.trim()
            : (existingOrder?.customerName?.trim().isNotEmpty == true
                  ? existingOrder!.customerName!.trim()
                  : null);
        final phoneNumber = cust.mobileNumber.trim().isNotEmpty
            ? cust.mobileNumber.trim()
            : (existingOrder?.phoneNumber?.trim().isNotEmpty == true
                  ? existingOrder!.phoneNumber!.trim()
                  : null);
        final isoCode = cust.isoCode?.trim().isNotEmpty == true
            ? cust.isoCode!.trim()
            : (existingOrder?.isoCode?.trim().isNotEmpty == true
                  ? existingOrder!.isoCode!.trim()
                  : null);
        final customerId = existingOrder?.customerId;

        await (db.update(
          db.ordersTable,
        )..where((t) => t.id.equals(orderId))).write(
          OrdersTableCompanion(
            status: isFullyPaid
                ? const Value.absent()
                : const Value('pending_payment'),
            paymentMethodName: Value(paymentName),
            paymentMethodDetails: Value(breakdownDetails),
            cashReceived: Value(totalCashReceived),
            changeAmount: Value(totalChange),
            subtotalAmount: Value(summary.subtotal),
            discountAmount: Value(summary.totalDiscounts),
            taxAmount: Value(summary.totalTaxes),
            otherChargesAmount: Value(summary.totalOtherCharges),
            grandTotal: Value(summary.grandTotal),
            customerName: customerName != null
                ? Value(customerName)
                : const Value.absent(),
            phoneNumber: phoneNumber != null
                ? Value(phoneNumber)
                : const Value.absent(),
            isoCode: isoCode != null ? Value(isoCode) : const Value.absent(),
            modificationDate: Value(currentDate),
          ),
        );

        final existingInvoices = await (db.select(
          db.invoicesTable,
        )..where((t) => t.orderId.equals(orderId))).get();

        if (existingInvoices.isNotEmpty) {
          targetInvoiceId = existingInvoices.first.id;
          await (db.update(
            db.invoicesTable,
          )..where((t) => t.id.equals(targetInvoiceId!))).write(
            InvoicesTableCompanion(
              totalCost: Value(summary.subtotal),
              discountAmount: Value(summary.totalDiscounts),
              taxCost: Value(summary.totalTaxes),
              taxableAmount: Value(summary.taxableBase),
              netPaymentAmount: Value(summary.grandTotal),
              recordAmountPaid: Value(newPaidSoFar),
              cashReceived: Value(totalCashReceived),
              changeAmount: Value(totalChange),
              paymentMethodName: Value(paymentName),
              paymentMethodDetails: Value(breakdownDetails),
              customerId: customerId != null
                  ? Value(customerId)
                  : const Value.absent(),
              customerName: customerName != null
                  ? Value(customerName)
                  : const Value.absent(),
              phoneNumber: phoneNumber != null
                  ? Value(phoneNumber)
                  : const Value.absent(),
              isoCode: isoCode != null ? Value(isoCode) : const Value.absent(),
              modifiedDate: Value(currentDate),
            ),
          );
        } else {
          targetInvoiceId = await db
              .into(db.invoicesTable)
              .insert(
                InvoicesTableCompanion.insert(
                  orderId: Value(orderId),
                  totalCost: Value(summary.subtotal),
                  discountAmount: Value(summary.totalDiscounts),
                  taxCost: Value(summary.totalTaxes),
                  taxableAmount: Value(summary.taxableBase),
                  netPaymentAmount: Value(summary.grandTotal),
                  recordAmountPaid: Value(newPaidSoFar),
                  cashReceived: Value(totalCashReceived),
                  changeAmount: Value(totalChange),
                  paymentMethodName: Value(paymentName),
                  paymentMethodDetails: Value(breakdownDetails),
                  customerId: customerId != null
                      ? Value(customerId)
                      : const Value.absent(),
                  customerName: Value(customerName),
                  phoneNumber: Value(phoneNumber),
                  isoCode: Value(isoCode),
                  createdDate: Value(currentDate),
                  dayKey: Value(InvoiceDateKeys.dayKeyFromIso(currentDate)),
                  createdAtMs: Value(
                    InvoiceDateKeys.epochMsFromIso(currentDate),
                  ),
                ),
              );
        }

        // Insert or replace Invoice Items for this invoice
        await (db.delete(
          db.invoiceItemsTable,
        )..where((t) => t.invoiceId.equals(targetInvoiceId!))).go();

        for (final item in state.cartItems) {
          final rawIdStr = item.id
              .replaceAll('var_', '')
              .replaceAll('item_', '');
          final idInt = int.tryParse(rawIdStr);

          await db
              .into(db.invoiceItemsTable)
              .insert(
                InvoiceItemsTableCompanion.insert(
                  invoiceId: Value(targetInvoiceId!),
                  itemId: Value(idInt),
                  itemName: Value(item.name),
                  quantity: Value(item.quantity),
                  sellingPrice: Value(item.unitPrice),
                  totalPrice: Value(item.lineTotal),
                  discountAmount: Value(item.itemDiscount),
                  createdDate: Value(currentDate),
                ),
              );
        }

        // Insert each newly confirmed payment tender row into payment_transactions
        for (final entry in newEntries) {
          final String refText;
          if (entry.isCash && entry.cashReceived > 0) {
            final prefix = (entry.note != null && entry.note!.trim().isNotEmpty)
                ? '${entry.note!.trim()} | '
                : '';
            refText =
                '${prefix}Tendered: ${entry.cashReceived}, Change: ${entry.changeAmount}';
          } else {
            refText = (entry.note != null && entry.note!.trim().isNotEmpty)
                ? entry.note!.trim()
                : '${entry.methodName} Paid: ${entry.appliedAmount}';
          }

          await db
              .into(db.paymentTransactionsTable)
              .insert(
                PaymentTransactionsTableCompanion.insert(
                  invoiceId: Value(targetInvoiceId!),
                  paymentMethodName: Value(entry.methodName),
                  amount: Value(entry.appliedAmount),
                  transactionReference: Value(refText),
                  paymentStatus: const Value('completed'),
                  createdDate: Value(currentDate),
                ),
              );
        }

        // Award Customer Loyalty Points once when order finishes paying
        if (isFullyPaid && customerId != null) {
          final existingEarned =
              await (db.select(db.loyaltyTransactionsTable)..where(
                    (t) =>
                        t.orderId.equals(orderId) &
                        t.transactionType.equals('EARNED'),
                  ))
                  .get();
          if (existingEarned.isEmpty) {
            final earnedPoints = (summary.grandTotal / 10).floor();
            if (earnedPoints > 0) {
              try {
                final addLoyaltyPointsUseCase = sl<AddLoyaltyPointsUseCase>();
                await addLoyaltyPointsUseCase(
                  customerId: customerId,
                  points: earnedPoints,
                  billAmount: summary.grandTotal,
                  orderId: orderId,
                  invoiceId: targetInvoiceId,
                );
              } catch (e) {
                debugPrint('Failed to award loyalty points: $e');
              }
            }
          }
        }
      });

      final checkoutCustomer = state.customerDetails.name.trim();
      unawaited(
        ActivityTracker.recordBestEffort(
          operationType: isFullyPaid
              ? ActivityOperationType.create
              : ActivityOperationType.update,
          module: ActivityModule.checkout.dbKey,
          entityType: 'invoice',
          entityId: '${targetInvoiceId ?? orderId}',
          title: isFullyPaid
              ? 'Completed checkout payment #$orderId ($paymentName)'
              : 'Recorded partial payment #$orderId ($paymentName)',
          summary:
              'Total: ${summary.grandTotal.toStringAsFixed(2)} • Paid so far: ${newPaidSoFar.toStringAsFixed(2)}${checkoutCustomer.isNotEmpty ? ' • Customer: $checkoutCustomer' : ''}',
          diffItems: [
            ActivityDiffItem(field: 'paymentMethod', after: paymentName),
            ActivityDiffItem(
              field: 'grandTotal',
              after: summary.grandTotal.toStringAsFixed(2),
            ),
            ActivityDiffItem(
              field: 'paidSoFar',
              before: state.paidSoFar.toStringAsFixed(2),
              after: newPaidSoFar.toStringAsFixed(2),
            ),
            ActivityDiffItem(
              field: 'status',
              after: isFullyPaid ? 'completed' : 'pending_payment',
            ),
          ],
        ),
      );

      emit(
        state.copyWith(
          isSubmittingPayment: false,
          isOrderCompleted: isFullyPaid,
          lastCreatedInvoiceId: targetInvoiceId ?? state.lastCreatedInvoiceId,
          paidSoFar: newPaidSoFar,
          recordedPayments: allRecorded,
          splitSession: updatedSplitSession,
          clearSplitSession: isFullyPaid && updatedSplitSession == null,
        ),
      );
    } catch (e, stack) {
      debugPrint('Checkout confirmation error: $e\n$stack');
      emit(
        state.copyWith(isSubmittingPayment: false, errorMessage: e.toString()),
      );
    }
  }

  void _recalculateAndEmit(
    Emitter<CheckoutState> emit,
    CheckoutState newState,
  ) {
    final newSummary = calculator.calculate(
      cartItems: newState.cartItems,
      appliedTaxes: newState.appliedTaxes,
      appliedDiscounts: newState.appliedDiscounts,
      appliedOtherCharges: newState.appliedOtherCharges,
      tipAmount: newState.customTipAmount,
      tipPercentage: newState.tipPercentage,
      isRoundOffEnabled: newState.isRoundOffEnabled,
    );

    SplitBillSession? updatedSplit = newState.splitSession;
    if (updatedSplit != null) {
      if (updatedSplit.mode == SplitMode.equal &&
          !updatedSplit.hasAnyPaidShare) {
        updatedSplit = splitCalculator.buildEqualSession(
          grandTotal: newSummary.grandTotal,
          guestCount: updatedSplit.guestCount,
        );
      } else if (updatedSplit.mode == SplitMode.byItems) {
        updatedSplit = splitCalculator.recalculateByItemsSession(
          cartItems: newState.cartItems,
          summary: newSummary,
          guestCount: updatedSplit.guestCount,
          currentShares: updatedSplit.shares,
        );
      }
    }

    emit(
      newState.copyWith(
        summary: newSummary,
        splitSession: updatedSplit,
        clearSplitSession: updatedSplit == null,
      ),
    );
  }
}
