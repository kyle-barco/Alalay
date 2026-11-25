import 'package:alalay/models/detected_date.dart';
import 'package:alalay/models/medicine.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:alalay/services/camera_guidance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23, 10);

  group('Medicine (name, times, duration; never a dose)', () {
    test('a 7-day schedule ends on the 7th day', () {
      final m = Medicine.forDays(
        name: 'Antibiotic',
        times: const [DailyTime(8, 0), DailyTime(20, 0)],
        start: now,
        days: 7,
      );
      expect(m.durationDays, 7);
      expect(m.isActiveOn(DateTime(2026, 11, 29, 20)), isTrue);
      expect(m.isActiveOn(DateTime(2026, 11, 30, 8)), isFalse);
      expect(m.isActiveOn(DateTime(2026, 11, 22)), isFalse);
    });

    test('maintenance has no end', () {
      final m = Medicine.forDays(
        name: 'Gamot sa presyon',
        times: const [DailyTime(8, 0)],
        start: now,
      );
      expect(m.isMaintenance, isTrue);
      expect(m.isActiveOn(DateTime(2030, 1, 1)), isTrue);
    });

    test('a dose in the name, or no time, is rejected', () {
      expect(
        () => Medicine.forDays(
          name: 'Losartan 50 mg',
          times: const [DailyTime(8, 0)],
          start: now,
        ).validate(),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () =>
            Medicine.forDays(name: 'X', times: const [], start: now).validate(),
        throwsA(isA<ValidationException>()),
      );
    });

    test('Lai suggests a name from the first time', () {
      expect(Medicine.suggestName(const [DailyTime(7, 30)]), 'Gamot sa umaga');
      expect(
        Medicine.suggestName(const [DailyTime(12, 0)]),
        'Gamot sa tanghali',
      );
      expect(Medicine.suggestName(const [DailyTime(15, 0)]), 'Gamot sa hapon');
      expect(
        Medicine.suggestName(const [DailyTime(21, 0), DailyTime(9, 0)]),
        'Gamot sa umaga',
      );
    });

    test('first reminders: today if still ahead, never past the end', () {
      final m = Medicine.forDays(
        name: 'Gamot',
        times: const [DailyTime(8, 0), DailyTime(20, 0)],
        start: now,
        days: 1,
      ).copyWith(id: 5);
      final first = m.firstReminders(now);
      expect(
        first,
        hasLength(1),
      ); // 8:00 has passed and tomorrow is past the end
      expect(first.single.dueAt, DateTime(2026, 11, 23, 20));
      expect(first.single.linkedMedicineId, 5);
      expect(first.single.type, ReminderType.medicine);
    });

    test('family-added schedules are not active until accepted', () {
      final m = Medicine.forDays(
        name: 'Gamot',
        times: const [DailyTime(20, 0)],
        start: now,
        addedBy: MedicineAddedBy.family,
      );
      expect(m.accepted, isFalse);
      expect(m.isActiveOn(now), isFalse);
      expect(m.firstReminders(now), isEmpty);
    });

    test('round trip', () {
      final m = Medicine.forDays(
        name: 'Gamot sa gabi',
        times: const [DailyTime(21, 0)],
        start: now,
        days: 10,
      ).copyWith(id: 3);
      final copy = Medicine.fromMap(m.toMap());
      expect(copy.toMap(), m.toMap());
    });
  });

  group('Reminder', () {
    test('expire and past check', () {
      final r = Reminder(
        type: ReminderType.homeCheck,
        title: 'Pinto',
        dueAt: now,
      );
      expect(r.expire().status, ReminderStatus.expired);
      expect(r.isInPast(now.add(const Duration(minutes: 1))), isTrue);
      expect(r.isInPast(now), isFalse);
    });
  });

  group('DetectedDate', () {
    test('only future, non-expiry dates offer a reminder', () {
      DetectedDate d(DateTime at, DateLabel l, {bool hasTime = false}) =>
          DetectedDate(date: at, label: l, sourceLine: '', hasTime: hasTime);
      expect(
        d(DateTime(2026, 11, 30), DateLabel.dueDate).offersReminder(now),
        isTrue,
      );
      expect(
        d(DateTime(2026, 11, 23), DateLabel.dueDate).offersReminder(now),
        isFalse,
      );
      expect(
        d(
          DateTime(2026, 11, 23, 15),
          DateLabel.checkup,
          hasTime: true,
        ).offersReminder(now),
        isTrue,
      );
      expect(
        d(DateTime(2027, 1, 1), DateLabel.expiry).offersReminder(now),
        isFalse,
      );
    });
  });

  group('camera guidance', () {
    const rules = GuidanceRules();
    FrameStats f({double b = 120, int n = 5, double h = 0.04}) =>
        FrameStats(brightness: b, lineCount: n, medianLineHeight: h);

    test('dark first, then no text, then too far, then ready', () {
      expect(rules.evaluate(f(b: 30)), CameraHint.tooDark);
      expect(rules.evaluate(f(n: 0)), CameraHint.noText);
      expect(rules.evaluate(f(h: 0.01)), CameraHint.tooFar);
      expect(rules.evaluate(f()), CameraHint.ready);
    });

    test('median', () {
      expect(GuidanceRules.median([]), 0);
      expect(GuidanceRules.median([3, 1, 2]), 2);
      expect(GuidanceRules.median([4, 1, 2, 3]), 2.5);
    });
  });
}
