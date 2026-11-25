import 'package:alalay/models/practice_item.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23, 9);

  PracticeItem item({int box = 1}) => PracticeItem(
    id: 1,
    source: PracticeSource.memory,
    sourceId: 10,
    question: 'Saan po ninyo inilagay ang salamin?',
    answerKeywords: const ['ibabaw', 'ref'],
    box: box,
    nextDue: now,
  );

  group('Leitner boxes', () {
    test('correct answer moves up one box with the right interval', () {
      const expectedDays = {1: 2, 2: 4, 3: 7, 4: 14};
      expectedDays.forEach((from, days) {
        final next = item(box: from).afterCorrect(now);
        expect(next.box, from + 1);
        expect(next.nextDue, now.add(Duration(days: days)));
      });
    });

    test('Box 5 stays at Box 5 and waits 14 days', () {
      final next = item(box: 5).afterCorrect(now);
      expect(next.box, 5);
      expect(next.nextDue, now.add(const Duration(days: 14)));
    });

    test('wrong or forgot sends any box back to Box 1, due in 1 day', () {
      for (var box = 1; box <= 5; box++) {
        final next = item(box: box).afterWrong(now);
        expect(next.box, 1);
        expect(next.nextDue, now.add(const Duration(days: 1)));
      }
    });

    test('postpone keeps the box', () {
      final later = now.add(const Duration(hours: 2));
      final next = item(box: 3).postpone(later);
      expect(next.box, 3);
      expect(next.nextDue, later);
    });

    test('isDue respects retired and nextDue', () {
      expect(item().isDue(now), isTrue);
      expect(item().isDue(now.subtract(const Duration(minutes: 1))), isFalse);
      expect(item().retire().isDue(now), isFalse);
    });
  });

  group('validation', () {
    test('rejects empty question, empty keywords and bad box', () {
      expect(
        () => PracticeItem(
          source: PracticeSource.memory,
          sourceId: 1,
          question: ' ',
          answerKeywords: const ['a'],
          nextDue: now,
        ).validate(),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => PracticeItem(
          source: PracticeSource.medicine,
          sourceId: 1,
          question: 'Q?',
          answerKeywords: const [''],
          nextDue: now,
        ).validate(),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => item(box: 6).validate(),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => item(box: 0).validate(),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  test('toMap / fromMap round trip', () {
    final original = item(box: 3).retire();
    final copy = PracticeItem.fromMap(original.toMap());
    expect(copy.id, original.id);
    expect(copy.source, PracticeSource.memory);
    expect(copy.sourceId, 10);
    expect(copy.answerKeywords, ['ibabaw', 'ref']);
    expect(copy.box, 3);
    expect(copy.nextDue, original.nextDue);
    expect(copy.retired, isTrue);
  });
}
