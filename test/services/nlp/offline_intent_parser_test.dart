import 'package:alalay/models/memory.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/services/nlp/offline_intent_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = OfflineIntentParser();
  final now = DateTime(2026, 11, 23, 10); // Monday

  ParsedIntent parse(String text) => parser.parse(text, now: now);

  group('saves (Level 2a)', () {
    test('item location, place first, from the concept example', () {
      final i = parse('Tandaan mo, nasa ibabaw ng ref yung salamin ko.');
      expect(i.intent, IntentType.saveItemLocation);
      expect(i.item, 'salamin');
      expect(i.place, 'ibabaw ng ref');
      expect(i.path, IntentPath.rules);
      expect(i.toMemory(now).category, MemoryCategory.itemLocation);
    });

    test('item location, item first and "inilagay ko"', () {
      final a = parse('Yung susi ko nasa loob ng bag');
      expect(
        (a.intent, a.item, a.place),
        (IntentType.saveItemLocation, 'susi', 'loob ng bag'),
      );
      final b = parse('Inilagay ko ang pitaka sa drawer');
      expect((b.item, b.place), ('pitaka', 'drawer'));
      final c = parse('Nasa ibabaw ng ref ang gamot');
      expect(
        (c.intent, c.item, c.place),
        (IntentType.saveItemLocation, 'gamot', 'ibabaw ng ref'),
      );
    });

    test('home checks: naka-lock and napatay', () {
      final a = parse('Naka-lock na ang pinto');
      expect(
        (a.intent, a.item, a.content),
        (IntentType.saveHomeCheck, 'pinto', 'naka-lock'),
      );
      final b = parse('Napatay ko na ang kalan');
      expect((b.item, b.content), ('kalan', 'napatay'));
      final c = parse('Ang gripo ay nakasara na');
      expect((c.item, c.content), ('gripo', 'nakasara'));
    });

    test('medicine log, with and without a name', () {
      final a = parse('Nakainom na ako ng Losartan');
      expect(a.intent, IntentType.logMedicine);
      expect(a.medicineName, 'losartan');
      final b = parse('Nakainom na po ako');
      expect(b.intent, IntentType.logMedicine);
      expect(b.item, 'gamot');
      expect(b.toMemory(now).category, MemoryCategory.medicineLog);
    });

    test('conversation note and personal info', () {
      final a = parse('Tandaan mo, sabi ng doktor bumalik ako sa Disyembre');
      expect(a.intent, IntentType.saveConversationNote);
      expect(a.content, 'sabi ng doktor bumalik ako sa disyembre');
      final b = parse('Tandaan mo, ang kaarawan ng apo ko ay Marso 3');
      expect(b.intent, IntentType.savePersonalInfo);
      expect(b.item, 'kaarawan ng apo');
      expect(b.content, 'marso 3');
    });
  });

  group('recall (Level 1)', () {
    test('"Nasaan ...?" and synonyms in English', () {
      final a = parse('Nasaan ang salamin ko?');
      expect(
        (a.intent, a.category, a.item),
        (IntentType.recall, MemoryCategory.itemLocation, 'salamin'),
      );
      expect(parse('Saan ko inilagay ang susi?').item, 'susi');
      expect(parse('Where are my keys?').item, 'keys');
    });

    test('"Nakainom na ba ako?" is a question, not a log', () {
      final a = parse('Nakainom na ba ako ng gamot ko ngayong umaga?');
      expect(a.intent, IntentType.recall);
      expect(a.category, MemoryCategory.medicineLog);
      expect(a.medicineName, isNull);
      expect(
        parse('Nakainom na ba ako ng Metformin?').medicineName,
        'metformin',
      );
    });

    test('home check questions', () {
      final a = parse('Naka-lock ba ang pinto?');
      expect(
        (a.intent, a.category, a.item),
        (IntentType.recall, MemoryCategory.homeCheck, 'pinto'),
      );
      expect(parse('Napatay ko ba ang kalan?').item, 'kalan');
    });

    test('other questions search the notes', () {
      final a = parse('Ano ang sabi ng doktor?');
      expect((a.intent, a.item), (IntentType.recall, 'sabi ng doktor'));
      expect(parse('Kailan ang check-up ko?').item, 'check-up');
    });
  });

  group('changes (Level 2b)', () {
    test('reminders with a day and a time', () {
      final a = parse('Paalalahanan mo ako bukas ng alas tres');
      expect(a.intent, IntentType.setReminder);
      expect(a.dateTime, DateTime(2026, 11, 24, 15));
      expect(a.content, isNull);

      final paalalaOnlyWhen = parse('Paalala bukas ng 9 AM');
      expect(paalalaOnlyWhen.intent, IntentType.setReminder);
      expect(paalalaOnlyWhen.dateTime, DateTime(2026, 11, 24, 9));
      expect(paalalaOnlyWhen.content, isNull);

      final b = parse('Paalalahanan mo ako uminom ng gamot alas otso ng gabi');
      expect(b.dateTime, DateTime(2026, 11, 23, 20));
      expect(b.content, 'uminom ng gamot');
      expect(
        OfflineIntentParser.reminderTypeFor(b.content!),
        ReminderType.medicine,
      );

      final c = parse('Remind me to call Ana at 3pm');
      expect(c.dateTime, DateTime(2026, 11, 23, 15));
      expect(c.content, 'call ana');
    });

    test('a reminder with no time keeps dateTime null', () {
      expect(
        parse('Paalalahanan mo ako magbayad ng kuryente').dateTime,
        isNull,
      );
      expect(
        OfflineIntentParser.reminderTypeFor('magbayad ng kuryente'),
        ReminderType.bill,
      );

      final taskOnly = parse('Tandaan mo bumili ng gamot');
      expect(taskOnly.intent, IntentType.setReminder);
      expect(taskOnly.content, 'bumili ng gamot');
      expect(taskOnly.dateTime, isNull);

      final taskAndWhen = parse('Tandaan mo bumili ng gamot bukas ng 9 AM');
      expect(taskAndWhen.intent, IntentType.setReminder);
      expect(taskAndWhen.content, 'bumili ng gamot');
      expect(taskAndWhen.dateTime, DateTime(2026, 11, 24, 9));
    });

    test('"Mali, nasa mesa pala" corrects the place; "Mali" alone undoes', () {
      final a = parse('Mali, nasa mesa pala');
      expect((a.intent, a.place), (IntentType.edit, 'mesa'));
      final b = parse('Mali');
      expect((b.intent, b.place, b.content), (IntentType.edit, null, null));
    });

    test('delete by voice', () {
      final a = parse('Burahin mo yung tungkol sa susi');
      expect((a.intent, a.item), (IntentType.delete, 'susi'));
    });
  });

  test('open any screen by voice', () {
    expect(parse('Lai, buksan ang Paalala').screen, AppScreen.paalala);
    expect(parse('Buksan mo ang Sanayin').screen, AppScreen.sanayin);
    expect(parse('Open the library').screen, AppScreen.library);
    expect(parse('Pumunta sa Pamilya').intent, IntentType.openScreen);
    // "bukas" means tomorrow, not "open".
    expect(
      parse('Bukas, paalalahanan mo ako alas nuwebe').intent,
      IntentType.setReminder,
    );
  });

  test('anything else is unknown offline', () {
    expect(
      parse('Anong panahon bukas sa Dasmariñas').intent,
      IntentType.recall,
    );
    expect(parse('Kumusta ka').intent, IntentType.unknown);
    expect(parse('').intent, IntentType.unknown);
  });

  group('natural Filipino/English/Taglish reminders', () {
    test('detects natural personal-intention reminders with schedule', () {
      final fil = parse('Iinom ako ng gamot mamayang alas tres');
      expect(fil.intent, IntentType.setReminder);
      expect(fil.dateTime?.hour, 15);

      final pakitandaan = parse(
        'Pakitandaan, iinom ako ng gamot mamayang 2:15 PM',
      );
      expect(pakitandaan.intent, IntentType.setReminder);
      expect(pakitandaan.dateTime?.hour, 14);
      expect(pakitandaan.dateTime?.minute, 15);
      expect(pakitandaan.content, isNotEmpty);

      final taglish = parse('Tawagan ko si Ana mamayang 5 PM');
      expect(taglish.intent, IntentType.setReminder);
      expect(taglish.dateTime?.hour, 17);

      final eng = parse('I need to take my medicine at 8 PM tonight');
      expect(eng.intent, IntentType.setReminder);
      expect(eng.dateTime?.hour, 20);
    });

    test(
      'does not treat casual future mention without intention as reminder',
      () {
        final casual = parse('Uulan daw bukas');
        expect(casual.intent, isNot(IntentType.setReminder));
      },
    );
  });
}
