import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/profile/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  Future<void> openFeature(WidgetTester tester, String title) async {
    await tester.tap(find.byKey(const ValueKey('tab-features')));
    await settle(tester);
    await tester.tap(find.text(title));
    await settle(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('Paalala opens the reminder list with its three tabs', (
    tester,
  ) async {
    await tester.runAsync(
      () => ReminderRepository(database, FixedClock(DateTime(2026, 11, 23, 10)))
          .insert(
            Reminder(
              type: ReminderType.appointment,
              title: 'Check-up sa health center',
              dueAt: DateTime(2026, 11, 30, 9),
            ),
          ),
    );
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await openFeature(tester, StringsFil.paalalaTitle);
    expect(find.text(StringsFil.reminderListHeading), findsOneWidget);
    expect(find.text(StringsFil.emptyToday), findsOneWidget);

    await tester.tap(find.text(StringsFil.tabPetsa));
    await settleUntil(tester, find.text('Check-up sa health center'));
    expect(find.text('Check-up sa health center'), findsOneWidget);
    expect(find.text(StringsFil.pillLater), findsOneWidget);

    await tester.tap(find.text(StringsFil.tabGamot));
    await settle(tester);
    expect(find.text(StringsFil.emptyMedicines), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kasaysayan opens from the list and explains empty tabs', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await openFeature(tester, StringsFil.paalalaTitle);
    await tester.ensureVisible(find.text(StringsFil.kasaysayan));
    await tester.tap(find.text(StringsFil.kasaysayan));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.emptyHistory), findsOneWidget);
    await tester.tap(find.text(StringsFil.tabNaScan));
    await tester.pump();
    expect(find.text(StringsFil.emptyScans), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile shows the name and Settings changes the text size', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true, seniorName: 'Rosa Mendoza'),
    );
    await tester.tap(find.byKey(const ValueKey('tab-profile')));
    await settle(tester);
    expect(find.text('Rosa Mendoza'), findsOneWidget);
    expect(find.text('RM'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text(StringsFil.settingsAll),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text(StringsFil.settingsAll));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.settingsAll));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.settingsHeading), findsOneWidget);

    // Expand the "Laki ng Letra" accordion, then tap the "large" step.
    await tester.tap(find.text('Laki ng Letra'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.bySemanticsLabel(StringsFil.textPresetNames[2]).first,
    );
    await settle(tester);
    final settings = tester
        .element(find.byType(Scaffold).first)
        .read<SettingsController>();
    expect(settings.settings.textSize, AppSettings.textPresets[2]);
  });
  testWidgets('Pamilya says pairing is not built yet and keeps the contact', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await tester.tap(find.byKey(const ValueKey('tab-profile')));
    await settle(tester);
    await tester.tap(find.text(StringsFil.pamilyaTitle));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.pamilyaPairingSoon), findsOneWidget);
    expect(find.text(StringsFil.pamilyaUrgent), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared phone: Pamilya requires PIN before showing contact', (
    tester,
  ) async {
    final devices = TestDevices()..lock.pin = '0420';
    await pumpAlalay(
      tester,
      database: database,
      devices: devices,
      settings: const AppSettings(
        setupDone: true,
        sharedPhone: true,
        lockMethod: LockMethod.pin,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('tab-profile')));
    await settle(tester);
    await tester.tap(find.text(StringsFil.pamilyaTitle));
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.text(StringsFil.lockedTitle), findsOneWidget);
    expect(find.text(StringsFil.pamilyaUrgent), findsNothing);

    for (final d in ['0', '4', '2', '0']) {
      await tester.tap(find.byKey(ValueKey('pin-$d')));
      await tester.pump();
    }
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.text(StringsFil.pamilyaUrgent), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
