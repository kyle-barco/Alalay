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
        of: find.text(StringsFil.simulan),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(button.onPressed, isNull);

    c.setConsent(true);
    await tester.pump();
    await tester.tap(find.text(StringsFil.simulan));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.anoIto), findsOneWidget); // Home
  });

  testWidgets('a shared phone asks for the lock and PIN', (tester) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(),
    );
    await settle(tester);
    final c = controllerOf(tester);
    c.setConsent(true);
    await tester.runAsync(c.next); // consent
    await tester.runAsync(c.next); // phone
    await tester.pump();
    await tester.ensureVisible(
      find.text(StringsFil.sharedPhone, skipOffstage: false),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.sharedPhone));
    await settle(tester);
    await tester.ensureVisible(
      find.text(StringsFil.lockPinOnly, skipOffstage: false),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.lockPinOnly));
    await settle(tester);
    await tester.enterText(find.byType(TextField).at(0), '2468');
    await tester.enterText(find.byType(TextField).at(1), '2468');
    await tester.ensureVisible(find.text(StringsFil.saveLabel));
    await tester.tap(find.text(StringsFil.saveLabel));
    await settle(tester);
    expect(devices.lock.pin, '2468');
    expect(c.canProceed, isTrue);
  });

  testWidgets('the reading check shows five sizes and applies the choice '
      '(SU-02)', (tester) async {
    await pumpAlalay(tester, database: database, settings: const AppSettings());
    await settle(tester);
    final c = controllerOf(tester);
    c.setConsent(true);
    await tester.runAsync(c.next); // consent
    await tester.runAsync(c.next); // phone
    await tester.runAsync(c.next); // reading
    await tester.pump();
    expect(c.step, SetupStep.reading);
    expect(
      find.text(StringsFil.readingSample, skipOffstage: false),
      findsNWidgets(5),
    );
    final option = find.bySemanticsLabel(
      RegExp(r'laki 1\.6x'),
      skipOffstage: false,
    );
    await tester.ensureVisible(option);
    await tester.pumpAndSettle();
    await tester.tap(option);
    await settle(tester);
    expect(c.settings.textSize, 1.6);
  });
}
