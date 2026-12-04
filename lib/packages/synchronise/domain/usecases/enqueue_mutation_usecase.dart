import 'package:dartz/dartz.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../../data/models/sync_operation_type.dart';
import '../repositories/sync_repository.dart';

class EnqueueMutationUseCase {
  final SyncRepository repository;
  EnqueueMutationUseCase(this.repository);

  Future<Either<Failure, int>> call({
    required String entityType,
    required SyncOperationType operation,
    String? recordHashId,
    required Map<String, dynamic> payload,
  }) {
    return repository.enqueueMutation(
      entityType: entityType,
      operation: operation,
      recordHashId: recordHashId,
      payload: payload,
    );
  }
}
