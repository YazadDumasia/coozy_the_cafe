import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/activity_tracking_models.dart';
import '../../domain/repositories/activity_repository.dart';
import '../../domain/services/activity_actor_resolver.dart';
import '../datasources/activity_local_data_source.dart';
import '../datasources/activity_remote_data_source.dart';

class ActivityRepositoryImpl implements ActivityRepository {
  ActivityRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.actorResolver,
  });

  static const int pushChunkSize = 20;
  static const int pullChunkSize = 50;
  static const int _maxPullChunksPerSync = 10;
  static const Uuid _uuid = Uuid();

  final ActivityLocalDataSource localDataSource;
  final ActivityRemoteDataSource remoteDataSource;
  final ActivityActorResolver actorResolver;

  @override
  Stream<int> watchActivityTicker() => localDataSource.watchTicker();

  @override
  Future<Either<Failure, ActivityActorContext>> resolveActorContext() async {
    try {
      final ctx = await actorResolver.resolveActiveActor();
      return Right(ctx);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ActivityUserProfileSummary>>> getSelectableUsers({
    required ActivityActorContext viewer,
  }) async {
    try {
      if (!viewer.canViewActivity) {
        return const Left(
          PermissionFailure(
            message: 'Your role cannot inspect activity logs.',
            statusCode: 403,
          ),
        );
      }
      final users = await localDataSource.getSelectableUsers(viewer: viewer);
      return Right(users);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, ActivityPageResult>> getLogsPage({
    required ActivityFilter filter,
    required int limit,
    required int offset,
    bool syncFromRemote = false,
  }) async {
    try {
      final actor = await actorResolver.resolveActiveActor();
      if (!actor.canViewActivity) {
        return const Left(
          PermissionFailure(
            message: 'Only Owner, Superuser, Admin, or Manager accounts can inspect activity history.',
            statusCode: 403,
          ),
        );
      }

      if (syncFromRemote && remoteDataSource.isAvailable) {
        try {
          await _syncDirtyBestEffort();
          await _pullRemoteChunksBestEffort(
            actor: actor,
            filter: filter,
            targetTotalLimit: limit + offset,
          );
        } catch (_) {
          // Offline / backend unreachable — gracefully serve local cache.
        }
      }

      final pageItemsPlusOne = await localDataSource.getLogsPaged(
        includeOwnerTier: actor.includeOwnerTier,
        filter: filter,
        limit: limit + 1,
        offset: offset,
      );
      final hasMore = pageItemsPlusOne.length > limit;
      final items = hasMore
          ? pageItemsPlusOne.take(limit).toList(growable: false)
          : pageItemsPlusOne;

      final kpiSummary = await localDataSource.getKpiSummary(
        includeOwnerTier: actor.includeOwnerTier,
        filter: filter,
      );

      return Right(
        ActivityPageResult(
          items: items,
          kpiSummary: kpiSummary,
          hasMore: hasMore,
          actorContext: actor,
        ),
      );
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserActivityLogEntity>> recordActivity(
    RecordActivityInput input,
  ) async {
    try {
      final actor =
          input.actorOverride ?? await actorResolver.resolveActiveActor();
      final saved = await localDataSource.insertActivity(
        actor: actor,
        input: input,
      );
      return Right(saved);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteLog({
    required int id,
    required String hashId,
  }) async {
    try {
      final actor = await actorResolver.resolveActiveActor();
      if (!actor.canDeleteLogs) {
        return const Left(
          PermissionFailure(
            message: 'Only Owner or Superuser can delete activity logs.',
            statusCode: 403,
          ),
        );
      }

      if (remoteDataSource.isAvailable) {
        try {
          await remoteDataSource.deleteLog(hashId);
        } on RemoteActivityHttpException catch (e) {
          if (e.statusCode == 401 || e.statusCode == 403) {
            return Left(
              PermissionFailure(message: e.message, statusCode: e.statusCode),
            );
          }
          if (e.statusCode != 404) {
            return Left(
              ServerFailure(message: e.message, statusCode: e.statusCode),
            );
          }
        } catch (_) {
          // Network offline — enqueue tombstone locally for sync.
        }
      }

      await localDataSource.deleteLogLocal(id: id);
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, int>> purgeLogs({
    String? beforeDayKey,
    String? fromDayKey,
    String? toDayKey,
    bool confirmAll = false,
  }) async {
    try {
      final actor = await actorResolver.resolveActiveActor();
      if (!actor.canDeleteLogs) {
        return const Left(
          PermissionFailure(
            message: 'Only Owner or Superuser can purge activity logs.',
            statusCode: 403,
          ),
        );
      }

      if (remoteDataSource.isAvailable) {
        try {
          await remoteDataSource.purgeLogs(
            beforeDayKey: beforeDayKey,
            fromDayKey: fromDayKey,
            toDayKey: toDayKey,
            confirmAll: confirmAll,
          );
        } on RemoteActivityHttpException catch (e) {
          if (e.statusCode == 401 || e.statusCode == 403) {
            return Left(
              PermissionFailure(message: e.message, statusCode: e.statusCode),
            );
          }
          return Left(
            ServerFailure(message: e.message, statusCode: e.statusCode),
          );
        } catch (_) {
          // Offline — local purge still enqueues delete tombstones.
        }
      }

      final deletedHashes = await localDataSource.purgeLogsLocal(
        beforeDayKey: beforeDayKey,
        fromDayKey: fromDayKey,
        toDayKey: toDayKey,
      );
      return Right(deletedHashes.length);
    } catch (e) {
      return Left(DatabaseFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> syncPendingLogs() async {
    try {
      if (!remoteDataSource.isAvailable) {
        return const Right(unit);
      }
      await _syncDirtyBestEffort();
      return const Right(unit);
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  Future<void> _syncDirtyBestEffort() async {
    final dirty = await localDataSource.getDirtyLogs(limit: 500);
    if (dirty.isEmpty) return;

    final totalChunks = (dirty.length / pushChunkSize).ceil();
    final batchSessionId = 'act_${_uuid.v4()}';
    for (int i = 0; i < dirty.length; i += pushChunkSize) {
      final end = (i + pushChunkSize < dirty.length)
          ? i + pushChunkSize
          : dirty.length;
      final chunk = dirty.sublist(i, end);
      final syncedHashes = await remoteDataSource.ingestLogs(
        chunk,
        batchSessionId: batchSessionId,
        chunkIndex: (i ~/ pushChunkSize) + 1,
        totalChunks: totalChunks,
      );
      if (syncedHashes.isNotEmpty) {
        await localDataSource.markSyncedByHashIds(syncedHashes);
      } else {
        await localDataSource.markSyncedByHashIds(
          chunk.map((e) => e.hashId).toList(growable: false),
        );
      }
    }
  }

  Future<void> _pullRemoteChunksBestEffort({
    required ActivityActorContext actor,
    required ActivityFilter filter,
    required int targetTotalLimit,
  }) async {
    int pageOffset = 0;
    final desiredFloor = targetTotalLimit > pullChunkSize
        ? targetTotalLimit
        : pullChunkSize;
    for (int chunk = 0; chunk < _maxPullChunksPerSync; chunk++) {
      final page = await remoteDataSource.fetchLogs(
        filter: filter,
        limit: pullChunkSize,
        offset: pageOffset,
      );
      if (page.items.isNotEmpty) {
        await localDataSource.upsertRemoteLogs(
          logs: page.items,
          includeOwnerTier: actor.includeOwnerTier,
        );
      }
      pageOffset += pullChunkSize;
      if (!page.hasMore ||
          page.items.isEmpty ||
          pageOffset >= desiredFloor * 2) {
        break;
      }
    }
  }
}
