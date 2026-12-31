import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/void_refund_log/coozy_void_refund_log.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/menu_catalog_data.dart';
import '../../domain/entities/order_cart_item.dart';
import '../../domain/usecases/get_active_menu_catalog_usecase.dart';
import '../../domain/usecases/get_order_details_usecase.dart';
import '../../domain/usecases/submit_order_usecase.dart';

part 'menu_item_picker_event.dart';
part 'menu_item_picker_state.dart';

class MenuItemPickerBloc
    extends Bloc<MenuItemPickerEvent, MenuItemPickerState> {
  final GetActiveMenuCatalogUseCase getActiveMenuCatalogUseCase;
  final SubmitOrderUseCase submitOrderUseCase;
  final GetOrderDetailsUseCase getOrderDetailsUseCase;
  final LogVoidRefundUseCase? logVoidRefundUseCase;

  MenuItemPickerBloc({
    required this.getActiveMenuCatalogUseCase,
    required this.submitOrderUseCase,
    required this.getOrderDetailsUseCase,
    this.logVoidRefundUseCase,
  }) : super(const MenuItemPickerInitialState()) {
    on<LoadMenuCatalogEvent>(_onLoadMenuCatalog);
    on<SelectCategoryTabEvent>(_onSelectCategoryTab);
    on<AddItemToCartEvent>(_onAddItemToCart);
    on<AddCustomCartItemEvent>(_onAddCustomCartItem);
    on<RemoveItemFromCartEvent>(_onRemoveItemFromCart);
    on<UpdateCartItemQuantityEvent>(_onUpdateCartItemQuantity);
    on<UpdateCartItemRemarksEvent>(_onUpdateCartItemRemarks);
    on<UpdateOverallOrderRemarksEvent>(_onUpdateOverallOrderRemarks);
    on<FilterSearchQueryEvent>(_onFilterSearchQuery);
    on<StagePlacedItemVoidEvent>(_onStagePlacedItemVoid);
    on<SubmitOrderEvent>(_onSubmitOrder);
  }

  Future<void> _onLoadMenuCatalog(
    LoadMenuCatalogEvent event,
    Emitter<MenuItemPickerState> emit,
  ) async {
    emit(const MenuItemPickerLoadingState());
    final catalogResult = await getActiveMenuCatalogUseCase();

    if (catalogResult.isLeft()) {
      final failureMessage = catalogResult.fold(
        (l) => l.message,
        (_) => 'Failed to load menu catalog',
      );
      emit(MenuItemPickerErrorState(message: failureMessage));
      return;
    }

    final catalogData = catalogResult.getOrElse(() => throw Exception());
    List<OrderCartItem> initialCartItems = const [];
    int? loadedTableId;
    String? loadedTableName;
    String loadedOverallRemarks = '';

    if (event.orderId != null) {
      final orderDetailsResult = await getOrderDetailsUseCase(event.orderId!);
      orderDetailsResult.fold((failure) {}, (details) {
        initialCartItems = details.cartItems;
        loadedTableId = details.tableId;
        loadedTableName = details.tableName;

        final itemRemarksSet = initialCartItems
            .map((i) => i.remarks?.trim())
            .where((r) => r != null && r.isNotEmpty)
            .cast<String>()
            .toSet();
        if (itemRemarksSet.isNotEmpty) {
          loadedOverallRemarks = itemRemarksSet.join(', ');
        }
      });
    }

    final initialPlacedQuantities = <String, int>{
      for (final ci in initialCartItems)
        MenuItemPickerLoadedState.placedItemKey(ci.menuItemId, ci.variationId):
            ci.quantity,
    };

    emit(
      MenuItemPickerLoadedState(
        catalogData: catalogData,
        selectedTabIndex: 0,
        cartItems: initialCartItems,
        overallOrderRemarks: loadedOverallRemarks,
        editingOrderId: event.orderId,
        loadedTableId: loadedTableId,
        loadedTableName: loadedTableName,
        initialPlacedQuantities: initialPlacedQuantities,
      ),
    );
  }

  void _onSelectCategoryTab(
    SelectCategoryTabEvent event,
    Emitter<MenuItemPickerState> emit,
  ) {
    if (state is MenuItemPickerLoadedState) {
      final currentState = state as MenuItemPickerLoadedState;
      emit(currentState.copyWith(selectedTabIndex: event.index));
    }
  }

  void _onAddItemToCart(
    AddItemToCartEvent event,
    Emitter<MenuItemPickerState> emit,
  ) {
    if (state is MenuItemPickerLoadedState) {
      final currentState = state as MenuItemPickerLoadedState;
      final currentCart = List<OrderCartItem>.from(currentState.cartItems);

      final price =
          event.variation?.sellingPrice ?? event.item.sellingPrice ?? 0.0;
      final varName = event.variation?.name;
      final varId = event.variation?.id;
      final varUnitLabel = [
        event.variation?.quantity?.trim() ?? '',
        event.variation?.purchaseUnit?.trim() ?? '',
      ].where((s) => s.isNotEmpty).join(' ');

      final existingIndex = currentCart.indexWhere(
        (ci) => ci.menuItemId == event.item.id && ci.variationId == varId,
      );

      if (existingIndex >= 0) {
        final existingItem = currentCart[existingIndex];
        currentCart[existingIndex] = existingItem.copyWith(
          quantity: existingItem.quantity + 1,
        );
      } else {
        currentCart.add(
          OrderCartItem(
            menuItemId: event.item.id,
            name: event.item.name,
            variationId: varId,
            variationName: varName,
            variationUnitLabel: varUnitLabel.isEmpty ? null : varUnitLabel,
            price: price,
            quantity: 1,
            subcategoryId: event.item.subcategoryId,
            subcategoryName: event.subcategoryName,
            categoryId: event.categoryId ?? event.item.categoryId,
          ),
        );
      }

      final updatedVoids = _unstageVoidsForKey(
        currentState.pendingItemVoids,
        MenuItemPickerLoadedState.placedItemKey(event.item.id, varId),
        1,
      );

      emit(
        currentState.copyWith(
          cartItems: currentCart,
          pendingItemVoids: updatedVoids,
        ),
      );
    }
  }

  void _onAddCustomCartItem(
    AddCustomCartItemEvent event,
    Emitter<MenuItemPickerState> emit,
  ) {
    if (state is MenuItemPickerLoadedState) {
      final currentState = state as MenuItemPickerLoadedState;
      final currentCart = List<OrderCartItem>.from(currentState.cartItems);

      final existingIndex = currentCart.indexWhere(
        (ci) =>
            ci.menuItemId == event.cartItem.menuItemId &&
            ci.variationId == event.cartItem.variationId &&
            ci.name == event.cartItem.name,
      );

      if (existingIndex >= 0) {
        final existingItem = currentCart[existingIndex];
        currentCart[existingIndex] = existingItem.copyWith(
          quantity: existingItem.quantity + event.cartItem.quantity,
        );
      } else {
        currentCart.add(event.cartItem);
      }

      emit(currentState.copyWith(cartItems: currentCart));
    }
  }

  void _onRemoveItemFromCart(
    RemoveItemFromCartEvent event,
    Emitter<MenuItemPickerState> emit,
  ) {
    if (state is MenuItemPickerLoadedState) {
      final currentState = state as MenuItemPickerLoadedState;
      final currentCart = List<OrderCartItem>.from(currentState.cartItems);

      final varId = event.variation?.id;
      final existingIndex = currentCart.indexWhere(
        (ci) => ci.menuItemId == event.item.id && ci.variationId == varId,
      );

      if (existingIndex >= 0) {
        final existingItem = currentCart[existingIndex];
        if (existingItem.quantity > 1) {
          currentCart[existingIndex] = existingItem.copyWith(
            quantity: existingItem.quantity - 1,
          );
        } else {
          currentCart.removeAt(existingIndex);
        }
        emit(currentState.copyWith(cartItems: currentCart));
      }
    }
  }

  void _onUpdateCartItemQuantity(
    UpdateCartItemQuantityEvent event,
    Emitter<MenuItemPickerState> emit,
  ) {
    if (state is MenuItemPickerLoadedState) {
      final currentState = state as MenuItemPickerLoadedState;
      final currentCart = List<OrderCartItem>.from(currentState.cartItems);

      final existingIndex = currentCart.indexWhere(
        (ci) =>
            ci.menuItemId == event.cartItem.menuItemId &&
            ci.variationId == event.cartItem.variationId,
      );

      if (existingIndex >= 0) {
        final previousQty = currentCart[existingIndex].quantity;
        if (event.newQuantity <= 0) {
          currentCart.removeAt(existingIndex);
        } else {
          currentCart[existingIndex] = currentCart[existingIndex].copyWith(
            quantity: event.newQuantity,
          );
        }
        final deltaIncrease = event.newQuantity - previousQty;
        final updatedVoids = deltaIncrease > 0
            ? _unstageVoidsForKey(
                currentState.pendingItemVoids,
                MenuItemPickerLoadedState.placedItemKey(
                  event.cartItem.menuItemId,
                  event.cartItem.variationId,
                ),
                deltaIncrease,
              )
            : currentState.pendingItemVoids;
        emit(
          currentState.copyWith(
            cartItems: currentCart,
            pendingItemVoids: updatedVoids,
          ),
        );
      }
    }
  }

  void _onUpdateCartItemRemarks(
    UpdateCartItemRemarksEvent event,
    Emitter<MenuItemPickerState> emit,
  ) {
    if (state is MenuItemPickerLoadedState) {
      final currentState = state as MenuItemPickerLoadedState;
      final currentCart = List<OrderCartItem>.from(currentState.cartItems);

      final existingIndex = currentCart.indexWhere(
        (ci) =>
            ci.menuItemId == event.cartItem.menuItemId &&
            ci.variationId == event.cartItem.variationId,
      );

      if (existingIndex >= 0) {
        currentCart[existingIndex] = currentCart[existingIndex].copyWith(
          remarks: event.remarks,
        );
        emit(currentState.copyWith(cartItems: currentCart));
      }
    }
  }

  void _onUpdateOverallOrderRemarks(
    UpdateOverallOrderRemarksEvent event,
    Emitter<MenuItemPickerState> emit,
  ) {
    if (state is MenuItemPickerLoadedState) {
      final currentState = state as MenuItemPickerLoadedState;
      emit(currentState.copyWith(overallOrderRemarks: event.overallRemarks));
    }
  }

  void _onFilterSearchQuery(
    FilterSearchQueryEvent event,
    Emitter<MenuItemPickerState> emit,
  ) {
    if (state is MenuItemPickerLoadedState) {
      final currentState = state as MenuItemPickerLoadedState;
      emit(currentState.copyWith(searchQuery: event.query));
    }
  }

  Future<void> _onSubmitOrder(
    SubmitOrderEvent event,
    Emitter<MenuItemPickerState> emit,
  ) async {
    if (state is MenuItemPickerLoadedState) {
      final currentState = state as MenuItemPickerLoadedState;

      if (currentState.cartItems.isEmpty) {
        emit(
          currentState.copyWith(
            errorMessage: 'Cart is empty. Please add items to place order.',
          ),
        );
        return;
      }

      emit(currentState.copyWith(isSubmitting: true));

      final targetOrderId = event.orderId ?? currentState.editingOrderId;
      final overallRemarks = currentState.overallOrderRemarks.trim();

      // Apply overall remarks as default to items without item-specific remarks
      final finalCartItems = currentState.cartItems.map((item) {
        if ((item.remarks == null || item.remarks!.trim().isEmpty) &&
            overallRemarks.isNotEmpty) {
          return item.copyWith(remarks: overallRemarks);
        }
        return item;
      }).toList();

      final result = await submitOrderUseCase(
        tableId: event.tableId,
        tableName: event.tableName,
        cartItems: finalCartItems,
        orderId: targetOrderId,
      );

      if (result.isLeft()) {
        final failureMessage = result.fold(
          (l) => l.message,
          (_) => 'Failed to submit order',
        );
        emit(
          currentState.copyWith(
            isSubmitting: false,
            errorMessage: failureMessage,
          ),
        );
        return;
      }

      final orderId = result.getOrElse(() => targetOrderId ?? 0);
      if (logVoidRefundUseCase != null &&
          currentState.pendingItemVoids.isNotEmpty) {
        final tableLabel = currentState.loadedTableName ?? event.tableName;
        for (final voidEntry in currentState.pendingItemVoids) {
          await logVoidRefundUseCase!(
            eventType: VoidRefundEventType.itemVoid,
            referenceType: 'order_item',
            orderId: targetOrderId ?? orderId,
            tableLabel: tableLabel,
            itemName: voidEntry.itemName,
            quantity: 1,
            amountAffected: voidEntry.unitPrice,
            reasonCode: voidEntry.reasonCode,
            reasonLabel: voidEntry.reasonLabel,
            customNotes: voidEntry.customNotes,
          );
        }
      }

      emit(
        currentState.copyWith(
          isSubmitting: false,
          orderSuccessMessage: 'order_placed_successfully_for_table_msg',
          createdOrderId: orderId,
          submittedTableName: event.tableName,
          cartItems: const [],
          pendingItemVoids: const [],
        ),
      );
    }
  }

  void _onStagePlacedItemVoid(
    StagePlacedItemVoidEvent event,
    Emitter<MenuItemPickerState> emit,
  ) {
    final current = state;
    if (current is! MenuItemPickerLoadedState) return;
    final key = MenuItemPickerLoadedState.placedItemKey(
      event.menuItemId,
      event.variationId,
    );
    final updated = List<PendingPlacedItemVoid>.from(current.pendingItemVoids)
      ..add(
        PendingPlacedItemVoid(
          itemKey: key,
          itemName: event.itemName,
          unitPrice: event.unitPrice,
          reasonCode: event.reasonCode,
          reasonLabel: event.reasonLabel,
          customNotes: event.customNotes,
        ),
      );
    emit(current.copyWith(pendingItemVoids: updated));
  }

  List<PendingPlacedItemVoid> _unstageVoidsForKey(
    List<PendingPlacedItemVoid> voids,
    String key,
    int countToRemove,
  ) {
    if (voids.isEmpty || countToRemove <= 0) return voids;
    final updated = List<PendingPlacedItemVoid>.from(voids);
    int remaining = countToRemove;
    for (int i = updated.length - 1; i >= 0 && remaining > 0; i--) {
      if (updated[i].itemKey == key) {
        updated.removeAt(i);
        remaining--;
      }
    }
    return updated;
  }
}
