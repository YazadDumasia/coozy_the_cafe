import 'package:dartz/dartz.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../entities/invoice_management_entity.dart';
import '../repositories/invoice_management_repository.dart';

class GetInvoicesCursorFeedParams {
  final int limit;
  final String? maxDayKey;
  final String? cursorDayKey;
  final int? cursorCreatedAtMs;
  final int? cursorId;

  const GetInvoicesCursorFeedParams({
    required this.limit,
    this.maxDayKey,
    this.cursorDayKey,
    this.cursorCreatedAtMs,
    this.cursorId,
  });
}

class GetInvoicesCursorFeedUseCase {
  final InvoiceManagementRepository repository;

  GetInvoicesCursorFeedUseCase(this.repository);

  Future<Either<Failure, InvoiceCursorFeedEntity>> call(
    GetInvoicesCursorFeedParams params,
  ) {
    return repository.getInvoicesCursorFeed(
      limit: params.limit,
      maxDayKey: params.maxDayKey,
      cursorDayKey: params.cursorDayKey,
      cursorCreatedAtMs: params.cursorCreatedAtMs,
      cursorId: params.cursorId,
    );
  }
}
