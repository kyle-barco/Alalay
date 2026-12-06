import 'package:alalay/views/screens/lai/lai_screen.dart';
import 'package:alalay/config/theme.dart';
import 'package:alalay/controllers/home_controller.dart';
import 'package:alalay/views/screens/home/home_screen.dart';
import 'package:provider/provider.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/medicine.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/services/clock.dart';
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

  testWidgets('Home shows the two main actions with Semantics labels', (
    tester,
  ) async {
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

  testWidgets('the five tabs are always visible, Lai in the centre', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    final labels = [
      StringsFil.tabHome,
      StringsFil.tabLibrary,
      StringsFil.tabLai,
      StringsFil.tabFeatures,
      StringsFil.tabProfile,
    ];
    final xs = [for (final l in labels) tester.getCenter(find.text(l).last).dx];
    expect(xs, orderedEquals([...xs]..sort()));
    expect(xs[2], closeTo(180, 2)); // centre of a 360-wide screen

    // "Magsalita" opens the Lai tab.
    await tester.tap(find.text(StringsFil.magsalita));
    await tester.pumpAndSettle();
    expect(find.text(StringsFil.laiTitle), findsWidgets);
    expect(find.byType(LaiScreen), findsOneWidget);
  });

  testWidgets('Home does not overflow at the largest text size', (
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
    await tester.scrollUntilVisible(find.text(StringsFil.todayPractice), 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('both main actions are on screen without scrolling at the '
      'default text size, with the setup card showing', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    const visible = Rect.fromLTWH(0, 0, 360, 740 - AlalayTheme.tabBarHeight);
    for (final label in [StringsFil.anoIto, StringsFil.magsalita]) {
      final rect = tester.getRect(find.text(label));
      expect(visible.contains(rect.bottomRight), isTrue, reason: label);
    }
  });

  testWidgets('every Home button is at least 64 dp tall', (tester) async {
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

  testWidgets('today at a glance: next reminder and today\'s medicines', (
    tester,
  ) async {
    final clock = FixedClock(DateTime(2026, 11, 23, 10));
    await tester.runAsync(() async {
      await ReminderRepository(database, clock).insert(
        Reminder(
          type: ReminderType.appointment,
          title: 'Check-up sa health center',
          dueAt: DateTime(2026, 11, 24, 9),
        ),
      );
      await MedicineRepository(database, clock).add(
        Medicine.forDays(
          name: 'Gamot sa gabi',
          times: const [DailyTime(20, 0)],
          start: clock.now(),
          days: 5,
        ),
      );
    });
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await settle(tester);
    final home = Provider.of<HomeController>(
      tester.element(find.byType(HomeScreen)),
      listen: false,
    );
    // Tonight's medicine comes before tomorrow's check-up.
    expect(home.nextReminder!.title, 'Gamot sa gabi');
    expect(home.todayMedicines.single.name, 'Gamot sa gabi');
    expect(
      find.textContaining('Gamot sa gabi', skipOffstage: false),
      findsWidgets,
    );
    expect(home.practiceDoneToday, isFalse);
    await tester.dragUntilVisible(
      find.text(StringsFil.practiceNotYet),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    expect(find.text(StringsFil.practiceNotYet), findsOneWidget);
  });

  group('"Ihanda ang AlalAi" setup card', () {
    testWidgets('shows the first task with Simulan and Mamaya na', (
      tester,
    ) async {
      await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(setupDone: true),
      );
      await settle(tester);
      expect(find.text(StringsFil.setupTasksLabel(1, 4)), findsOneWidget);
      expect(find.text(StringsFil.taskMedicinesHeadline), findsOneWidget);

      // Mamaya na shows the next task.
      await tester.ensureVisible(find.text(StringsFil.mamayaNa));
      await tester.pumpAndSettle();
      await tester.tap(find.text(StringsFil.mamayaNa));
      await tester.pumpAndSettle();
      expect(find.text(StringsFil.taskFamilyHeadline), findsOneWidget);
    });

    testWidgets('gone once all four tasks are done', (tester) async {
      await pumpAlalay(
        tester,
        database: database,
        settings: AppSettings(
          setupDone: true,
          setupTasksDone: SetupTask.values.toSet(),
        ),
      );
      await settle(tester);
      expect(find.textContaining(StringsFil.setupTasksTitle), findsNothing);
    });

    testWidgets('the card does not overflow at the largest text size '
        '(NF-07)', (tester) async {
      await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(
          setupDone: true,
          textSize: AppSettings.maxTextSize,
        ),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text(StringsFil.mamayaNa), 200);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('at 2.2x text both main actions fit above the fold, with the '
      'setup card showing (HO-01)', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: AppSettings(setupDone: true, textSize: AppSettings.maxTextSize),
    );
    await settle(tester);
    expect(find.text(StringsFil.setupTasksLabel(1, 4)), findsOneWidget);
    const visible = Rect.fromLTWH(0, 0, 360, 740 - AlalayTheme.tabBarHeight);
    final fits = [
      for (final label in [StringsFil.anoIto, StringsFil.magsalita])
        visible.contains(tester.getRect(find.text(label)).bottomRight),
    ];
    expect(fits.every((f) => f), isTrue);
  });

  testWidgets('at 2.2x text the action titles stay one line, never split '
      'mid-word ("Magsal-ita")', (tester) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(
        setupDone: true,
        textSize: AppSettings.maxTextSize,
      ),
    );
    await settle(tester);
    for (final label in [StringsFil.anoIto, StringsFil.magsalita]) {
      final title = find.text(label);
      expect(tester.widget<Text>(title).maxLines, 1, reason: label);
      final line = tester.getSize(title).height;
      final style = tester.widget<Text>(title).style!;
      // One line: not taller than about one line of the title style.
      expect(line, lessThan(style.fontSize! * 2.2 * 1.6), reason: label);
    }
    expect(tester.takeException(), isNull);
  });
}
