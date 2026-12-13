import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../entities/void_refund_log_models.dart';
import '../repositories/void_refund_log_repository.dart';

class WatchVoidRefundLogsUseCase {
  final VoidRefundLogRepository repository;

  const WatchVoidRefundLogsUseCase(this.repository);

  Stream<List<VoidRefundLogEntity>> call() {
    return repository.watchLogs();
  }
}

class GetVoidRefundLogsUseCase {
  final VoidRefundLogRepository repository;

  const GetVoidRefundLogsUseCase(this.repository);

  Future<Either<Failure, List<VoidRefundLogEntity>>> call({
    VoidRefundEventType? eventType,
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return repository.getLogs(
      eventType: eventType,
      searchQuery: searchQuery,
      startDate: startDate,
      endDate: endDate,
    );
  }
}

class LogVoidRefundUseCase {
  final VoidRefundLogRepository repository;

  const LogVoidRefundUseCase(this.repository);

  Future<Either<Failure, int>> call({
    required VoidRefundEventType eventType,
    required String referenceType,
    int? referenceId,
    int? orderId,
    int? invoiceId,
    String? tableLabel,
    String? itemName,
    int quantity = 1,
    double amountAffected = 0.0,
    required String reasonCode,
    required String reasonLabel,
    String? customNotes,
    String? performedBy,
  }) {
    return repository.logEvent(
      eventType: eventType,
      referenceType: referenceType,
      referenceId: referenceId,
      orderId: orderId,
      invoiceId: invoiceId,
      tableLabel: tableLabel,
      itemName: itemName,
      quantity: quantity,
      amountAffected: amountAffected,
      reasonCode: reasonCode,
      reasonLabel: reasonLabel,
      customNotes: customNotes,
      performedBy: performedBy,
    );
  }
}
