import 'package:alalay/config/theme.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/medicine.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/reminder_response.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/routes/app_routes.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:alalay/utils/strings_fil.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late ReminderRepository reminders;
  late Reminder dose;

  setUp(() async {
    database = await openTestDatabase();
    reminders = ReminderRepository(
      database,
      FixedClock(DateTime(2026, 11, 23, 10)),
    );
    dose = await reminders.insert(
      Reminder(
        type: ReminderType.medicine,
        title: 'Gamot sa umaga',
        dueAt: DateTime(2026, 11, 23, 11),
      ),
    );
  });
  tearDown(() => database.close());

  /// Opens the alert the way a notification tap does.
  Future<TestDevices> openAlert(
    WidgetTester tester, {
    double textSize = AppSettings.defaultTextSize,
  }) async {
    final d = await pumpAlalay(
      tester,
      database: database,
      // The Home setup card is finished, so Home under this screen shows
      // no second Simulan / Mamaya na.
      settings: AppSettings(
        setupDone: true,
        textSize: textSize,
        setupTasksDone: SetupTask.values.toSet(),
      ),
    );
    await settle(tester);
    AppRoutes.navigatorKey.currentState!.pushNamed(
      AppRoutes.paalala,
      arguments: dose.id,
    );
    await settleUntil(tester, find.text(StringsFil.hindiPa));
    return d;
  }

  testWidgets('shows the question, caption and three answers; speaks it', (
    tester,
  ) async {
    final d = await openAlert(tester);
    final question = ReplyTemplates.alertQuestion(
      ReminderType.medicine,
      dose.title,
    );
    expect(find.text(question), findsOneWidget); // caption
    expect(d.tts.spoken, contains(question));
    expect(find.text(StringsFil.oo), findsOneWidget);
    expect(find.text(StringsFil.hindiPa), findsOneWidget);
    expect(find.text(StringsFil.mamayaNa), findsOneWidget);
    expect(find.text(StringsFil.speakQuestion), findsWidgets);
  });

  testWidgets('"Oo" saves the answer and the screen can be closed', (
    tester,
  ) async {
    await openAlert(tester);
    await tester.tap(find.text(StringsFil.oo));
    await settleUntil(tester, find.text(StringsFil.isara));

    final saved = await tester.runAsync(() => reminders.getById(dose.id!));
    expect(saved!.status, ReminderStatus.confirmed);
    final answers = await tester.runAsync(
      () => reminders.responsesFor(dose.id!),
    );
    expect(answers!.single.answer, ReminderAnswer.oo);
    expect(find.text(StringsFil.oo), findsNothing); // answers are gone
    expect(find.text(StringsFil.isara), findsOneWidget);
  });

  testWidgets('"Mamaya na" asks again later and says so', (tester) async {
    final d = await openAlert(tester);
    await tester.tap(find.text(StringsFil.mamayaNa));
    await settleUntil(tester, find.text(StringsFil.isara));
    expect(d.tts.last, ReplyTemplates.reminderSnoozed);
    final saved = await tester.runAsync(() => reminders.getById(dose.id!));
    expect(saved!.attempts, 1);
  });

  testWidgets('answers are at least 64 tall and fit at 2.2x text', (
    tester,
  ) async {
    await openAlert(tester, textSize: AppSettings.maxTextSize);
    expect(tester.takeException(), isNull);
    for (final label in [
      StringsFil.oo,
      StringsFil.hindiPa,
      StringsFil.mamayaNa,
      StringsFil.speakQuestion,
    ]) {
      final button = find.ancestor(
        of: find.text(label).last,
        matching: find.byWidgetPredicate(
          (w) => w is ElevatedButton || w is OutlinedButton,
        ),
      );
      expect(
        tester.getSize(button).height,
        greaterThanOrEqualTo(AlalayTheme.minButtonHeight),
        reason: label,
      );
    }
  });

  testWidgets('an alert that was already answered says so', (tester) async {
    await tester.runAsync(() => reminders.update(dose.confirm()));
    final d = await openAlert(tester);
    expect(find.text(ReplyTemplates.reminderAlreadyAnswered), findsOneWidget);
    expect(find.text(StringsFil.oo), findsNothing);
    expect(d.tts.spoken, contains(ReplyTemplates.reminderAlreadyAnswered));
  });

  group('Paalala list screen headings', () {
    Future<void> openList(
      WidgetTester tester, {
      double textSize = AppSettings.defaultTextSize,
      Size size = const Size(360, 740),
    }) async {
      await pumpAlalay(
        tester,
        database: database,
        size: size,
        settings: AppSettings(
          setupDone: true,
          textSize: textSize,
          setupTasksDone: SetupTask.values.toSet(),
        ),
      );
      await settle(tester);
      AppRoutes.navigatorKey.currentState!.pushNamed(AppRoutes.paalala);
      await settleUntil(tester, find.text(StringsFil.tabNgayon));
    }

    testWidgets(
      'displays headings across Ngayon, Gamot, and Mga petsa tabs when switching',
      (tester) async {
        final medicines = MedicineRepository(
          database,
          FixedClock(DateTime(2026, 11, 23, 10)),
        );
        await tester.runAsync(
          () => medicines.add(
            Medicine(
              name: 'Losartan',
              times: const [DailyTime(8, 0)],
              startDate: DateTime(2026, 11, 23),
            ),
          ),
        );

        await openList(tester);

        // Ngayon tab shows its heading.
        expect(find.text(StringsFil.listToday), findsOneWidget);

        // Gamot tab shows "Mga gamot" heading and existing medicine card.
        await tester.tap(find.text(StringsFil.tabGamot));
        await settle(tester);
        expect(find.text(StringsFil.listMedicines), findsOneWidget);
        expect(find.text('Losartan'), findsOneWidget);

        // Mga petsa tab shows its heading.
        await tester.tap(find.text(StringsFil.tabPetsa));
        await settle(tester);
        expect(find.text(StringsFil.listDates), findsWidgets);

        // Switching back to Gamot and Ngayon keeps headings visible.
        await tester.tap(find.text(StringsFil.tabGamot));
        await settle(tester);
        expect(find.text(StringsFil.listMedicines), findsOneWidget);
        expect(find.text('Losartan'), findsOneWidget);

        await tester.tap(find.text(StringsFil.tabNgayon));
        await settle(tester);
        expect(find.text(StringsFil.listToday), findsOneWidget);
      },
    );

    testWidgets(
      'Gamot tab shows "Mga gamot" heading even when empty and fits small screen at 2.2x text',
      (tester) async {
        await openList(
          tester,
          textSize: AppSettings.maxTextSize,
          size: const Size(320, 640),
        );

        await tester.tap(find.text(StringsFil.tabGamot));
        await settle(tester);
        final heading = find.text(StringsFil.listMedicines);
        expect(heading, findsOneWidget);
        // Text this large leaves the empty message below the fold.
        await tester.scrollUntilVisible(
          find.text(StringsFil.emptyMedicines),
          100,
          scrollable: find
              .ancestor(of: heading, matching: find.byType(Scrollable))
              .first,
        );
        expect(find.text(StringsFil.emptyMedicines), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
