import '../entities/sync_status.dart';
import '../repositories/sync_repository.dart';

class GetSyncStatusStreamUseCase {
  final SyncRepository repository;
  GetSyncStatusStreamUseCase(this.repository);

  Stream<SyncStatus> call() {
    return repository.syncStatusStream;
  }
}
