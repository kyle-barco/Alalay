import 'package:alalay/models/app_settings.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  testWidgets('Home shows the two main actions with Semantics labels (HO-01)',
      (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    expect(find.text(StringsFil.anoIto), findsOneWidget);
    expect(find.text(StringsFil.magsalita), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^${StringsFil.anoIto}')),
      findsOneWidget,
    );
  });

  testWidgets('Home does not overflow at the largest text size (NF-07)', (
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
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text(StringsFil.magsalita), 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('both main actions are on screen without scrolling at the '
      'default text size', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    const screen = Rect.fromLTWH(0, 0, 360, 740);
    for (final label in [StringsFil.anoIto, StringsFil.magsalita]) {
      final rect = tester.getRect(find.text(label));
      expect(screen.contains(rect.bottomRight), isTrue, reason: label);
    }
  });

  testWidgets('every Home button is at least 64 dp tall (NF-06)', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    for (final element in find.byType(ButtonStyleButton).evaluate()) {
      final size = (element.renderObject! as RenderBox).size;
      expect(size.height, greaterThanOrEqualTo(64));
    }
  });
}
