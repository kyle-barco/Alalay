import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/controllers/setup_task_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/medicine.dart';
import 'package:alalay/models/reminder.dart';
import 'package:alalay/repositories/family_repository.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/feedback_service.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

/// The Home "Ihanda ang AlalAi" card and its tasks (SU-04, SU-05).
void main() {
  late AppDatabase database;
  late SettingsRepository settingsRepo;
  late MedicineRepository medicines;
  late ReminderRepository reminders;
  late FamilyRepository family;
  late SettingsController settings;
  late SetupTaskController tasks;
  late FakeTts tts;
  late FakeFeedback feedback;
  late FakeLock lock;
  final clock = FixedClock(DateTime(2026, 11, 23, 10));

  setUp(() async {
    database = await openTestDatabase();
    settingsRepo = SettingsRepository(database);
    medicines = MedicineRepository(database, clock);
    reminders = ReminderRepository(database, clock);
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
    // The short Setup is finished; the cards start now.
    await settings.update((s) => s.copyWith(setupDone: true));
    tasks = SetupTaskController(
      settings: settings,
      medicines: medicines,
      family: family,
      tts: tts,
      feedback: feedback,
      lock: lock,
      clock: clock,
    );
  });

  tearDown(() => database.close());

  Future<List<Reminder>> medicineReminders() async =>
      (await reminders.listPending())
          .where((r) => r.type == ReminderType.medicine)
          .toList();

  group('the Home card', () {
    test('hidden until the short Setup is done', () async {
      await settings.update((s) => s.copyWith(setupDone: false));
      expect(tasks.nextTask, isNull);
    });

    test('shows the tasks in order, one at a time', () async {
      expect(tasks.nextTask, SetupTask.medicines);
      expect(tasks.doneCount, 0);
      expect(tasks.total, 4);
    });

    test('"Mamaya na" moves on for this session only', () async {
      tasks.later();
      expect(tasks.nextTask, SetupTask.family);
      tasks.later();
      tasks.later();
      expect(tasks.nextTask, SetupTask.phoneLock);
      tasks.later();
      expect(tasks.nextTask, isNull, reason: 'all put off: card hidden');

      // Nothing was saved: a new session (app restart) starts over.
      expect((await settingsRepo.load()).setupTasksDone, isEmpty);
      final restarted = SetupTaskController(
        settings: settings,
        medicines: medicines,
        family: family,
        tts: tts,
        feedback: feedback,
        lock: lock,
        clock: clock,
      );
      expect(restarted.nextTask, SetupTask.medicines);
      tasks.reset();
      expect(tasks.nextTask, SetupTask.medicines);
    });

    test('the card is gone once every task is done', () async {
      await settings.update(
        (s) => s.copyWith(setupTasksDone: SetupTask.values.toSet()),
      );
      expect(tasks.nextTask, isNull);
      expect(tasks.doneCount, 4);
    });
  });

  group('medicines (name, times, duration; no dose)', () {
    test('the prompt is spoken and captioned on open', () async {
      await tasks.open(SetupTask.medicines);
      expect(tts.last, ReplyTemplates.setupMedicines);
      expect(tasks.caption, ReplyTemplates.setupMedicines);
    });

    test('a dose in the name is rejected with a spoken explanation', () async {
      await tasks.open(SetupTask.medicines);
      final ok = await tasks.proposeMedicine('Losartan 50mg', const [
        DailyTime(8, 0),
      ], null);
      expect(ok, isFalse);
      expect(tasks.medicineError, ReplyTemplates.medicineDoseRejected);
      expect(tasks.pendingMedicine, isNull);
    });

    test('a time is required and days must be 1 or more', () async {
      expect(await tasks.proposeMedicine('Losartan', const [], 7), isFalse);
      expect(tasks.medicineError, ReplyTemplates.medicineNeedsTime);
      expect(
        await tasks.proposeMedicine('Losartan', const [DailyTime(8, 0)], 0),
        isFalse,
      );
      expect(tasks.medicineError, ReplyTemplates.medicineBadDays);
    });

    test('an empty name uses Lai\'s suggestion from the time', () async {
      await tasks.proposeMedicine('', const [DailyTime(20, 0)], null);
      expect(tasks.pendingMedicine!.name, 'Gamot sa gabi');
    });

    test('repeat-back; Tapos waits for the answer; "Hindi" discards', () async {
      await tasks.open(SetupTask.medicines);
      await tasks.proposeMedicine('Gamot sa umaga', const [DailyTime(8, 0)], 7);
      expect(
        tts.last,
        'Itatala ko po: Gamot sa umaga, tuwing 8:00 ng umaga, sa loob ng 7 '
        'araw. Tama po ba?',
      );
      expect(feedback.played.last, FeedbackPattern.confirm);
      expect(tasks.canFinish, isFalse);
      expect(await tasks.finish(), isFalse);
      await tasks.rejectMedicine();
      expect(tasks.schedules, isEmpty);
      expect(await medicines.listActive(), isEmpty);
    });

    test('"Oo" then Tapos writes schedule and reminders once', () async {
      await tasks.open(SetupTask.medicines);
      await tasks.proposeMedicine('Gamot sa presyon', const [
        DailyTime(8, 0),
        DailyTime(20, 0),
      ], null);
      await tasks.confirmMedicine();
      expect(await medicines.listActive(), isEmpty); // not before Tapos

      expect(await tasks.finish(), isTrue);
      expect(await medicines.listActive(), hasLength(1));
      expect(await medicineReminders(), hasLength(2));
      expect(tts.last, ReplyTemplates.setupTaskDone);
      expect(tasks.active, isNull);
      expect((await settingsRepo.load()).setupTasksDone, {SetupTask.medicines});
      expect(tasks.nextTask, SetupTask.family);
      expect(tasks.doneCount, 1);

      // Opening it again loads the schedule and replaces, not duplicates.
      await tasks.open(SetupTask.medicines);
      expect(tasks.schedules.single.name, 'Gamot sa presyon');
      expect(await tasks.finish(), isTrue);
      expect(await medicines.listActive(), hasLength(1));
      expect(await medicineReminders(), hasLength(2));
    });

    test('"Wala akong gamot" finishes the task with no schedules', () async {
      await tasks.open(SetupTask.medicines);
      expect(await tasks.skipMedicines(), isTrue);
      expect(tts.spoken, contains(ReplyTemplates.noMedicines));
      expect(await medicines.listActive(), isEmpty);
      expect(settings.settings.setupTasksDone, contains(SetupTask.medicines));
    });

    test('Back (close) saves nothing and drops the pending one', () async {
      await tasks.open(SetupTask.medicines);
      await tasks.proposeMedicine('Gamot', const [DailyTime(8, 0)], null);
      tasks.close();
      expect(tasks.pendingMedicine, isNull);
      expect(tasks.nextTask, SetupTask.medicines);
      expect(await medicines.listActive(), isEmpty);
    });
  });

  group('family number and names', () {
    test('optional, but must be valid if given', () async {
      await tasks.open(SetupTask.family);
      tasks.setFamilyPhone('abc');
      expect(tasks.canFinish, isFalse);
      expect(await tasks.finish(), isFalse);
      expect(tasks.phoneError, ReplyTemplates.invalidPhone);
      expect(tts.last, ReplyTemplates.invalidPhone);

      tasks.setFamilyPhone('0917 123 4567');
      tasks.setFamilyName('Ate Liza');
      tasks.setYourName('Rosa Santos');
      expect(await tasks.finish(), isTrue);
      final link = await family.load();
      expect(link.familyPhone, '0917 123 4567');
      expect(link.memberName, 'Ate Liza');
      final saved = await settingsRepo.load();
      expect(saved.seniorName, 'Rosa Santos');
      expect(saved.namesToMask, containsAll(['Ate Liza', 'Rosa Santos']));
      expect(saved.setupTasksDone, {SetupTask.family});
    });

    test('"Wala po akong ilalagay" counts as done', () async {
      await tasks.open(SetupTask.family);
      tasks.setFamilyPhone('abc');
      expect(await tasks.skipFamily(), isTrue);
      expect((await family.load()).familyPhone ?? '', isEmpty);
      expect(settings.settings.setupTasksDone, {SetupTask.family});
    });
  });

  test('practice time is saved with Tapos', () async {
    await tasks.open(SetupTask.practice);
    expect(tts.last, ReplyTemplates.setupPractice);
    tasks.setPracticeTime(17, 30);
    expect(await tasks.finish(), isTrue);
    final saved = await settingsRepo.load();
    expect(saved.practiceTime, '17:30');
    expect(saved.setupTasksDone, {SetupTask.practice});
  });

  group('phone lock', () {
    test('"Ako lang po": nothing is locked and any PIN is deleted', () async {
      lock.pin = '2468';
      await tasks.open(SetupTask.phoneLock);
      expect(tts.last, ReplyTemplates.setupPhone);
      await tasks.setSharedPhone(false);
      expect(await tasks.finish(), isTrue);
      expect(lock.pin, isNull);
      final saved = await settingsRepo.load();
      expect(saved.needsLock, isFalse);
      expect(saved.setupTasksDone, {SetupTask.phoneLock});
    });

    test('shared phone: Tapos saves the PIN once both match', () async {
      await tasks.open(SetupTask.phoneLock);
      await tasks.setSharedPhone(true);
      expect(tasks.lockMethod, LockMethod.pin);
      expect(tts.last, ReplyTemplates.setupLock);

      expect(await tasks.finish(), isFalse); // nothing typed
      expect(tasks.pinError, ReplyTemplates.pinInvalid);

      tasks.setPinDraft('1234');
      tasks.setPinAgainDraft('4321');
      expect(await tasks.finish(), isFalse);
      expect(tasks.pinError, ReplyTemplates.pinMismatch);
      expect(lock.pin, isNull);
      expect(settings.settings.setupTasksDone, isEmpty);

      await tasks.toggleFingerprint();
      tasks.setPinAgainDraft('1234');
      expect(await tasks.finish(), isTrue);
      expect(lock.pin, '1234');
      final saved = await settingsRepo.load();
      expect(saved.lockMethod, LockMethod.fingerprint);
      expect(saved.needsLock, isTrue);
    });

    test('no fingerprint on the phone keeps PIN only', () async {
      lock.fingerprint = false;
      await tasks.open(SetupTask.phoneLock);
      await tasks.setSharedPhone(true);
      await tasks.toggleFingerprint();
      expect(tasks.lockMethod, LockMethod.pin);
      expect(tts.last, ReplyTemplates.fingerprintMissing);
    });
  });

  test('a failed save keeps the task undone and says so', () async {
    await tasks.open(SetupTask.medicines);
    await database.close(); // every write now throws
    expect(await tasks.finish(), isFalse);
    expect(tts.last, ReplyTemplates.settingNotSaved);
    expect(feedback.played.last, FeedbackPattern.error);
    expect(tasks.active, SetupTask.medicines);
    expect(settings.settings.setupTasksDone, isEmpty);
    database = await openTestDatabase(); // for tearDown
  });
}
