import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final due = DateTime(2026, 11, 23, 8);

  Reminder medicine({String? rule}) => Reminder(
    id: 1,
    type: ReminderType.medicine,
    title: 'Losartan',
    dueAt: due,
    repeatRule: rule,
  );

  test('confirm marks it confirmed', () {
    expect(medicine().confirm().status, ReminderStatus.confirmed);
  });

  test('snooze repeats 10 minutes later, up to 3 times, then missed', () {
    var r = medicine();
    var now = due;
    for (var i = 1; i <= Reminder.maxRepeats; i++) {
      now = now.add(const Duration(minutes: 10));
      r = r.snooze(now);
      expect(r.status, ReminderStatus.pending);
      expect(r.attempts, i);
      expect(r.dueAt, now.add(Reminder.repeatInterval));
    }
    r = r.snooze(now.add(const Duration(minutes: 10)));
    expect(r.status, ReminderStatus.missed);
  });

  test('snooze does nothing once confirmed', () {
    final confirmed = medicine().confirm();
    expect(confirmed.snooze(due).status, ReminderStatus.confirmed);
  });

  test('markMissed', () {
    expect(medicine().markMissed().status, ReminderStatus.missed);
  });

  group('daily repeat', () {
    test('next occurrence is the next day at the rule time, fresh state', () {
      final r = medicine(rule: Reminder.dailyRule(8, 0))
          .snooze(due)
          .snooze(due.add(const Duration(minutes: 10)))
          .confirm();
      final next = r.nextOccurrence()!;
      expect(next.dueAt, DateTime(2026, 11, 24, 8));
      expect(next.status, ReminderStatus.pending);
      expect(next.attempts, 0);
      expect(next.id, isNull);
      expect(next.repeatRule, 'daily@08:00');
    });

    test('crosses month end', () {
      final r = Reminder(
        type: ReminderType.medicine,
        title: 'Metformin',
        dueAt: DateTime(2026, 11, 30, 20, 10),
        repeatRule: Reminder.dailyRule(20, 0),
      );
      expect(r.nextOccurrence()!.dueAt, DateTime(2026, 12, 1, 20));
    });

    test('one-off has no next occurrence', () {
      expect(medicine().nextOccurrence(), isNull);
    });
  });

  group('alarmId', () {
    test('is notificationId * 10 + attempt', () {
      final r = medicine().copyWith(notificationId: 42);
      expect([for (var a = 0; a <= 3; a++) r.alarmId(a)], [420, 421, 422, 423]);
    });

    test('rejects an attempt outside 0..3', () {
      final r = medicine().copyWith(notificationId: 42);
      expect(() => r.alarmId(4), throwsRangeError);
      expect(() => r.alarmId(-1), throwsRangeError);
    });
  });

  group('forEventDate (PA-07)', () {
    List<DateTime> dues({
      required DateTime date,
      bool hasTime = false,
      required DateTime now,
    }) => Reminder.forEventDate(
      type: ReminderType.bill,
      title: 'Meralco: huling araw ng bayad',
      date: date,
      hasTime: hasTime,
      now: now,
      eveningHour: 19,
      eveningMinute: 0,
      morningHour: 8,
      morningMinute: 0,
    ).map((r) => r.dueAt).toList();

    test('evening before and morning of', () {
      expect(dues(date: DateTime(2026, 11, 30), now: due), [
        DateTime(2026, 11, 29, 19),
        DateTime(2026, 11, 30, 8),
      ]);
    });

    test('evening before crosses a month end', () {
      expect(dues(date: DateTime(2026, 12, 1), now: due), [
        DateTime(2026, 11, 30, 19),
        DateTime(2026, 12, 1, 8),
      ]);
    });

    test('skips members that are already past', () {
      // Event tomorrow, but it is already 20:00 today.
      expect(
        dues(date: DateTime(2026, 11, 24), now: DateTime(2026, 11, 23, 20)),
        [DateTime(2026, 11, 24, 8)],
      );
      // Event today at 07:00 has no evening member and 08:00 is not before
      // the appointment.
      expect(
        dues(
          date: DateTime(2026, 11, 23, 7),
          hasTime: true,
          now: DateTime(2026, 11, 23, 6),
        ),
        isEmpty,
      );
    });

    test('a timed event keeps a morning reminder only if before it', () {
      expect(dues(date: DateTime(2026, 11, 30, 14), hasTime: true, now: due), [
        DateTime(2026, 11, 29, 19),
        DateTime(2026, 11, 30, 8),
      ]);
    });
  });

  group('validation', () {
    test('rejects a dose in the title (never mention doses)', () {
      for (final title in [
        'Losartan 50 mg',
        'Biogesic 2 tableta',
        '1 capsule',
      ]) {
        expect(
          () => Reminder(
            type: ReminderType.medicine,
            title: title,
            dueAt: due,
          ).validate(),
          throwsA(isA<ValidationException>()),
          reason: title,
        );
      }
    });

    test('rejects empty title and bad repeat rule', () {
      expect(
        () => Reminder(
          type: ReminderType.custom,
          title: ' ',
          dueAt: due,
        ).validate(),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => medicine(rule: 'weekly').validate(),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => medicine(rule: 'daily@25:00').validate(),
        throwsA(isA<ValidationException>()),
      );
    });

    test('accepts a plain medicine name', () {
      medicine(rule: 'daily@08:00').validate();
    });
  });

  test('toMap / fromMap round trip', () {
    final r = medicine(rule: 'daily@08:00')
        .snooze(due)
        .copyWith(notificationId: 7, linkedMemoryId: 3);
    final copy = Reminder.fromMap(r.toMap());
    expect(copy.title, 'Losartan');
    expect(copy.dueAt, r.dueAt);
    expect(copy.attempts, 1);
    expect(copy.notificationId, 7);
    expect(copy.linkedMemoryId, 3);
    expect(copy.type, ReminderType.medicine);
  });
}
