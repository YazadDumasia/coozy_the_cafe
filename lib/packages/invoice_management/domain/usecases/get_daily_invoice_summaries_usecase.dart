import 'package:dartz/dartz.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../entities/invoice_management_entity.dart';
import '../repositories/invoice_management_repository.dart';

class GetDailyInvoiceSummariesUseCase {
  final InvoiceManagementRepository repository;

  GetDailyInvoiceSummariesUseCase(this.repository);

  Future<Either<Failure, Map<String, DailyInvoiceSummaryEntity>>> call(
    List<String> dayKeys,
  ) {
    return repository.getDailySummariesForKeys(dayKeys);
  }
}
