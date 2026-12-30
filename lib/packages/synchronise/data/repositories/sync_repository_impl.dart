import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/shared/utils/components/local_keys_enum.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/sync_status.dart';
import '../../domain/repositories/sync_repository.dart';
import '../datasources/sync_local_data_source.dart';
import '../datasources/sync_remote_data_source.dart';
import '../models/sync_batch_dto.dart';
import '../models/sync_chunk_dto.dart';
import '../models/sync_mutation_dto.dart';
import '../models/sync_operation_type.dart';

class SyncRepositoryImpl implements SyncRepository {
  final SyncLocalDataSource localDataSource;
  final SyncRemoteDataSource remoteDataSource;
  final NetworkInfo networkInfo;
  final SharedPreferences sharedPreferences;

  static const String _prefSyncIntervalKey = 'sync_offline_interval_minutes';
  static const String _prefLastSyncTimeKey = 'sync_last_completed_timestamp';
  static const String _prefSyncCursorKey = 'sync_delta_cursor';
  static const String _prefSyncCursorIdKey = 'sync_delta_cursor_id';
  static const String _prefSyncDeviceIdKey = 'sync_device_id';
  static const int _syncChunkSize = 20;

  final BehaviorSubject<SyncStatus> _statusSubject =
      BehaviorSubject<SyncStatus>.seeded(const SyncStatus());

  StreamSubscription? _pendingCountSub;
  StreamSubscription? _networkSub;
  Future<String>? _deviceIdFuture;

  SyncRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.networkInfo,
    required this.sharedPreferences,
  }) {
    _initRepository();
  }

  void _initRepository() async {
    // 1. Initial status from local store
    final lastTimeStr = sharedPreferences.getString(_prefLastSyncTimeKey);
    final lastTime = lastTimeStr != null
        ? DateTime.tryParse(lastTimeStr)
        : null;
    final isConnected = await networkInfo.isConnected;
    final pendingCount = await localDataSource.getPendingCount();

    _statusSubject.add(
      SyncStatus(
        isOnline: isConnected,
        isSyncing: false,
        pendingCount: pendingCount,
        lastSyncTime: lastTime,
      ),
    );

    // 2. Watch local outbox count changes
    _pendingCountSub = localDataSource.watchPendingCount().listen((count) {
      final current = _statusSubject.value;
      _statusSubject.add(current.copyWith(pendingCount: count));
    });

    // 3. Listen to network connectivity transitions
    _networkSub = networkInfo.onStatusChange.listen((status) async {
      final isOnline = await networkInfo.isConnected;
      final current = _statusSubject.value;
      _statusSubject.add(current.copyWith(isOnline: isOnline));

      // Auto-flush queue when connection is restored
      if (isOnline && current.pendingCount > 0 && !current.isSyncing) {
        flushSyncQueue();
      }
    });

    // 4. Auto-recover any orphaned mutations left in 'PROCESSING'
    await localDataSource.resetPendingMutations();
  }

  @override
  Stream<SyncStatus> get syncStatusStream => _statusSubject.stream;

  @override
  Future<SyncStatus> getCurrentStatus() async {
    final isConnected = await networkInfo.isConnected;
    final pendingCount = await localDataSource.getPendingCount();
    final lastTimeStr = sharedPreferences.getString(_prefLastSyncTimeKey);
    final lastTime = lastTimeStr != null
        ? DateTime.tryParse(lastTimeStr)
        : null;

    final updated = _statusSubject.value.copyWith(
      isOnline: isConnected,
      pendingCount: pendingCount,
      lastSyncTime: lastTime,
    );
    _statusSubject.add(updated);
    return updated;
  }

  @override
  Future<Either<Failure, int>> enqueueMutation({
    required String entityType,
    required SyncOperationType operation,
    String? recordHashId,
    required Map<String, dynamic> payload,
  }) async {
    try {
      final id = await localDataSource.enqueueMutation(
        entityType: entityType,
        operation: operation.nameString,
        recordHashId: recordHashId,
        payload: payload,
      );

      // If online and not currently syncing, trigger auto-flush in background
      final isConnected = await networkInfo.isConnected;
      if (isConnected && !_statusSubject.value.isSyncing) {
        unawaited(flushSyncQueue());
      }

      return Right(id);
    } catch (e) {
      return Left(DatabaseFailure(message: 'Failed to enqueue mutation: $e'));
    }
  }

  @override
  Future<Either<Failure, SyncResult>> performFullSnapshotSync({
    void Function(double progress, String status)? onProgress,
  }) async {
    final isConnected = await networkInfo.isConnected;
    if (!isConnected) {
      return Left(
        const NoInternetFailure(
          message: 'Cannot perform full sync while offline.',
        ),
      );
    }

    _statusSubject.add(
      _statusSubject.value.copyWith(
        isSyncing: true,
        progress: 0.05,
        currentAction: 'Fetching server snapshot...',
      ),
    );
    onProgress?.call(0.05, 'Fetching server snapshot...');

    try {
      // 1. First flush any pending local outbox mutations to ensure server has local edits
      final pendingCount = await localDataSource.getPendingCount();
      if (pendingCount > 0) {
        onProgress?.call(0.15, 'Flushing pending local changes...');
        await flushSyncQueue();
      }

      // 2. Fetch server global snapshot
      onProgress?.call(0.35, 'Downloading global cafe state...');
      final snapshot = await remoteDataSource.fetchSnapshot();

      // 3. Ingest snapshot into local Drift database
      onProgress?.call(0.55, 'Merging global data into local database...');
      final importedCount = await localDataSource.ingestSnapshot(
        snapshot,
        onProgress: (p, s) {
          final mapped = 0.55 + (p * 0.40);
          onProgress?.call(mapped, s);
        },
      );

      onProgress?.call(0.96, 'Fetching incremental server changes...');
      final viewer = _resolveActivityViewerFlags();
      final cursorKey = '${_prefSyncCursorKey}_${viewer.cursorSuffix}';
      final cursorIdKey = '${_prefSyncCursorIdKey}_${viewer.cursorSuffix}';
      String? cursor =
          sharedPreferences.getString(cursorKey) ??
          sharedPreferences.getString(_prefSyncCursorKey);
      int? cursorId = sharedPreferences.getInt(cursorIdKey);
      final deviceId = await _resolveDeviceId();

      for (int page = 0; page < 20; page++) {
        final delta = await remoteDataSource.fetchDelta(
          cursor: cursor,
          cursorId: cursorId,
          limit: 100,
          deviceId: deviceId,
        );
        final items =
            (delta['items'] as List?) ??
            (delta['changes'] as List?) ??
            const <dynamic>[];
        final tombstones = (delta['tombstones'] as List?) ?? const <dynamic>[];
        if (items.isNotEmpty || tombstones.isNotEmpty) {
          await localDataSource.ingestActivityDeltaChunk(
            items: items,
            tombstones: tombstones,
            includeOwnerTier: viewer.includeOwnerTier,
            canViewActivity: viewer.canViewActivity,
          );
        }

        final nextCursor =
            delta['cursor'] as String? ??
            delta['server_time'] as String? ??
            delta['serverTime'] as String?;
        final nextCursorId = (delta['next_cursor_id'] as num?)?.toInt();
        if (nextCursor != null && nextCursor.isNotEmpty) {
          cursor = nextCursor;
          await sharedPreferences.setString(cursorKey, nextCursor);
          await sharedPreferences.setString(_prefSyncCursorKey, nextCursor);
        }
        if (nextCursorId != null) {
          cursorId = nextCursorId;
          await sharedPreferences.setInt(cursorIdKey, nextCursorId);
        }
        final hasMoreDelta =
            delta['has_more'] == true || delta['hasMore'] == true;
        if (!hasMoreDelta || items.isEmpty) {
          break;
        }
      }

      final now = DateTime.now().toUtc();
      await sharedPreferences.setString(
        _prefLastSyncTimeKey,
        now.toIso8601String(),
      );

      _statusSubject.add(
        _statusSubject.value.copyWith(
          isSyncing: false,
          progress: 1.0,
          currentAction: 'Snapshot sync complete',
          lastSyncTime: now,
          clearLastError: true,
        ),
      );
      onProgress?.call(1.0, 'Sync complete');

      return Right(
        SyncResult(
          isSuccess: true,
          processedCount: importedCount,
          message:
              'Full sync completed successfully ($importedCount records synchronized)',
          timestamp: now,
        ),
      );
    } catch (e) {
      final errorMsg = 'Snapshot sync failed: $e';
      _statusSubject.add(
        _statusSubject.value.copyWith(isSyncing: false, lastError: errorMsg),
      );
      return Left(ServerFailure(message: errorMsg));
    }
  }

  @override
  Future<Either<Failure, SyncResult>> flushSyncQueue() async {
    final isConnected = await networkInfo.isConnected;
    if (!isConnected) {
      return Left(
        const NoInternetFailure(
          message: 'Cannot flush sync queue while offline.',
        ),
      );
    }

    if (_statusSubject.value.isSyncing) {
      return Right(
        SyncResult(
          isSuccess: true,
          message: 'Sync is already running',
          timestamp: DateTime.now(),
        ),
      );
    }

    _statusSubject.add(
      _statusSubject.value.copyWith(
        isSyncing: true,
        currentAction: 'Flushing pending outbox...',
      ),
    );

    try {
      int totalProcessed = 0;
      bool hasMore = true;

      while (hasMore) {
        final pending = await localDataSource.getPendingMutations(limit: 50);
        if (pending.isEmpty) {
          hasMore = false;
          break;
        }

        // Separate orders, invoices, user_activity_logs, and generic mutations
        final orderMutations = pending
            .where((m) => m.entityType == 'orders')
            .toList();
        final invoiceMutations = pending
            .where((m) => m.entityType == 'invoices')
            .toList();
        final activityMutations = pending
            .where((m) => m.entityType == 'user_activity_logs')
            .toList();
        final genericMutations = pending
            .where(
              (m) =>
                  m.entityType != 'orders' &&
                  m.entityType != 'invoices' &&
                  m.entityType != 'user_activity_logs',
            )
            .toList();

        // 1. Process Orders in chunks of 20
        if (orderMutations.isNotEmpty) {
          totalProcessed += await _flushOrdersChunked(orderMutations);
        }

        // 2. Process Invoices in chunks of 20
        if (invoiceMutations.isNotEmpty) {
          totalProcessed += await _flushInvoicesChunked(invoiceMutations);
        }

        // 3. Process Activity Logs in chunks of 20
        if (activityMutations.isNotEmpty) {
          totalProcessed += await _flushActivityLogsChunked(activityMutations);
        }

        // 4. Process Generic Mutations in chunks of 20
        if (genericMutations.isNotEmpty) {
          totalProcessed += await _flushGenericMutations(genericMutations);
        }
      }

      final now = DateTime.now().toUtc();
      final remainingCount = await localDataSource.getPendingCount();

      _statusSubject.add(
        _statusSubject.value.copyWith(
          isSyncing: false,
          pendingCount: remainingCount,
          lastSyncTime: now,
          clearLastError: true,
        ),
      );

      return Right(
        SyncResult(
          isSuccess: true,
          processedCount: totalProcessed,
          message: 'Successfully synchronized $totalProcessed mutations',
          timestamp: now,
        ),
      );
    } catch (e) {
      final errorMsg = 'Flush sync queue failed: $e';
      _statusSubject.add(
        _statusSubject.value.copyWith(isSyncing: false, lastError: errorMsg),
      );
      return Left(ServerFailure(message: errorMsg));
    }
  }

  Future<int> _flushOrdersChunked(List<dynamic> mutations) {
    return _flushDomainChunked(
      mutations: mutations,
      sessionPrefix: 'ord_sync',
      sendChunk:
          ({
            required String deviceId,
            required String batchSessionId,
            required int chunkIndex,
            required int totalChunks,
            required bool isLastBatch,
            required List<int> mutationIds,
            required List<Map<String, dynamic>> payloads,
          }) => remoteDataSource.pushOrdersChunk(
            SyncChunkedOrdersRequest(
              cafeId: 'coozy_cafe_main',
              deviceId: deviceId,
              batchSessionId: batchSessionId,
              chunkIndex: chunkIndex,
              totalChunks: totalChunks,
              batchSize: _syncChunkSize,
              isLastBatch: isLastBatch,
              mutationIds: mutationIds,
              orders: payloads,
            ),
          ),
    );
  }

  Future<int> _flushInvoicesChunked(List<dynamic> mutations) {
    return _flushDomainChunked(
      mutations: mutations,
      sessionPrefix: 'inv_sync',
      sendChunk:
          ({
            required String deviceId,
            required String batchSessionId,
            required int chunkIndex,
            required int totalChunks,
            required bool isLastBatch,
            required List<int> mutationIds,
            required List<Map<String, dynamic>> payloads,
          }) => remoteDataSource.pushInvoicesChunk(
            SyncChunkedInvoicesRequest(
              cafeId: 'coozy_cafe_main',
              deviceId: deviceId,
              batchSessionId: batchSessionId,
              chunkIndex: chunkIndex,
              totalChunks: totalChunks,
              batchSize: _syncChunkSize,
              isLastBatch: isLastBatch,
              mutationIds: mutationIds,
              invoices: payloads,
            ),
          ),
    );
  }

  Future<int> _flushActivityLogsChunked(List<dynamic> mutations) {
    return _flushDomainChunked(
      mutations: mutations,
      sessionPrefix: 'act_sync',
      sendChunk:
          ({
            required String deviceId,
            required String batchSessionId,
            required int chunkIndex,
            required int totalChunks,
            required bool isLastBatch,
            required List<int> mutationIds,
            required List<Map<String, dynamic>> payloads,
          }) => remoteDataSource.pushActivityLogsChunk(
            SyncChunkedActivityLogsRequest(
              cafeId: 'coozy_cafe_main',
              deviceId: deviceId,
              batchSessionId: batchSessionId,
              chunkIndex: chunkIndex,
              totalChunks: totalChunks,
              batchSize: _syncChunkSize,
              isLastBatch: isLastBatch,
              mutationIds: mutationIds,
              activityLogs: payloads,
            ),
          ),
      onChunkAck: (response, chunkMutations) async {
        final data = response['data'] as Map<String, dynamic>? ?? response;
        final ackedHashes =
            (data['processedActivityLogHashIds'] as List<dynamic>? ?? [])
                .map((e) => e.toString())
                .where((h) => h.isNotEmpty)
                .toList();
        if (ackedHashes.isNotEmpty) {
          await localDataSource.markActivityLogsSyncedByHashIds(ackedHashes);
        }
      },
    );
  }

  Future<int> _flushDomainChunked({
    required List<dynamic> mutations,
    required String sessionPrefix,
    required Future<Map<String, dynamic>> Function({
      required String deviceId,
      required String batchSessionId,
      required int chunkIndex,
      required int totalChunks,
      required bool isLastBatch,
      required List<int> mutationIds,
      required List<Map<String, dynamic>> payloads,
    })
    sendChunk,
    Future<void> Function(
      Map<String, dynamic> response,
      List<dynamic> chunkMutations,
    )?
    onChunkAck,
  }) async {
    int processed = 0;
    final totalChunks = (mutations.length / _syncChunkSize).ceil();
    final deviceId = await _resolveDeviceId();
    final batchSessionId =
        '${sessionPrefix}_${DateTime.now().millisecondsSinceEpoch}';

    for (int i = 0; i < mutations.length; i += _syncChunkSize) {
      final end = (i + _syncChunkSize < mutations.length)
          ? i + _syncChunkSize
          : mutations.length;
      final chunkMutations = mutations.sublist(i, end);
      final mutationIds = chunkMutations.map((m) => m.id as int).toList();

      await localDataSource.markMutationsProcessing(mutationIds);

      try {
        final payloads = chunkMutations.map((m) {
          final payload = Map<String, dynamic>.from(m.payload as Map);
          payload['syncOperation'] = m.operation.nameString;
          if ((payload['hashId'] == null ||
                  payload['hashId'].toString().isEmpty) &&
              m.recordHashId != null &&
              m.recordHashId.toString().isNotEmpty) {
            payload['hashId'] = m.recordHashId.toString();
          }
          return payload;
        }).toList();

        final response = await sendChunk(
          deviceId: deviceId,
          batchSessionId: batchSessionId,
          chunkIndex: (i ~/ _syncChunkSize) + 1,
          totalChunks: totalChunks,
          isLastBatch: end >= mutations.length,
          mutationIds: mutationIds,
          payloads: payloads,
        );
        processed += await _applyChunkAcknowledgements(response, mutationIds);
        if (onChunkAck != null) {
          await onChunkAck(response, chunkMutations);
        }
      } catch (e) {
        for (final id in mutationIds) {
          await localDataSource.markMutationFailed(id, e.toString());
        }
      }
    }
    return processed;
  }

  Future<int> _flushGenericMutations(List<dynamic> mutations) async {
    int totalProcessed = 0;
    final deviceId = await _resolveDeviceId();

    for (int i = 0; i < mutations.length; i += _syncChunkSize) {
      final end = (i + _syncChunkSize < mutations.length)
          ? i + _syncChunkSize
          : mutations.length;
      final chunkMutations = mutations.sublist(i, end);
      final mutationIds = chunkMutations.map((m) => m.id as int).toList();
      await localDataSource.markMutationsProcessing(mutationIds);

      try {
        final request = SyncBatchMutationsRequest(
          cafeId: 'coozy_cafe_main',
          deviceId: deviceId,
          batchId:
              'batch_${DateTime.now().millisecondsSinceEpoch}_${(i ~/ _syncChunkSize) + 1}',
          clientTimestamp: DateTime.now().toUtc().toIso8601String(),
          mutations: chunkMutations
              .map((m) => m.toJson() as Map<String, dynamic>)
              .toList(),
        );

        final response = await remoteDataSource.pushBatchMutations(request);
        if (response.processedMutationIds.isNotEmpty) {
          await localDataSource.markMutationsCompleted(
            response.processedMutationIds,
          );
        }
        final processedIds = response.processedMutationIds.toSet();
        for (final failure in response.failures) {
          final id = (failure['mutationId'] as num?)?.toInt();
          if (id != null && mutationIds.contains(id)) {
            final code = failure['code'] as String?;
            final message = failure['message'] as String?;
            await localDataSource.markMutationFailed(
              id,
              code != null && message != null
                  ? '$code: $message'
                  : message ?? 'Server rejected this mutation.',
            );
          }
        }
        for (final id in mutationIds) {
          if (!processedIds.contains(id) &&
              !response.failures.any(
                (failure) => (failure['mutationId'] as num?)?.toInt() == id,
              )) {
            await localDataSource.markMutationFailed(
              id,
              'Server did not acknowledge this mutation.',
            );
          }
        }
        totalProcessed += response.processedMutationIds.length;
      } catch (e) {
        for (final id in mutationIds) {
          await localDataSource.markMutationFailed(id, e.toString());
        }
      }
    }
    return totalProcessed;
  }

  ({bool canViewActivity, bool includeOwnerTier, String cursorSuffix})
  _resolveActivityViewerFlags() {
    final role =
        (sharedPreferences.getString(PreferencesKeys.userRole.name) ?? '')
            .trim()
            .toLowerCase();
    final isSuperUser =
        sharedPreferences.getBool(PreferencesKeys.isSuperUser.name) ?? false;
    if (isSuperUser ||
        role == 'owner' ||
        role == 'superuser' ||
        role == 'admin') {
      return (
        canViewActivity: true,
        includeOwnerTier: true,
        cursorSuffix: 't1',
      );
    }
    if (role.isEmpty ||
        role == 'waiter' ||
        role == 'cashier' ||
        role == 'chef' ||
        role == 'staff') {
      return (
        canViewActivity: false,
        includeOwnerTier: false,
        cursorSuffix: 't3',
      );
    }
    return (canViewActivity: true, includeOwnerTier: false, cursorSuffix: 't2');
  }

  Future<int> _applyChunkAcknowledgements(
    Map<String, dynamic> response,
    List<int> mutationIds,
  ) async {
    final data = response['data'] as Map<String, dynamic>? ?? response;
    final processed = (data['processedMutationIds'] as List<dynamic>? ?? [])
        .whereType<num>()
        .map((id) => id.toInt())
        .where(mutationIds.contains)
        .toSet();
    final failures = (data['failures'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((failure) => Map<String, dynamic>.from(failure))
        .toList();

    if (processed.isNotEmpty) {
      await localDataSource.markMutationsCompleted(processed.toList());
    }
    for (final id in mutationIds) {
      if (processed.contains(id)) continue;
      String? failureMessage;
      for (final failure in failures) {
        if ((failure['mutationId'] as num?)?.toInt() == id) {
          final code = failure['code'] as String?;
          final message = failure['message'] as String?;
          failureMessage = code != null && message != null
              ? '$code: $message'
              : message;
          break;
        }
      }
      await localDataSource.markMutationFailed(
        id,
        failureMessage ?? 'Server did not acknowledge this mutation.',
      );
    }
    return processed.length;
  }

  Future<String> _resolveDeviceId() {
    return _deviceIdFuture ??= () async {
      final existing = sharedPreferences.getString(_prefSyncDeviceIdKey);
      if (existing != null && existing.isNotEmpty) return existing;
      final created = const Uuid().v4();
      await sharedPreferences.setString(_prefSyncDeviceIdKey, created);
      return created;
    }();
  }

  @override
  Future<List<SyncMutationDto>> getFailedMutations({int limit = 100}) {
    return localDataSource.getFailedMutations(limit: limit);
  }

  @override
  Future<bool> retryFailedMutation(int id) async {
    final retried = await localDataSource.retryMutation(id);
    if (retried) {
      unawaited(flushSyncQueue());
    }
    return retried;
  }

  @override
  Future<bool> discardFailedMutation(int id) =>
      localDataSource.discardMutation(id);

  @override
  Future<void> setSyncIntervalMinutes(int minutes) async {
    await sharedPreferences.setInt(_prefSyncIntervalKey, minutes);
  }

  @override
  Future<int> getSyncIntervalMinutes() async {
    return sharedPreferences.getInt(_prefSyncIntervalKey) ??
        15; // default 15 min
  }

  void dispose() {
    _pendingCountSub?.cancel();
    _networkSub?.cancel();
    _statusSubject.close();
  }
}
