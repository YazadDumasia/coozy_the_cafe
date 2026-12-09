import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/inventory_item.dart';
import '../../../domain/entities/stock_adjustment.dart';
import '../../../domain/entities/waste_and_shelf_count_models.dart';
import '../../../domain/usecases/inventory_usecases.dart';
import '../../../domain/usecases/waste_and_shelf_count_usecases.dart';

part 'waste_shelf_count_state.dart';

class WasteShelfCountCubit extends Cubit<WasteShelfCountState> {
  final GetInventoryItemsUseCase getInventoryItemsUseCase;
  final GetStockAdjustmentsUseCase getStockAdjustmentsUseCase;
  final LogFoodWasteUseCase logFoodWasteUseCase;
  final SubmitShelfCountUseCase submitShelfCountUseCase;

  WasteShelfCountCubit({
    required this.getInventoryItemsUseCase,
    required this.getStockAdjustmentsUseCase,
    required this.logFoodWasteUseCase,
    required this.submitShelfCountUseCase,
  }) : super(WasteShelfCountInitial());

  Future<void> loadData({int? initialSelectedInventoryId}) async {
    final prevState = state;
    if (prevState is! WasteShelfCountLoaded) {
      emit(WasteShelfCountLoading());
    }
    try {
      final allItems = await getInventoryItemsUseCase();
      final activeItems = allItems.where((i) => i.isEnabled != false).toList()
        ..sort(
          (a, b) => (a.name ?? '').toLowerCase().compareTo(
            (b.name ?? '').toLowerCase(),
          ),
        );

      final adjustments = await getStockAdjustmentsUseCase();
      final recent = adjustments.take(50).toList();

      InventoryItem? selected;
      if (initialSelectedInventoryId != null) {
        for (final item in activeItems) {
          if (item.id == initialSelectedInventoryId) {
            selected = item;
            break;
          }
        }
      } else if (prevState is WasteShelfCountLoaded &&
          prevState.selectedWasteItem?.id != null) {
        for (final item in activeItems) {
          if (item.id == prevState.selectedWasteItem!.id) {
            selected = item;
            break;
          }
        }
      }
      selected ??= activeItems.isNotEmpty ? activeItems.first : null;

      if (prevState is WasteShelfCountLoaded) {
        final validIds = activeItems.map((e) => e.id).whereType<int>().toSet();
        final preservedCounts = <int, double>{
          for (final entry in prevState.countedByItemId.entries)
            if (validIds.contains(entry.key)) entry.key: entry.value,
        };
        emit(
          prevState.copyWith(
            items: activeItems,
            recentAdjustments: recent,
            countedByItemId: preservedCounts,
            selectedWasteItem: selected,
            clearSelectedWasteItem: selected == null,
            isSubmitting: false,
            clearActionError: true,
          ),
        );
      } else {
        emit(
          WasteShelfCountLoaded(
            items: activeItems,
            recentAdjustments: recent,
            selectedWasteItem: selected,
          ),
        );
      }
    } catch (e) {
      emit(WasteShelfCountError(e.toString()));
    }
  }

  void selectWasteItem(InventoryItem? item) {
    final current = state;
    if (current is! WasteShelfCountLoaded) return;
    emit(
      current.copyWith(
        selectedWasteItem: item,
        clearSelectedWasteItem: item == null,
        clearActionError: true,
      ),
    );
  }

  void setSearchQuery(String query) {
    final current = state;
    if (current is! WasteShelfCountLoaded) return;
    emit(current.copyWith(searchQuery: query));
  }

  void toggleOnlyDiscrepancies() {
    final current = state;
    if (current is! WasteShelfCountLoaded) return;
    emit(current.copyWith(onlyDiscrepancies: !current.onlyDiscrepancies));
  }

  void setCountForItem(int inventoryId, double? countedQty) {
    final current = state;
    if (current is! WasteShelfCountLoaded) return;

    final updated = Map<int, double>.from(current.countedByItemId);
    if (countedQty == null) {
      updated.remove(inventoryId);
    } else {
      updated[inventoryId] = countedQty < 0 ? 0.0 : countedQty;
    }

    emit(
      current.copyWith(
        countedByItemId: updated,
        clearLastBatchResult: true,
        clearActionError: true,
      ),
    );
  }

  void matchExpectedForItem(InventoryItem item) {
    final id = item.id;
    if (id == null) return;
    setCountForItem(id, item.currentStock ?? 0.0);
  }

  void prefillAllExpected() {
    final current = state;
    if (current is! WasteShelfCountLoaded) return;

    final updated = Map<int, double>.from(current.countedByItemId);
    for (final item in current.items) {
      final id = item.id;
      if (id != null && !updated.containsKey(id)) {
        updated[id] = item.currentStock ?? 0.0;
      }
    }
    emit(
      current.copyWith(
        countedByItemId: updated,
        clearLastBatchResult: true,
        clearActionError: true,
      ),
    );
  }

  void clearDraftCounts() {
    final current = state;
    if (current is! WasteShelfCountLoaded) return;
    emit(
      current.copyWith(
        countedByItemId: const {},
        onlyDiscrepancies: false,
        clearLastBatchResult: true,
        clearActionError: true,
      ),
    );
  }

  Future<bool> logWaste({
    required int inventoryId,
    required double wastedQty,
    required WasteReason reason,
    String? note,
  }) async {
    final current = state;
    if (current is! WasteShelfCountLoaded) return false;

    emit(current.copyWith(isSubmitting: true, clearActionError: true));
    try {
      final success = await logFoodWasteUseCase(
        inventoryId: inventoryId,
        wastedQty: wastedQty,
        reason: reason,
        note: note,
      );
      if (!success) {
        emit(
          current.copyWith(
            isSubmitting: false,
            actionError: 'Failed to log food waste.',
          ),
        );
        return false;
      }
      await loadData(initialSelectedInventoryId: inventoryId);
      return true;
    } catch (e) {
      emit(current.copyWith(isSubmitting: false, actionError: e.toString()));
      return false;
    }
  }

  Future<ShelfCountBatchResult?> submitShelfCount({String? note}) async {
    final current = state;
    if (current is! WasteShelfCountLoaded) return null;
    if (current.countedByItemId.isEmpty) return null;

    emit(current.copyWith(isSubmitting: true, clearActionError: true));
    try {
      final entries = current.countedByItemId.entries
          .map(
            (e) => ShelfCountEntryInput(
              inventoryId: e.key,
              countedStock: e.value,
            ),
          )
          .toList();

      final result = await submitShelfCountUseCase(counts: entries, note: note);

      final allItems = await getInventoryItemsUseCase();
      final activeItems = allItems.where((i) => i.isEnabled != false).toList()
        ..sort(
          (a, b) => (a.name ?? '').toLowerCase().compareTo(
            (b.name ?? '').toLowerCase(),
          ),
        );
      final adjustments = await getStockAdjustmentsUseCase();
      final recent = adjustments.take(50).toList();

      InventoryItem? nextSelected = current.selectedWasteItem;
      if (nextSelected?.id != null) {
        for (final item in activeItems) {
          if (item.id == nextSelected!.id) {
            nextSelected = item;
            break;
          }
        }
      }

      emit(
        current.copyWith(
          items: activeItems,
          recentAdjustments: recent,
          countedByItemId: const {},
          onlyDiscrepancies: false,
          selectedWasteItem: nextSelected,
          isSubmitting: false,
          lastBatchResult: result,
          clearActionError: true,
        ),
      );
      return result;
    } catch (e) {
      emit(current.copyWith(isSubmitting: false, actionError: e.toString()));
      return null;
    }
  }
}
