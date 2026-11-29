import 'validation_exception.dart';

/// Task performed during an AI interaction.
enum AiTask { intent, document, reply }

/// Execution path taken for the task.
enum AiPath { ai, rules }

/// A logged AI interaction for researcher telemetry and daily cap tracking.
class AiInteraction {
  const AiInteraction({
    this.id,
    required this.createdAt,
    required this.task,
    required this.path,
    this.intent,
    this.latencyMs,
    required this.success,
    this.promptVersion,
    this.testInput,
    this.testOutput,
  });

  final int? id;
  final DateTime createdAt;
  final AiTask task;
  final AiPath path;
  final String? intent;
  final int? latencyMs;
  final bool success;
  final String? promptVersion;
  final String? testInput;
  final String? testOutput;

  void validate() {
    if (latencyMs != null && latencyMs! < 0) {
      throw const ValidationException('latencyMs', 'Cannot be negative');
    }
  }

  AiInteraction copyWith({
    int? id,
    DateTime? createdAt,
    AiTask? task,
    AiPath? path,
    String? intent,
    int? latencyMs,
    bool? success,
    String? promptVersion,
    String? testInput,
    String? testOutput,
  }) => AiInteraction(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    task: task ?? this.task,
    path: path ?? this.path,
    intent: intent ?? this.intent,
    latencyMs: latencyMs ?? this.latencyMs,
    success: success ?? this.success,
    promptVersion: promptVersion ?? this.promptVersion,
    testInput: testInput ?? this.testInput,
    testOutput: testOutput ?? this.testOutput,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'created_at': DbCodec.fromDate(createdAt),
    'task': task.name,
    'path': path.name,
    'intent': intent,
    'latency_ms': latencyMs,
    'success': DbCodec.fromBool(success),
    'prompt_version': promptVersion,
    'test_input': testInput,
    'test_output': testOutput,
  };

  factory AiInteraction.fromMap(Map<String, dynamic> map) => AiInteraction(
    id: map['id'] as int?,
    createdAt: DbCodec.toDate(map['created_at'])!,
    task: AiTask.values.byName(map['task'] as String),
    path: AiPath.values.byName(map['path'] as String),
    intent: map['intent'] as String?,
    latencyMs: map['latency_ms'] as int?,
    success: DbCodec.toBool(map['success']),
    promptVersion: map['prompt_version'] as String?,
    testInput: map['test_input'] as String?,
    testOutput: map['test_output'] as String?,
  );
}
