import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/controllers/shell_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/profile/profile_screen.dart';
import 'package:alalay/views/screens/settings/settings_pages.dart';
import 'package:alalay/views/screens/settings/settings_screen.dart';
import 'package:alalay/views/screens/settings/settings_sections.dart';
import 'package:alalay/views/screens/setup_task/task_bodies.dart';
import 'package:alalay/views/widgets/alalay_icons.dart';
import 'package:alalay/views/widgets/home_action_card.dart';
import 'package:alalay/views/widgets/lock_gate.dart';
import 'package:alalay/views/widgets/pill_segments.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  Future<void> openProfile(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('tab-profile')));
    await settle(tester);
  }

  Future<void> tapRow(WidgetTester tester, String title) async {
    final row = find.descendant(
      of: find.byType(ProfileScreen),
      matching: find.text(title),
    );
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await settle(tester);
    await tester.pumpAndSettle();
  }

  /// Android's system back.
  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.pumpAndSettle();
  }

  testWidgets('each Profile settings row opens its own page with only its '
      'controls, and system back returns to Profile', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await openProfile(tester);

    final pages = <String, (Type, List<Type>)>{
      StringsFil.settingsText: (TextSizeSettingsScreen, [TextSizePicker]),
      StringsFil.settingsVoiceName: (
        VoiceSettingsScreen,
        [VoiceSpeedPicker, VoiceTonePicker],
      ),
      StringsFil.settingsTheme: (ThemeSettingsScreen, [ThemePicker]),
      StringsFil.settingsLock: (LockSettingsScreen, [PhoneLockTaskBody]),
      StringsFil.settingsTerms: (PrivacySettingsScreen, [ConsentText]),
    };
    const allControls = [
      TextSizePicker,
      VoiceSpeedPicker,
      VoiceTonePicker,
      ThemePicker,
      PhoneLockTaskBody,
      ConsentText,
    ];

    for (final MapEntry(key: row, value: (page, controls)) in pages.entries) {
      await tapRow(tester, row);
      expect(find.byType(page), findsOneWidget, reason: row);
      expect(find.byType(SettingsScreen), findsNothing, reason: row);
      for (final t in allControls) {
        expect(
          find.byType(t),
          controls.contains(t) ? findsOneWidget : findsNothing,
          reason: '$row / $t',
        );
      }
      expect(tester.takeException(), isNull);
      await systemBack(tester);
      expect(find.byType(page), findsNothing, reason: row);
      expect(find.byType(ProfileScreen), findsOneWidget, reason: row);
    }

    // "Lahat ng setting" still opens the full page.
    await tapRow(tester, StringsFil.settingsAll);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('a value changed on its page is saved and shown again on '
      'reopening; other settings stay as they were', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await openProfile(tester);
    final settings = tester
        .element(find.byType(ProfileScreen))
        .read<SettingsController>();
    final before = settings.settings;

    await tapRow(tester, StringsFil.settingsTheme);
    await tester.tap(find.bySemanticsLabel(StringsFil.themeNames[2]).first);
    await settle(tester);
    expect(settings.settings.themeMode, AppThemeMode.values[2]);
    await systemBack(tester);

    await tapRow(tester, StringsFil.settingsText);
    await tester.tap(
      find.bySemanticsLabel(StringsFil.textPresetNames[2]).first,
    );
    await settle(tester);
    expect(settings.settings.textSize, AppSettings.textPresets[2]);
    // The back disc returns to Profile too.
    await tester.pageBack();
    await settle(tester);
    await tester.pumpAndSettle();

    // Reopened: the saved choices are selected; voice is untouched.
    await tapRow(tester, StringsFil.settingsTheme);
    expect(
      tester
          .widget<PillSegments>(
            find.descendant(
              of: find.byType(ThemePicker),
              matching: find.byType(PillSegments),
            ),
          )
          .selected,
      2,
    );
    expect(settings.settings.themeMode, AppThemeMode.values[2]);
    expect(settings.settings.textSize, AppSettings.textPresets[2]);
    expect(settings.settings.speechRate, before.speechRate);
    expect(settings.settings.pitch, before.pitch);
  });

  testWidgets('the Lock page asks for the PIN first when a lock is on', (
    tester,
  ) async {
    final devices = TestDevices()..lock.pin = '1234';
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
    await openProfile(tester);
    await tapRow(tester, StringsFil.settingsLock);
    expect(find.byType(LockGate), findsOneWidget);
    expect(find.byType(PhoneLockTaskBody), findsNothing);

    for (final d in '1234'.split('')) {
      await tester.ensureVisible(find.byKey(ValueKey('pin-$d')));
      await tester.tap(find.byKey(ValueKey('pin-$d')));
      await tester.pump();
    }
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(LockGate), findsNothing);
    expect(find.byType(PhoneLockTaskBody), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Leaving locks it again.
    await systemBack(tester);
    await tapRow(tester, StringsFil.settingsLock);
    expect(find.byType(LockGate), findsOneWidget);
  });

  testWidgets('Home: Magsalita shows Lai\'s chat-bubble face, the navbar Lai '
      'button the mic, and both still open the Lai tab', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    final card = find.widgetWithText(HomeActionCard, StringsFil.magsalita);
    Finder glyphIn(Finder of, AlalayGlyph g) => find.descendant(
      of: of,
      matching: find.byWidgetPredicate((w) => w is AlalayIcon && w.glyph == g),
    );
    expect(glyphIn(card, AlalayGlyph.lai), findsOneWidget);
    expect(glyphIn(card, AlalayGlyph.mic), findsNothing);
    final fab = find.byKey(const ValueKey('lai-fab'));
    expect(glyphIn(fab, AlalayGlyph.mic), findsOneWidget);
    expect(glyphIn(fab, AlalayGlyph.lai), findsNothing);

    final shell = tester.element(card).read<ShellController>();
    await tester.tap(card);
    await settle(tester);
    expect(shell.tab, AppTab.lai);
    expect(tester.takeException(), isNull);
  });
}
