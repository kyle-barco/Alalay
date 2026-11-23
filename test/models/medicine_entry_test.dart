import 'package:alalay/models/medicine_entry.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23, 10, 0);

  test('each time becomes a daily medicine reminder at its next occurrence',
      () {
    final entry = MedicineEntry(
      name: ' Losartan ',
      times: const [DailyTime(20, 0), DailyTime(8, 0), DailyTime(20, 0)],
    );
    expect(entry.name, 'Losartan');
    expect(entry.times, const [DailyTime(8, 0), DailyTime(20, 0)]);

    final reminders = entry.toReminders(now);
    expect(reminders, hasLength(2));
    // 8:00 already passed today -> tomorrow; 20:00 still ahead -> today.
    expect(reminders[0].dueAt, DateTime(2026, 11, 24, 8));
    expect(reminders[0].repeatRule, 'daily@08:00');
    expect(reminders[1].dueAt, DateTime(2026, 11, 23, 20));
    expect(reminders.every((r) => r.type == ReminderType.medicine), isTrue);
    expect(reminders.every((r) => r.title == 'Losartan'), isTrue);
  });

  test('no dose can be entered (SU-04)', () {
    for (final name in ['Losartan 50mg', 'Metformin 500 mg', '2 tableta']) {
      expect(
        () => MedicineEntry(name: name, times: const [DailyTime(8, 0)])
            .validate(),
        throwsA(isA<ValidationException>()),
        reason: name,
      );
    }
  });

  test('name and at least one valid time are required', () {
    expect(
      () => MedicineEntry(name: '', times: const [DailyTime(8, 0)]).validate(),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => MedicineEntry(name: 'Losartan', times: const []).validate(),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => MedicineEntry(name: 'Losartan', times: const [DailyTime(24, 0)])
          .validate(),
      throwsA(isA<ValidationException>()),
    );
  });

  test('fromReminders groups daily medicine reminders by name', () {
    final reminders = [
      ...MedicineEntry(
        name: 'Losartan',
        times: const [DailyTime(8, 0), DailyTime(20, 0)],
      ).toReminders(now),
      ...MedicineEntry(name: 'Metformin', times: const [DailyTime(7, 30)])
          .toReminders(now),
      Reminder(type: ReminderType.bill, title: 'Meralco', dueAt: now),
    ];
    final entries = MedicineEntry.fromReminders(reminders);
    expect(entries.map((e) => e.name), ['Losartan', 'Metformin']);
    expect(entries.first.times, const [DailyTime(8, 0), DailyTime(20, 0)]);
  });
}
