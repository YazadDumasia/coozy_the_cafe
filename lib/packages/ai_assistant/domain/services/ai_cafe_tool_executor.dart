import '../entities/ai_chat_models.dart';

/// Pure-Dart definition of an on-device function-calling tool schema.
class AiToolSchema {
  const AiToolSchema({
    required this.name,
    required this.description,
    required this.parameters,
  });

  final String name;
  final String description;
  final Map<String, dynamic> parameters;
}

/// Output produced by executing one read-only cafe tool against Drift.
class AiToolExecutionResult {
  const AiToolExecutionResult({
    required this.modelPayload,
    required this.uiSummary,
  });

  final Map<String, dynamic> modelPayload;
  final AiToolExecutionSummary uiSummary;
}

/// Executes scoped, read-only Drift and Report tools requested by the LLM.
abstract interface class AiCafeToolExecutor {
  List<AiToolSchema> get toolSchemas;

  Future<AiToolExecutionResult> execute(
    String toolName,
    Map<String, dynamic> arguments,
  );
}
