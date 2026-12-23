import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../../domain/usecases/enqueue_mutation_usecase.dart';
import '../models/sync_operation_type.dart';

class SyncDispatcher {
  static Future<void> dispatch({
    required String entityType,
    required SyncOperationType operation,
    String? recordHashId,
    required Map<String, dynamic> payload,
  }) async {
    if (!sl.isRegistered<EnqueueMutationUseCase>()) {
      throw StateError('Sync mutation queue is not initialized.');
    }
    await sl<EnqueueMutationUseCase>().call(
      entityType: entityType,
      operation: operation,
      recordHashId: recordHashId,
      payload: payload,
    );
  }
}
