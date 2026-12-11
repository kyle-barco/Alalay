import 'package:flutter_test/flutter_test.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:alalay/services/ai/ai_json_validator.dart';

void main() {
  final now = DateTime(2026, 11, 23, 10, 0);

  group('AiJsonValidator.intent', () {
    test('parses save_item_location correctly', () {
      const json = '''
      {
        "intent": "save_item_location",
        "category": "item_location",
        "item": "salamin",
        "place": "mesa",
        "originalText": "nasa mesa ang salamin"
      }
      ''';
      final res = AiJsonValidator.intent(json, now: now);
      expect(res.intent, IntentType.saveItemLocation);
      expect(res.item, 'salamin');
      expect(res.place, 'mesa');
      expect(res.category, MemoryCategory.itemLocation);
    });

    test('strips markdown json fences', () {
      const json = '''
      ```json
      {
        "intent": "recall",
        "item": "susi",
        "originalText": "nasaan ang susi"
      }
      ```
      ''';
      final res = AiJsonValidator.intent(json, now: now);
      expect(res.intent, IntentType.recall);
      expect(res.item, 'susi');
    });

    test('parses set_reminder with future date', () {
      const json = '''
      {
        "intent": "set_reminder",
        "item": "Uminom ng tubig",
        "datetime": "2026-11-24T15:00:00+08:00",
        "originalText": "paalalahanan mo ako bukas ng alas tres"
      }
      ''';
      final res = AiJsonValidator.intent(json, now: now);
      expect(res.intent, IntentType.setReminder);
      expect(res.item, 'Uminom ng tubig');
      expect(res.dateTime, isNotNull);
    });

    test('rejects set_reminder with past date', () {
      const json = '''
      {
        "intent": "set_reminder",
        "item": "Uminom ng tubig",
        "datetime": "2026-11-20T15:00:00+08:00",
        "originalText": "paalalahanan mo ako nung nakaraang biyernes"
      }
      ''';
      expect(
        () => AiJsonValidator.intent(json, now: now),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects dose pattern in item or place (CC-05)', () {
      const json = '''
      {
        "intent": "save_item_location",
        "item": "500mg paracetamol",
        "place": "mesa",
        "originalText": "500mg paracetamol sa mesa"
      }
      ''';
      expect(
        () => AiJsonValidator.intent(json, now: now),
        throwsA(isA<ValidationException>()),
      );
    });

    test('parses urgent and medical_advice intents', () {
      const urgentJson = '{"intent": "urgent", "originalText": "nahihilo ako"}';
      expect(
        AiJsonValidator.intent(urgentJson, now: now).intent,
        IntentType.urgent,
      );

      const medJson =
          '{"intent": "medical_advice", "originalText": "pwede ba uminom nito?"}';
      expect(
        AiJsonValidator.intent(medJson, now: now).intent,
        IntentType.medicalAdvice,
      );
    });
  });

  group('AiJsonValidator.document', () {
    test('parses document answer when found is true', () {
      const json = '''
      {
        "found": true,
        "answer": "P500.00",
        "quotedLine": "TOTAL DUE: P500.00",
        "dates": ["2026-12-01"]
      }
      ''';
      final res = AiJsonValidator.document(json);
      expect(res.found, isTrue);
      expect(res.answer, 'P500.00');
      expect(res.quotedLine, 'TOTAL DUE: P500.00');
      expect(res.dates, ['2026-12-01']);
    });

    test('rejects found=true without quotedLine', () {
      const json = '{"found": true, "answer": "P500.00"}';
      expect(
        () => AiJsonValidator.document(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('parses found=false gracefully', () {
      const json = '{"found": false, "dates": []}';
      final res = AiJsonValidator.document(json);
      expect(res.found, isFalse);
      expect(res.quotedLine, isNull);
    });
  });

  group('AiJsonValidator.intent set_reminder', () {
    test('converts UTC Z datetime to local and populates content', () {
      final now = DateTime(2026, 12, 10, 8, 0);
      final futureUtc = now
          .add(const Duration(hours: 6))
          .toUtc()
          .toIso8601String();
      final json =
          '{"intent": "set_reminder", "item": "Iinom ng gamot", '
          '"datetime": "$futureUtc"}';
      final res = AiJsonValidator.intent(json, now: now);
      expect(res.intent, IntentType.setReminder);
      expect(res.content, 'Iinom ng gamot');
      expect(res.dateTime?.isUtc, isFalse);
      expect(res.dateTime, now.add(const Duration(hours: 6)));
    });

    test('allows partial set_reminder with schedule only (missing task)', () {
      const json = '''
      {
        "intent": "set_reminder",
        "item": null,
        "datetime": "2026-11-24T09:00:00+08:00",
        "originalText": "Paalala bukas ng 9 AM"
      }
      ''';
      final res = AiJsonValidator.intent(json, now: now);
      expect(res.intent, IntentType.setReminder);
      expect(res.content, isNull);
      expect(res.item, isNull);
      expect(res.dateTime, isNotNull);
    });

    test('allows partial set_reminder with task only (missing schedule)', () {
      const json = '''
      {
        "intent": "set_reminder",
        "item": "bumili ng gamot",
        "datetime": null,
        "originalText": "Tandaan mo bumili ng gamot"
      }
      ''';
      final res = AiJsonValidator.intent(json, now: now);
      expect(res.intent, IntentType.setReminder);
      expect(res.content, 'bumili ng gamot');
      expect(res.dateTime, isNull);
    });

    test('rejects set_reminder when both item and datetime are missing', () {
      const json = '{"intent": "set_reminder", "originalText": "paalala"}';
      expect(
        () => AiJsonValidator.intent(json, now: now),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
