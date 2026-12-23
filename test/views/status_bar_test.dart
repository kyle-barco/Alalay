import 'package:alalay/config/theme.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/routes/app_routes.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/widgets/page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

/// The phone's clock, Wi-Fi and battery icons must stay readable: white on
/// the charcoal headers and dark screens, dark on a light page.
void main() {
  late AppDatabase database;
  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  /// Pumps the app on a view shaped like the device, with a status bar:
  /// Flutter samples the style at the middle of that bar.
  Future<void> pump(
    WidgetTester tester,
    AppSettings settings, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 47);
    addTearDown(tester.view.reset);
    await pumpAlalay(
      tester,
      database: database,
      settings: settings,
      size: size,
    );
  }

  void expectIcons(Brightness icons) {
    final style = SystemChrome.latestStyle;
    expect(style?.statusBarIconBrightness, icons, reason: 'Android');
    // iOS names the bar's background, so it is the opposite.
    expect(
      style?.statusBarBrightness,
      icons == Brightness.light ? Brightness.dark : Brightness.light,
      reason: 'iOS',
    );
    // Android's bottom bar stays as MaterialApp sets it.
    expect(
      style?.systemNavigationBarColor,
      SystemUiOverlayStyle.dark.systemNavigationBarColor,
    );
  }

  testWidgets('white icons on the dark header of Setup', (tester) async {
    await pump(tester, const AppSettings(themeMode: AppThemeMode.light));
    expect(find.byType(HeaderSurface), findsOneWidget);
    expectIcons(Brightness.light);
  });

  for (final (mode, icons) in [
    (AppThemeMode.light, Brightness.dark),
    (AppThemeMode.dark, Brightness.light),
  ]) {
    testWidgets('${mode.name}: a page without a header follows the theme, '
        'also after a dark header', (tester) async {
      await pump(tester, AppSettings(setupDone: true, themeMode: mode));
      expectIcons(Brightness.light);
      AppRoutes.navigatorKey.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold()),
      );
      await settle(tester);
      await tester.pumpAndSettle();
      expectIcons(icons);
    });
  }

  testWidgets('white icons on the dark camera screen of Basahin', (
    tester,
  ) async {
    await pump(
      tester,
      const AppSettings(setupDone: true, themeMode: AppThemeMode.light),
    );
    AppRoutes.navigatorKey.currentState!.pushNamed(AppRoutes.basahin);
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    final page = tester.widget<Scaffold>(find.byType(Scaffold).last);
    expect(page.backgroundColor, AlalayColors.light.inkDark);
    expectIcons(Brightness.light);
  });

  testWidgets('white icons on the dark reminder alert', (tester) async {
    // Real database work never ends inside the test's fake clock.
    final reminder = await tester.runAsync(
      () => ReminderRepository(database, FixedClock(DateTime(2026, 11, 23, 10)))
          .insert(
            Reminder(
              type: ReminderType.medicine,
              title: 'Gamot sa umaga',
              dueAt: DateTime(2026, 11, 23, 11),
            ),
          ),
    );
    await pump(
      tester,
      const AppSettings(setupDone: true, themeMode: AppThemeMode.light),
    );
    AppRoutes.navigatorKey.currentState!.pushNamed(
      AppRoutes.paalala,
      arguments: reminder!.id,
    );
    await settleUntil(tester, find.text(StringsFil.hindiPa));
    await tester.pump(const Duration(seconds: 1));
    final page = tester.widget<Scaffold>(find.byType(Scaffold).last);
    expect(page.backgroundColor, AlalayColors.light.inkDark);
    expectIcons(Brightness.light);
  });

  testWidgets('on an iPad the icons sit beside the column, on the page '
      'colour', (tester) async {
    await pump(
      tester,
      const AppSettings(themeMode: AppThemeMode.light),
      size: const Size(1024, 1366),
    );
    expect(find.byType(HeaderSurface), findsOneWidget);
    expectIcons(Brightness.dark);
  });
}
