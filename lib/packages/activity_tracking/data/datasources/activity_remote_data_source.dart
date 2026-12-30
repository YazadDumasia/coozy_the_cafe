import 'dart:convert';

import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../domain/entities/activity_tracking_models.dart';

class RemoteActivityPagePayload {
  const RemoteActivityPagePayload({
    required this.items,
    required this.canDelete,
    required this.includeOwnerTier,
    this.hasMore = false,
  });

  final List<UserActivityLogEntity> items;
  final bool canDelete;
  final bool includeOwnerTier;
  final bool hasMore;
}

class RemoteActivityHttpException implements Exception {
  const RemoteActivityHttpException({
    required this.statusCode,
    required this.message,
  });

  final int statusCode;
  final String message;

  @override
  String toString() => 'RemoteActivityHttpException($statusCode): $message';
}

abstract class ActivityRemoteDataSource {
  bool get isAvailable;

  Future<RemoteActivityPagePayload> fetchLogs({
    required ActivityFilter filter,
    String? personUserHashId,
    int limit = 50,
    int offset = 0,
  });

  Future<List<String>> ingestLogs(
    List<UserActivityLogEntity> logs, {
    String? batchSessionId,
    int? chunkIndex,
    int? totalChunks,
  });

  Future<void> deleteLog(String hashId);

  Future<int> purgeLogs({
    String? beforeDayKey,
    String? fromDayKey,
    String? toDayKey,
    bool confirmAll = false,
  });
}

class ActivityRemoteDataSourceImpl implements ActivityRemoteDataSource {
  ActivityRemoteDataSourceImpl({
    required this.connectionService,
    required this.httpClient,
  });

  final BackendConnectionService connectionService;
  final http.Client httpClient;

  static const Duration _timeout = Duration(seconds: 15);
  static const Uuid _uuid = Uuid();

  @override
  bool get isAvailable => connectionService.isRemoteSyncReady;

  Uri _buildUri(String path, {Map<String, String>? queryParameters}) {
    final cfg = connectionService.currentConfig;
    final baseUrl = cfg.normalizedBaseUrl;
    if (!BackendConnectionConfig.isAllowedBackendUrl(
      baseUrl,
      allowLocalHttp: cfg.allowLocalHttp,
    )) {
      throw StateError(
        'Backend requests require HTTPS except for explicitly allowed local development hosts.',
      );
    }
    final resolved = Uri.parse('$baseUrl$path');
    return (queryParameters == null || queryParameters.isEmpty)
        ? resolved
        : resolved.replace(queryParameters: queryParameters);
  }

  Map<String, String> _headers() {
    return <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-Transaction-ID': _uuid.v4(),
      ...connectionService.buildAuthHeaders(),
    };
  }

  @override
  Future<RemoteActivityPagePayload> fetchLogs({
    required ActivityFilter filter,
    String? personUserHashId,
    int limit = 50,
    int offset = 0,
  }) async {
    final query = <String, String>{
      'limit': '${limit.clamp(1, 200)}',
      'offset': '${offset < 0 ? 0 : offset}',
      'direction': filter.direction.dbKey,
    };
    if (personUserHashId != null && personUserHashId.trim().isNotEmpty) {
      query['user_hash_id'] = personUserHashId.trim();
    } else if (filter.personUsername != null &&
        filter.personUsername!.trim().isNotEmpty) {
      query['username'] = filter.personUsername!.trim();
    }
    if (filter.fromDayKey != null && filter.fromDayKey!.trim().isNotEmpty) {
      query['from_date'] = filter.fromDayKey!.trim();
    }
    if (filter.toDayKey != null && filter.toDayKey!.trim().isNotEmpty) {
      query['to_date'] = filter.toDayKey!.trim();
    }
    if (filter.operationType != ActivityOperationType.all) {
      query['op_type'] = filter.operationType.dbKey;
    }
    if (filter.module != ActivityModule.all) {
      query['module'] = filter.module.dbKey;
    }
    if (filter.searchQuery != null && filter.searchQuery!.trim().isNotEmpty) {
      query['q'] = filter.searchQuery!.trim();
    }

    final response = await httpClient
        .get(
          _buildUri('/api/v1/activity-logs', queryParameters: query),
          headers: _headers(),
        )
        .timeout(_timeout);

    final body = _decodeEnvelope(response, action: 'Fetch activity logs');
    final data = (body['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final rawItems = (data['items'] as List?) ?? const [];

    final items = rawItems
        .whereType<Map>()
        .map((row) => _parseRemoteRow(Map<String, dynamic>.from(row)))
        .toList(growable: false);

    return RemoteActivityPagePayload(
      items: items,
      canDelete: data['can_delete'] == true,
      includeOwnerTier: data['include_owner_tier'] == true,
      hasMore: data['has_more'] == true || data['hasMore'] == true,
    );
  }

  @override
  Future<List<String>> ingestLogs(
    List<UserActivityLogEntity> logs, {
    String? batchSessionId,
    int? chunkIndex,
    int? totalChunks,
  }) async {
    if (logs.isEmpty) return const [];
    final payload = <String, dynamic>{
      if (batchSessionId != null && batchSessionId.isNotEmpty)
        'batch_session_id': batchSessionId,
      'chunk_index': ?chunkIndex,
      'total_chunks': ?totalChunks,
      'items': logs
          .map(
            (e) => <String, dynamic>{
              'hash_id': e.hashId,
              if (e.actorUserHashId != null)
                'actor_user_hash_id': e.actorUserHashId,
              'actor_username': e.actorUsername,
              'actor_display_name': e.actorDisplayName,
              'actor_role_name': e.actorRoleName,
              'actor_tier': e.actorTier,
              if (e.targetUserHashId != null)
                'target_user_hash_id': e.targetUserHashId,
              if (e.targetUsername != null) 'target_username': e.targetUsername,
              if (e.targetTier != null) 'target_tier': e.targetTier,
              'operation_type': e.operationType.dbKey,
              'module': e.moduleKey,
              'entity_type': e.entityType,
              if (e.entityId != null) 'entity_id': e.entityId,
              'title': e.title,
              'summary': e.summary,
              'before_after': e.diffItems.map((d) => d.toJson()).toList(),
              'day_key': e.dayKey,
              'created_at_ms': e.createdAtMs,
              'created_at': e.createdAt.toUtc().toIso8601String(),
            },
          )
          .toList(growable: false),
    };

    final response = await httpClient
        .post(
          _buildUri('/api/v1/activity-logs'),
          headers: _headers(),
          body: jsonEncode(payload),
        )
        .timeout(_timeout);
    final body = _decodeEnvelope(response, action: 'Ingest activity logs');
    final data = (body['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final hashes = (data['hash_ids'] as List?) ?? const [];
    return hashes.map((e) => e.toString()).toList(growable: false);
  }

  @override
  Future<void> deleteLog(String hashId) async {
    final response = await httpClient
        .delete(
          _buildUri('/api/v1/activity-logs/${Uri.encodeComponent(hashId)}'),
          headers: _headers(),
        )
        .timeout(_timeout);
    _decodeEnvelope(response, action: 'Delete activity log');
  }

  @override
  Future<int> purgeLogs({
    String? beforeDayKey,
    String? fromDayKey,
    String? toDayKey,
    bool confirmAll = false,
  }) async {
    final payload = <String, dynamic>{
      if (beforeDayKey != null && beforeDayKey.trim().isNotEmpty)
        'before_day_key': beforeDayKey.trim(),
      if (fromDayKey != null && fromDayKey.trim().isNotEmpty)
        'from_day_key': fromDayKey.trim(),
      if (toDayKey != null && toDayKey.trim().isNotEmpty)
        'to_day_key': toDayKey.trim(),
      if (confirmAll) 'confirm_all': true,
    };

    final response = await httpClient
        .post(
          _buildUri('/api/v1/activity-logs/purge'),
          headers: _headers(),
          body: jsonEncode(payload),
        )
        .timeout(_timeout);
    final body = _decodeEnvelope(response, action: 'Purge activity logs');
    final data = (body['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return (data['deleted_count'] as num?)?.toInt() ?? 0;
  }

  Map<String, dynamic> _decodeEnvelope(
    http.Response response, {
    required String action,
  }) {
    Map<String, dynamic>? decoded;
    try {
      final raw = jsonDecode(response.body);
      if (raw is Map<String, dynamic>) {
        decoded = raw;
      }
    } catch (_) {
      decoded = null;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message =
          decoded?['message']?.toString() ??
          '$action failed (HTTP ${response.statusCode}).';
      throw RemoteActivityHttpException(
        statusCode: response.statusCode,
        message: message,
      );
    }
    return decoded ?? const <String, dynamic>{};
  }

  UserActivityLogEntity _parseRemoteRow(Map<String, dynamic> row) {
    final createdMs =
        (row['created_at_ms'] as num?)?.toInt() ??
        DateTime.now().toUtc().millisecondsSinceEpoch;
    final createdAtStr = row['created_at']?.toString() ?? '';
    final createdAt =
        DateTime.tryParse(createdAtStr) ??
        DateTime.fromMillisecondsSinceEpoch(createdMs, isUtc: true);
    final rawDiff = row['before_after'];
    final diffItems = rawDiff is List
        ? rawDiff
              .whereType<Map>()
              .map(
                (m) => ActivityDiffItem.fromJson(Map<String, dynamic>.from(m)),
              )
              .toList(growable: false)
        : ActivityDiffItem.parseList(rawDiff?.toString());

    return UserActivityLogEntity(
      id: (row['id'] as num?)?.toInt() ?? 0,
      hashId: row['hash_id']?.toString() ?? '',
      actorUserId: (row['actor_user_id'] as num?)?.toInt(),
      actorUserHashId: row['actor_user_hash_id']?.toString(),
      actorUsername: row['actor_username']?.toString() ?? 'system',
      actorDisplayName: row['actor_display_name']?.toString() ?? 'System',
      actorRoleName: row['actor_role_name']?.toString() ?? 'staff',
      actorTier: (row['actor_tier'] as num?)?.toInt() ?? 3,
      targetUserId: (row['target_user_id'] as num?)?.toInt(),
      targetUserHashId: row['target_user_hash_id']?.toString(),
      targetUsername: row['target_username']?.toString(),
      targetTier: (row['target_tier'] as num?)?.toInt(),
      operationType: ActivityOperationType.fromDbKey(
        row['operation_type']?.toString(),
      ),
      moduleKey: row['module']?.toString() ?? 'settings',
      entityType: row['entity_type']?.toString() ?? 'record',
      entityId: row['entity_id']?.toString(),
      title: row['title']?.toString() ?? '',
      summary: row['summary']?.toString() ?? '',
      diffItems: diffItems,
      dayKey: row['day_key']?.toString() ?? '',
      createdAtMs: createdMs,
      createdAt: createdAt,
      isDirty: false,
    );
  }
}
