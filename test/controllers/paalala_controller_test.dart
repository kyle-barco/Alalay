import 'package:alalay/controllers/paalala_controller.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/medicine.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/models/reminder_response.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/feedback_service.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late ReminderRepository reminders;
  late MedicineRepository medicines;
  late MemoryRepository memories;
  late FakeNotifications notifications;
  late FakeTts tts;
  late FakeFeedback feedback;
  late FakeSpeech speech;
  late PaalalaController c;
  late FixedClock clock;

  setUp(() async {
    clock = FixedClock(DateTime(2026, 11, 23, 10));
    database = await openTestDatabase();
    const matcher = TextMatcher();
    memories = MemoryRepository(database, Synonyms(matcher), matcher);
    reminders = ReminderRepository(database, clock);
    medicines = MedicineRepository(database, clock);
    notifications = FakeNotifications();
    tts = FakeTts();
    feedback = FakeFeedback();
    speech = FakeSpeech();
    final settingsRepo = SettingsRepository(database);
    c = PaalalaController(
      reminders: reminders,
      medicines: medicines,
      notifications: notifications,
      settings: SettingsController(
        settingsRepo,
        await settingsRepo.load(),
        tts,
        feedback,
      ),
      speech: speech,
      tts: tts,
      feedback: feedback,
      clock: clock,
    );
  });

  tearDown(() => database.close());

  /// A medicine at [hour]:00 every day; returns its first reminder.
  Future<Reminder> firstMedicine({int hour = 11, int? days}) async {
    final m = await medicines.add(
      Medicine.forDays(
        name: 'Gamot sa umaga',
        times: [DailyTime(hour, 0)],
        start: clock.now(),
        days: days,
      ),
    );
    return (await reminders.pendingForMedicine(m.id!)).first;
  }

  Future<Reminder> reload(Reminder r) async =>
      (await reminders.getById(r.id!))!;

  group('sync: scheduling (PA-01, PA-05, PA-08)', () {
    test('a reminder gets its alarm plus three repeats', () async {
      final r = await firstMedicine();
      await c.sync();
      expect(notifications.alarmsOf(r.id!), [
        DateTime(2026, 11, 23, 11, 0),
        DateTime(2026, 11, 23, 11, 10),
        DateTime(2026, 11, 23, 11, 20),
        DateTime(2026, 11, 23, 11, 30),
      ]);
      expect(
        notifications.pending.keys,
        containsAll([for (var a = 0; a <= 3; a++) r.alarmId(a)]),
      );
      expect(notifications.zoneRefreshes, 1);
    });

    test('syncing twice does not duplicate alarms', () async {
      final r = await firstMedicine();
      await c.sync();
      final once = notifications.pending.length;
      await c.sync();
      expect(notifications.pending.length, once);
      expect(notifications.alarmsOf(r.id!), hasLength(4));
    });

    test(
      'a medicine keeps 7 days of concrete rows, even if never opened',
      () async {
        await firstMedicine(hour: 8);
        await c.sync();
        final pending = await reminders.listPending();
        expect(pending.map((r) => r.dueAt), [
          for (var d = 24; d <= 30; d++) DateTime(2026, 11, d, 8),
        ]);
        await c.sync();
        expect(await reminders.listPending(), hasLength(7));
      },
    );

    test('the window stops at the end of the schedule', () async {
      await firstMedicine(hour: 8, days: 3); // 23rd, 24th, 25th
      await c.sync();
      expect((await reminders.listPending()).map((r) => r.dueAt), [
        DateTime(2026, 11, 24, 8),
        DateTime(2026, 11, 25, 8),
      ]);
    });

    test('a long gap skips past days and refills from today', () async {
      await firstMedicine(hour: 8);
      clock.set(DateTime(2026, 12, 5, 9));
      await c.sync();
      final due = (await reminders.listPending()).map((r) => r.dueAt).toList();
      expect(due.first, DateTime(2026, 12, 6, 8));
      expect(due.last, DateTime(2026, 12, 12, 8));
    });

    test('exact alarms denied: inexact fallback, said once (FR-3)', () async {
      await firstMedicine();
      notifications.exactAllowed = false;
      await c.sync();
      await c.sync();
      expect(c.exactAlarmsDenied, isTrue);
      expect(notifications.pending.values.every((p) => !p.exact), isTrue);
      expect(
        tts.spoken.where((s) => s == ReplyTemplates.exactAlarmDenied),
        hasLength(1),
      );
    });

    test('alarms of a removed schedule are cancelled', () async {
      final m = await medicines.add(
        Medicine.forDays(
          name: 'Gamot sa umaga',
          times: const [DailyTime(11, 0)],
          start: clock.now(),
        ),
      );
      await c.sync();
      expect(notifications.pending, isNotEmpty);
      await medicines.remove(m.id!);
      await c.sync();
      expect(notifications.pending, isEmpty);
    });

    test('notification text never carries a dose (PA-09)', () async {
      await firstMedicine();
      await c.sync();
      expect(
        notifications.titles.every((t) => !RegExp(r'\d+\s*mg').hasMatch(t)),
        isTrue,
      );
    });
  });

  group('sync: iOS 64-notification limit', () {
    test('only the soonest alarms are kept when the platform caps them', () async {
      final r = await firstMedicine();
      notifications.maxPending = 10;
      await c.sync();
      expect(notifications.pending, hasLength(10));
      // The first day's alarm and its repeats are among the kept ones.
      expect(notifications.alarmsOf(r.id!), [
        DateTime(2026, 11, 23, 11, 0),
        DateTime(2026, 11, 23, 11, 10),
        DateTime(2026, 11, 23, 11, 20),
        DateTime(2026, 11, 23, 11, 30),
      ]);
      final kept = notifications.pending.values.map((p) => p.at).toList()
        ..sort();
      // Ten soonest of one alarm a day at 11:00 + 3 repeats: days 1-2 in full,
      // then the first two of day 3.
      expect(kept.last, DateTime(2026, 11, 25, 11, 10));

      // A second sync keeps the same ten instead of dropping them as stale.
      await c.sync();
      expect(notifications.pending, hasLength(10));
    });

    test('no cap (Android): every alarm of the window is scheduled', () async {
      await firstMedicine();
      await c.sync();
      expect(notifications.pending.length, greaterThan(10));
    });

    test('keepSoonest keeps input order when everything fits', () {
      final times = [DateTime(2026, 1, 3), DateTime(2026, 1, 1)];
      expect(PaalalaController.keepSoonest(times, null, (t) => t), times);
      expect(PaalalaController.keepSoonest(times, 2, (t) => t), times);
      expect(PaalalaController.keepSoonest(times, 1, (t) => t), [
        DateTime(2026, 1, 1),
      ]);
    });
  });

  group('reconcile (PA-05)', () {
    test(
      'an unanswered reminder becomes missed with a "none" response',
      () async {
        final r = await firstMedicine();
        await c.sync();
        clock.set(
          DateTime(2026, 11, 23, 11, 41),
        ); // 10 min after the last alarm
        await c.sync();
        expect((await reload(r)).status, ReminderStatus.missed);
        expect((await reminders.responsesFor(r.id!)).map((x) => x.answer), [
          ReminderAnswer.none,
        ]);
        expect(notifications.alarmsOf(r.id!), isEmpty);
      },
    );

    test('still inside the repeat window: stays pending', () async {
      final r = await firstMedicine();
      clock.set(DateTime(2026, 11, 23, 11, 25));
      await c.sync();
      expect((await reload(r)).status, ReminderStatus.pending);
      expect(notifications.alarmsOf(r.id!), [DateTime(2026, 11, 23, 11, 30)]);
    });
  });

  group('answers (PA-04, PA-06)', () {
    test('"Oo" confirms, logs the medicine and cancels the repeats', () async {
      final r = await firstMedicine();
      await c.sync();
      clock.set(DateTime(2026, 11, 23, 11, 2));
      await c.open(r.id!);
      expect(c.phase, PaalalaPhase.asking);
      expect(
        tts.last,
        ReplyTemplates.alertQuestion(ReminderType.medicine, r.title),
      );
      expect(feedback.played.last, FeedbackPattern.medicine);

      await c.answer(ReminderAnswer.oo);

      expect((await reload(r)).status, ReminderStatus.confirmed);
      expect((await reminders.responsesFor(r.id!)).map((x) => x.answer), [
        ReminderAnswer.oo,
      ]);
      final log = await memories.latestMedicineLog(
        medicineName: 'Gamot sa umaga',
        since: DateTime(2026, 11, 23),
      );
      expect(log!.source, MemorySource.paalala);
      expect(notifications.alarmsOf(r.id!), isEmpty);
      expect(tts.last, ReplyTemplates.reminderConfirmed(ReminderType.medicine));
      // Tomorrow's dose is still scheduled.
      expect(
        (await reminders.listPending()).first.dueAt,
        DateTime(2026, 11, 24, 11),
      );
    });

    test('"Hindi pa" asks again 10 minutes after the answer', () async {
      final r = await firstMedicine();
      await c.sync();
      clock.set(DateTime(2026, 11, 23, 11, 5));
      await c.open(r.id!);
      await c.answer(ReminderAnswer.hindiPa);

      final saved = await reload(r);
      expect(saved.status, ReminderStatus.pending);
      expect(saved.attempts, 1);
      expect(saved.dueAt, DateTime(2026, 11, 23, 11, 15));
      expect(notifications.alarmsOf(r.id!), [
        DateTime(2026, 11, 23, 11, 15),
        DateTime(2026, 11, 23, 11, 25),
        DateTime(2026, 11, 23, 11, 35),
      ]);
      expect(tts.last, ReplyTemplates.reminderSnoozed);
      // No medicine log until "Oo".
      expect(
        await memories.latestMedicineLog(since: DateTime(2026, 11, 23)),
        isNull,
      );
    });

    test('the third repeat that is snoozed again ends as missed', () async {
      final r = await firstMedicine();
      await c.sync();
      for (var i = 1; i <= 3; i++) {
        // Reopen by id, like a tap on the repeat notification.
        clock.set(DateTime(2026, 11, 23, 11).add(Duration(minutes: 5 * i)));
        await c.open(r.id!);
        await c.answer(ReminderAnswer.mamayaNa);
        expect((await reload(r)).status, ReminderStatus.pending, reason: '$i');
      }
      await c.open(r.id!);
      await c.answer(ReminderAnswer.mamayaNa);
      expect((await reload(r)).status, ReminderStatus.missed);
      expect(tts.last, ReplyTemplates.reminderGivenUp);
      expect(
        (await reminders.responsesFor(r.id!)).map((x) => x.answer),
        List.filled(4, ReminderAnswer.mamayaNa),
      );
      expect(notifications.alarmsOf(r.id!), isEmpty);
    });

    test('an answered reminder cannot be answered again', () async {
      final r = await firstMedicine();
      await c.open(r.id!);
      await c.answer(ReminderAnswer.oo);
      await c.open(r.id!);
      expect(c.phase, PaalalaPhase.notPending);
      expect(tts.last, ReplyTemplates.reminderAlreadyAnswered);
      await c.answer(ReminderAnswer.oo);
      expect(await reminders.responsesFor(r.id!), hasLength(1));
    });

    test('a failed save is said aloud, never thrown into the screen', () async {
      final r = await firstMedicine();
      final settingsRepo = SettingsRepository(database);
      final failing = PaalalaController(
        reminders: _FailingAnswers(database, clock),
        medicines: medicines,
        notifications: notifications,
        settings: SettingsController(
          settingsRepo,
          await settingsRepo.load(),
          tts,
          feedback,
        ),
        speech: speech,
        tts: tts,
        feedback: feedback,
        clock: clock,
      );
      await failing.open(r.id!);

      await failing.answer(ReminderAnswer.oo);

      expect(tts.last, ReplyTemplates.laiError);
      expect((await reload(r)).status, ReminderStatus.pending);
    });

    test('a non-medicine reminder writes no medicine log', () async {
      final bill = await reminders.insert(
        Reminder(
          type: ReminderType.bill,
          title: 'MERALCO: huling araw ng bayad',
          dueAt: DateTime(2026, 11, 23, 19),
        ),
      );
      await c.open(bill.id!);
      expect(feedback.played.last, FeedbackPattern.appointment);
      await c.answer(ReminderAnswer.oo);
      expect(
        await memories.latestMedicineLog(since: DateTime(2026, 11, 1)),
        isNull,
      );
      expect(tts.last, ReplyTemplates.reminderConfirmed(ReminderType.bill));
    });
  });

  group('voice answer', () {
    test('"hindi pa po" is heard as Hindi pa', () async {
      final r = await firstMedicine();
      clock.set(DateTime(2026, 11, 23, 11, 1));
      await c.open(r.id!);
      speech.queue.add(const SpeechResult(text: 'Hindi pa po'));
      final stops = tts.stops;
      await c.listen();
      expect(tts.stops, stops + 1, reason: 'Lai is quiet while listening');
      expect(
        (await reminders.responsesFor(r.id!)).single.answer,
        ReminderAnswer.hindiPa,
      );
    });

    test('anything unclear is asked again, never guessed', () async {
      final r = await firstMedicine();
      await c.open(r.id!);
      speech.queue.add(const SpeechResult(text: 'ewan ko'));
      await c.listen();
      expect(await reminders.responsesFor(r.id!), isEmpty);
      expect(tts.last, ReplyTemplates.reminderNotUnderstood);
      expect(c.phase, PaalalaPhase.asking);
    });
  });

  group('confirmNearestMedicine (for "Nakainom na ako")', () {
    test('confirms the reminder that is due now', () async {
      final r = await firstMedicine(hour: 10);
      // First 10:00 dose is tomorrow, so go to it.
      clock.set(DateTime(2026, 11, 24, 10, 5));
      final done = await c.confirmNearestMedicine();
      expect(done!.id, r.id);
      expect((await reload(r)).status, ReminderStatus.confirmed);
    });

    test('nothing due: returns null and changes nothing', () async {
      await firstMedicine(hour: 20);
      expect(await c.confirmNearestMedicine(), isNull);
    });
  });

  group('ReminderAnswer.fromSpoken', () {
    test('maps Filipino answers', () {
      expect(ReminderAnswer.fromSpoken('Opo'), ReminderAnswer.oo);
      expect(ReminderAnswer.fromSpoken('oo, nakainom na'), ReminderAnswer.oo);
      expect(ReminderAnswer.fromSpoken('hindi pa po'), ReminderAnswer.hindiPa);
      expect(ReminderAnswer.fromSpoken('hindi'), ReminderAnswer.hindiPa);
      expect(ReminderAnswer.fromSpoken('mamaya na'), ReminderAnswer.mamayaNa);
      expect(
        ReminderAnswer.fromSpoken('hindi pa, mamaya na lang'),
        ReminderAnswer.mamayaNa,
      );
      expect(ReminderAnswer.fromSpoken('ewan'), isNull);
      expect(ReminderAnswer.fromSpoken(''), isNull);
    });
  });
  group('reminder list and history (Paalala, Kasaysayan)', () {
    test('today lists every reminder of the day with its outcome', () async {
      final doses = await medicines.add(
        Medicine.forDays(
          name: 'Gamot sa ubo',
          times: [DailyTime(11, 0), DailyTime(20, 0)],
          start: clock.now(),
          days: 1,
        ),
      );
      final pending = await reminders.pendingForMedicine(doses.id!);
      expect(pending, hasLength(2));
      // Say "Oo" to the 11:00 dose a little after it is due.
      clock.set(DateTime(2026, 11, 23, 11, 5));
      await c.open(pending.first.id!);
      await c.answer(ReminderAnswer.oo);
      await c.loadList();
      final today = c.todayEntries;
      expect(today.map((e) => e.outcome), [
        ReminderOutcome.answered,
        ReminderOutcome.upcoming,
      ]);
      expect(today.first.answeredAt, DateTime(2026, 11, 23, 11, 5));
      expect(c.medicineList.single.name, 'Gamot sa ubo');
    });

    test('dates list holds only coming non-medicine reminders', () async {
      await reminders.insert(
        Reminder(
          type: ReminderType.appointment,
          title: 'Check-up',
          dueAt: DateTime(2026, 11, 30, 9),
        ),
      );
      await firstMedicine();
      await c.loadList();
      expect(c.dateEntries.map((e) => e.reminder.title), ['Check-up']);
      expect(c.dateEntries.single.outcome, ReminderOutcome.upcoming);
    });

    test('history has answered and missed reminders, newest first', () async {
      final r1 = await reminders.insert(
        Reminder(
          type: ReminderType.appointment,
          title: 'Una',
          dueAt: DateTime(2026, 11, 23, 11),
        ),
      );
      final r2 = await reminders.insert(
        Reminder(
          type: ReminderType.appointment,
          title: 'Pangalawa',
          dueAt: DateTime(2026, 11, 23, 12),
        ),
      );
      await reminders.recordAnswer(
        updated: r1.confirm(),
        response: ReminderResponse(
          reminderId: r1.id!,
          answer: ReminderAnswer.oo,
          answeredAt: DateTime(2026, 11, 23, 11, 2),
        ),
      );
      await reminders.recordAnswer(
        updated: r2.markMissed(),
        response: ReminderResponse(
          reminderId: r2.id!,
          answer: ReminderAnswer.none,
          answeredAt: DateTime(2026, 11, 23, 12, 40),
        ),
      );
      await c.loadHistory();
      expect(c.historyEntries.map((e) => e.reminder.title), [
        'Pangalawa',
        'Una',
      ]);
      expect(c.historyEntries.map((e) => e.outcome), [
        ReminderOutcome.missed,
        ReminderOutcome.answered,
      ]);
    });
  });

  group('suggested reminder', () {
    /// Vitamins at 8 in the evening on the last three days, not today.
    Future<void> suggest() async {
      final today = clock.now();
      for (final day in [20, 21, 22]) {
        clock.set(DateTime(2026, 11, day, 10)); // past reminders are refused
        await reminders.insert(
          Reminder(
            type: ReminderType.medicine,
            title: 'vitamins',
            dueAt: DateTime(2026, 11, day, 20),
          ),
        );
      }
      clock.set(today);
      await c.sync();
      expect(c.activePattern?.title, 'vitamins');
    }

    test('"Oo" adds it for today and says so', () async {
      await suggest();
      await c.acceptActivePattern();

      expect(
        tts.last,
        'Sige po! Naidagdag ko na sa Paalala ang inyong vitamins '
        'ngayong 8:00 ng gabi.',
      );
      expect(c.activePattern, isNull);
    });

    test('"Hindi" adds nothing and says so', () async {
      await suggest();
      await c.declineActivePattern();

      expect(tts.last, 'Sige po, hindi ko na po ito idaragdag.');
      expect(c.activePattern, isNull);
    });
  });
}

/// A reminder store whose answer write fails, as on a full disk.
class _FailingAnswers extends ReminderRepository {
  _FailingAnswers(super.database, super.clock);

  @override
  Future<void> recordAnswer({
    required Reminder updated,
    required ReminderResponse response,
    Memory? medicineLog,
  }) => Future.error(StateError('disk full'));
}
