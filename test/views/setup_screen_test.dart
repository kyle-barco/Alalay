import 'package:alalay/controllers/setup_controller.dart';
import 'package:alalay/models/app_permission.dart';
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

  void grantRequired(TestDevices devices) {
    for (final p in SetupController.requiredPermissions) {
      devices.permissions.states[p] = PermissionState.granted;
    }
  }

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
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(textSize: AppSettings.maxTextSize),
    );
    grantRequired(devices);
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
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(),
    );
    grantRequired(devices);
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

  testWidgets('permissions come right after Magpatuloy; 5 numbered steps', (
    tester,
  ) async {
    await pumpAlalay(tester, database: database, settings: const AppSettings());
    await settle(tester);
    await tester.tap(find.text(StringsFil.ctaContinue));
    await settle(tester);
    final c = controllerOf(tester);
    expect(c.step, SetupStep.permissions);
    expect(find.text(StringsFil.stepLabel(1, 5)), findsOneWidget);
    expect(
      find.text(StringsFil.permCamera, skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('Susunod is gray until the required permission boxes are '
      'checked (SU-07)', (tester) async {
    await pumpAlalay(tester, database: database, settings: const AppSettings());
    await settle(tester);
    await tester.tap(find.text(StringsFil.ctaContinue));
    await settle(tester);
    final c = controllerOf(tester);
    ElevatedButton susunod() => tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text(StringsFil.ctaNext),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(susunod().onPressed, isNull);

    for (final title in const [
      StringsFil.permMicrophone,
      StringsFil.permNotifications,
      StringsFil.permExactAlarms,
      StringsFil.permBattery,
    ]) {
      final row = find.text(title, skipOffstage: false);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await settle(tester);
    }
    expect(c.requiredPermissionsGranted, isTrue);
    expect(c.isGranted(AppPermission.camera), isFalse);
    expect(susunod().onPressed, isNotNull);
  });

  testWidgets('the reading check shows three sizes, each applied at once '
      '(SU-02)', (tester) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(),
    );
    grantRequired(devices);
    await settle(tester);
    final c = controllerOf(tester);
    c.setConsent(true);
    await tester.runAsync(c.next); // permissions
    await tester.runAsync(c.next); // reading
    await tester.pump();
    expect(c.step, SetupStep.reading);
    expect(
      find.text(StringsFil.readingSample, skipOffstage: false),
      findsNWidgets(3),
    );
    for (final size in const ['0.85', '1.4']) {
      final option = find.bySemanticsLabel(
        RegExp('laki ${size}x'),
        skipOffstage: false,
      );
      await tester.ensureVisible(option);
      await tester.pumpAndSettle();
      await tester.tap(option);
      await settle(tester);
      expect(c.settings.textSize, double.parse(size));
    }
  });
}
