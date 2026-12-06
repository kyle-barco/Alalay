import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/family_link.dart';
import 'package:alalay/models/family_message.dart';
import 'package:alalay/models/medicine.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/practice_item.dart';
import 'package:alalay/models/practice_log.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/reminder_response.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:alalay/repositories/family_repository.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/practice_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/clock.dart';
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
  late MedicineRepository medicines;
  late FamilyRepository family;
  final t0 = DateTime(2026, 11, 23, 8, 15);
  final clock = FixedClock(DateTime(2026, 11, 23, 8));

  setUp(() async {
    database = await openTestDatabase();
    const matcher = TextMatcher();
    memories = MemoryRepository(database, Synonyms(matcher), matcher);
    reminders = ReminderRepository(database, clock);
    medicines = MedicineRepository(database, clock);
    family = FamilyRepository(database);
    practice = PracticeRepository(database);
    settings = SettingsRepository(database);
  });

  tearDown(() => database.close());

  Memory location(String item, String place, DateTime at) => Memory(
    category: MemoryCategory.itemLocation,
    item: item,
    place: place,
    createdAt: at,
    source: MemorySource.lai,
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
      final saved = await memories.save(
        location('Antipara', 'ibabaw ng ref', t0),
      );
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
        location(
          'eyeglasses',
          'ibabaw ng ref',
          t0.add(const Duration(hours: 1)),
        ),
      );
      await memories.save(
        location('susi', 'bag', t0.add(const Duration(hours: 2))),
      );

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

    test(
      'replace deactivates the old record ("Mali, nasa ... pala")',
      () async {
        final old = await memories.save(location('susi', 'bag', t0));
        await memories.replace(
          old.id!,
          location('susi', 'pinto', t0.add(const Duration(minutes: 5))),
        );
        final active = await memories.listActive();
        expect(active, hasLength(1));
        expect(active.single.place, 'pinto');
        expect((await memories.findLatestByItem('keys'))!.place, 'pinto');
      },
    );

    test('findLatestByText searches notes', () async {
      await memories.save(
        Memory(
          category: MemoryCategory.conversationNote,
          content: 'Sabi ng doktor, bumalik po sa Disyembre 5',
          createdAt: t0,
          source: MemorySource.lai,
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
        await memories.latestMedicineLog(
          medicineName: 'losartan',
          since: morning,
        ),
        isNotNull,
      );
      expect(
        await memories.latestMedicineLog(
          medicineName: 'Metformin',
          since: morning,
        ),
        isNull,
      );
      expect(
        await memories.latestMedicineLog(since: DateTime(2026, 11, 24)),
        isNull,
      );
    });

    test("delete retires the memory's practice items", () async {
      final m = await memories.save(location('salamin', 'ref', t0));
      await practice.insert(
        PracticeItem(
          source: PracticeSource.memory,
          sourceId: m.id!,
          question: 'Saan po ang salamin?',
          answerKeywords: const ['ref'],
          nextDue: t0,
        ),
      );
      await memories.delete(m.id!);
      expect(await memories.getById(m.id!), isNull);
      expect(
        (await practice.forSource(PracticeSource.memory, m.id!)).single.retired,
        isTrue,
      );
      expect(await practice.dueItems(t0), isEmpty);
    });

    test('update retires practice built from the old text', () async {
      final m = await memories.save(location('salamin', 'ref', t0));
      await practice.insert(
        PracticeItem(
          source: PracticeSource.memory,
          sourceId: m.id!,
          question: 'Saan po ang salamin?',
          answerKeywords: const ['ref'],
          nextDue: t0,
        ),
      );
      await memories.update(m.copyWith(place: 'mesa'));
      expect((await memories.getById(m.id!))!.place, 'mesa');
      expect(await practice.dueItems(t0), isEmpty);
    });

    test('groupedByCategory groups active memories newest first', () async {
      await memories.save(location('salamin', 'ref', t0));
      await memories.save(
        location('susi', 'bag', t0.add(const Duration(hours: 1))),
      );
      await memories.save(
        Memory(
          category: MemoryCategory.homeCheck,
          item: 'pinto',
          content: 'naka-lock',
          createdAt: t0,
          source: MemorySource.lai,
        ),
      );
      final groups = await memories.groupedByCategory();
      expect(groups[MemoryCategory.itemLocation]!.map((m) => m.item), [
        'susi',
        'salamin',
      ]);
      expect(groups[MemoryCategory.homeCheck], hasLength(1));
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

    test('responses are logged in answer order', () async {
      final saved = await reminders.insert(r(t0));
      final snoozed = saved.snooze(t0);
      await reminders.recordAnswer(
        updated: snoozed,
        response: ReminderResponse(
          reminderId: saved.id!,
          answer: ReminderAnswer.hindiPa,
          answeredAt: t0,
        ),
      );
      await reminders.recordAnswer(
        updated: snoozed.confirm(),
        response: ReminderResponse(
          reminderId: saved.id!,
          answer: ReminderAnswer.oo,
          answeredAt: t0.add(const Duration(minutes: 10)),
        ),
      );
      final list = await reminders.responsesFor(saved.id!);
      expect(list.map((x) => x.answer), [
        ReminderAnswer.hindiPa,
        ReminderAnswer.oo,
      ]);
    });

    Memory medicineLog() => Memory(
      category: MemoryCategory.medicineLog,
      item: 'Losartan',
      content: 'nakainom na',
      createdAt: t0,
      source: MemorySource.paalala,
    );

    test('recordAnswer: Oo writes status, response and medicine log', () async {
      final saved = await reminders.insert(r(t0));
      await reminders.recordAnswer(
        updated: saved.confirm(),
        response: ReminderResponse(
          reminderId: saved.id!,
          answer: ReminderAnswer.oo,
          answeredAt: t0,
        ),
        medicineLog: medicineLog(),
      );
      expect(
        (await reminders.getById(saved.id!))!.status,
        ReminderStatus.confirmed,
      );
      expect((await reminders.responsesFor(saved.id!)).map((x) => x.answer), [
        ReminderAnswer.oo,
      ]);
      final log = await memories.latestMedicineLog(
        medicineName: 'Losartan',
        since: DateTime(2026, 11, 23),
      );
      expect(log!.source, MemorySource.paalala);
    });

    test('recordAnswer: a failing log leaves no partial rows', () async {
      final saved = await reminders.insert(r(t0));
      await expectLater(
        reminders.recordAnswer(
          updated: saved.confirm(),
          response: ReminderResponse(
            reminderId: saved.id!,
            answer: ReminderAnswer.oo,
            answeredAt: t0,
          ),
          // A dose in the log is invalid, so the whole answer rolls back.
          medicineLog: medicineLog().copyWith(item: 'Losartan 50 mg'),
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        (await reminders.getById(saved.id!))!.status,
        ReminderStatus.pending,
      );
      expect(await reminders.responsesFor(saved.id!), isEmpty);
    });

    test(
      'latestDailyMedicineReminders: one tail per medicine and time',
      () async {
        final m = await medicines.add(
          Medicine.forDays(
            name: 'Gamot sa umaga',
            times: const [DailyTime(8, 0), DailyTime(20, 0)],
            start: t0,
            days: 5,
          ),
        );
        final first = await reminders.pendingForMedicine(m.id!);
        expect(first, hasLength(2));
        // Add the next day for the 08:00 time only.
        await reminders.insert(
          first
              .firstWhere((x) => x.repeatRule == 'daily@08:00')
              .nextOccurrence()!,
        );
        final tails = await reminders.latestDailyMedicineReminders();
        expect(tails, hasLength(2));
        expect(
          tails.firstWhere((x) => x.repeatRule == 'daily@08:00').dueAt,
          // The clock is 08:00 sharp, so the first 08:00 dose is tomorrow.
          DateTime(2026, 11, 25, 8),
        );
      },
    );

    test('a past time is never inserted', () async {
      await expectLater(
        reminders.insert(
          Reminder(
            type: ReminderType.appointment,
            title: 'Check-up',
            dueAt: clock.now().subtract(const Duration(minutes: 1)),
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(await reminders.listPending(), isEmpty);
    });

    test('a dose in the title is rejected', () async {
      await expectLater(
        reminders.insert(
          Reminder(
            type: ReminderType.medicine,
            title: 'Losartan 50mg',
            dueAt: t0,
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('PracticeRepository', () {
    test(
      'dueItems: lowest box first, max 3, skips retired and future',
      () async {
        final m = await memories.save(location('salamin', 'ref', t0));
        Future<PracticeItem> add(
          int box,
          DateTime due, {
          bool retired = false,
        }) => practice.insert(
          PracticeItem(
            source: PracticeSource.memory,
            sourceId: m.id!,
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
      },
    );

    test('logs and retireForSource', () async {
      final m = await memories.save(location('salamin', 'ref', t0));
      final item = await practice.insert(
        PracticeItem(
          source: PracticeSource.memory,
          sourceId: m.id!,
          question: 'Q',
          answerKeywords: const ['ref'],
          nextDue: t0,
        ),
      );
      await practice.addLog(
        PracticeLog(
          practiceItemId: item.id!,
          askedAt: t0,
          box: 1,
          result: PracticeResult.correct,
        ),
      );
      expect(await practice.logsSince(DateTime(2026, 11, 23)), 1);
      expect(await practice.retireForSource(PracticeSource.memory, m.id!), 1);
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
          autoSave: false,
          namesToMask: const ['Rosa', 'Ate Liza'],
          setupDone: true,
          consentDate: t0,
          consentVersion: 'v1',
        ),
      );
      final again = await settings.load();
      expect(again.textSize, 1.8);
      expect(again.autoSave, isFalse);
      expect(again.namesToMask, ['Rosa', 'Ate Liza']);
      expect(again.setupDone, isTrue);
      expect(again.hasConsent, isTrue);
      final count = await database.db.rawQuery(
        'SELECT COUNT(*) AS n FROM settings',
      );
      expect(count.first['n'], 1);
    });

    test('invalid settings are rejected', () async {
      await expectLater(
        settings.save(const AppSettings(speechRate: 9)),
        throwsA(isA<ValidationException>()),
      );
      // Only a shared phone can be locked.
      await expectLater(
        settings.save(const AppSettings(lockMethod: LockMethod.pin)),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('MedicineRepository', () {
    Medicine schedule({int? days = 3, List<DailyTime>? times}) =>
        Medicine.forDays(
          name: 'Gamot sa umaga',
          times: times ?? const [DailyTime(9, 0)],
          start: clock.now(),
          days: days,
        );

    test('a schedule and its first reminders are written together', () async {
      final saved = await medicines.add(
        schedule(times: const [DailyTime(9, 0), DailyTime(21, 0)]),
      );
      expect(saved.id, isNotNull);
      final pending = await reminders.pendingForMedicine(saved.id!);
      expect(pending.map((r) => r.dueAt), [
        DateTime(2026, 11, 23, 9),
        DateTime(2026, 11, 23, 21),
      ]);
      expect(pending.every((r) => r.repeatRule != null), isTrue);
      // No dose column exists anywhere in the table.
      final cols = await database.db.rawQuery('PRAGMA table_info(medicines)');
      expect(cols.map((c) => c['name']), isNot(contains(contains('dose'))));
    });

    test('family-added schedules wait for the senior\'s "Oo"', () async {
      final added = await medicines.add(
        Medicine.forDays(
          name: 'Gamot sa presyon',
          times: const [DailyTime(20, 0)],
          start: clock.now(),
          addedBy: MedicineAddedBy.family,
        ),
      );
      expect(added.accepted, isFalse);
      expect(await reminders.pendingForMedicine(added.id!), isEmpty);
      expect(await medicines.activeOn(clock.now()), isEmpty);

      await medicines.accept(added.id!);
      expect(await reminders.pendingForMedicine(added.id!), hasLength(1));
      expect(await medicines.activeOn(clock.now()), hasLength(1));
    });

    test('activeOn ends the schedule after its duration', () async {
      await medicines.add(schedule(days: 3));
      expect(await medicines.activeOn(DateTime(2026, 11, 25)), hasLength(1));
      expect(await medicines.activeOn(DateTime(2026, 11, 26)), isEmpty);
    });

    test('remove stops it: pending reminders go, history stays', () async {
      final m = await medicines.add(schedule());
      final first = (await reminders.pendingForMedicine(m.id!)).single;
      await reminders.update(first.confirm());
      await medicines.add(schedule()); // unrelated schedule
      await medicines.remove(m.id!);
      expect(await reminders.pendingForMedicine(m.id!), isEmpty);
      expect(
        (await reminders.getById(first.id!))!.status,
        ReminderStatus.confirmed,
      );
      expect(await medicines.listActive(), hasLength(1));
    });
  });

  group('FamilyRepository', () {
    test('an empty link until something is saved', () async {
      final link = await family.load();
      expect(link.isPaired, isFalse);
      expect(link.hasPhone, isFalse);
    });

    test('saves the number and the senior\'s choices', () async {
      await family.save(
        const FamilyLink(
          memberName: 'Ate Liza',
          familyPhone: '0917 123 4567',
          sharedItems: {FamilyShareItem.medicine, FamilyShareItem.homeChecks},
          urgentAlertEnabled: true,
        ),
      );
      final link = await family.load();
      expect(link.familyPhone, '0917 123 4567');
      expect(link.sharedItems, {
        FamilyShareItem.medicine,
        FamilyShareItem.homeChecks,
      });
      expect(link.urgentAlertEnabled, isTrue);
    });

    test('urgent alerts need a number; bad numbers are rejected', () async {
      await expectLater(
        family.save(const FamilyLink(urgentAlertEnabled: true)),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        family.save(const FamilyLink(familyPhone: 'abc')),
        throwsA(isA<ValidationException>()),
      );
    });

    test('messages older than 30 days are deleted', () async {
      await family.addMessage(
        FamilyMessage(
          type: FamilyMessageType.dailySummary,
          sentAt: t0.subtract(const Duration(days: 31)),
        ),
      );
      await family.addMessage(
        FamilyMessage(
          type: FamilyMessageType.familyReply,
          sentAt: t0,
          body: 'Salamat po, Nay',
        ),
      );
      expect(await family.deleteExpired(t0), 1);
      expect((await family.messages()).single.body, 'Salamat po, Nay');
    });
  });

  group('PracticeRepository sync and recordAnswer', () {
    test('sync adds one item per practicable memory, once', () async {
      await memories.save(location('salamin', 'ref', t0));
      await memories.save(
        Memory(
          category: MemoryCategory.homeCheck,
          item: 'pinto',
          content: 'naka-lock',
          createdAt: t0,
          source: MemorySource.lai,
        ),
      );
      await practice.sync(await memories.listActive(), t0);
      await practice.sync(await memories.listActive(), t0);
      final due = await practice.dueItems(t0);
      expect(due.single.question, 'Nasaan po ang salamin?');
    });

    test('a newer save retires the older location (SA-04)', () async {
      await memories.save(location('salamin', 'ref', t0));
      await practice.sync(await memories.listActive(), t0);
      await memories.save(
        location('salamin', 'mesa', t0.add(const Duration(hours: 1))),
      );
      await practice.sync(
        await memories.listActive(),
        t0.add(const Duration(hours: 1)),
      );
      final due = await practice.dueItems(t0.add(const Duration(hours: 1)));
      expect(due.single.answerKeywords, ['mesa']);
    });

    test('an item retires once its location is 3 days old (SA-04)', () async {
      await memories.save(location('salamin', 'ref', t0));
      await practice.sync(await memories.listActive(), t0);
      final later = t0.add(const Duration(days: 3));
      await practice.sync(await memories.listActive(), later);
      expect(await practice.dueItems(later), isEmpty);
    });

    test('recordAnswer writes item and log together, or neither', () async {
      final m = await memories.save(location('salamin', 'ref', t0));
      final item = await practice.insert(
        PracticeItem(
          source: PracticeSource.memory,
          sourceId: m.id!,
          question: 'Nasaan po ang salamin?',
          answerKeywords: const ['ref'],
          nextDue: t0,
        ),
      );
      await expectLater(
        practice.recordAnswer(
          updated: item.afterCorrect(t0),
          log: PracticeLog(
            practiceItemId: item.id!,
            askedAt: t0,
            box: 9, // invalid
            result: PracticeResult.correct,
          ),
        ),
        throwsA(anything),
      );
      expect((await practice.getById(item.id!))!.box, 1);
      expect(await practice.allLogs(), isEmpty);

      await practice.recordAnswer(
        updated: item.afterCorrect(t0),
        log: PracticeLog(
          practiceItemId: item.id!,
          askedAt: t0,
          box: 1,
          result: PracticeResult.correct,
        ),
      );
      expect((await practice.getById(item.id!))!.box, 2);
      expect((await practice.allLogs()).single.box, 1);
    });

    test(
      'dueItems prioritizes box ASC, recent misses, and category diversity',
      () async {
        final mLoc1 = await memories.save(location('salamin', 'ref', t0));
        final mLoc2 = await memories.save(location('susi', 'bag', t0));
        final mInfo = await memories.save(
          Memory(
            category: MemoryCategory.personalInfo,
            item: 'kaarawan',
            content: 'Marso 3',
            createdAt: t0,
            source: MemorySource.lai,
          ),
        );
        final mNote = await memories.save(
          Memory(
            category: MemoryCategory.conversationNote,
            item: 'doktor',
            content: 'Bumalik sa Biyernes',
            createdAt: t0,
            source: MemorySource.lai,
          ),
        );

        final loc1 = await practice.insert(
          PracticeItem(
            source: PracticeSource.memory,
            sourceId: mLoc1.id!,
            question: 'Saan ang salamin?',
            answerKeywords: const ['ref'],
            box: 1,
            nextDue: t0,
          ),
        );
        final loc2 = await practice.insert(
          PracticeItem(
            source: PracticeSource.memory,
            sourceId: mLoc2.id!,
            question: 'Saan ang susi?',
            answerKeywords: const ['bag'],
            box: 1,
            nextDue: t0,
          ),
        );
        final info = await practice.insert(
          PracticeItem(
            source: PracticeSource.memory,
            sourceId: mInfo.id!,
            question: 'Kailan ang kaarawan?',
            answerKeywords: const ['marso'],
            box: 1,
            nextDue: t0,
          ),
        );
        final noteBox2 = await practice.insert(
          PracticeItem(
            source: PracticeSource.memory,
            sourceId: mNote.id!,
            question: 'Ano ang usapan?',
            answerKeywords: const ['biyernes'],
            box: 2,
            nextDue: t0.subtract(const Duration(days: 1)),
          ),
        );

        // Give loc2 a recent miss so it beats loc1 within itemLocation.
        await practice.addLog(
          PracticeLog(
            practiceItemId: loc2.id!,
            askedAt: t0.subtract(const Duration(days: 1)),
            box: 1,
            result: PracticeResult.wrong,
          ),
        );
        // Give noteBox2 two misses; box 1 items must still beat box 2 (SA-02).
        await practice.addLog(
          PracticeLog(
            practiceItemId: noteBox2.id!,
            askedAt: t0.subtract(const Duration(days: 1)),
            box: 2,
            result: PracticeResult.forgot,
          ),
        );

        final due = await practice.dueItems(t0);
        expect(due, hasLength(3));
        // Box 1 only: loc2 (missed) + info (diverse category) + loc1 (deferred).
        expect(due.map((i) => i.id), [loc2.id, info.id, loc1.id]);
      },
    );
  });

  test('wipeAll empties every table ("Burahin lahat")', () async {
    await memories.save(location('salamin', 'ref', t0));
    await reminders.insert(
      Reminder(type: ReminderType.custom, title: 'Bayad', dueAt: t0),
    );
    await medicines.add(
      Medicine.forDays(
        name: 'Gamot',
        times: const [DailyTime(9, 0)],
        start: clock.now(),
      ),
    );
    await family.save(const FamilyLink(familyPhone: '09171234567'));
    await settings.load();
    await database.wipeAll();
    for (final table in Schema.allTables) {
      final rows = await database.db.query(table);
      expect(rows, isEmpty, reason: table);
    }
  });
}
