import 'package:alalay/models/detected_date.dart';
import 'package:alalay/models/practice_log.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/reminder_response.dart';
import 'package:alalay/models/scanned_document.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23, 10);

  group('DetectedDate', () {
    DetectedDate d(DateTime date, DateLabel label, {bool hasTime = false}) =>
        DetectedDate(
          date: date,
          label: label,
          sourceLine: 'line',
          hasTime: hasTime,
        );

    test('maps labels to reminder types', () {
      expect(d(now, DateLabel.dueDate).reminderType, ReminderType.bill);
      expect(d(now, DateLabel.checkup).reminderType, ReminderType.appointment);
      expect(d(now, DateLabel.expiry).reminderType, ReminderType.custom);
      expect(d(now, DateLabel.generic).reminderType, ReminderType.custom);
    });

    test('offers a reminder only for future dates', () {
      expect(
        d(DateTime(2026, 11, 24), DateLabel.dueDate).offersReminder(now),
        isTrue,
      );
      expect(
        d(DateTime(2026, 11, 23), DateLabel.dueDate).offersReminder(now),
        isFalse,
      );
      expect(
        d(DateTime(2026, 11, 22), DateLabel.dueDate).offersReminder(now),
        isFalse,
      );
    });

    test('today counts when a later time of day was written', () {
      final later = DateTime(2026, 11, 23, 15);
      expect(
        d(later, DateLabel.checkup, hasTime: true).offersReminder(now),
        isTrue,
      );
      final earlier = DateTime(2026, 11, 23, 8);
      expect(
        d(earlier, DateLabel.checkup, hasTime: true).offersReminder(now),
        isFalse,
      );
    });

    test('future expiry dates offer a reminder', () {
      expect(
        d(DateTime(2027, 1, 1), DateLabel.expiry).offersReminder(now),
        isTrue,
      );
    });
  });

  group('PracticeLog', () {
    PracticeLog log(int box) => PracticeLog(
      practiceItemId: 1,
      askedAt: now,
      box: box,
      result: PracticeResult.forgot,
    );

    test('box must be 1 to 5', () {
      expect(log(1).validate, returnsNormally);
      expect(log(5).validate, returnsNormally);
      expect(log(0).validate, throwsA(isA<ValidationException>()));
      expect(log(6).validate, throwsA(isA<ValidationException>()));
    });

    test('round-trips and rejects an unknown result', () {
      final map = log(3).toMap();
      final copy = PracticeLog.fromMap(map);
      expect(copy.box, 3);
      expect(copy.result, PracticeResult.forgot);
      expect(copy.askedAt, now);
      expect(
        () => PracticeLog.fromMap({...map, 'result': 'maybe'}),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('ReminderAnswer.fromSpoken (never guesses)', () {
    test('reads yes, not yet and later', () {
      expect(ReminderAnswer.fromSpoken('Opo'), ReminderAnswer.oo);
      expect(ReminderAnswer.fromSpoken('nakainom na po'), ReminderAnswer.oo);
      expect(ReminderAnswer.fromSpoken('hindi pa po'), ReminderAnswer.hindiPa);
      expect(ReminderAnswer.fromSpoken('mamaya na'), ReminderAnswer.mamayaNa);
    });

    test('"hindi pa, oo mamaya" is a snooze, not a yes', () {
      expect(
        ReminderAnswer.fromSpoken('hindi pa, oo mamaya'),
        ReminderAnswer.mamayaNa,
      );
    });

    test('anything else is null', () {
      expect(ReminderAnswer.fromSpoken('ano po'), isNull);
      expect(ReminderAnswer.fromSpoken(''), isNull);
    });

    test('response round-trips and rejects an unknown answer', () {
      final r = ReminderResponse(
        reminderId: 2,
        answer: ReminderAnswer.hindiPa,
        answeredAt: now,
      );
      final copy = ReminderResponse.fromMap(r.toMap());
      expect(copy.answer, ReminderAnswer.hindiPa);
      expect(copy.answeredAt, now);
      expect(
        () => ReminderResponse.fromMap({...r.toMap(), 'answer': 'x'}),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('ScannedDocument reading order', () {
    TextLine line(String t, double top, double left, [double h = 0]) =>
        TextLine(text: t, top: top, left: left, height: h);

    test('orders rows top to bottom and left to right', () {
      final doc = ScannedDocument(
        capturedAt: now,
        lines: [line('C', 100, 0), line('B', 3, 50), line('A', 0, 0)],
      );
      expect(doc.lines.map((l) => l.text), ['A', 'B', 'C']);
      expect(doc.fullText, 'A\nB\nC');
    });

    test('drops blank lines and reports empty', () {
      final doc = ScannedDocument(capturedAt: now, lines: [line('  ', 0, 0)]);
      expect(doc.isEmpty, isTrue);
    });

    test('uses half the line height as the row tolerance', () {
      final doc = ScannedDocument(
        capturedAt: now,
        lines: [line('right', 15, 100, 40), line('left', 0, 0, 40)],
      );
      expect(doc.lines.map((l) => l.text), ['left', 'right']);
      expect(doc.fullText, 'left\nright');
    });
  });

  group('dosePattern (doses are never stored)', () {
    test('matches doses in English and Filipino', () {
      for (final s in ['Biogesic 500 mg', '2 tableta', '5ml', '1.5 tsp']) {
        expect(dosePattern.hasMatch(s), isTrue, reason: s);
      }
    });

    test('matches doses written as words, as Tagalog speech-to-text does', () {
      for (final s in [
        'dalawang tableta ng Losartan',
        'isang kapsula',
        'apat na patak',
        'kalahating tableta',
        'two tablets',
        'Uminom po kayo ng Isang Tableta.',
      ]) {
        expect(dosePattern.hasMatch(s), isTrue, reason: s);
      }
    });

    test('ignores plain names and times', () {
      for (final s in [
        'Gamot sa presyon',
        'alas 8 ng umaga',
        'Losartan',
        'dalawang PIN',
        'isang beses',
        'mesa tableta',
      ]) {
        expect(dosePattern.hasMatch(s), isFalse, reason: s);
      }
    });
  });
}
