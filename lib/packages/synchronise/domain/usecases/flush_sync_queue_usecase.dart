import 'package:dartz/dartz.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../entities/sync_status.dart';
import '../repositories/sync_repository.dart';

class FlushSyncQueueUseCase {
  final SyncRepository repository;
  FlushSyncQueueUseCase(this.repository);

  Future<Either<Failure, SyncResult>> call() {
    return repository.flushSyncQueue();
  }
}
