part of 'inventory_picker_bloc.dart';

class InventoryPickerState extends Equatable {
  final List<InventoryItem> items;
  final bool hasReachedMax;
  final bool isLoading;
  final String? errorMessage;
  final String searchQuery;
  final bool hasLoadedInitial;
  final bool hasAnyItems;

  const InventoryPickerState({
    this.items = const <InventoryItem>[],
    this.hasReachedMax = false,
    this.isLoading = false,
    this.errorMessage,
    this.searchQuery = '',
    this.hasLoadedInitial = false,
    this.hasAnyItems = false,
  });

  InventoryPickerState copyWith({
    List<InventoryItem>? items,
    bool? hasReachedMax,
    bool? isLoading,
    String? errorMessage,
    String? searchQuery,
    bool? hasLoadedInitial,
    bool? hasAnyItems,
  }) {
    return InventoryPickerState(
      items: items ?? this.items,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      searchQuery: searchQuery ?? this.searchQuery,
      hasLoadedInitial: hasLoadedInitial ?? this.hasLoadedInitial,
      hasAnyItems: hasAnyItems ?? this.hasAnyItems,
    );
  }

  @override
  List<Object?> get props => [
    items,
    hasReachedMax,
    isLoading,
    errorMessage,
    searchQuery,
    hasLoadedInitial,
    hasAnyItems,
  ];
}
