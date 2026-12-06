import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/routes/app_routes.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = await openTestDatabase();
    const matcher = TextMatcher();
    await MemoryRepository(database, Synonyms(matcher), matcher).save(
      Memory(
        category: MemoryCategory.personalInfo,
        item: 'pangalan ng aso',
        content: 'Bantay',
        createdAt: DateTime(2026, 11, 23, 9),
        source: MemorySource.lai,
      ),
    );
  });
  tearDown(() => database.close());

  Future<TestDevices> openSanayin(
    WidgetTester tester, {
    double textSize = AppSettings.defaultTextSize,
  }) async {
    final d = await pumpAlalay(
      tester,
      database: database,
      // The Home setup card is finished, so Home under this screen shows
      // no second Simulan / Mamaya na.
      settings: AppSettings(
        setupDone: true,
        textSize: textSize,
        setupTasksDone: SetupTask.values.toSet(),
      ),
    );
    AppRoutes.navigatorKey.currentState!.pushNamed(AppRoutes.sanayin);
    await settleUntil(tester, find.text(StringsFil.mamayaNaLang));
    return d;
  }

  testWidgets('invites, asks, and gives kind feedback with no score', (
    tester,
  ) async {
    final d = await openSanayin(tester);
    expect(find.text(ReplyTemplates.practiceInvite), findsWidgets);

    await tester.tap(find.text(StringsFil.simulan));
    await settleUntil(tester, find.text(StringsFil.hindiKoMaalala));
    expect(find.text('Ano po ang pangalan ng aso?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Bantay po');
    // The answer field scrolls above the pinned "Hindi ko po maalala".
    await tester.ensureVisible(find.text(StringsFil.sendAnswer));
    await tester.pump();
    await tester.tap(find.text(StringsFil.sendAnswer));
    await settleUntil(tester, find.text(StringsFil.backHome));

    expect(d.tts.spoken, contains(ReplyTemplates.practiceCorrect));
    expect(find.textContaining('%'), findsNothing);
    expect(find.textContaining('puntos'), findsNothing);
  });

  testWidgets('every control is at least 64 dp tall', (tester) async {
    await openSanayin(tester);
    for (final label in [StringsFil.simulan, StringsFil.mamayaNaLang]) {
      final button = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate(
          (w) => w is ElevatedButton || w is OutlinedButton,
        ),
      );
      expect(tester.getSize(button).height, greaterThanOrEqualTo(64));
    }
  });

  testWidgets('does not overflow at 2.2x text', (tester) async {
    await openSanayin(tester, textSize: 2.2);
    await tester.tap(find.text(StringsFil.simulan));
    await settleUntil(tester, find.text(StringsFil.hindiKoMaalala));
    expect(tester.takeException(), isNull);
  });
}
