import 'package:alalay/controllers/setup_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/setup/setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  SetupController controllerOf(WidgetTester tester) =>
      Provider.of<SetupController>(
        tester.element(find.byType(SetupScreen)),
        listen: false,
      );

  testWidgets('first launch opens Setup with no Home underneath', (
    tester,
  ) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(),
    );
    await settle(tester);
    expect(find.byType(SetupScreen), findsOneWidget);
    expect(find.text(StringsFil.setupLanguageTitle), findsOneWidget);
    // Only the welcome screen says Magpatuloy; numbered steps say Susunod.
    expect(find.text(StringsFil.ctaContinue), findsOneWidget);
    await tester.tap(find.text(StringsFil.ctaContinue));
    await settle(tester);
    expect(find.text(StringsFil.ctaNext), findsOneWidget);
    await tester.runAsync(
      Provider.of<SetupController>(
        tester.element(find.byType(SetupScreen)),
        listen: false,
      ).back,
    );
    await settle(tester);
    // The welcome prompt is spoken and shown as a caption (CC-01).
    expect(devices.tts.spoken, contains(ReplyTemplates.setupWelcome));
    expect(find.text(ReplyTemplates.setupWelcome), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.byType(SetupScreen))).canPop(),
      isFalse,
    );
  });

  testWidgets('every step renders without overflow at the largest text size '
      '(NF-07)', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(textSize: AppSettings.maxTextSize),
    );
    await settle(tester);
    final c = controllerOf(tester);
    c.setConsent(true);

    for (final step in SetupStep.values) {
      expect(c.step, step);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: step.name);
      // Scroll the whole step to render every widget once.
      final list = find.byType(Scrollable).first;
      await tester.fling(list, const Offset(0, -3000), 3000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${step.name} scrolled');
      if (step != SetupStep.done) {
        await tester.runAsync(c.next);
        await tester.pump();
      }
    }
  });

  testWidgets('Simulan is disabled until consent is given (SU-06)', (
    tester,
  ) async {
    await pumpAlalay(tester, database: database, settings: const AppSettings());
    await settle(tester);
    final c = controllerOf(tester);
    // Walk past consent once with consent, then withdraw it at the end.
    c.setConsent(true);
    while (c.step != SetupStep.done) {
      await tester.runAsync(c.next);
    }
    c.setConsent(false);
    await tester.pump();
    final button = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text(StringsFil.ctaHome),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(button.onPressed, isNull);

    c.setConsent(true);
    await tester.pump();
    await tester.tap(find.text(StringsFil.ctaHome));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.anoIto), findsOneWidget); // Home
  });

  testWidgets('a shared phone shows the PIN fields at once and Magpatuloy '
      'saves the PIN', (tester) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(),
    );
    await settle(tester);
    final c = controllerOf(tester);
    c.setConsent(true);
    await tester.runAsync(c.next); // phone
    await tester.pump();
    await tester.ensureVisible(
      find.text(StringsFil.sharedPhone, skipOffstage: false),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.sharedPhone));
    await settle(tester);
    expect(find.byType(TextField, skipOffstage: false), findsNWidgets(2));
    expect(find.text(StringsFil.saveLabel), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), '2468');
    await tester.enterText(find.byType(TextField).at(1), '2468');
    await tester.tap(find.text(StringsFil.ctaNext));
    await settle(tester);
    expect(devices.lock.pin, '2468');
    expect(c.step, SetupStep.reading);

    // Back to the phone step: "Ako lang po" deletes the PIN.
    await tester.runAsync(c.back);
    await tester.pump();
    await tester.ensureVisible(
      find.text(StringsFil.ownPhone, skipOffstage: false),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.ownPhone));
    await settle(tester);
    expect(devices.lock.pin, isNull);
  });

  testWidgets('the reading check shows four sizes; the largest asks first '
      '(SU-02)', (tester) async {
    await pumpAlalay(tester, database: database, settings: const AppSettings());
    await settle(tester);
    final c = controllerOf(tester);
    c.setConsent(true);
    await tester.runAsync(c.next); // phone
    await tester.runAsync(c.next); // reading
    await tester.pump();
    expect(c.step, SetupStep.reading);
    expect(
      find.text(StringsFil.readingSample, skipOffstage: false),
      findsNWidgets(4),
    );
    final medium = find.bySemanticsLabel(
      RegExp(r'laki 1.2x'),
      skipOffstage: false,
    );
    await tester.ensureVisible(medium);
    await tester.pumpAndSettle();
    await tester.tap(medium);
    await settle(tester);
    expect(c.settings.textSize, 1.2);

    final largest = find.bySemanticsLabel(
      RegExp(r'laki 2.0x'),
      skipOffstage: false,
    );
    await tester.ensureVisible(largest);
    await tester.pumpAndSettle();
    await tester.tap(largest);
    await settle(tester);
    expect(c.settings.textSize, 1.2, reason: 'not applied before Oo');
    expect(c.pendingEmergencySize, isTrue);
    // The Oo/Hindi card scrolls itself into view (no ensureVisible here).
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.oo), findsOneWidget);
    await tester.tap(find.text(StringsFil.oo));
    await settle(tester);
    expect(c.settings.textSize, AppSettings.emergencyTextSize);
  });
}
