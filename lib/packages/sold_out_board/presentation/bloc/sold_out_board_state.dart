part of 'sold_out_board_cubit.dart';

sealed class SoldOutBoardState extends Equatable {
  const SoldOutBoardState();

  @override
  List<Object?> get props => [];
}

class SoldOutBoardInitial extends SoldOutBoardState {
  const SoldOutBoardInitial();
}

class SoldOutBoardLoading extends SoldOutBoardState {
  const SoldOutBoardLoading();
}

class SoldOutBoardError extends SoldOutBoardState {
  final String message;

  const SoldOutBoardError(this.message);

  @override
  List<Object?> get props => [message];
}

class SoldOutBoardLoaded extends SoldOutBoardState {
  final List<SoldOutMenuItemEntity> allItems;
  final List<SoldOutCategorySummary> categories;
  final SoldOutFilterStatus filterStatus;
  final int? selectedCategoryId;
  final String searchQuery;
  final bool isUpdating;
  final String? feedbackItemName;
  final bool? feedbackMarkedSoldOut;
  final bool feedbackAllReset;
  final String? errorMessage;

  const SoldOutBoardLoaded({
    required this.allItems,
    required this.categories,
    this.filterStatus = SoldOutFilterStatus.all,
    this.selectedCategoryId,
    this.searchQuery = '',
    this.isUpdating = false,
    this.feedbackItemName,
    this.feedbackMarkedSoldOut,
    this.feedbackAllReset = false,
    this.errorMessage,
  });

  int get totalCount => allItems.length;
  int get soldOutCount => allItems.where((item) => item.isSoldOut).length;
  int get availableCount => totalCount - soldOutCount;

  List<SoldOutMenuItemEntity> get filteredItems {
    final query = searchQuery.trim().toLowerCase();
    return allItems.where((item) {
      if (selectedCategoryId != null && item.categoryId != selectedCategoryId) {
        return false;
      }

      switch (filterStatus) {
        case SoldOutFilterStatus.soldOut:
          if (!item.isSoldOut && !item.hasPartialSoldOut) return false;
          break;
        case SoldOutFilterStatus.available:
          if (item.isSoldOut) return false;
          break;
        case SoldOutFilterStatus.all:
          break;
      }

      if (query.isNotEmpty) {
        final nameMatch = item.name.toLowerCase().contains(query);
        final categoryMatch = item.categoryName.toLowerCase().contains(query);
        final variationMatch = item.variations.any(
          (v) => v.name.toLowerCase().contains(query),
        );
        if (!nameMatch && !categoryMatch && !variationMatch) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  SoldOutBoardLoaded copyWith({
    List<SoldOutMenuItemEntity>? allItems,
    List<SoldOutCategorySummary>? categories,
    SoldOutFilterStatus? filterStatus,
    int? selectedCategoryId,
    bool clearCategoryFilter = false,
    String? searchQuery,
    bool? isUpdating,
    String? feedbackItemName,
    bool? feedbackMarkedSoldOut,
    bool? feedbackAllReset,
    String? errorMessage,
    bool clearFeedback = false,
  }) {
    return SoldOutBoardLoaded(
      allItems: allItems ?? this.allItems,
      categories: categories ?? this.categories,
      filterStatus: filterStatus ?? this.filterStatus,
      selectedCategoryId: clearCategoryFilter
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      searchQuery: searchQuery ?? this.searchQuery,
      isUpdating: isUpdating ?? this.isUpdating,
      feedbackItemName: clearFeedback
          ? null
          : (feedbackItemName ?? this.feedbackItemName),
      feedbackMarkedSoldOut: clearFeedback
          ? null
          : (feedbackMarkedSoldOut ?? this.feedbackMarkedSoldOut),
      feedbackAllReset: clearFeedback
          ? false
          : (feedbackAllReset ?? this.feedbackAllReset),
      errorMessage: clearFeedback ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    allItems,
    categories,
    filterStatus,
    selectedCategoryId,
    searchQuery,
    isUpdating,
    feedbackItemName,
    feedbackMarkedSoldOut,
    feedbackAllReset,
    errorMessage,
  ];
}
