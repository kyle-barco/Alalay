import 'package:flutter_test/flutter_test.dart';
import 'package:alalay/models/ai_interaction.dart';
import 'package:alalay/repositories/ai_interaction_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late AiInteractionRepository repo;
  final now = DateTime(2026, 11, 23, 14, 0);

  setUp(() async {
    db = await openTestDatabase();
    repo = AiInteractionRepository(db, FixedClock(now));
  });

  tearDown(() async {
    await db.close();
  });

  test('records interaction and counts daily calls', () async {
    expect(await repo.aiCallsToday(), 0);

    await repo.record(
      task: AiTask.intent,
      path: AiPath.ai,
      intent: 'recall',
      latencyMs: 1200,
      success: true,
      promptVersion: 'p1',
    );

    // Another one with path=rules should not count towards daily AI calls
    await repo.record(
      task: AiTask.intent,
      path: AiPath.rules,
      intent: 'save_item_location',
      success: true,
    );

    expect(await repo.aiCallsToday(), 1);

    final all = await repo.allLogsForExport();
    expect(all.length, 2);
    expect(all.first.task, AiTask.intent);
    expect(all.first.path, AiPath.ai);
    expect(all.first.intent, 'recall');
    expect(all.first.latencyMs, 1200);
    expect(all.first.success, isTrue);
  });
}
