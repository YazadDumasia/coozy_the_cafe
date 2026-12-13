import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';

import '../../domain/entities/void_refund_log_models.dart';
import '../../domain/repositories/void_refund_log_repository.dart';
import '../datasources/void_refund_log_local_data_source.dart';

class VoidRefundLogRepositoryImpl implements VoidRefundLogRepository {
  final VoidRefundLogLocalDataSource localDataSource;

  const VoidRefundLogRepositoryImpl({required this.localDataSource});

  @override
  Stream<List<VoidRefundLogEntity>> watchLogs() {
    return localDataSource.watchLogs();
  }

  @override
  Future<Either<Failure, List<VoidRefundLogEntity>>> getLogs({
    VoidRefundEventType? eventType,
    String? searchQuery,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final result = await localDataSource.getLogs(
        eventType: eventType,
        searchQuery: searchQuery,
        startDate: startDate,
        endDate: endDate,
      );
      return Right(result);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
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
  }) async {
    try {
      final id = await localDataSource.logEvent(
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
      return Right(id);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }
}
