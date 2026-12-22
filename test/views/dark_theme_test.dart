import 'package:alalay/models/app_settings.dart';
import 'package:alalay/routes/app_routes.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).last)).brightness;

void main() {
  late AppDatabase database;
  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  testWidgets('every tab renders in dark at the largest text size (R6)', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        setupDone: true,
        themeMode: AppThemeMode.dark,
        textSize: AppSettings.maxTextSize,
      ),
    );
    await settle(tester);
    expect(_brightness(tester), Brightness.dark);
    expect(tester.takeException(), isNull);
    for (final t in ['library', 'lai', 'features', 'profile']) {
      await tester.tap(find.byKey(ValueKey('tab-$t')), warnIfMissed: false);
      await settle(tester);
      expect(tester.takeException(), isNull, reason: t);
    }
  });

  testWidgets('Setup renders in dark at the largest text size (R6)', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        themeMode: AppThemeMode.dark,
        textSize: AppSettings.maxTextSize,
      ),
    );
    await settle(tester);
    expect(_brightness(tester), Brightness.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"Madilim" in Settings switches the app to dark (R3)', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        setupDone: true,
        themeMode: AppThemeMode.light,
      ),
    );
    AppRoutes.navigatorKey.currentState!.pushNamed(AppRoutes.settings);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(_brightness(tester), Brightness.light);

    // The theme choices are inside the "Itsura ng App" dropdown.
    await tester.tap(find.text('Itsura ng App'));
    await tester.pumpAndSettle();
    final madilim = find.text(StringsFil.themeNames[2]);
    await tester.ensureVisible(madilim);
    await tester.pumpAndSettle();
    await tester.tap(madilim);
    await settle(tester);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(_brightness(tester), Brightness.dark);
  });
}
