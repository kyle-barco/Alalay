import 'package:alalay/controllers/home_controller.dart';
import 'package:alalay/models/practice_item.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/practice_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late ReminderRepository reminders;
  late PracticeRepository practice;
  late FixedClock clock;
  late HomeController home;

  setUp(() async {
    database = await openTestDatabase();
    clock = FixedClock(DateTime(2026, 11, 23, 10));
    reminders = ReminderRepository(database, clock);
    practice = PracticeRepository(database);
    home = HomeController(
      reminders: reminders,
      medicines: MedicineRepository(database, clock),
      practice: practice,
      clock: clock,
    );
  });

  tearDown(() => database.close());

  Future<void> addReminder(DateTime at, {String title = 'Gamot sa ubo'}) =>
      reminders.insert(
        Reminder(type: ReminderType.medicine, title: title, dueAt: at),
      );

  Future<void> addDueQuestion(int n) async {
    for (var i = 0; i < n; i++) {
      await practice.insert(
        PracticeItem(
          source: PracticeSource.memory,
          sourceId: i + 1,
          question: 'Saan po ang item $i?',
          answerKeywords: const ['mesa'],
          nextDue: DateTime(2026, 11, 22),
        ),
      );
    }
  }

  group('greetingFor', () {
    test('uses the name once it is known, "po" until then', () {
      expect(home.greetingFor('Lola Rosa'), 'Magandang umaga, Lola Rosa');
      expect(home.greetingFor(null), 'Magandang umaga po');
      expect(home.greetingFor('  '), 'Magandang umaga po');
    });

    test('follows the time of day', () {
      clock.set(DateTime(2026, 11, 23, 15));
      expect(home.greetingFor('Lola Rosa'), 'Magandang hapon, Lola Rosa');
      clock.set(DateTime(2026, 11, 23, 20));
      expect(home.greetingFor('Lola Rosa'), 'Magandang gabi, Lola Rosa');
    });
  });

  group('practice card', () {
    test(
      'counts due questions (at most three) and estimates minutes',
      () async {
        await addDueQuestion(5);
        await home.load();
        expect(home.practiceDueCount, 3);
        expect(home.practiceMinutes, 2);
      },
    );

    test('one question is one minute; none is zero', () async {
      await home.load();
      expect(home.practiceDueCount, 0);
      expect(home.practiceMinutes, 0);
      await addDueQuestion(1);
      await home.load();
      expect(home.practiceMinutes, 1);
    });

    test('next practice is today before the time, tomorrow after', () async {
      await home.load();
      expect(home.nextPracticeAt(11, 0), DateTime(2026, 11, 23, 11));
      expect(home.nextPracticeAt(9, 0), DateTime(2026, 11, 24, 9));
    });
  });

  test('reminders left today counts only the rest of today', () async {
    await addReminder(DateTime(2026, 11, 23, 14));
    await addReminder(DateTime(2026, 11, 23, 20), title: 'Check-up');
    await addReminder(DateTime(2026, 11, 24, 8)); // tomorrow
    await home.load();
    expect(home.remindersLeftToday, 2);

    // Later in the day the 14:00 one no longer counts.
    clock.set(DateTime(2026, 11, 23, 15));
    await home.load();
    expect(home.remindersLeftToday, 1);
  });
}
