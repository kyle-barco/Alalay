import 'package:alalay/controllers/library_controller.dart';
import 'package:alalay/controllers/profile_controller.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/family_link.dart';
import 'package:alalay/models/memory.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/repositories/family_repository.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/database/schema.dart';
import 'package:alalay/services/feedback_service.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/services/notification_service.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late MemoryRepository memories;
  late SettingsRepository settingsRepo;
  late FamilyRepository family;
  late SettingsController settings;
  late FakeTts tts;
  late FakeFeedback feedback;
  late FakeLock lock;
  late FakeSpeech speech;
  late FakePermissions permissions;
  late FakeNotifications notifications;
  final clock = FixedClock(DateTime(2026, 11, 23, 10));
  final t0 = DateTime(2026, 11, 23, 8, 15);

  setUp(() async {
    database = await openTestDatabase();
    const matcher = TextMatcher();
    memories = MemoryRepository(database, Synonyms(matcher), matcher);
    settingsRepo = SettingsRepository(database);
    family = FamilyRepository(database);
    tts = FakeTts();
    feedback = FakeFeedback();
    lock = FakeLock();
    speech = FakeSpeech();
    permissions = FakePermissions();
    notifications = FakeNotifications();
    settings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      feedback,
    );
  });

  tearDown(() => database.close());

  LibraryController library() => LibraryController(
    memories: memories,
    medicines: MedicineRepository(database, clock),
    settings: settings,
    lock: lock,
    clock: clock,
    speech: speech,
    permissions: permissions,
    tts: tts,
    feedback: feedback,
  );

  Future<Memory> salamin() => memories.save(
    Memory(
      category: MemoryCategory.itemLocation,
      item: 'salamin',
      place: 'ibabaw ng ref',
      createdAt: t0,
      source: MemorySource.lai,
    ),
  );

  group('Library', () {
    test('groups memories by category, newest first', () async {
      await salamin();
      await memories.save(
        Memory(
          category: MemoryCategory.itemLocation,
          item: 'susi',
          place: 'bag',
          createdAt: t0.add(const Duration(hours: 1)),
          source: MemorySource.lai,
        ),
      );
      final c = library();
      await c.load();
      expect(c.groups[MemoryCategory.itemLocation]!.first.item, 'susi');
      expect(c.locked, isFalse);
    });

    test('delete only after "Oo"; "Hindi" changes nothing', () async {
      final m = await salamin();
      final c = library();
      await c.load();
      await c.requestDelete(m);
      expect(tts.last, ReplyTemplates.confirmDelete(m));
      expect(await memories.getById(m.id!), isNotNull);
      await c.cancel();
      expect(await memories.getById(m.id!), isNotNull);
      expect(tts.last, ReplyTemplates.unchanged);

      await c.requestDelete(m);
      await c.confirm();
      expect(await memories.getById(m.id!), isNull);
      expect(tts.last, ReplyTemplates.deleted);
    });

    test('edit repeats the new value back, then saves on "Oo"', () async {
      final m = await salamin();
      final c = library();
      await c.load();
      expect(await c.requestEdit(m, place: 'mesa'), isTrue);
      expect((await memories.getById(m.id!))!.place, 'ibabaw ng ref');
      await c.confirm();
      expect((await memories.getById(m.id!))!.place, 'mesa');
      expect(tts.last, ReplyTemplates.edited);
    });

    test('an edit that empties a required field is refused', () async {
      final m = await salamin();
      final c = library();
      expect(await c.requestEdit(m, place: ''), isFalse);
      expect(c.pending, isNull);
    });

    group('on a shared phone', () {
      setUp(() async {
        await settings.update(
          (s) =>
              s.copyWith(sharedPhone: true, lockMethod: LockMethod.fingerprint),
        );
        lock.pin = '1234';
      });

      test('locked until the PIN; nothing is loaded before', () async {
        await salamin();
        final c = library();
        await c.load();
        expect(c.locked, isTrue);
        expect(c.groups, isEmpty);
        expect(await c.unlockWithPin('0000'), isFalse);
        expect(tts.last, ReplyTemplates.unlockFailed);
        expect(await c.unlockWithPin('1234'), isTrue);
        expect(c.groups[MemoryCategory.itemLocation], hasLength(1));
      });

      test('fingerprint unlocks; relock hides everything again', () async {
        await salamin();
        final c = library();
        await c.load();
        expect(c.canUseFingerprint, isTrue);
        expect(await c.unlockWithFingerprint(), isTrue);
        c.relock();
        expect(c.locked, isTrue);
        expect(c.groups, isEmpty);
      });
    });
  });

  group('Profile', () {
    ProfileController profile() => ProfileController(
      settings: settings,
      settingsRepository: settingsRepo,
      family: family,
      lock: lock,
      notifications: notifications,
      tts: tts,
      feedback: feedback,
    );

    test('three-step presets set text size, speech rate and pitch', () async {
      final p = profile();
      expect(AppSettings.textPresets, hasLength(3));
      expect(p.textPreset, 1, reason: 'default 1.0x is size 2 of 3');
      await p.setTextPreset(2);
      expect(settings.settings.textSize, 1.4);
      expect(p.textPreset, 2);
      await p.setTextPreset(0);
      expect(settings.settings.textSize, 0.85, reason: 'smaller than 1.0x');
      expect(p.textPreset, 0);
      await p.setRatePreset(0);
      expect(settings.settings.speechRate, 0.3);
      expect(p.ratePreset, 0);
      await p.setPitchPreset(2);
      expect(settings.settings.pitch, 1.3);
      expect(p.pitchPreset, 2);
      expect(tts.spoken, isNotEmpty, reason: 'a sample is spoken');
    });

    test(
      'urgent alert needs a saved number, then can be switched on/off',
      () async {
        final p = profile();
        await p.load();
        await p.setUrgentAlert(true); // no number yet
        expect(p.family.urgentAlertEnabled, isFalse);
        expect(p.caption, ReplyTemplates.noFamilyPhoneYet);

        await p.saveFamilyPhone('0917 123 4567');
        await p.setUrgentAlert(true);
        expect(p.family.urgentAlertEnabled, isTrue);
        expect((await family.load()).urgentAlertEnabled, isTrue);
        await p.setUrgentAlert(false);
        expect((await family.load()).urgentAlertEnabled, isFalse);
      },
    );

    test('a saved value between steps shows as the nearest step', () async {
      await settings.setTextSize(2.0); // an older install's largest size
      expect(profile().textPreset, 2, reason: '2.0 shows as the largest');
      await settings.setTextSize(1.25); // the old middle step
      expect(profile().textPreset, 2, reason: '1.25 is nearer 1.4 than 1.0');
      await settings.setTextSize(0.9);
      expect(profile().textPreset, 0, reason: '0.9 is nearer 0.85 than 1.0');
    });

    test('comfort settings change at any time and are saved', () async {
      final c = profile();
      final before = settings.settings.textSize;
      await c.biggerText();
      await c.setAutoSave(false);
      await c.setOnlineAi(false);
      await c.setPracticeTime(18, 0);
      final saved = await settingsRepo.load();
      expect(saved.textSize, greaterThan(before));
      expect(saved.autoSave, isFalse);
      expect(saved.onlineAi, isFalse);
      expect(saved.practiceTime, '18:00');
      await c.slowerVoice();
      expect(tts.last, ReplyTemplates.listeningSample);
    });

    test('family number is validated and saved', () async {
      final c = profile();
      expect(await c.saveFamilyPhone('abc'), isFalse);
      expect(c.phoneError, ReplyTemplates.invalidPhone);
      expect(await c.saveFamilyPhone('0917 123 4567'), isTrue);
      expect((await family.load()).familyPhone, '0917 123 4567');
    });

    test('"Burahin lahat" needs two confirmations, then erases all', () async {
      await salamin();
      await family.save(const FamilyLink(familyPhone: '09171234567'));
      await settings.update((s) => s.copyWith(setupDone: true));
      lock.pin = '1234';
      await notifications.schedule(
        id: 10,
        reminderId: 1,
        at: DateTime(2026, 11, 24, 8),
        type: ReminderType.medicine,
        title: 'Losartan',
        body: 'Losartan',
        exact: true,
      );
      await notifications.schedulePractice(
        id: NotificationService.practiceDailyId,
        at: DateTime(2026, 11, 24, 18),
        title: 'Sanayin',
        body: 'Sanayin',
        exact: true,
        daily: true,
      );
      final c = profile();

      await c.startErase();
      expect(tts.last, ReplyTemplates.eraseConfirm1);
      expect(await c.confirmErase(), isFalse); // first "Oo"
      expect(tts.last, ReplyTemplates.eraseConfirm2);
      expect(await memories.listActive(), hasLength(1));

      expect(await c.confirmErase(), isTrue); // second "Oo"
      for (final table in Schema.allTables) {
        if (table == Schema.settings) continue;
        expect(await database.db.query(table), isEmpty, reason: table);
      }
      expect(lock.pin, isNull);
      expect(
        await notifications.pendingIds(),
        isEmpty,
        reason: 'no alarm with the old medicine names may ring after erase',
      );
      expect(settings.setupDone, isFalse);
      expect(tts.last, ReplyTemplates.erased);
    });

    test('cancelling the erase keeps everything', () async {
      await salamin();
      final c = profile();
      await c.startErase();
      await c.cancelErase();
      expect(c.eraseStep, EraseStep.none);
      expect(await memories.listActive(), hasLength(1));
    });

    test('seven taps on the version open the researcher screen', () {
      final c = profile();
      for (var i = 1; i < ProfileController.researcherTaps; i++) {
        expect(c.tapVersion(), isFalse);
      }
      expect(c.tapVersion(), isTrue);
    });

    test('shared phone blocks family/erase actions until unlocked', () async {
      await settings.update(
        (s) => s.copyWith(sharedPhone: true, lockMethod: LockMethod.pin),
      );
      lock.pin = '0420';
      await salamin();
      final c = profile();
      await c.load();
      expect(c.locked, isTrue);

      expect(await c.saveFamilyPhone('0917 123 4567'), isFalse);
      await c.startErase();
      expect(c.eraseStep, EraseStep.none);
      expect(await c.confirmErase(), isFalse);
      expect(await memories.listActive(), hasLength(1));

      expect(await c.unlockWithPin('0420'), isTrue);
      expect(c.locked, isFalse);
      expect(await c.saveFamilyPhone('0917 123 4567'), isTrue);
      c.relock();
      expect(c.locked, isTrue);
    });
  });

  test('vibration patterns differ by meaning', () {
    expect(
      FeedbackPattern.medicine.timings,
      isNot(FeedbackPattern.appointment.timings),
    );
  });
  group('Library search, filter and day sections', () {
    Future<void> saveHomeCheck(DateTime at) => memories.save(
      Memory(
        category: MemoryCategory.homeCheck,
        item: 'pinto',
        content: 'naka-lock',
        createdAt: at,
        source: MemorySource.lai,
      ),
    );

    test(
      'sections are grouped by day, newest first, with day labels',
      () async {
        await salamin(); // today 10:00 (t0)
        await saveHomeCheck(t0.subtract(const Duration(days: 1)));
        await saveHomeCheck(t0.subtract(const Duration(days: 3)));
        final l = library();
        await l.load();
        expect(l.sections.map((s) => s.label), ['Ngayon', 'Kahapon', 'Nob 20']);
        expect(l.sections.first.memories.single.item, 'salamin');
      },
    );

    test('a category chip keeps only that category; null shows all', () async {
      await salamin();
      await saveHomeCheck(t0);
      final l = library();
      await l.load();
      l.setFilter(MemoryCategory.homeCheck);
      expect(l.sections.expand((s) => s.memories).map((m) => m.item), [
        'pinto',
      ]);
      l.setFilter(null);
      expect(l.sections.expand((s) => s.memories), hasLength(2));
    });

    test('search matches item, place and content, ignoring case', () async {
      await salamin();
      await saveHomeCheck(t0);
      final l = library();
      await l.load();
      l.setQuery('REF');
      expect(l.sections.expand((s) => s.memories).single.item, 'salamin');
      l.setQuery('naka-lock');
      expect(l.sections.expand((s) => s.memories).single.item, 'pinto');
      l.setQuery('wala');
      expect(l.sections, isEmpty);
      expect(l.nothingMatches, isTrue);
    });

    test('voice search sets the query; nothing heard asks to repeat', () async {
      await salamin();
      final l = library();
      await l.load();
      speech.queue.add(const SpeechResult(text: ' salamin '));
      final stops = tts.stops;
      await l.voiceSearch();
      expect(l.query, 'salamin');
      expect(tts.stops, stops + 1, reason: 'Lai is quiet while listening');
      await l.voiceSearch(); // queue empty: no match
      expect(l.caption, ReplyTemplates.pakiulit);
      expect(l.query, 'salamin', reason: 'a failed search keeps the old one');
    });

    test('edit can move a memory to another category after Oo', () async {
      final m = await salamin();
      final l = library();
      await l.load();
      final ok = await l.requestEdit(
        m,
        category: MemoryCategory.conversationNote,
        content: 'nasa ref ang salamin',
      );
      expect(ok, isTrue);
      await l.confirm();
      final saved = (await memories.listActive()).single;
      expect(saved.category, MemoryCategory.conversationNote);
    });

    test('titleOf and detailOf build the row text', () async {
      final m = await salamin();
      expect(LibraryController.titleOf(m), 'Salamin');
      expect(LibraryController.detailOf(m), 'ibabaw ng ref \u00B7 8:15 AM');
    });
  });
}
