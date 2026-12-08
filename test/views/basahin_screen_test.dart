import 'package:alalay/models/app_settings.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/repositories/chat_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/basahin/basahin_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  Future<TestDevices> openBasahin(
    WidgetTester tester, {
    double textSize = AppSettings.defaultTextSize,
  }) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: AppSettings(setupDone: true, textSize: textSize),
    );
    await tester.scrollUntilVisible(find.text(StringsFil.anoIto), 200);
    await tester.ensureVisible(find.text(StringsFil.anoIto));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.anoIto));
    await tester.pumpAndSettle();
    await settle(tester);
    expect(find.byType(BasahinScreen), findsOneWidget);
    return devices;
  }

  testWidgets('"Ano ito?" opens Basahin, which reads a bill aloud offline', (
    tester,
  ) async {
    final devices = await openBasahin(tester);
    expect(devices.tts.spoken, contains(ReplyTemplates.basahinIntro));

    devices.ocr.queue.add(
      docOf([
        'MERALCO',
        'Total Amount Due',
        'P 1,250.00',
        'Due Date: Nov 30, 2026',
      ]),
    );
    await tester.tap(find.byKey(const ValueKey('basahin-capture')));
    await settle(tester);

    expect(devices.ocr.deletedPaths, hasLength(1));
    await tester.dragUntilVisible(
      find.text('MERALCO'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    expect(find.text('MERALCO'), findsOneWidget);
    expect(devices.tts.spoken, contains('P 1,250.00'));
    // The reminder offer opens as a bottom sheet with its own Oo button.
    await tester.pumpAndSettle(); // the sheet slides in
    expect(find.text(StringsFil.dateAsk), findsOneWidget);
    expect(find.text(StringsFil.dateYes), findsOneWidget);
    await tester.tap(find.text(StringsFil.dateYes));
    await settle(tester);
    final pending = await tester.runAsync(
      () => ReminderRepository(
        database,
        FixedClock(DateTime(2026, 11, 23, 10)),
      ).listPending(),
    );
    // A bill offer schedules two reminders: the day before and the due day.
    expect(pending, hasLength(2));
    // Nothing Basahin read aloud is kept in Lai's chat (NF-09).
    final chats = await tester.runAsync(
      () => ChatRepository(database).sessions(),
    );
    expect(chats, isEmpty);
  });

  testWidgets('reading screen does not overflow at the largest text size', (
    tester,
  ) async {
    final devices = await openBasahin(
      tester,
      textSize: AppSettings.maxTextSize,
    );
    expect(tester.takeException(), isNull);
    devices.ocr.queue.add(
      docOf([
        'Barangay Health Center Malagasang 1-G',
        'Balik: Disyembre 5, 2026 10:00 AM',
        'Magdala po ng Senior Citizen ID at PhilHealth card',
      ]),
    );
    await tester.tap(find.byKey(const ValueKey('basahin-capture')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    // The date sheet fits at the largest size too, and closing it leaves the
    // "May nakitang petsa" row to reopen it.
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.dateYes), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Declining moves to the next offer, if the page has another date.
    for (
      var i = 0;
      i < 12 && find.text(StringsFil.dateNo).evaluate().isNotEmpty;
      i++
    ) {
      await tester.ensureVisible(find.text(StringsFil.dateNo));
      await tester.pumpAndSettle();
      await tester.tap(find.text(StringsFil.dateNo));
      await tester.pumpAndSettle();
    }
    // Let any pending database work finish before the database closes.
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text(StringsFil.dateYes), findsNothing);
  });

  testWidgets('urgent words while asking show the call buttons', (
    tester,
  ) async {
    final devices = await openBasahin(tester);
    devices.ocr.queue.add(docOf(['Paalala sa bakuna']));
    await tester.tap(find.byKey(const ValueKey('basahin-capture')));
    await settle(tester);

    await tester.dragUntilVisible(
      find.byType(TextField),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Masakit ang dibdib ko');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.tawag911), findsOneWidget);
    expect(find.text(StringsFil.noFamilyPhone), findsOneWidget);
    await tester.ensureVisible(find.text(StringsFil.tawag911));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.tawag911));
    await settle(tester);
    expect(devices.calls.opened, ['911']);
  });
}
