import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../data/models/sync_batch_dto.dart';
import '../../data/models/sync_chunk_dto.dart';
import 'sync_remote_data_source.dart';

/// Live HTTP REST API Implementation of the Sync Remote Data Source.
/// Connects to your backend when baseUrl and authToken are configured.
class SyncRemoteDataSourceImpl implements SyncRemoteDataSource {
  final http.Client client;
  final String baseUrl;
  final String? Function()? getAuthToken;

  SyncRemoteDataSourceImpl({
    required this.client,
    required this.baseUrl,
    this.getAuthToken,
  });

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final token = getAuthToken?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  @override
  Future<Map<String, dynamic>> fetchSnapshot() async {
    final url = Uri.parse('$baseUrl/api/v1/sync/snapshot');
    final response = await client.get(url, headers: _headers);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return (decoded['data'] is Map<String, dynamic>)
            ? decoded['data'] as Map<String, dynamic>
            : decoded;
      }
      throw const FormatException('Invalid snapshot response format');
    } else {
      throw Exception(
        'Failed to fetch snapshot: ${response.statusCode} - ${response.body}',
      );
    }
  }

  @override
  Future<SyncBatchMutationsResponse> pushBatchMutations(
    SyncBatchMutationsRequest request,
  ) async {
    final url = Uri.parse('$baseUrl/api/v1/sync/batch-mutations');
    final response = await client.post(
      url,
      headers: _headers,
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return SyncBatchMutationsResponse.fromJson(decoded);
    } else {
      throw Exception(
        'Failed to push batch mutations: ${response.statusCode} - ${response.body}',
      );
    }
  }

  @override
  Future<Map<String, dynamic>> pushOrdersChunk(
    SyncChunkedOrdersRequest request,
  ) async {
    final url = Uri.parse('$baseUrl/api/v1/sync/orders/batch');
    final response = await client.post(
      url,
      headers: _headers,
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        'Failed to push orders chunk: ${response.statusCode} - ${response.body}',
      );
    }
  }

  @override
  Future<Map<String, dynamic>> pushInvoicesChunk(
    SyncChunkedInvoicesRequest request,
  ) async {
    final url = Uri.parse('$baseUrl/api/v1/sync/invoices/batch');
    final response = await client.post(
      url,
      headers: _headers,
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        'Failed to push invoices chunk: ${response.statusCode} - ${response.body}',
      );
    }
  }
}
