import 'package:dartz/dartz.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import '../../data/models/sync_operation_type.dart';
import '../../data/models/sync_mutation_dto.dart';
import '../entities/sync_status.dart';

abstract class SyncRepository {
  /// Stream that emits current sync status, progress, and pending item counts
  Stream<SyncStatus> get syncStatusStream;

  /// Gets the current immediate sync status
  Future<SyncStatus> getCurrentStatus();

  /// Enqueues an offline/online CRUD or Reorder mutation into the persistent outbox
  Future<Either<Failure, int>> enqueueMutation({
    required String entityType,
    required SyncOperationType operation,
    String? recordHashId,
    required Map<String, dynamic> payload,
  });

  /// Performs full snapshot sync: downloads server state and merges into local Drift DB
  Future<Either<Failure, SyncResult>> performFullSnapshotSync({
    void Function(double progress, String status)? onProgress,
  });

  /// Flushes pending mutations in the outbox queue to the server (batches of 20 for orders/invoices)
  Future<Either<Failure, SyncResult>> flushSyncQueue();

  Future<List<SyncMutationDto>> getFailedMutations({int limit = 100});

  Future<bool> retryFailedMutation(int id);

  Future<bool> discardFailedMutation(int id);

  /// Sets offline sync background timer interval in minutes (0 means disabled)
  Future<void> setSyncIntervalMinutes(int minutes);

  /// Gets offline sync background timer interval in minutes
  Future<int> getSyncIntervalMinutes();
}
