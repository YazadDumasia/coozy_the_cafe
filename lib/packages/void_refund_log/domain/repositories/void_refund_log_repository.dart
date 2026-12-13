import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../entities/void_refund_log_models.dart';

abstract class VoidRefundLogRepository {
  Stream<List<VoidRefundLogEntity>> watchLogs();

  Future<Either<Failure, List<VoidRefundLogEntity>>> getLogs({
    VoidRefundEventType? eventType,
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
  });

  Future<Either<Failure, int>> logEvent({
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
  });
}
