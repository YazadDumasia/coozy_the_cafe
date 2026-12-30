import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;

import '../../domain/entities/invoice_management_entity.dart';
import '../../domain/services/invoice_pdf_generator.dart';
import '../../domain/usecases/get_paginated_invoices_usecase.dart';
import '../../domain/usecases/get_invoice_details_usecase.dart';
import '../../domain/usecases/get_invoice_details_by_order_id_usecase.dart';
import '../../domain/usecases/get_invoice_details_by_order_hash_id_usecase.dart';
import '../../domain/usecases/get_invoice_details_by_hash_id_usecase.dart';
import '../../domain/usecases/update_invoice_usecase.dart';
import '../../domain/usecases/delete_invoice_usecase.dart';
import '../../domain/usecases/get_payment_modes_usecase.dart';

part 'invoice_management_event.dart';
part 'invoice_management_state.dart';

class InvoiceManagementBloc
    extends Bloc<InvoiceManagementEvent, InvoiceManagementState> {
  final GetPaginatedInvoicesUseCase getPaginatedInvoicesUseCase;
  final GetInvoiceDetailsUseCase getInvoiceDetailsUseCase;
  final GetInvoiceDetailsByOrderIdUseCase getInvoiceDetailsByOrderIdUseCase;
  final GetInvoiceDetailsByOrderHashIdUseCase
  getInvoiceDetailsByOrderHashIdUseCase;
  final GetInvoiceDetailsByHashIdUseCase getInvoiceDetailsByHashIdUseCase;
  final UpdateInvoiceUseCase updateInvoiceUseCase;
  final DeleteInvoiceUseCase deleteInvoiceUseCase;
  final GetPaymentModesUseCase getPaymentModesUseCase;

  static const int pageSize = 15;

  InvoiceManagementBloc({
    required this.getPaginatedInvoicesUseCase,
    required this.getInvoiceDetailsUseCase,
    required this.getInvoiceDetailsByOrderIdUseCase,
    required this.getInvoiceDetailsByOrderHashIdUseCase,
    required this.getInvoiceDetailsByHashIdUseCase,
    required this.updateInvoiceUseCase,
    required this.deleteInvoiceUseCase,
    required this.getPaymentModesUseCase,
  }) : super(const InvoiceManagementInitialState()) {
    on<LoadInvoicesEvent>(_onLoadInvoices);
    on<LoadMoreInvoicesEvent>(_onLoadMoreInvoices);
    on<SelectInvoiceDateRangeEvent>(_onSelectDateRange);
    on<LoadInvoiceDetailsEvent>(_onLoadInvoiceDetails);
    on<LoadInvoiceDetailsByOrderIdEvent>(_onLoadInvoiceDetailsByOrderId);
    on<LoadInvoiceDetailsByOrderHashIdEvent>(
      _onLoadInvoiceDetailsByOrderHashId,
    );
    on<LoadInvoiceDetailsByHashIdEvent>(_onLoadInvoiceDetailsByHashId);
    on<UpdateInvoiceEvent>(_onUpdateInvoice);
    on<DeleteInvoiceEvent>(_onDeleteInvoice);
    on<InvoicePdfPrebuiltCompletedEvent>(_onInvoicePdfPrebuiltCompleted);
  }

  void _onInvoicePdfPrebuiltCompleted(
    InvoicePdfPrebuiltCompletedEvent event,
    Emitter<InvoiceManagementState> emit,
  ) {
    final currentState = state;
    if (currentState is InvoiceManagementLoadedState &&
        currentState.selectedInvoiceDetails?.invoice.id == event.invoiceId) {
      emit(
        currentState.copyWith(
          prebuiltThermalBytes: event.thermalBytes,
          prebuiltA4Bytes: event.a4Bytes,
          isGeneratingPdf: false,
        ),
      );
    }
  }

  void _triggerBackgroundPdfPrebuild(InvoiceDetailsEntity details) {
    Future(() async {
      try {
        final thermalBytes = await InvoicePdfGenerator.generatePdf(
          details: details,
          isA4Format: false,
          is58mm: false,
        );
        final a4Bytes = await InvoicePdfGenerator.generatePdf(
          details: details,
          isA4Format: true,
          is58mm: false,
        );
        add(
          InvoicePdfPrebuiltCompletedEvent(
            invoiceId: details.invoice.id,
            thermalBytes: thermalBytes,
            a4Bytes: a4Bytes,
          ),
        );
      } catch (e) {
        core.PlatformUtils.debugLog(
          InvoiceManagementBloc,
          'Background PDF prebuild in bloc failed: $e',
        );
      }
    });
  }

  Future<void> _onLoadInvoices(
    LoadInvoicesEvent event,
    Emitter<InvoiceManagementState> emit,
  ) async {
    final currentState = state;
    String query = '';
    DateTimeRange? range;
    List<String> paymentMethods = [];

    if (currentState is InvoiceManagementLoadedState) {
      query = event.searchQuery ?? currentState.searchQuery;
      range = event.dateRange ?? currentState.dateRange;
      paymentMethods =
          event.paymentMethods ?? currentState.selectedPaymentMethods;
    } else {
      query = event.searchQuery ?? '';
      range = event.dateRange;
      paymentMethods = event.paymentMethods ?? [];
    }

    if (currentState is! InvoiceManagementLoadedState) {
      emit(const InvoiceManagementLoadingState());
    }

    final modesResult = await getPaymentModesUseCase();
    List<PaymentMode> modes = [];
    modesResult.fold((_) {}, (data) => modes = data);

    final result = await getPaginatedInvoicesUseCase(
      GetPaginatedInvoicesParams(
        limit: pageSize,
        pageNo: 1,
        startDate: range?.start,
        endDate: range?.end,
        searchQuery: query,
        paymentMethods: paymentMethods.isNotEmpty ? paymentMethods : null,
      ),
    );

    result.fold(
      (failure) => emit(InvoiceManagementErrorState(failure.message)),
      (paginated) {
        final hasReachedMax = paginated.invoices.length >= paginated.totalCount;
        emit(
          InvoiceManagementLoadedState(
            invoices: paginated.invoices,
            totalCount: paginated.totalCount,
            currentPage: 1,
            hasReachedMax: hasReachedMax,
            searchQuery: query,
            dateRange: range,
            paymentModes: modes,
            selectedPaymentMethods: paymentMethods,
          ),
        );
      },
    );
  }

  Future<void> _onLoadMoreInvoices(
    LoadMoreInvoicesEvent event,
    Emitter<InvoiceManagementState> emit,
  ) async {
    final currentState = state;
    if (currentState is! InvoiceManagementLoadedState) return;
    if (currentState.hasReachedMax || currentState.isFetchingMore) return;

    emit(currentState.copyWith(isFetchingMore: true));

    final nextPage = currentState.currentPage + 1;
    final result = await getPaginatedInvoicesUseCase(
      GetPaginatedInvoicesParams(
        limit: pageSize,
        pageNo: nextPage,
        startDate: currentState.dateRange?.start,
        endDate: currentState.dateRange?.end,
        searchQuery: currentState.searchQuery,
        paymentMethods: currentState.selectedPaymentMethods.isNotEmpty
            ? currentState.selectedPaymentMethods
            : null,
      ),
    );

    result.fold(
      (failure) => emit(
        currentState.copyWith(
          isFetchingMore: false,
          errorMessage: failure.message,
        ),
      ),
      (paginated) {
        final updated = [...currentState.invoices, ...paginated.invoices];
        final hasReachedMax = updated.length >= paginated.totalCount;

        emit(
          currentState.copyWith(
            invoices: updated,
            totalCount: paginated.totalCount,
            currentPage: nextPage,
            hasReachedMax: hasReachedMax,
            isFetchingMore: false,
          ),
        );
      },
    );
  }

  Future<void> _onSelectDateRange(
    SelectInvoiceDateRangeEvent event,
    Emitter<InvoiceManagementState> emit,
  ) async {
    add(LoadInvoicesEvent(isRefresh: true, dateRange: event.dateRange));
  }

  Future<void> _onLoadInvoiceDetails(
    LoadInvoiceDetailsEvent event,
    Emitter<InvoiceManagementState> emit,
  ) async {
    final currentState = state;
    if (currentState is InvoiceManagementLoadedState) {
      emit(currentState.copyWith(isLoadingDetails: true));
      final result = await getInvoiceDetailsUseCase(event.invoiceId);
      result.fold(
        (failure) => emit(
          currentState.copyWith(
            isLoadingDetails: false,
            errorMessage: failure.message,
          ),
        ),
        (details) {
          emit(
            currentState.copyWith(
              isLoadingDetails: false,
              selectedInvoiceDetails: details,
              isGeneratingPdf: true,
            ),
          );
          _triggerBackgroundPdfPrebuild(details);
        },
      );
    } else {
      emit(const InvoiceManagementLoadingState());
      final modesResult = await getPaymentModesUseCase();
      List<PaymentMode> modes = [];
      modesResult.fold((_) {}, (data) => modes = data);

      final result = await getInvoiceDetailsUseCase(event.invoiceId);
      result.fold(
        (failure) => emit(InvoiceManagementErrorState(failure.message)),
        (details) {
          emit(
            InvoiceManagementLoadedState(
              invoices: const [],
              totalCount: 0,
              currentPage: 1,
              hasReachedMax: true,
              selectedInvoiceDetails: details,
              paymentModes: modes,
              isGeneratingPdf: true,
            ),
          );
          _triggerBackgroundPdfPrebuild(details);
        },
      );
    }
  }

  Future<void> _onLoadInvoiceDetailsByOrderId(
    LoadInvoiceDetailsByOrderIdEvent event,
    Emitter<InvoiceManagementState> emit,
  ) async {
    final currentState = state;
    if (currentState is InvoiceManagementLoadedState) {
      emit(currentState.copyWith(isLoadingDetails: true));
      final result = await getInvoiceDetailsByOrderIdUseCase(event.orderId);
      result.fold(
        (failure) => emit(
          currentState.copyWith(
            isLoadingDetails: false,
            errorMessage: failure.message,
          ),
        ),
        (details) {
          emit(
            currentState.copyWith(
              isLoadingDetails: false,
              selectedInvoiceDetails: details,
              isGeneratingPdf: true,
            ),
          );
          _triggerBackgroundPdfPrebuild(details);
        },
      );
    } else {
      emit(const InvoiceManagementLoadingState());
      final modesResult = await getPaymentModesUseCase();
      List<PaymentMode> modes = [];
      modesResult.fold((_) {}, (data) => modes = data);

      final result = await getInvoiceDetailsByOrderIdUseCase(event.orderId);
      result.fold(
        (failure) => emit(InvoiceManagementErrorState(failure.message)),
        (details) {
          emit(
            InvoiceManagementLoadedState(
              invoices: const [],
              totalCount: 0,
              currentPage: 1,
              hasReachedMax: true,
              selectedInvoiceDetails: details,
              paymentModes: modes,
              isGeneratingPdf: true,
            ),
          );
          _triggerBackgroundPdfPrebuild(details);
        },
      );
    }
  }

  Future<void> _onLoadInvoiceDetailsByOrderHashId(
    LoadInvoiceDetailsByOrderHashIdEvent event,
    Emitter<InvoiceManagementState> emit,
  ) async {
    final currentState = state;
    if (currentState is InvoiceManagementLoadedState) {
      emit(currentState.copyWith(isLoadingDetails: true));
      final result = await getInvoiceDetailsByOrderHashIdUseCase(
        event.orderHashId,
      );
      result.fold(
        (failure) => emit(
          currentState.copyWith(
            isLoadingDetails: false,
            errorMessage: failure.message,
          ),
        ),
        (details) {
          emit(
            currentState.copyWith(
              isLoadingDetails: false,
              selectedInvoiceDetails: details,
              isGeneratingPdf: true,
            ),
          );
          _triggerBackgroundPdfPrebuild(details);
        },
      );
    } else {
      emit(const InvoiceManagementLoadingState());
      final modesResult = await getPaymentModesUseCase();
      List<PaymentMode> modes = [];
      modesResult.fold((_) {}, (data) => modes = data);

      final result = await getInvoiceDetailsByOrderHashIdUseCase(
        event.orderHashId,
      );
      result.fold(
        (failure) => emit(InvoiceManagementErrorState(failure.message)),
        (details) {
          emit(
            InvoiceManagementLoadedState(
              invoices: const [],
              totalCount: 0,
              currentPage: 1,
              hasReachedMax: true,
              selectedInvoiceDetails: details,
              paymentModes: modes,
              isGeneratingPdf: true,
            ),
          );
          _triggerBackgroundPdfPrebuild(details);
        },
      );
    }
  }

  Future<void> _onLoadInvoiceDetailsByHashId(
    LoadInvoiceDetailsByHashIdEvent event,
    Emitter<InvoiceManagementState> emit,
  ) async {
    final currentState = state;
    if (currentState is InvoiceManagementLoadedState) {
      emit(currentState.copyWith(isLoadingDetails: true));
      final result = await getInvoiceDetailsByHashIdUseCase(event.hashId);
      result.fold(
        (failure) => emit(
          currentState.copyWith(
            isLoadingDetails: false,
            errorMessage: failure.message,
          ),
        ),
        (details) {
          emit(
            currentState.copyWith(
              isLoadingDetails: false,
              selectedInvoiceDetails: details,
              isGeneratingPdf: true,
            ),
          );
          _triggerBackgroundPdfPrebuild(details);
        },
      );
    } else {
      emit(const InvoiceManagementLoadingState());
      final modesResult = await getPaymentModesUseCase();
      List<PaymentMode> modes = [];
      modesResult.fold((_) {}, (data) => modes = data);

      final result = await getInvoiceDetailsByHashIdUseCase(event.hashId);
      result.fold(
        (failure) => emit(InvoiceManagementErrorState(failure.message)),
        (details) {
          emit(
            InvoiceManagementLoadedState(
              invoices: const [],
              totalCount: 0,
              currentPage: 1,
              hasReachedMax: true,
              selectedInvoiceDetails: details,
              paymentModes: modes,
              isGeneratingPdf: true,
            ),
          );
          _triggerBackgroundPdfPrebuild(details);
        },
      );
    }
  }

  Future<void> _onUpdateInvoice(
    UpdateInvoiceEvent event,
    Emitter<InvoiceManagementState> emit,
  ) async {
    final result = await updateInvoiceUseCase(
      UpdateInvoiceParams(invoice: event.invoice, items: event.items),
    );

    result.fold(
      (failure) {
        if (state is InvoiceManagementLoadedState) {
          emit(
            (state as InvoiceManagementLoadedState).copyWith(
              errorMessage: failure.message,
            ),
          );
        }
      },
      (_) {
        emit(const InvoiceUpdatedSuccessState());
        add(const LoadInvoicesEvent(isRefresh: true));
        add(LoadInvoiceDetailsEvent(event.invoice.id));
      },
    );
  }

  Future<void> _onDeleteInvoice(
    DeleteInvoiceEvent event,
    Emitter<InvoiceManagementState> emit,
  ) async {
    final result = await deleteInvoiceUseCase(event.invoiceId);

    result.fold(
      (failure) {
        if (state is InvoiceManagementLoadedState) {
          emit(
            (state as InvoiceManagementLoadedState).copyWith(
              errorMessage: failure.message,
            ),
          );
        }
      },
      (_) {
        emit(const InvoiceDeletedSuccessState());
        add(const LoadInvoicesEvent(isRefresh: true));
      },
    );
  }
}
