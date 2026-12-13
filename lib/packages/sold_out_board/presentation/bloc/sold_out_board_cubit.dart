import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/sold_out_board_models.dart';
import '../../domain/usecases/sold_out_board_usecases.dart';

part 'sold_out_board_state.dart';

class SoldOutBoardCubit extends Cubit<SoldOutBoardState> {
  final GetSoldOutCatalogUseCase getCatalogUseCase;
  final SetMenuItemAvailabilityUseCase setMenuItemAvailabilityUseCase;
  final SetVariationAvailabilityUseCase setVariationAvailabilityUseCase;
  final MarkAllMenuItemsAvailableUseCase markAllMenuItemsAvailableUseCase;

  SoldOutBoardCubit({
    required this.getCatalogUseCase,
    required this.setMenuItemAvailabilityUseCase,
    required this.setVariationAvailabilityUseCase,
    required this.markAllMenuItemsAvailableUseCase,
  }) : super(const SoldOutBoardInitial());

  Future<void> loadBoard({bool showLoading = true}) async {
    final prev = state;
    if (showLoading || prev is! SoldOutBoardLoaded) {
      emit(const SoldOutBoardLoading());
    }

    final result = await getCatalogUseCase();
    result.fold((failure) => emit(SoldOutBoardError(failure.message)), (
      bundle,
    ) {
      if (prev is SoldOutBoardLoaded) {
        emit(
          prev.copyWith(
            allItems: bundle.items,
            categories: bundle.categories,
            isUpdating: false,
            clearFeedback: true,
          ),
        );
      } else {
        emit(
          SoldOutBoardLoaded(
            allItems: bundle.items,
            categories: bundle.categories,
          ),
        );
      }
    });
  }

  void setFilterStatus(SoldOutFilterStatus filterStatus) {
    final current = state;
    if (current is! SoldOutBoardLoaded) return;
    emit(current.copyWith(filterStatus: filterStatus, clearFeedback: true));
  }

  void selectCategory(int? categoryId) {
    final current = state;
    if (current is! SoldOutBoardLoaded) return;
    emit(
      current.copyWith(
        selectedCategoryId: categoryId,
        clearCategoryFilter: categoryId == null,
        clearFeedback: true,
      ),
    );
  }

  void setSearchQuery(String query) {
    final current = state;
    if (current is! SoldOutBoardLoaded) return;
    emit(current.copyWith(searchQuery: query, clearFeedback: true));
  }

  void clearFilters() {
    final current = state;
    if (current is! SoldOutBoardLoaded) return;
    emit(
      current.copyWith(
        filterStatus: SoldOutFilterStatus.all,
        clearCategoryFilter: true,
        searchQuery: '',
        clearFeedback: true,
      ),
    );
  }

  void clearFeedback() {
    final current = state;
    if (current is! SoldOutBoardLoaded) return;
    emit(current.copyWith(clearFeedback: true));
  }

  Future<void> toggleMenuItem({
    required SoldOutMenuItemEntity item,
    required bool makeAvailable,
  }) async {
    final current = state;
    if (current is! SoldOutBoardLoaded) return;

    emit(current.copyWith(isUpdating: true, clearFeedback: true));
    final result = await setMenuItemAvailabilityUseCase(
      menuItemId: item.menuItemId,
      isAvailable: makeAvailable,
    );

    await result.fold(
      (failure) async {
        final latest = state is SoldOutBoardLoaded
            ? state as SoldOutBoardLoaded
            : current;
        emit(
          latest.copyWith(isUpdating: false, errorMessage: failure.message),
        );
      },
      (_) async {
        final refreshed = await getCatalogUseCase();
        final latest = state is SoldOutBoardLoaded
            ? state as SoldOutBoardLoaded
            : current;
        refreshed.fold(
          (failure) => emit(
            latest.copyWith(isUpdating: false, errorMessage: failure.message),
          ),
          (bundle) => emit(
            latest.copyWith(
              allItems: bundle.items,
              categories: bundle.categories,
              isUpdating: false,
              feedbackItemName: item.name,
              feedbackMarkedSoldOut: !makeAvailable,
            ),
          ),
        );
      },
    );
  }

  Future<void> toggleVariation({
    required SoldOutMenuItemEntity parentItem,
    required SoldOutVariationEntity variation,
    required bool makeAvailable,
  }) async {
    final current = state;
    if (current is! SoldOutBoardLoaded) return;

    emit(current.copyWith(isUpdating: true, clearFeedback: true));
    final result = await setVariationAvailabilityUseCase(
      variationId: variation.id,
      isAvailable: makeAvailable,
    );

    await result.fold(
      (failure) async {
        final latest = state is SoldOutBoardLoaded
            ? state as SoldOutBoardLoaded
            : current;
        emit(
          latest.copyWith(isUpdating: false, errorMessage: failure.message),
        );
      },
      (_) async {
        final refreshed = await getCatalogUseCase();
        final latest = state is SoldOutBoardLoaded
            ? state as SoldOutBoardLoaded
            : current;
        refreshed.fold(
          (failure) => emit(
            latest.copyWith(isUpdating: false, errorMessage: failure.message),
          ),
          (bundle) => emit(
            latest.copyWith(
              allItems: bundle.items,
              categories: bundle.categories,
              isUpdating: false,
              feedbackItemName: '${parentItem.name} (${variation.name})',
              feedbackMarkedSoldOut: !makeAvailable,
            ),
          ),
        );
      },
    );
  }

  Future<void> markAllAvailable() async {
    final current = state;
    if (current is! SoldOutBoardLoaded) return;

    emit(current.copyWith(isUpdating: true, clearFeedback: true));
    final result = await markAllMenuItemsAvailableUseCase();

    await result.fold(
      (failure) async {
        final latest = state is SoldOutBoardLoaded
            ? state as SoldOutBoardLoaded
            : current;
        emit(
          latest.copyWith(isUpdating: false, errorMessage: failure.message),
        );
      },
      (_) async {
        final refreshed = await getCatalogUseCase();
        final latest = state is SoldOutBoardLoaded
            ? state as SoldOutBoardLoaded
            : current;
        refreshed.fold(
          (failure) => emit(
            latest.copyWith(isUpdating: false, errorMessage: failure.message),
          ),
          (bundle) => emit(
            latest.copyWith(
              allItems: bundle.items,
              categories: bundle.categories,
              isUpdating: false,
              feedbackAllReset: true,
            ),
          ),
        );
      },
    );
  }
}
