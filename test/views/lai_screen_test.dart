import 'package:alalay/views/screens/lai/lai_screen.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  testWidgets(
    'Magsalita shows what was heard and the reply, with no overflow',
    (tester) async {
      final devices = await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(setupDone: true, textSize: 2.2),
      );
      await tester.longPress(find.text(StringsFil.tabLai).last);
      await tester.pumpAndSettle();

      expect(find.byType(LaiScreen), findsOneWidget);
      devices.speech.queue.add(const SpeechResult(text: 'Nasaan ang susi ko?'));
      // The navbar's centre button is the chat page's mic.
      await tester.tap(find.byKey(const ValueKey('lai-fab')));
      await settle(tester);
      expect(find.text(ReplyTemplates.notFound), findsWidgets);
      final heard = find.text('Nasaan ang susi ko?');
      await tester.dragUntilVisible(
        heard,
        find.byType(ListView),
        // The chat list is reversed: dragging down shows older bubbles.
        const Offset(0, 100),
      );
      expect(heard, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'typing offline shows Lai thinking, then an offline reply with retry',
    (tester) async {
      await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(setupDone: true, textSize: 2.2),
        ai: FakeAiService()..online = false,
      );
      await tester.longPress(find.text(StringsFil.tabLai).last);
      await tester.pumpAndSettle();
      expect(find.text(StringsFil.laiStatusOffline), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Uulan ba bukas?');
      await tester.tap(find.byTooltip(StringsFil.sendAnswer));
      await tester.pump();
      expect(find.text('${StringsFil.laiThinking}…'), findsOneWidget);

      await settleUntil(tester, find.text(StringsFil.subukanUlit));
      expect(find.text(ReplyTemplates.offlineNeedInternet), findsOneWidget);
      expect(find.text(StringsFil.offlineAnswerTag), findsOneWidget);
      expect(find.text(StringsFil.subukanUlit), findsOneWidget);
      expect(find.text('${StringsFil.laiThinking}…'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
