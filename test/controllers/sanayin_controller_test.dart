import 'package:alalay/controllers/paalala_controller.dart';
import 'package:alalay/controllers/sanayin_controller.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/practice_item.dart';
import 'package:alalay/models/practice_log.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/practice_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/services/notification_service.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late MemoryRepository memories;
  late PracticeRepository practice;
  late FakeNotifications notifications;
  late FakeTts tts;
  late FakeFeedback feedback;
  late FakeSpeech speech;
  late SettingsController settings;
  late SanayinController c;
  late FixedClock clock;

  setUp(() async {
    clock = FixedClock(DateTime(2026, 11, 23, 10));
    database = await openTestDatabase();
    const matcher = TextMatcher();
    memories = MemoryRepository(database, Synonyms(matcher), matcher);
    practice = PracticeRepository(database);
    notifications = FakeNotifications();
    tts = FakeTts();
    feedback = FakeFeedback();
    speech = FakeSpeech();
    final settingsRepo = SettingsRepository(database);
    settings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      feedback,
    );
    c = SanayinController(
      practice: practice,
      memories: memories,
      notifications: notifications,
      settings: settings,
      speech: speech,
      clock: clock,
      tts: tts,
      feedback: feedback,
    );
  });

  tearDown(() => database.close());

  Future<void> info(String item, String content) => memories.save(
    Memory(
      category: MemoryCategory.personalInfo,
      item: item,
      content: content,
      createdAt: clock.now(),
      source: MemorySource.lai,
    ),
  );

  Future<List<PracticeItem>> items() async {
    final all = await database.db.query('practice_items', orderBy: 'id');
    return all.map(PracticeItem.fromMap).toList();
  }

  test('SA-01: invites, and "Oo" asks the first question', () async {
    await info('pangalan ng aso', 'Bantay');
    await c.start();
    expect(c.phase, SanayinPhase.invited);
    expect(tts.last, ReplyTemplates.practiceInvite);

    await c.accept();
    expect(c.phase, SanayinPhase.asking);
    expect(tts.last, 'Ano po ang pangalan ng aso?');
  });

  test('SA-05/07/09: a correct answer moves up a box and is logged', () async {
    await info('pangalan ng aso', 'Bantay');
    await c.start();
    await c.accept();
    await c.answer('Bantay po');

    expect(tts.spoken, contains(ReplyTemplates.practiceCorrect));
    expect(c.phase, SanayinPhase.done);
    final item = (await items()).single;
    expect(item.box, 2);
    expect(item.nextDue, clock.now().add(const Duration(days: 2)));
    final log = (await practice.allLogs()).single;
    expect((log.box, log.result), (1, PracticeResult.correct));
    expect(log.askedAt, clock.now());
  });

  test('SA-06: a small mishearing still counts', () async {
    await info('pangalan ng aso', 'Bantayan');
    await c.start();
    await c.accept();
    await c.answer('bantaian'); // one letter off
    expect(tts.spoken, contains(ReplyTemplates.practiceCorrect));
  });

  test('SA-02: at most three items per session', () async {
    for (var i = 0; i < 5; i++) {
      await info('bagay $i', 'sagot$i');
    }
    await c.start();
    await c.accept();
    var asked = 0;
    while (c.phase == SanayinPhase.asking) {
      asked++;
      await c.answer('sagot${asked - 1}');
    }
    expect(asked, 3);
    expect(await practice.allLogs(), hasLength(3));
  });

  test('SA-05/07/08: a miss goes to Box 1, shows the saved answer and is '
      'asked once more without moving the box', () async {
    await info('pangalan ng aso', 'Bantay');
    await c.start();
    await c.accept();
    await c.answer('Lola');
    await c.answer('Lola');
    await c.answer('Lola');
    expect(tts.spoken, contains(ReplyTemplates.practiceWrong('Bantay')));
    // Same question again at the end.
    expect(c.phase, SanayinPhase.asking);
    expect(tts.last, 'Ano po ang pangalan ng aso?');

    await c.answer('Bantay');
    expect(c.phase, SanayinPhase.done);
    expect(tts.last, ReplyTemplates.practiceDone);

    expect((await items()).single.box, 1);
    final logs = await practice.allLogs();
    expect(logs.map((l) => l.result), [
      PracticeResult.wrong,
      PracticeResult.correct,
    ]);
  });

  test(
    '"Hindi ko po maalala" is logged as forgot and returns to Box 1',
    () async {
      await info('pangalan ng aso', 'Bantay');
      await practice.sync(await memories.listActive(), clock.now());
      final start = (await items()).single;
      await practice.update(
        start.afterCorrect(clock.now()).postpone(clock.now()),
      );

      await c.start();
      await c.accept();
      await c.dontRemember();
      await c.dontRemember();
      await c.dontRemember();
      expect((await items()).first.box, 1);
      final first = (await practice.allLogs()).first;
      expect((first.box, first.result), (2, PracticeResult.forgot));
    },
  );

  test('SA-01: "Mamaya na lang" postpones without changing the box', () async {
    await info('pangalan ng aso', 'Bantay');
    await c.start();
    await c.later();

    expect(tts.last, ReplyTemplates.practiceLater);
    final item = (await items()).single;
    expect(item.box, 1);
    expect(item.nextDue, clock.now().add(SanayinController.postponeFor));
    expect(
      notifications.practice[NotificationService.practiceLaterId]?.at,
      clock.now().add(SanayinController.postponeFor),
    );
    expect(await practice.allLogs(), isEmpty);
  });

  test('nothing due says so kindly', () async {
    await c.start();
    expect(c.phase, SanayinPhase.done);
    expect(tts.last, ReplyTemplates.practiceNothingDue);
  });

  test('blank answers are ignored; nothing heard asks again', () async {
    await info('pangalan ng aso', 'Bantay');
    await c.start();
    await c.accept();
    await c.answer('   ');
    expect(c.phase, SanayinPhase.asking);
    expect(await practice.allLogs(), isEmpty);

    speech.available = false;
    final stops = tts.stops;
    await c.listen();
    expect(tts.stops, stops + 1, reason: 'Lai is quiet while listening');
    expect(tts.last, ReplyTemplates.pakiulit);
    expect(c.phase, SanayinPhase.asking);
  });

  test('an item whose memory was deleted is skipped', () async {
    await info('pangalan ng aso', 'Bantay');
    await info('kulay ng pinto', 'berde');
    await c.start();
    final gone = (await memories.listActive()).last; // the first one saved
    await memories.delete(gone.id!);
    await c.accept();
    expect(tts.last, 'Ano po ang kulay ng pinto?');
  });

  test(
    'SA-01: sync schedules the daily invitation at the practice time',
    () async {
      await c.sync();
      final alarm =
          notifications.practice[NotificationService.practiceDailyId]!;
      // Default 09:00; it is 10:00 already, so tomorrow.
      expect(alarm.at, DateTime(2026, 11, 24, 9));
      expect(alarm.daily, isTrue);
    },
  );

  test('Paalala sync does not cancel the practice alarm', () async {
    await c.sync();
    final paalala = PaalalaController(
      reminders: ReminderRepository(database, clock),
      medicines: MedicineRepository(database, clock),
      notifications: notifications,
      settings: settings,
      speech: speech,
      tts: tts,
      feedback: feedback,
      clock: clock,
    );
    await paalala.sync();
    expect(
      await notifications.pendingIds(),
      contains(NotificationService.practiceDailyId),
    );
  });

  group('Scaffolded Hints on Misses', () {
    test(
      'offers category hint up to 2 times before revealing answer',
      () async {
        await info('kaibigan', 'si Maria');
        await c.start();
        await c.accept();

        // Miss 1 -> hint 1
        await c.answer('si Pedro');
        expect(c.phase, SanayinPhase.asking);
        expect(c.hasHint, isTrue);
        expect(c.hintText, 'impormasyon tungkol sa inyo');
        expect(
          tts.last,
          ReplyTemplates.practiceHintCategory('impormasyon tungkol sa inyo'),
        );

        // Miss 2 -> hint 2
        await c.answer('si Juan');
        expect(c.phase, SanayinPhase.asking);
        expect(c.hasHint, isTrue);

        // Miss 3 -> reveals answer and moves on
        await c.answer('hindi ko alam');
        expect(tts.spoken, contains(ReplyTemplates.practiceWrong('si Maria')));
      },
    );

    test('retry after hint can succeed without revealing wrong', () async {
      await info('kaibigan', 'si Maria');
      await c.start();
      await c.accept();

      await c.answer('si Pedro');
      expect(c.hasHint, isTrue);

      await c.answer('si Maria');
      expect(c.lastCorrect, isTrue);
      expect(tts.spoken, contains(ReplyTemplates.practiceCorrect));
    });

    test('revealAnswer reveals answer immediately after hint', () async {
      await info('kaibigan', 'si Maria');
      await c.start();
      await c.accept();

      await c.answer('si Pedro');
      expect(c.hasHint, isTrue);

      await c.revealAnswer();
      expect(tts.spoken, contains(ReplyTemplates.practiceWrong('si Maria')));
    });
  });
}
