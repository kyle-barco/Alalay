import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/profile/profile_screen.dart';
import 'package:alalay/views/screens/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
    const matcher = TextMatcher();
    await MemoryRepository(database, Synonyms(matcher), matcher).save(
      Memory(
        category: MemoryCategory.itemLocation,
        item: 'salamin',
        place: 'ibabaw ng ref',
        createdAt: DateTime(2026, 11, 23, 8, 15),
        source: MemorySource.lai,
      ),
    );
  });

  testWidgets(
    'Library lists memories by day; the edit page deletes after "Oo"',
    (tester) async {
      await seed(tester);
      await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(setupDone: true),
      );
      await tester.tap(find.byKey(const ValueKey('tab-library')));
      await settle(tester);
      expect(find.text('Salamin'), findsOneWidget);
      expect(find.text('ibabaw ng ref · 8:15 AM'), findsOneWidget);
      expect(find.text('Ngayon'), findsOneWidget);

      // A row opens the full-page edit; "Burahin ito" asks first.
      await tester.tap(find.text('Salamin'));
      await settle(tester);
      expect(find.text(StringsFil.memoryTitle), findsOneWidget);
      await tester.tap(find.text(StringsFil.burahinIto));
      await settle(tester);
      expect(find.text(StringsFil.oo), findsWidgets);
      await tester.tap(find.text(StringsFil.oo).last);
      await settle(tester);
      expect(find.text(StringsFil.memoryTitle), findsNothing);
      expect(find.text('Salamin'), findsNothing);
      expect(
        find.text(ReplyTemplates.libraryEmpty, skipOffstage: false),
        findsOneWidget,
      );
    },
  );

  testWidgets('shared phone: the Library opens only with the PIN', (
    tester,
  ) async {
    await seed(tester);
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
    await tester.tap(find.byKey(const ValueKey('tab-library')));
    await settle(tester);
    expect(find.text(StringsFil.lockedTitle), findsOneWidget);
    expect(find.text('Salamin'), findsNothing);

    // The keypad checks the PIN as soon as the fourth digit is pressed.
    for (final d in '1234'.split('')) {
      await tester.ensureVisible(find.byKey(ValueKey('pin-$d')));
      await tester.tap(find.byKey(ValueKey('pin-$d')));
      await tester.pump();
    }
    await settle(tester);
    expect(find.text('Salamin'), findsOneWidget);

    // Leaving the tab locks it again; Home stays open.
    await tester.tap(find.byKey(const ValueKey('tab-home')));
    await settle(tester);
    expect(find.text(StringsFil.anoIto), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tab-library')));
    await settle(tester);
    expect(find.text(StringsFil.lockedTitle), findsOneWidget);
  });

  testWidgets('Profile renders at the largest text size without overflow', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        setupDone: true,
        textSize: AppSettings.maxTextSize,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('tab-profile')));
    await settle(tester);
    expect(tester.takeException(), isNull);
    // The row list opens Settings, where the controls and "Burahin lahat" are.
    await tester.scrollUntilVisible(
      find.text(StringsFil.settingsAll),
      300,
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
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text(StringsFil.burahinLahat),
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(tester.takeException(), isNull);
  });
}
