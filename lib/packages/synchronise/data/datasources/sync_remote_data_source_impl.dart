import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../data/models/sync_batch_dto.dart';
import '../../data/models/sync_chunk_dto.dart';

import 'package:coozy_the_cafe/packages/core/coozy_core.dart';

import 'sync_remote_data_source.dart';

/// Live HTTP REST API Implementation of the Sync Remote Data Source.
/// Connects to your backend when baseUrl and credentials are configured.
class SyncRemoteDataSourceImpl implements SyncRemoteDataSource {
  static const Duration _requestTimeout = Duration(seconds: 20);

  final http.Client client;
  final String baseUrl;
  final bool allowLocalHttp;
  final String? Function()? getAuthToken;
  final String? Function()? getApiKey;

  SyncRemoteDataSourceImpl({
    required this.client,
    required this.baseUrl,
    this.allowLocalHttp = false,
    this.getAuthToken,
    this.getApiKey,
  });

  Uri _validatedUri(String path, {Map<String, String>? queryParameters}) {
    if (!BackendConnectionConfig.isAllowedBackendUrl(
      baseUrl,
      allowLocalHttp: allowLocalHttp,
    )) {
      throw StateError(
        'Sync requests require HTTPS except for localhost or explicitly allowed local development.',
      );
    }
    final resolved = Uri.parse('$baseUrl$path');
    return queryParameters == null
        ? resolved
        : resolved.replace(queryParameters: queryParameters);
  }

  String _sanitizedErrorMessage(String action, http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final code = decoded['code'] ?? decoded['error_code'];
        final message = decoded['message'];
        if (code is String && code.isNotEmpty) {
          return '$action failed (${response.statusCode}: $code)';
        }
        if (message is String && message.isNotEmpty) {
          final clipped = message.length > 160
              ? '${message.substring(0, 160)}...'
              : message;
          return '$action failed (${response.statusCode}): $clipped';
        }
      }
    } catch (_) {
      // Fall back to status-only message for non-JSON responses.
    }
    return '$action failed with status ${response.statusCode}.';
  }

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-Transaction-ID': const Uuid().v4(),
    };
    final token = getAuthToken?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    } else {
      final apiKey = getApiKey?.call();
      if (apiKey != null && apiKey.isNotEmpty) {
        headers['X-Api-Key'] = apiKey;
      }
    }
    return headers;
  }

  @override
  Future<Map<String, dynamic>> fetchSnapshot() async {
    final url = _validatedUri('/api/v1/sync/snapshot');
    final response = await client
        .get(url, headers: _headers)
        .timeout(_requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return (decoded['data'] is Map<String, dynamic>)
            ? decoded['data'] as Map<String, dynamic>
            : decoded;
      }
      throw const FormatException('Invalid snapshot response format');
    } else {
      throw Exception(_sanitizedErrorMessage('Fetch snapshot', response));
    }
  }

  @override
  Future<Map<String, dynamic>> fetchDelta({
    String? cursor,
    int? cursorId,
    String? entityType,
    String? entityTypes,
    int? limit,
    String? deviceId,
  }) async {
    final query = <String, String>{};
    if (cursor != null && cursor.isNotEmpty) query['cursor'] = cursor;
    if (cursorId != null && cursorId > 0) query['cursor_id'] = '$cursorId';
    if (entityType != null && entityType.isNotEmpty) {
      query['entityType'] = entityType;
    }
    if (entityTypes != null && entityTypes.isNotEmpty) {
      query['entity_types'] = entityTypes;
    }
    if (limit != null && limit > 0) {
      query['limit'] = '${limit.clamp(1, 500)}';
    }
    if (deviceId != null && deviceId.isNotEmpty) {
      query['_device_id'] = deviceId;
    }
    final url = _validatedUri('/api/v1/sync/pull', queryParameters: query);
    final response = await client
        .get(url, headers: _headers)
        .timeout(_requestTimeout);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return (decoded['data'] is Map<String, dynamic>)
            ? decoded['data'] as Map<String, dynamic>
            : decoded;
      }
      throw const FormatException('Invalid delta response format');
    }
    throw Exception(_sanitizedErrorMessage('Fetch delta', response));
  }

  @override
  Future<SyncBatchMutationsResponse> pushBatchMutations(
    SyncBatchMutationsRequest request,
  ) async {
    final url = _validatedUri('/api/v1/sync/batch-mutations');
    final response = await client
        .post(url, headers: _headers, body: jsonEncode(request.toJson()))
        .timeout(_requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return SyncBatchMutationsResponse.fromJson(decoded);
    } else {
      throw Exception(_sanitizedErrorMessage('Push batch mutations', response));
    }
  }

  @override
  Future<Map<String, dynamic>> pushOrdersChunk(
    SyncChunkedOrdersRequest request,
  ) async {
    final url = _validatedUri('/api/v1/sync/orders/batch');
    final response = await client
        .post(url, headers: _headers, body: jsonEncode(request.toJson()))
        .timeout(_requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(_sanitizedErrorMessage('Push orders chunk', response));
    }
  }

  @override
  Future<Map<String, dynamic>> pushInvoicesChunk(
    SyncChunkedInvoicesRequest request,
  ) async {
    final url = _validatedUri('/api/v1/sync/invoices/batch');
    final response = await client
        .post(url, headers: _headers, body: jsonEncode(request.toJson()))
        .timeout(_requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(_sanitizedErrorMessage('Push invoices chunk', response));
    }
  }

  @override
  Future<Map<String, dynamic>> pushActivityLogsChunk(
    SyncChunkedActivityLogsRequest request,
  ) async {
    final url = _validatedUri('/api/v1/sync/activity-logs/batch');
    final response = await client
        .post(url, headers: _headers, body: jsonEncode(request.toJson()))
        .timeout(_requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        _sanitizedErrorMessage('Push activity logs chunk', response),
      );
    }
  }
}
