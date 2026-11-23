import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/models/scanned_document.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 23, 8, 15);

  group('Memory.validate', () {
    Memory m(MemoryCategory c, {String? item, String? place, String? content}) =>
        Memory(
          category: c,
          item: item,
          place: place,
          content: content,
          createdAt: now,
          source: MemorySource.chat,
        );

    test('item location needs item and place', () {
      m(MemoryCategory.itemLocation, item: 'salamin', place: 'ibabaw ng ref')
          .validate();
      expect(
        () => m(MemoryCategory.itemLocation, item: 'salamin').validate(),
        throwsA(isA<ValidationException>()),
      );
    });

    test('home check needs item and state', () {
      m(MemoryCategory.homeCheck, item: 'pinto', content: 'naka-lock')
          .validate();
      expect(
        () => m(MemoryCategory.homeCheck, item: 'pinto').validate(),
        throwsA(isA<ValidationException>()),
      );
    });

    test('medicine log never stores a dose', () {
      m(MemoryCategory.medicineLog, item: 'Losartan').validate();
      expect(
        () => m(MemoryCategory.medicineLog, item: 'Losartan 50mg').validate(),
        throwsA(isA<ValidationException>()),
      );
    });

    test('notes need some text', () {
      expect(
        () => m(MemoryCategory.conversationNote, content: '  ').validate(),
        throwsA(isA<ValidationException>()),
      );
    });

    test('round trip keeps every field', () {
      final original = Memory(
        id: 4,
        category: MemoryCategory.document,
        item: 'Meralco bill',
        itemNormalized: 'meralco bill',
        content: 'Amount due ₱1,250',
        eventDate: DateTime(2026, 11, 30),
        createdAt: now,
        source: MemorySource.basahin,
        active: false,
      );
      final copy = Memory.fromMap(original.toMap());
      expect(copy.toMap(), original.toMap());
    });
  });

  group('ParsedIntent.toMemory', () {
    test('builds an item-location memory', () {
      const intent = ParsedIntent(
        intent: IntentType.saveItemLocation,
        originalText: 'Tandaan mo, nasa ibabaw ng ref yung salamin ko',
        path: IntentPath.rules,
        item: 'salamin',
        place: 'ibabaw ng ref',
      );
      final memory = intent.toMemory(now);
      expect(memory.category, MemoryCategory.itemLocation);
      expect(memory.item, 'salamin');
      expect(memory.createdAt, now);
    });

    test('medicine log uses medicineName', () {
      const intent = ParsedIntent(
        intent: IntentType.logMedicine,
        originalText: 'Nakainom na ako ng Losartan',
        path: IntentPath.ai,
        medicineName: 'Losartan',
        content: 'nakainom na',
      );
      expect(intent.toMemory(now).item, 'Losartan');
    });

    test('non-save intents cannot become memories', () {
      const intent = ParsedIntent(
        intent: IntentType.recall,
        originalText: 'Nasaan ang susi?',
        path: IntentPath.rules,
      );
      expect(() => intent.toMemory(now), throwsA(isA<ValidationException>()));
    });

    test('confirmation levels', () {
      expect(IntentType.saveHomeCheck.needsConfirmation, isTrue);
      expect(IntentType.delete.needsConfirmation, isTrue);
      expect(IntentType.recall.needsConfirmation, isFalse);
      expect(IntentType.medicalAdvice.needsConfirmation, isFalse);
      expect(IntentType.tryParse('log_medicine'), IntentType.logMedicine);
      expect(IntentType.tryParse('hack_the_db'), isNull);
    });
  });

  group('ScannedDocument', () {
    test('orders lines top to bottom, then left to right', () {
      final doc = ScannedDocument(
        capturedAt: now,
        lines: const [
          TextLine(text: 'Due Date: Nov 30, 2026', top: 200, left: 10),
          TextLine(text: '₱1,250.00', top: 103, left: 300),
          TextLine(text: 'MERALCO', top: 10, left: 10),
          TextLine(text: 'Amount Due', top: 100, left: 10),
          TextLine(text: '   ', top: 5, left: 5),
        ],
      );
      expect(
        doc.fullText,
        'MERALCO\nAmount Due\n₱1,250.00\nDue Date: Nov 30, 2026',
      );
    });
  });

  group('AppSettings', () {
    test('defaults are valid and round trip', () {
      const s = AppSettings();
      s.validate();
      final copy = AppSettings.fromMap(s.toMap());
      expect(copy.toMap(), s.toMap());
      expect(copy.practiceTime, '09:00');
      expect(copy.language.speechLocale, 'fil-PH');
    });

    test('rejects out-of-range values and bad phone numbers', () {
      expect(
        () => const AppSettings(textSize: 5).validate(),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => const AppSettings(familyPhone: 'abc').validate(),
        throwsA(isA<ValidationException>()),
      );
      const AppSettings(familyPhone: '0917 123 4567').validate();
      const AppSettings(familyPhone: '+63-917-123-4567').validate();
    });
  });
}
