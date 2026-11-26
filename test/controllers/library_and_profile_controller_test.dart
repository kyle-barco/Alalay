import 'package:alalay/controllers/library_controller.dart';
import 'package:alalay/controllers/profile_controller.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/family_link.dart';
import 'package:alalay/models/memory.dart';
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
      tts: tts,
      feedback: feedback,
    );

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
  });

  test('vibration patterns differ by meaning', () {
    expect(
      FeedbackPattern.medicine.timings,
      isNot(FeedbackPattern.appointment.timings),
    );
  });
}
