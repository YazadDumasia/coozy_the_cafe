import 'package:equatable/equatable.dart';

/// Author of a persisted chat message.
enum AiMessageRole { user, assistant, system }

/// Single formatted metric row shown inside a deterministic tool summary card.
class AiToolMetricItem extends Equatable {
  const AiToolMetricItem({required this.label, required this.value});

  final String label;
  final String value;

  Map<String, dynamic> toJson() => {'label': label, 'value': value};

  factory AiToolMetricItem.fromJson(Map<String, dynamic> json) {
    return AiToolMetricItem(
      label: (json['label'] as String?) ?? '',
      value: (json['value'] as String?) ?? '',
    );
  }

  @override
  List<Object?> get props => [label, value];
}

/// Deterministic summary card rendered from a Drift/Report tool execution.
class AiToolExecutionSummary extends Equatable {
  const AiToolExecutionSummary({
    required this.toolName,
    required this.title,
    this.metrics = const [],
    this.highlights = const [],
    this.isRemoteMcp = false,
  });

  final String toolName;
  final String title;
  final List<AiToolMetricItem> metrics;
  final List<String> highlights;
  final bool isRemoteMcp;

  Map<String, dynamic> toJson() => {
    'toolName': toolName,
    'title': title,
    'metrics': metrics.map((m) => m.toJson()).toList(),
    'highlights': highlights,
    if (isRemoteMcp) 'isRemoteMcp': true,
  };

  factory AiToolExecutionSummary.fromJson(Map<String, dynamic> json) {
    final rawMetrics = json['metrics'] as List<dynamic>? ?? const [];
    final rawHighlights = json['highlights'] as List<dynamic>? ?? const [];
    return AiToolExecutionSummary(
      toolName: (json['toolName'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      metrics: rawMetrics
          .whereType<Map<String, dynamic>>()
          .map(AiToolMetricItem.fromJson)
          .toList(),
      highlights: rawHighlights.whereType<String>().toList(),
      isRemoteMcp: (json['isRemoteMcp'] as bool?) ?? false,
    );
  }

  @override
  List<Object?> get props => [
    toolName,
    title,
    metrics,
    highlights,
    isRemoteMcp,
  ];
}

/// Persisted conversation thread metadata.
class AiChatSession extends Equatable {
  const AiChatSession({
    required this.id,
    required this.hashId,
    required this.title,
    this.modelId,
    required this.userRole,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String hashId;
  final String title;
  final String? modelId;
  final String userRole;
  final DateTime createdAt;
  final DateTime updatedAt;

  AiChatSession copyWith({
    int? id,
    String? hashId,
    String? title,
    String? modelId,
    String? userRole,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AiChatSession(
      id: id ?? this.id,
      hashId: hashId ?? this.hashId,
      title: title ?? this.title,
      modelId: modelId ?? this.modelId,
      userRole: userRole ?? this.userRole,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    hashId,
    title,
    modelId,
    userRole,
    createdAt,
    updatedAt,
  ];
}

/// Single persisted message inside an AI assistant chat session.
class AiChatMessage extends Equatable {
  const AiChatMessage({
    required this.id,
    required this.hashId,
    required this.sessionId,
    required this.role,
    required this.content,
    this.toolSummaries = const [],
    this.thinkingContent,
    this.imagePath,
    this.isError = false,
    required this.createdAt,
  });

  final int id;
  final String hashId;
  final int sessionId;
  final AiMessageRole role;
  final String content;
  final List<AiToolExecutionSummary> toolSummaries;
  final String? thinkingContent;
  final String? imagePath;
  final bool isError;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    hashId,
    sessionId,
    role,
    content,
    toolSummaries,
    thinkingContent,
    imagePath,
    isError,
    createdAt,
  ];
}

/// Streaming events emitted during a single assistant turn.
sealed class AiChatTurnEvent {
  const AiChatTurnEvent();
}

final class AiTurnTextDelta extends AiChatTurnEvent {
  const AiTurnTextDelta(this.token);
  final String token;
}

final class AiTurnThinkingDelta extends AiChatTurnEvent {
  const AiTurnThinkingDelta(this.token);
  final String token;
}

final class AiTurnToolRunning extends AiChatTurnEvent {
  const AiTurnToolRunning(this.toolName);
  final String toolName;
}

final class AiTurnToolCompleted extends AiChatTurnEvent {
  const AiTurnToolCompleted(this.summary);
  final AiToolExecutionSummary summary;
}

final class AiTurnCompleted extends AiChatTurnEvent {
  const AiTurnCompleted(this.message);
  final AiChatMessage message;
}

final class AiTurnFailed extends AiChatTurnEvent {
  const AiTurnFailed(this.message);
  final String message;
}
