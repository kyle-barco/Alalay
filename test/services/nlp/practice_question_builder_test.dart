import 'package:alalay/models/memory.dart';
import 'package:alalay/services/nlp/practice_question_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const builder = PracticeQuestionBuilder();
  final now = DateTime(2026, 11, 23, 10);

  Memory memory(
    MemoryCategory category, {
    String? item,
    String? place,
    String? content,
    DateTime? eventDate,
    DateTime? createdAt,
  }) => Memory(
    category: category,
    item: item,
    place: place,
    content: content,
    eventDate: eventDate,
    createdAt: createdAt ?? now,
    source: MemorySource.lai,
  );

  group('SA-04 category rules', () {
    test('personal info is always practiced, from its content', () {
      final q = builder.build(
        memory(
          MemoryCategory.personalInfo,
          item: 'kaarawan ng apo',
          content: 'Marso 3',
          createdAt: now.subtract(const Duration(days: 90)),
        ),
        now,
      )!;
      expect(q.question, 'Ano po ang kaarawan ng apo?');
      expect(q.keywords, containsAll(['marso', '3']));
    });

    test('item location asks where, only for the latest save', () {
      final m = memory(
        MemoryCategory.itemLocation,
        item: 'salamin',
        place: 'nasa ibabaw ng ref',
      );
      final q = builder.build(m, now)!;
      expect(q.question, 'Nasaan po ang salamin?');
      expect(q.keywords, ['ibabaw', 'ref']); // "nasa" alone must not pass
      expect(builder.build(m, now, latest: false), isNull);
    });

    test('item location retires after 3 days', () {
      Memory at(int days) => memory(
        MemoryCategory.itemLocation,
        item: 'susi',
        place: 'mesa',
        createdAt: now.subtract(Duration(days: days)),
      );
      expect(builder.build(at(2), now), isNotNull);
      expect(builder.build(at(3), now), isNull);
    });

    test('conversation notes are practiced for 7 days', () {
      Memory at(int days) => memory(
        MemoryCategory.conversationNote,
        item: 'doktor',
        content: 'bumalik sa Disyembre',
        createdAt: now.subtract(Duration(days: days)),
      );
      expect(builder.build(at(6), now), isNotNull);
      expect(builder.build(at(7), now), isNull);
    });

    test('upcoming dates are practiced until the date passes', () {
      Memory due(DateTime d) => memory(
        MemoryCategory.document,
        item: 'Meralco bill',
        content: 'Amount due',
        eventDate: d,
      );
      final q = builder.build(due(DateTime(2026, 11, 30)), now)!;
      expect(q.question, 'Kailan po ang Meralco bill?');
      expect(q.keywords, ['30', 'Nobyembre', 'november']);
      expect(builder.build(due(DateTime(2026, 11, 23)), now), isNotNull);
      expect(builder.build(due(DateTime(2026, 11, 22)), now), isNull);
    });

    test('home checks and medicine logs are never practiced', () {
      expect(
        builder.build(
          memory(MemoryCategory.homeCheck, item: 'pinto', content: 'naka-lock'),
          now,
        ),
        isNull,
      );
      expect(
        builder.build(
          memory(
            MemoryCategory.medicineLog,
            item: 'Losartan',
            content: 'nakainom na',
          ),
          now,
        ),
        isNull,
      );
    });
  });

  test('a memory that mentions a dose is never practiced (CC-05)', () {
    expect(
      builder.build(
        memory(
          MemoryCategory.personalInfo,
          item: 'gamot',
          content: 'Losartan 50 mg',
        ),
        now,
      ),
      isNull,
    );
  });

  test('answerOf returns what the senior saved', () {
    expect(
      builder.answerOf(
        memory(MemoryCategory.itemLocation, item: 'susi', place: 'mesa'),
      ),
      'mesa',
    );
    expect(
      builder.answerOf(
        memory(
          MemoryCategory.document,
          item: 'bill',
          eventDate: DateTime(2026, 11, 30),
        ),
      ),
      'Nobyembre 30',
    );
  });
}
