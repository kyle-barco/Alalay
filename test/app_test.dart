import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/services/ai/ai_service.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'helpers/fakes.dart';
import 'helpers/pump_app.dart';
import 'helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  // Privacy rule 2 end to end: app.dart wires the live settings into the
  // Gemini adapter, so names are hidden and the switch is obeyed.
  testWidgets('Gemini gets masked names and obeys the online switch', (
    tester,
  ) async {
    final client = FakeGeminiClient()..next = 'Opo, mabait po si [PANGALAN1].';
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true, seniorName: 'Lola Rosa'),
      gemini: client,
    );
    final context = tester.element(find.byType(Navigator).first);
    final ai = context.read<AiService>();

    String? reply;
    await tester.runAsync(
      () async => reply = await ai.phraseEverydayReply('Mabait ba si Rosa?'),
    );
    final sent = client.turns!.map((t) => t.text).join('\n');
    expect(sent, isNot(contains('Rosa')));
    expect(sent, contains('[PANGALAN1]'));
    expect(reply, 'Opo, mabait po si Rosa.');

    client.turns = null;
    await tester.runAsync(
      () => context.read<SettingsController>().update(
        (s) => s.copyWith(onlineAi: false),
      ),
    );
    await tester.runAsync(
      () async => reply = await ai.phraseEverydayReply('Uulan ba?'),
    );
    expect(reply, isNull);
    expect(client.turns, isNull);
    expect(ai.lastFailure, AiFailure.offline);
  });
}
