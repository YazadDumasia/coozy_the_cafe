import 'dart:convert';

import 'sync_operation_type.dart';

class SyncMutationDto {
  final int id;
  final String entityType;
  final SyncOperationType operation;
  final String? recordHashId;
  final Map<String, dynamic> payload;
  final String createdAt;
  final int retryCount;
  final String status;
  final String? lastError;
  final String? lastAttemptAt;

  const SyncMutationDto({
    required this.id,
    required this.entityType,
    required this.operation,
    this.recordHashId,
    required this.payload,
    required this.createdAt,
    this.retryCount = 0,
    this.status = 'PENDING',
    this.lastError,
    this.lastAttemptAt,
  });

  factory SyncMutationDto.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> decodedPayload = {};
    if (json['payload'] != null) {
      if (json['payload'] is String) {
        try {
          decodedPayload =
              jsonDecode(json['payload'] as String) as Map<String, dynamic>;
        } catch (_) {
          decodedPayload = {};
        }
      } else if (json['payload'] is Map) {
        decodedPayload = Map<String, dynamic>.from(json['payload'] as Map);
      }
    }

    return SyncMutationDto(
      id: json['id'] as int? ?? 0,
      entityType:
          json['entityType'] as String? ?? json['entity_type'] as String? ?? '',
      operation: SyncOperationType.fromString(
        json['operation'] as String? ?? 'UPDATE',
      ),
      recordHashId:
          json['recordHashId'] as String? ?? json['record_hash_id'] as String?,
      payload: decodedPayload,
      createdAt:
          json['createdAt'] as String? ??
          json['created_at'] as String? ??
          DateTime.now().toUtc().toIso8601String(),
      retryCount:
          json['retryCount'] as int? ?? json['retry_count'] as int? ?? 0,
      status: json['status'] as String? ?? 'PENDING',
      lastError: json['lastError'] as String? ?? json['last_error'] as String?,
      lastAttemptAt:
          json['lastAttemptAt'] as String? ??
          json['last_attempt_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'mutationId': id,
      'entityType': entityType,
      'operation': operation.nameString,
      'recordHashId': recordHashId,
      'createdAt': createdAt,
      'payload': payload,
    };
  }
}
