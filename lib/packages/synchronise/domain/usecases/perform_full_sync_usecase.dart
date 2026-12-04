import 'package:dartz/dartz.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../entities/sync_status.dart';
import '../repositories/sync_repository.dart';

class PerformFullSyncUseCase {
  final SyncRepository repository;
  PerformFullSyncUseCase(this.repository);

  Future<Either<Failure, SyncResult>> call({
    void Function(double progress, String status)? onProgress,
  }) {
    return repository.performFullSnapshotSync(onProgress: onProgress);
  }
}
