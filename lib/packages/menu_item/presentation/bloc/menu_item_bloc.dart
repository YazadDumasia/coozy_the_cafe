import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/waiter_order_placement/domain/repositories/waiter_order_placement_repository.dart';

import '../../domain/entities/menu_item.dart';
import '../../domain/entities/menu_item_variation.dart';
import '../../domain/services/menu_item_barcode_pdf_generator.dart';
import '../../domain/usecases/menu_item_usecases.dart';
import '../../../shared/l10n/locale_keys.dart';

part 'menu_item_event.dart';
part 'menu_item_state.dart';

class MenuItemBloc extends Bloc<MenuItemEvent, MenuItemState> {
  final GetMenuItemsUseCase getMenuItemsUseCase;
  final GetMenuItemsByCategoryUseCase getMenuItemsByCategoryUseCase;
  final GetMenuItemsBySubcategoryUseCase getMenuItemsBySubcategoryUseCase;
  final AddMenuItemUseCase addMenuItemUseCase;
  final UpdateMenuItemUseCase updateMenuItemUseCase;
  final DeleteMenuItemUseCase deleteMenuItemUseCase;
  final UpdateMenuItemSortOrdersUseCase updateMenuItemSortOrdersUseCase;
  final UpdateMenuItemVariationSortOrdersUseCase
  updateMenuItemVariationSortOrdersUseCase;

  MenuItemBloc({
    required this.getMenuItemsUseCase,
    required this.getMenuItemsByCategoryUseCase,
    required this.getMenuItemsBySubcategoryUseCase,
    required this.addMenuItemUseCase,
    required this.updateMenuItemUseCase,
    required this.deleteMenuItemUseCase,
    required this.updateMenuItemSortOrdersUseCase,
    required this.updateMenuItemVariationSortOrdersUseCase,
  }) : super(MenuItemInitial()) {
    on<LoadMenuItems>(_onLoadMenuItems);
    on<LoadMenuItemsByCategory>(_onLoadMenuItemsByCategory);
    on<LoadMenuItemsBySubcategory>(_onLoadMenuItemsBySubcategory);
    on<AddMenuItem>(_onAddMenuItem);
    on<UpdateMenuItem>(_onUpdateMenuItem);
    on<DeleteMenuItem>(_onDeleteMenuItem);
    on<MenuItemBarcodePdfPrebuiltCompletedEvent>(
      _onMenuItemBarcodePdfPrebuiltCompleted,
    );
    on<ToggleMenuItemReorderMode>(_onToggleReorderMode);
    on<ReorderMenuItems>(_onReorderMenuItems);
    on<ToggleMenuItemVariationReorderMode>(_onToggleVariationReorderMode);
    on<ReorderMenuItemVariations>(_onReorderMenuItemVariations);
  }

  void _onMenuItemBarcodePdfPrebuiltCompleted(
    MenuItemBarcodePdfPrebuiltCompletedEvent event,
    Emitter<MenuItemState> emit,
  ) {
    if (state is MenuItemLoaded) {
      final current = state as MenuItemLoaded;
      emit(
        current.copyWith(
          prebuiltColumnsBarcodePdfBytes: event.prebuiltColumnsPdfBytes,
          isPrebuildingBarcodePdf: false,
        ),
      );
    }
  }

  void _triggerBackgroundBarcodePdfPrebuild() {
    Future(() async {
      try {
        final waiterRepo = core.sl<WaiterOrderPlacementRepository>();
        final catalogRes = await waiterRepo.getActiveMenuCatalog();

        List<MenuItemBarcodeInfo> barcodeItems = [];
        catalogRes.fold(
          (_) {},
          (catalog) => barcodeItems =
              MenuItemBarcodePdfGenerator.extractBarcodeItems(catalog),
        );

        if (barcodeItems.isEmpty) return;

        final Map<int, Uint8List> prebuiltCache = {};

        // 1. Prebuild 2 Columns first so default preview is ready
        final bytes2 = await MenuItemBarcodePdfGenerator.generatePdf(
          barcodeItems: barcodeItems,
          columnsCount: 2,
          title: 'Coozy The Cafe - Menu Item Barcodes',
        );
        prebuiltCache[2] = bytes2;
        add(
          MenuItemBarcodePdfPrebuiltCompletedEvent(
            prebuiltColumnsPdfBytes: Map<int, Uint8List>.from(prebuiltCache),
          ),
        );

        // 2. Prebuild 3 and 4 Columns in background so column switches are instant
        final otherColumns = [3, 4];
        for (final col in otherColumns) {
          final bytes = await MenuItemBarcodePdfGenerator.generatePdf(
            barcodeItems: barcodeItems,
            columnsCount: col,
            title: 'Coozy The Cafe - Menu Item Barcodes',
          );
          prebuiltCache[col] = bytes;
          add(
            MenuItemBarcodePdfPrebuiltCompletedEvent(
              prebuiltColumnsPdfBytes: Map<int, Uint8List>.from(prebuiltCache),
            ),
          );
        }
      } catch (e) {
        core.PlatformUtils.debugLog(
          MenuItemBloc,
          'Background prebuild Menu Item Barcode PDF failed: $e',
        );
      }
    });
  }

  Future<void> _onLoadMenuItems(
    LoadMenuItems event,
    Emitter<MenuItemState> emit,
  ) async {
    if (event.isSilent && state is MenuItemLoaded) {
      await _reloadSilently(emit);
      return;
    }
    emit(MenuItemLoading());
    try {
      final items = await getMenuItemsUseCase();
      emit(MenuItemLoaded(items: items, isPrebuildingBarcodePdf: true));
      if (items.isNotEmpty) {
        _triggerBackgroundBarcodePdfPrebuild();
      }
    } catch (e) {
      emit(MenuItemError(e.toString()));
    }
  }

  Future<void> _onLoadMenuItemsByCategory(
    LoadMenuItemsByCategory event,
    Emitter<MenuItemState> emit,
  ) async {
    emit(MenuItemLoading());
    try {
      final items = await getMenuItemsByCategoryUseCase(event.categoryId);
      emit(MenuItemLoaded(items: items, categoryIdFilter: event.categoryId));
    } catch (e) {
      emit(MenuItemError(e.toString()));
    }
  }

  Future<void> _onLoadMenuItemsBySubcategory(
    LoadMenuItemsBySubcategory event,
    Emitter<MenuItemState> emit,
  ) async {
    emit(MenuItemLoading());
    try {
      final items = await getMenuItemsBySubcategoryUseCase(event.subcategoryId);
      emit(
        MenuItemLoaded(items: items, subcategoryIdFilter: event.subcategoryId),
      );
    } catch (e) {
      emit(MenuItemError(e.toString()));
    }
  }

  Future<void> _onAddMenuItem(
    AddMenuItem event,
    Emitter<MenuItemState> emit,
  ) async {
    try {
      await addMenuItemUseCase(event.item);
      event.onSuccess?.call();
      await _reloadSilently(emit);
    } catch (e, stackTrace) {
      debugPrint('AddMenuItem Exception: $e\n$stackTrace');
      event.onError?.call(LocaleKeys.crudErrorAdd);
      emit(MenuItemError(e.toString()));
    }
  }

  Future<void> _onUpdateMenuItem(
    UpdateMenuItem event,
    Emitter<MenuItemState> emit,
  ) async {
    try {
      await updateMenuItemUseCase(event.item);
      event.onSuccess?.call();
      await _reloadSilently(emit);
    } catch (e, stackTrace) {
      debugPrint('UpdateMenuItem Exception: $e\n$stackTrace');
      event.onError?.call(LocaleKeys.crudErrorUpdate);
      emit(MenuItemError(e.toString()));
    }
  }

  Future<void> _onDeleteMenuItem(
    DeleteMenuItem event,
    Emitter<MenuItemState> emit,
  ) async {
    try {
      await deleteMenuItemUseCase(event.id);
      event.onSuccess?.call();
      await _reloadSilently(emit);
    } catch (e, stackTrace) {
      debugPrint('DeleteMenuItem Exception: $e\n$stackTrace');
      event.onError?.call(LocaleKeys.crudErrorDelete);
      emit(MenuItemError(e.toString()));
    }
  }

  Future<void> _onToggleReorderMode(
    ToggleMenuItemReorderMode event,
    Emitter<MenuItemState> emit,
  ) async {
    if (state is! MenuItemLoaded) return;
    final current = state as MenuItemLoaded;
    final nextValue = event.isAllowed ?? !current.isReorderAllowed;
    if (nextValue != current.isReorderAllowed) {
      emit(current.copyWith(isReorderAllowed: nextValue));
    }
  }

  Future<void> _onReorderMenuItems(
    ReorderMenuItems event,
    Emitter<MenuItemState> emit,
  ) async {
    if (state is! MenuItemLoaded) return;
    final currentState = state as MenuItemLoaded;
    final scoped = List<MenuItem>.from(event.scopedItems);

    if (event.oldIndex < 0 || event.oldIndex >= scoped.length) return;
    if (event.newIndex < 0 || event.newIndex > scoped.length) return;

    final moved = scoped.removeAt(event.oldIndex);
    final insertIndex = event.newIndex.clamp(0, scoped.length);
    scoped.insert(insertIndex, moved);

    // Reassign sequential sortOrderIndex across the entire scope so legacy null
    // or stale indices are updated cleanly just like table_info.
    final updatedScope = <MenuItem>[
      for (int i = 0; i < scoped.length; i++)
        scoped[i].copyWith(sortOrderIndex: i),
    ];

    final updatedById = <int, MenuItem>{
      for (final item in updatedScope)
        if (item.id != null) item.id!: item,
    };

    final optimisticAll =
        currentState.items
            .map((item) => updatedById[item.id] ?? item)
            .toList()
          ..sort((a, b) {
            final aNull = a.sortOrderIndex == null;
            final bNull = b.sortOrderIndex == null;
            if (aNull != bNull) return aNull ? 1 : -1;
            final cmp = (a.sortOrderIndex ?? 0).compareTo(
              b.sortOrderIndex ?? 0,
            );
            if (cmp != 0) return cmp;
            return (a.id ?? 0).compareTo(b.id ?? 0);
          });

    emit(currentState.copyWith(items: optimisticAll));

    try {
      await updateMenuItemSortOrdersUseCase(updatedScope);
      await _reloadSilently(emit);
      event.onSuccess?.call();
    } catch (e, stackTrace) {
      debugPrint('ReorderMenuItems Exception: $e\n$stackTrace');
      emit(currentState);
      event.onError?.call(e.toString());
    }
  }

  Future<void> _onToggleVariationReorderMode(
    ToggleMenuItemVariationReorderMode event,
    Emitter<MenuItemState> emit,
  ) async {
    if (state is! MenuItemLoaded) return;
    final current = state as MenuItemLoaded;
    final nextValue = event.isAllowed ?? !current.isVariationReorderAllowed;
    if (nextValue != current.isVariationReorderAllowed) {
      emit(current.copyWith(isVariationReorderAllowed: nextValue));
    }
  }

  Future<void> _onReorderMenuItemVariations(
    ReorderMenuItemVariations event,
    Emitter<MenuItemState> emit,
  ) async {
    if (state is! MenuItemLoaded || event.item.id == null) return;
    final currentState = state as MenuItemLoaded;
    final vars = List<MenuItemVariation>.from(event.item.variations);

    if (event.oldIndex < 0 || event.oldIndex >= vars.length) return;
    if (event.newIndex < 0 || event.newIndex > vars.length) return;

    final moved = vars.removeAt(event.oldIndex);
    final insertIndex = event.newIndex.clamp(0, vars.length);
    vars.insert(insertIndex, moved);

    final updatedVars = <MenuItemVariation>[
      for (int i = 0; i < vars.length; i++)
        vars[i].copyWith(sortOrderIndex: i),
    ];

    final updatedItem = event.item.copyWith(variations: updatedVars);
    final optimisticAll = currentState.items
        .map((it) => it.id == updatedItem.id ? updatedItem : it)
        .toList();

    emit(currentState.copyWith(items: optimisticAll));

    try {
      await updateMenuItemVariationSortOrdersUseCase(
        menuItemId: event.item.id!,
        variations: updatedVars,
      );
      await _reloadSilently(emit);
      event.onSuccess?.call();
    } catch (e, stackTrace) {
      debugPrint('ReorderMenuItemVariations Exception: $e\n$stackTrace');
      emit(currentState);
      event.onError?.call(e.toString());
    }
  }

  Future<void> _reloadSilently(Emitter<MenuItemState> emit) async {
    try {
      int? catId;
      int? subcatId;
      Map<int, Uint8List> prebuiltPdfs = const {};
      bool isPrebuilding = false;
      bool isReorderAllowed = false;
      bool isVariationReorderAllowed = false;
      if (state is MenuItemLoaded) {
        final s = state as MenuItemLoaded;
        catId = s.categoryIdFilter;
        subcatId = s.subcategoryIdFilter;
        prebuiltPdfs = s.prebuiltColumnsBarcodePdfBytes;
        isPrebuilding = s.isPrebuildingBarcodePdf;
        isReorderAllowed = s.isReorderAllowed;
        isVariationReorderAllowed = s.isVariationReorderAllowed;
      }

      List<MenuItem> items;
      if (subcatId != null) {
        items = await getMenuItemsBySubcategoryUseCase(subcatId);
      } else if (catId != null) {
        items = await getMenuItemsByCategoryUseCase(catId);
      } else {
        items = await getMenuItemsUseCase();
      }
      emit(
        MenuItemLoaded(
          items: items,
          categoryIdFilter: catId,
          subcategoryIdFilter: subcatId,
          prebuiltColumnsBarcodePdfBytes: prebuiltPdfs,
          isPrebuildingBarcodePdf: isPrebuilding,
          isReorderAllowed: isReorderAllowed,
          isVariationReorderAllowed: isVariationReorderAllowed,
        ),
      );
      if (items.isNotEmpty) {
        _triggerBackgroundBarcodePdfPrebuild();
      }
    } catch (e) {
      emit(MenuItemError(e.toString()));
    }
  }
}
