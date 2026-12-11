import 'package:alalay/config/theme.dart';
import 'package:alalay/controllers/setup_task_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/routes/app_routes.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:alalay/views/screens/home/home_screen.dart';
import 'package:alalay/views/screens/setup_task/setup_task_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

/// The Home setup card's tasks on their own screen (SU-04, SU-05).
void main() {
  late AppDatabase database;

  setUp(() async => database = await openTestDatabase());
  tearDown(() => database.close());

  SetupTaskController tasksOf(WidgetTester tester) =>
      Provider.of<SetupTaskController>(
        tester.element(find.byType(HomeScreen)),
        listen: false,
      );

  Future<void> openTask(WidgetTester tester, SetupTask task) async {
    AppRoutes.navigatorKey.currentState!.pushNamed(
      AppRoutes.setupTask,
      arguments: task,
    );
    await settle(tester);
    await tester.pumpAndSettle();
  }

  for (final task in SetupTask.values) {
    testWidgets('${task.name} renders without overflow at the largest text '
        'size (NF-07)', (tester) async {
      await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(
          setupDone: true,
          textSize: AppSettings.maxTextSize,
        ),
      );
      await openTask(tester, task);
      expect(find.byType(SetupTaskScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.fling(
        find.byType(Scrollable).first,
        const Offset(0, -3000),
        3000,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '${task.name} scrolled');
      expect(find.text(StringsFil.taposNa), findsOneWidget);
    });
  }

  testWidgets('Simulan opens the medicines task; "Wala akong gamot" returns '
      'Home with the next card', (tester) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await settle(tester);
    await tester.ensureVisible(find.text(StringsFil.simulan).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.simulan).first);
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SetupTaskScreen), findsOneWidget);
    expect(devices.tts.spoken, contains(ReplyTemplates.setupMedicines));
    expect(find.text(ReplyTemplates.setupMedicines), findsOneWidget);

    await tester.ensureVisible(find.text(StringsFil.walaAkongGamot));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.walaAkongGamot));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.byType(SetupTaskScreen), findsNothing);
    expect(find.text(StringsFil.setupTasksLabel(2, 4)), findsOneWidget);
    expect(find.text(StringsFil.taskFamilyHeadline), findsOneWidget);
    final medicines = await tester.runAsync(
      () => MedicineRepository(
        database,
        FixedClock(DateTime(2026, 11, 23, 10)),
      ).listActive(),
    );
    expect(medicines, isEmpty);
  });

  testWidgets('Back saves nothing; the card stays on the same task', (
    tester,
  ) async {
    await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await openTask(tester, SetupTask.practice);
    await AppRoutes.navigatorKey.currentState!.maybePop();
    await settle(tester);
    await tester.pumpAndSettle();
    expect(tasksOf(tester).nextTask, SetupTask.medicines);
    expect(tasksOf(tester).active, isNull);
  });

  testWidgets('shared phone: the PIN fields appear and Tapos saves the PIN', (
    tester,
  ) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await openTask(tester, SetupTask.phoneLock);
    await tester.ensureVisible(find.text(StringsFil.sharedPhone));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.sharedPhone));
    await settle(tester);
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(SetupTaskScreen),
      matching: find.byType(TextField),
    );
    expect(fields, findsNWidgets(2));
    await tester.enterText(fields.at(0), '2468');
    await tester.enterText(fields.at(1), '2468');
    await tester.tap(find.text(StringsFil.taposNa));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(devices.lock.pin, '2468');
    expect(find.byType(SetupTaskScreen), findsNothing);
    expect(
      tasksOf(tester).nextTask,
      SetupTask.medicines,
      reason: 'the other tasks are still to do',
    );
    expect(tasksOf(tester).doneCount, 1);
  });

  testWidgets('adding a medicine from the card: repeat-back, Oo, Tapos na; '
      'Home shows it as the next reminder and moves to 2 sa 4 (SU-04, '
      'NF-04)', (tester) async {
    final devices = await pumpAlalay(
      tester,
      database: database,
      settings: const AppSettings(setupDone: true),
    );
    await settle(tester);
    await tester.ensureVisible(find.text(StringsFil.simulan).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.simulan).first);
    await settle(tester);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(StringsFil.yesTakeMeds));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.yesTakeMeds));
    await tester.pumpAndSettle();
    final screen = find.byType(SetupTaskScreen);
    expect(
      find.descendant(of: screen, matching: find.byType(TextField)),
      findsWidgets,
    );
    await tester.enterText(
      find.descendant(of: screen, matching: find.byType(TextField)).first,
      'Gamot sa presyon',
    );
    final evening = find.text(StringsFil.slotNames[3]);
    await tester.ensureVisible(evening);
    await tester.pumpAndSettle();
    await tester.tap(evening);
    await tester.pumpAndSettle();
    final save = find.text(StringsFil.addMedicine);
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await settle(tester);
    await tester.pumpAndSettle();

    // Repeat-back first; nothing is written before Oo (CC-03).
    expect(
      devices.tts.spoken.last,
      startsWith('Itatala ko po: Gamot sa presyon, tuwing 8:00 ng gabi'),
    );
    await tester.ensureVisible(find.text(StringsFil.oo));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.oo));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFil.taposNa));
    await settle(tester);
    await tester.pumpAndSettle();
    await settle(tester);
    await tester.pumpAndSettle();

    expect(find.byType(SetupTaskScreen), findsNothing);
    expect(find.text(StringsFil.setupTasksLabel(2, 4)), findsOneWidget);
    // Home reloaded after the save: the new medicine is the next reminder.
    expect(find.text('Gamot sa presyon', skipOffstage: false), findsWidgets);
    // PaalalaController.sync() scheduled its alarm.
    expect(devices.notifications.pending, isNotEmpty);
  });

  testWidgets(
    'custom medicine time picker opens safely with keyboard and 2.2x text scale',
    (tester) async {
      await pumpAlalay(
        tester,
        database: database,
        settings: const AppSettings(
          setupDone: true,
          textSize: AppSettings.maxTextSize,
        ),
      );
      await openTask(tester, SetupTask.medicines);

      await tester.ensureVisible(find.text(StringsFil.yesTakeMeds));
      await tester.pumpAndSettle();
      await tester.tap(find.text(StringsFil.yesTakeMeds));
      await tester.pumpAndSettle();

      final addTime = find.text(StringsFil.addTime);
      await tester.ensureVisible(addTime);
      await tester.pumpAndSettle();
      await tester.tap(addTime);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Simulate the Android soft keyboard shrinking the viewport height to
      // ~214 dp remaining (300 logical dp keyboard at dpr=3.0 -> 900 px).
      tester.view.viewInsets = FakeViewPadding(
        bottom: 300 * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Scroll hour to 9 (+1 from 8), minute to 05 (+5 from 00), and switch to PM.
      final hourWheel = find.byKey(const Key('time_picker_hour_wheel'));
      await tester.ensureVisible(hourWheel);
      await tester.pumpAndSettle();
      await tester.drag(
        hourWheel,
        const Offset(0, -AlalayTheme.timePickerItemExtent),
      );
      await tester.pumpAndSettle();

      final minuteWheel = find.byKey(const Key('time_picker_minute_wheel'));
      await tester.drag(
        minuteWheel,
        const Offset(0, -AlalayTheme.timePickerItemExtent * 5),
      );
      await tester.pumpAndSettle();

      final periodWheel = find.byKey(const Key('time_picker_period_wheel'));
      await tester.drag(
        periodWheel,
        const Offset(0, -AlalayTheme.timePickerItemExtent),
      );
      await tester.pumpAndSettle();

      final saveDialog = find.descendant(
        of: find.byType(Dialog),
        matching: find.text(StringsFil.saveLabel),
      );
      await tester.ensureVisible(saveDialog);
      await tester.pumpAndSettle();
      await tester.tap(saveDialog);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // The custom time chip ("9:05 ng gabi") is now added to the form.
      expect(find.text('9:05 ng gabi'), findsOneWidget);
    },
  );
}
