import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/practice_item.dart';
import 'package:alalay/models/practice_log.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/reminder_response.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/practice_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/database/schema.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late MemoryRepository memories;
  late ReminderRepository reminders;
  late PracticeRepository practice;
  late SettingsRepository settings;
  final t0 = DateTime(2026, 11, 23, 8, 15);

  setUp(() async {
    database = await openTestDatabase();
    const matcher = TextMatcher();
    memories = MemoryRepository(database, Synonyms(matcher), matcher);
    reminders = ReminderRepository(database);
    practice = PracticeRepository(database);
    settings = SettingsRepository(database);
  });

  tearDown(() => database.close());

  Memory location(String item, String place, DateTime at) => Memory(
    category: MemoryCategory.itemLocation,
    item: item,
    place: place,
    createdAt: at,
    source: MemorySource.chat,
  );

  group('schema', () {
    test('user_version is set and all tables exist', () async {
      final pragma = await database.db.rawQuery('PRAGMA user_version');
      expect(pragma.first.values.first, Schema.version);
      final rows = await database.db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final names = rows.map((r) => r['name']).toSet();
      expect(names, containsAll(Schema.allTables));
    });

    test('indexes from the brief exist', () async {
      final rows = await database.db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index'",
      );
      final names = rows.map((r) => r['name']).toSet();
      expect(
        names,
        containsAll([
          'idx_memories_recall',
          'idx_reminders_status_due',
          'idx_practice_due',
        ]),
      );
    });
  });

  group('MemoryRepository', () {
    test('save stores the synonym-resolved item_normalized', () async {
      final saved = await memories.save(location('Antipara', 'ibabaw ng ref', t0));
      expect(saved.id, isNotNull);
      expect(saved.itemNormalized, 'salamin');
      expect((await memories.getById(saved.id!))!.itemNormalized, 'salamin');
    });

    test('invalid memories never reach the database', () async {
      await expectLater(
        memories.save(location('salamin', '', t0)),
        throwsA(isA<ValidationException>()),
      );
      expect(await memories.listActive(), isEmpty);
    });

    test('recall: newest matching record wins, through synonyms', () async {
      await memories.save(location('salamin', 'kwarto', t0));
      await memories.save(
        location('eyeglasses', 'ibabaw ng ref', t0.add(const Duration(hours: 1))),
      );
      await memories.save(location('susi', 'bag', t0.add(const Duration(hours: 2))));

      final found = await memories.findLatestByItem('antipara ko po');
      expect(found!.place, 'ibabaw ng ref');
    });

    test('recall: fuzzy fallback and partial phrases', () async {
      await memories.save(location('susi ng kotse', 'mesa', t0));
      expect((await memories.findLatestByItem('susi'))!.place, 'mesa');
      await memories.save(location('pitaka', 'aparador', t0));
      expect((await memories.findLatestByItem('pitakka'))!.place, 'aparador');
    });

    test('recall: nothing matches -> null', () async {
      await memories.save(location('salamin', 'ref', t0));
      expect(await memories.findLatestByItem('payong'), isNull);
    });

    test('replace deactivates the old record ("Mali, nasa ... pala")', () async {
      final old = await memories.save(location('susi', 'bag', t0));
      await memories.replace(
        old.id!,
        location('susi', 'pinto', t0.add(const Duration(minutes: 5))),
      );
      final active = await memories.listActive();
      expect(active, hasLength(1));
      expect(active.single.place, 'pinto');
      expect((await memories.findLatestByItem('keys'))!.place, 'pinto');
    });

    test('findLatestByText searches notes', () async {
      await memories.save(
        Memory(
          category: MemoryCategory.conversationNote,
          content: 'Sabi ng doktor, bumalik po sa Disyembre 5',
          createdAt: t0,
          source: MemorySource.chat,
        ),
      );
      final note = await memories.findLatestByText(
        'doktor',
        categories: [MemoryCategory.conversationNote],
      );
      expect(note, isNotNull);
      expect(
        await memories.findLatestByText(
          'doktor',
          categories: [MemoryCategory.itemLocation],
        ),
        isNull,
      );
    });

    test('latestMedicineLog filters by time and name', () async {
      await memories.save(
        Memory(
          category: MemoryCategory.medicineLog,
          item: 'Losartan',
          content: 'nakainom na',
          createdAt: t0,
          source: MemorySource.paalala,
        ),
      );
      final morning = DateTime(2026, 11, 23);
      expect(await memories.latestMedicineLog(since: morning), isNotNull);
      expect(
        await memories.latestMedicineLog(medicineName: 'losartan', since: morning),
        isNotNull,
      );
      expect(
        await memories.latestMedicineLog(medicineName: 'Metformin', since: morning),
        isNull,
      );
      expect(
        await memories.latestMedicineLog(since: DateTime(2026, 11, 24)),
        isNull,
      );
    });

    test('delete cascades to practice items', () async {
      final m = await memories.save(location('salamin', 'ref', t0));
      await practice.insert(
        PracticeItem(
          linkedMemoryId: m.id!,
          question: 'Saan po ang salamin?',
          answerKeywords: const ['ref'],
          nextDue: t0,
        ),
      );
      await memories.delete(m.id!);
      expect(await practice.forMemory(m.id!), isEmpty);
    });
  });

  group('ReminderRepository', () {
    Reminder r(DateTime due, {ReminderType type = ReminderType.medicine}) =>
        Reminder(type: type, title: 'Losartan', dueAt: due);

    test('insert sets notification_id to the row id', () async {
      final saved = await reminders.insert(r(t0));
      expect(saved.notificationId, saved.id);
      expect((await reminders.getById(saved.id!))!.notificationId, saved.id);
    });

    test('nextPending and pendingDueBy', () async {
      final a = await reminders.insert(r(t0));
      await reminders.insert(r(t0.add(const Duration(hours: 4))));
      await reminders.insert(
        r(t0.add(const Duration(hours: 1)), type: ReminderType.appointment),
      );
      await reminders.update(a.confirm());

      final next = await reminders.nextPending(t0);
      expect(next!.type, ReminderType.appointment);

      final dueMeds = await reminders.pendingDueBy(
        ReminderType.medicine,
        t0.add(const Duration(hours: 5)),
      );
      expect(dueMeds, hasLength(1));
      expect(await reminders.listPending(), hasLength(2));
    });

    test('responses are logged and exported', () async {
      final saved = await reminders.insert(r(t0));
      await reminders.addResponse(
        ReminderResponse(
          reminderId: saved.id!,
          answer: ReminderAnswer.hindiPa,
          answeredAt: t0,
        ),
      );
      await reminders.addResponse(
        ReminderResponse(
          reminderId: saved.id!,
          answer: ReminderAnswer.oo,
          answeredAt: t0.add(const Duration(minutes: 10)),
        ),
      );
      final list = await reminders.responsesFor(saved.id!);
      expect(list.map((x) => x.answer), [ReminderAnswer.hindiPa, ReminderAnswer.oo]);
      expect(await reminders.allResponses(), hasLength(2));
    });

    test('a dose in the title is rejected', () async {
      await expectLater(
        reminders.insert(
          Reminder(type: ReminderType.medicine, title: 'Losartan 50mg', dueAt: t0),
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('PracticeRepository', () {
    test('dueItems: lowest box first, max 3, skips retired and future', () async {
      final m = await memories.save(location('salamin', 'ref', t0));
      Future<PracticeItem> add(int box, DateTime due, {bool retired = false}) =>
          practice.insert(
            PracticeItem(
              linkedMemoryId: m.id!,
              question: 'Q$box',
              answerKeywords: const ['ref'],
              box: box,
              nextDue: due,
              retired: retired,
            ),
          );
      await add(4, t0);
      await add(2, t0);
      await add(1, t0, retired: true);
      await add(3, t0);
      await add(5, t0.subtract(const Duration(days: 1)));
      await add(1, t0.add(const Duration(days: 1)));

      final due = await practice.dueItems(t0);
      expect(due.map((i) => i.box), [2, 3, 4]);
    });

    test('logs and retireForMemory', () async {
      final m = await memories.save(location('salamin', 'ref', t0));
      final item = await practice.insert(
        PracticeItem(
          linkedMemoryId: m.id!,
          question: 'Q',
          answerKeywords: const ['ref'],
          nextDue: t0,
        ),
      );
      await practice.addLog(
        PracticeLog(
          practiceItemId: item.id!,
          askedAt: t0,
          result: PracticeResult.correct,
        ),
      );
      expect(await practice.logsSince(DateTime(2026, 11, 23)), 1);
      expect(await practice.retireForMemory(m.id!), 1);
      expect(await practice.dueItems(t0), isEmpty);
      expect(await practice.allLogs(), hasLength(1));
    });
  });

  group('SettingsRepository', () {
    test('creates defaults once, then saves changes', () async {
      final first = await settings.load();
      expect(first.setupDone, isFalse);
      await settings.save(
        first.copyWith(
          textSize: 1.8,
          familyPhone: '09171234567',
          setupDone: true,
          consentDate: t0,
          consentVersion: 'v1',
        ),
      );
      final again = await settings.load();
      expect(again.textSize, 1.8);
      expect(again.familyPhone, '09171234567');
      expect(again.setupDone, isTrue);
      expect(again.hasConsent, isTrue);
      final count = await database.db.rawQuery('SELECT COUNT(*) AS n FROM settings');
      expect(count.first['n'], 1);
    });

    test('invalid settings are rejected', () async {
      await expectLater(
        settings.save(const AppSettings(speechRate: 9)),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  test('wipeAll empties every table ("Burahin lahat")', () async {
    await memories.save(location('salamin', 'ref', t0));
    await reminders.insert(
      Reminder(type: ReminderType.custom, title: 'Bayad', dueAt: t0),
    );
    await settings.load();
    await database.wipeAll();
    for (final table in Schema.allTables) {
      final rows = await database.db.query(table);
      expect(rows, isEmpty, reason: table);
    }
  });
}
