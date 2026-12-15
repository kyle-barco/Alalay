import 'package:alalay/config/theme.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/home/home_screen.dart';
import 'package:alalay/views/widgets/content_column.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  testWidgets('on an iPad the app sits in a phone-wide centred column', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
      size: const Size(1024, 1366),
    );
    final home = tester.getRect(find.byType(HomeScreen));
    expect(home.width, lessThanOrEqualTo(AlalayTheme.maxContentWidth));
    expect(home.center.dx, closeTo(512, 1));
    // Screens that size themselves from MediaQuery see the column's width.
    final width = MediaQuery.sizeOf(tester.element(find.byType(HomeScreen)));
    expect(width.width, AlalayTheme.maxContentWidth);
    expect(find.text(StringsFil.magsalita), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on an iPad with the largest text nothing overflows', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        setupDone: true,
        textSize: AppSettings.maxTextSize,
      ),
      size: const Size(1024, 1366),
    );
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a phone the column adds nothing', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    expect(tester.getRect(find.byType(HomeScreen)).width, 360);
    expect(find.byType(ContentColumn), findsOneWidget);
  });
}
