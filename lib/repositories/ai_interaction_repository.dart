import '../models/ai_interaction.dart';
import '../services/clock.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';

/// Repository for persisting AI interaction logs and querying usage limits.
class AiInteractionRepository {
  const AiInteractionRepository(this._database, this._clock);

  final AppDatabase _database;
  final Clock _clock;

  Database get _db => _database.db;

  /// Inserts a new AI interaction log entry.
  Future<int> record({
    required AiTask task,
    required AiPath path,
    String? intent,
    int? latencyMs,
    required bool success,
    String? promptVersion,
    String? testInput,
    String? testOutput,
  }) async {
    final entry = AiInteraction(
      createdAt: _clock.now(),
      task: task,
      path: path,
      intent: intent,
      latencyMs: latencyMs,
      success: success,
      promptVersion: promptVersion,
      testInput: testInput,
      testOutput: testOutput,
    );
    entry.validate();
    return _db.insert(Schema.aiInteractions, entry.toMap()..remove('id'));
  }

  /// Counts the total number of successful or attempted AI calls made today.
  Future<int> aiCallsToday() async {
    final now = _clock.now();
    final startOfDay = DateTime(
      now.year,
      now.month,
      now.day,
    ).millisecondsSinceEpoch;
    final endOfDay = DateTime(
      now.year,
      now.month,
      now.day,
      23,
      59,
      59,
      999,
    ).millisecondsSinceEpoch;

    final rows = await _db.query(
      Schema.aiInteractions,
      where: 'path = ? AND created_at >= ? AND created_at <= ?',
      whereArgs: [AiPath.ai.name, startOfDay, endOfDay],
    );
    return rows.length;
  }

  /// All logs for the researcher CSV export.
  Future<List<AiInteraction>> allLogsForExport() async {
    final rows = await _db.query(
      Schema.aiInteractions,
      orderBy: 'created_at ASC',
    );
    return rows.map(AiInteraction.fromMap).toList();
  }
}
