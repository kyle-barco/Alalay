import 'package:alalay/controllers/lai_controller.dart';
import 'package:alalay/views/screens/basahin/basahin_screen.dart';
import 'package:alalay/views/screens/lai/lai_screen.dart';
import 'package:provider/provider.dart';
import 'package:alalay/views/widgets/page_header.dart';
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
    'typing offline shows Lai thinking, then an offline reply (no retry pill)',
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
      await tester.pump();
      await tester.tap(find.byTooltip(StringsFil.sendAnswer));
      await tester.pump();
      expect(find.text('${StringsFil.laiThinking}…'), findsOneWidget);

      await settleUntil(tester, find.text(StringsFil.offlineAnswerTag));
      expect(find.text(ReplyTemplates.offlineNeedInternet), findsOneWidget);
      expect(find.text(StringsFil.offlineAnswerTag), findsOneWidget);
      expect(find.text(StringsFil.subukanUlit), findsNothing);
      expect(find.text('${StringsFil.laiThinking}…'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'send stays after sending; tapping Lai newest bubble replays it, with no '
    'Ulitin pills; the chat runs under the header wave',
    (tester) async {
      final devices = await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(setupDone: true, textSize: 2.2),
      );
      await tester.longPress(find.text(StringsFil.tabLai).last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Nasaan ang susi ko?');
      await tester.pump();
      await tester.tap(find.byTooltip(StringsFil.sendAnswer));
      await settleUntil(tester, find.text(ReplyTemplates.notFound));
      // The send button stays on screen after sending (it only dims).
      expect(find.byTooltip(StringsFil.sendAnswer), findsOneWidget);

      // No replay pills; the newest bubble itself is the control.
      expect(find.text(StringsFil.ulitin), findsNothing);
      expect(find.text(StringsFil.masMabagal), findsNothing);
      final hint = find.text(StringsFil.captionTapRepeat);
      expect(hint, findsOneWidget);
      final said = devices.tts.spoken
          .where((t) => t == ReplyTemplates.notFound)
          .length;
      await tester.ensureVisible(hint);
      await tester.pumpAndSettle();
      await tester.tap(hint);
      await settle(tester);
      expect(
        devices.tts.spoken.where((t) => t == ReplyTemplates.notFound),
        hasLength(said + 1),
      );

      // A notice from another screen is not Lai's caption: no tap hint.
      final lai = tester.element(find.byType(LaiScreen)).read<LaiController>();
      await tester.runAsync(() => lai.addNotice('Wala pa pong naitala.'));
      await settle(tester);
      expect(find.text('Wala pa pong naitala.'), findsOneWidget);
      expect(find.text(StringsFil.captionTapRepeat), findsNothing);

      // The list starts at the top of the page, so bubbles pass under the
      // header and show through its wave.
      final header = tester.getRect(find.byType(PageHeader));
      final list = tester.getRect(find.byType(ListView));
      expect(list.top, lessThan(header.bottom));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '+ takes a photo through Basahin; Lai summarises it and "Buksan sa '
    'Basahin" shows the full text (lai-photo FR-1, FR-2, FR-6)',
    (tester) async {
      final devices = await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(setupDone: true, textSize: 2.2),
      );
      await tester.longPress(find.text(StringsFil.tabLai).last);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip(StringsFil.attachPhoto));
      await tester.pumpAndSettle();
      expect(find.text(StringsFil.takePhoto), findsOneWidget);
      expect(find.text(StringsFil.pickPhoto), findsOneWidget);
      expect(tester.takeException(), isNull);

      devices.ocr.queue.add(
        docOf(['MERALCO', 'Total Amount Due', 'P 1,250.00']),
      );
      await tester.tap(find.text(StringsFil.takePhoto));
      await tester.pumpAndSettle();
      await settle(tester);
      expect(find.byType(BasahinScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('basahin-capture')));
      await settle(tester);
      await tester.pumpAndSettle();
      await settleUntil(tester, find.text(StringsFil.openInBasahin));

      // Back on the chat, with the photo deleted and not read aloud there.
      expect(find.byType(BasahinScreen), findsNothing);
      expect(devices.ocr.deletedPaths, hasLength(1));
      expect(devices.tts.spoken, isNot(contains('P 1,250.00')));
      expect(
        find.textContaining('Nabasa ko po ang larawan: MERALCO'),
        findsOneWidget,
      );
      await tester.dragUntilVisible(
        find.text(StringsFil.photoSent),
        find.byType(ListView),
        const Offset(0, 100),
      );
      expect(find.text(StringsFil.photoSent), findsOneWidget);

      await tester.ensureVisible(find.text(StringsFil.openInBasahin));
      await tester.pumpAndSettle();
      await tester.tap(find.text(StringsFil.openInBasahin));
      // Basahin's reading view keeps animating: pump past the route.
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await settle(tester);
      expect(find.byType(BasahinScreen), findsOneWidget);
      expect(devices.tts.spoken, contains('P 1,250.00'));
      await settle(tester);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('+ → Pumili ng larawan: a closed picker goes back to the chat '
      'with nothing sent', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await tester.longPress(find.text(StringsFil.tabLai).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(StringsFil.attachPhoto));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.pickPhoto));
    await tester.pumpAndSettle();
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(BasahinScreen), findsNothing);
    expect(find.byType(LaiScreen), findsOneWidget);
    expect(find.text(StringsFil.photoSent), findsNothing);
    await settle(tester);
  });

  testWidgets('an empty chat greets and offers things to try; a question '
      'is asked at once and "Ipatanda" starts the sentence', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await tester.longPress(find.text(StringsFil.tabLai).last);
    await settle(tester);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(LaiScreen),
        matching: find.text('${StringsFil.greetMorning} po'),
        skipOffstage: false,
      ),
      findsOneWidget,
    );

    await tester.tap(find.text(StringsFil.suggestRemember));
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      StringsFil.rememberStart,
    );

    await tester.tap(find.text(StringsFil.suggestToday));
    await settle(tester);
    await tester.pumpAndSettle();
    // The chat replaces the suggestions; the question was understood.
    expect(find.text(StringsFil.suggestRemember), findsNothing);
    final lai = tester.element(find.byType(LaiScreen)).read<LaiController>();
    expect(lai.messages.first.text, StringsFil.suggestToday);
    expect(lai.messages.last.text, isNot(ReplyTemplates.notFound));
    expect(lai.messages.last.text, isNot(ReplyTemplates.pakiulit));
    await settle(tester);
  });

  testWidgets('the empty chat fits at 2.2x text', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true, textSize: 2.2),
    );
    await tester.longPress(find.text(StringsFil.tabLai).last);
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.suggestRead), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
