import 'dart:async';

import 'package:alalay/config/app_config.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/controllers/setup_controller.dart';
import 'package:alalay/models/app_permission.dart';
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
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late SettingsRepository settingsRepo;
  late MedicineRepository medicines;
  late ReminderRepository reminders;
  late FamilyRepository family;
  late SettingsController settings;
  late SetupController setup;
  late FakeTts tts;
  late FakeSpeech speech;
  late FakeFeedback feedback;
  late FakePermissions permissions;
  late FakeLock lock;
  final clock = FixedClock(DateTime(2026, 11, 23, 10));

  setUp(() async {
    database = await openTestDatabase();
    settingsRepo = SettingsRepository(database);
    medicines = MedicineRepository(database, clock);
    reminders = ReminderRepository(database, clock);
    family = FamilyRepository(database);
    tts = FakeTts();
    speech = FakeSpeech();
    feedback = FakeFeedback();
    permissions = FakePermissions();
    lock = FakeLock();
    settings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      feedback,
    );
    setup = SetupController(
      settings: settings,
      medicines: medicines,
      family: family,
      tts: tts,
      feedback: feedback,
      speech: speech,
      permissions: permissions,
      lock: lock,
      clock: clock,
    );
  });

  tearDown(() => database.close());

  Future<void> goTo(SetupStep step) async {
    setup.setConsent(true);
    while (setup.step != step) {
      await setup.next();
    }
  }

  Future<List<Reminder>> medicineReminders() async =>
      (await reminders.listPending())
          .where((r) => r.type == ReminderType.medicine)
          .toList();

  test('every step prompt is spoken, captioned and vibrated', () async {
    await setup.start();
    expect(tts.last, ReplyTemplates.setupWelcome);
    expect(setup.caption, ReplyTemplates.setupWelcome);
    expect(feedback.played, contains(FeedbackPattern.reply));

    await setup.next();
    expect(setup.step, SetupStep.phone);
    expect(tts.last, ReplyTemplates.setupPhone);
  });

  test('Ulitin and Mas mabagal replay the caption', () async {
    await setup.start();
    await setup.repeatCaption();
    await setup.repeatSlower();
    expect(tts.spoken.sublist(tts.spoken.length - 2), [
      ReplyTemplates.setupWelcome,
      ReplyTemplates.setupWelcome,
    ]);
    expect(tts.slowerFlags.last, isTrue);
  });

  test('language choice is saved; Filipino is the default', () async {
    expect(setup.settings.language, AppLanguage.filipino);
    await setup.chooseLanguage(AppLanguage.english);
    expect((await settingsRepo.load()).language, AppLanguage.english);
    expect(tts.applied!.language, AppLanguage.english);
  });

  test('cannot pass consent or finish without accepting', () async {
    await setup.start();
    // Consent is the last numbered step (Terms, step 8 of 8).
    while (setup.step != SetupStep.consent) {
      await setup.next();
    }
    await setup.next(); // blocked
    expect(setup.step, SetupStep.consent);
    expect(tts.last, ReplyTemplates.setupConsentRequired);
    expect(await setup.finish(), isFalse);
    expect((await settingsRepo.load()).setupDone, isFalse);
  });

  group('own or shared phone', () {
    test('own phone: nothing is locked', () async {
      await goTo(SetupStep.phone);
      await setup.setSharedPhone(false);
      await setup.next();
      expect(setup.step, SetupStep.reading);
      final saved = await settingsRepo.load();
      expect(saved.sharedPhone, isFalse);
      expect(saved.needsLock, isFalse);
    });

    test(
      'shared phone asks for the PIN at once; Magpatuloy saves it',
      () async {
        await goTo(SetupStep.phone);
        await setup.setSharedPhone(true);
        expect(setup.lockMethod, LockMethod.pin);
        expect(tts.last, ReplyTemplates.setupLock);

        await setup.next(); // nothing typed
        expect(setup.step, SetupStep.phone);
        expect(setup.pinError, ReplyTemplates.pinInvalid);

        setup.setPinDraft('1234');
        setup.setPinAgainDraft('4321');
        await setup.next();
        expect(setup.step, SetupStep.phone);
        expect(setup.pinError, ReplyTemplates.pinMismatch);
        expect(lock.pin, isNull);

        await setup.toggleFingerprint();
        setup.setPinAgainDraft('1234');
        await setup.next();
        expect(setup.step, SetupStep.reading);
        expect(lock.pin, '1234');
        final saved = await settingsRepo.load();
        expect(saved.sharedPhone, isTrue);
        expect(saved.lockMethod, LockMethod.fingerprint);
        expect(saved.needsLock, isTrue);
      },
    );

    test('"Ako lang po" deletes the PIN right away', () async {
      lock.pin = '2468';
      await setup.start(); // loads pinSet from the lock
      await goTo(SetupStep.phone);
      await setup.setSharedPhone(true);
      expect(setup.pinSet, isTrue);
      await setup.setSharedPhone(false);
      expect(lock.pin, isNull);
      expect(setup.pinSet, isFalse);
      expect(setup.lockMethod, LockMethod.none);
    });

    test('no fingerprint on the phone keeps PIN only', () async {
      lock.fingerprint = false;
      await goTo(SetupStep.phone);
      await setup.setSharedPhone(true);
      await setup.toggleFingerprint();
      expect(setup.lockMethod, LockMethod.pin);
      expect(tts.last, ReplyTemplates.fingerprintMissing);
    });
  });

  test('reading check sets the app text size', () async {
    await setup.chooseTextSize(1.2);
    expect(settings.textScale, 1.2);
    expect((await settingsRepo.load()).textSize, 1.2);
  });

  test('the emergency text size waits for an Oo', () async {
    await setup.chooseTextSize(AppSettings.emergencyTextSize);
    expect(setup.pendingEmergencySize, isTrue);
    expect(settings.textScale, AppSettings.defaultTextSize);
    expect(tts.last, ReplyTemplates.largestTextConfirm);

    setup.cancelEmergencySize();
    expect(setup.pendingEmergencySize, isFalse);
    expect(settings.textScale, AppSettings.defaultTextSize);

    await setup.chooseTextSize(AppSettings.emergencyTextSize);
    await setup.confirmEmergencySize();
    expect(setup.pendingEmergencySize, isFalse);
    expect(settings.textScale, AppSettings.emergencyTextSize);
  });

  test('listening presets and the volume slider save and replay', () async {
    await setup.chooseRatePreset(0);
    await setup.choosePitchPreset(2);
    await setup.setVolumeValue(0.5);
    final saved = await settingsRepo.load();
    expect(saved.speechRate, AppSettings.speechRatePresets[0]);
    expect(saved.pitch, AppSettings.pitchPresets[2]);
    expect(saved.volume, 0.5);
    expect(setup.ratePreset, 0);
    expect(setup.pitchPreset, 2);
    expect(tts.spoken, isNotEmpty, reason: 'the sample plays after a preset');
  });

  test('listening check adjusts, saves and replays the sample', () async {
    final before = setup.settings;
    await setup.softer();
    await setup.slower();
    await setup.higherPitch();
    final saved = await settingsRepo.load();
    expect(
      saved.volume,
      closeTo(before.volume - SetupController.volumeStep, 1e-9),
    );
    expect(
      saved.speechRate,
      closeTo(before.speechRate - SetupController.rateStep, 1e-9),
    );
    expect(
      saved.pitch,
      closeTo(before.pitch + SetupController.pitchStep, 1e-9),
    );
    expect(tts.applied!.pitch, saved.pitch);
    expect(tts.last, ReplyTemplates.listeningSample);
  });

  group('voice and speech pack check', () {
    test(
      'reports voice and recognizer, asking for the microphone first',
      () async {
        tts.filipinoVoice = false;
        await setup.runVoiceCheck();
        expect(permissions.requested, [AppPermission.microphone]);
        expect(setup.voice.filipinoVoice, isFalse);
        expect(setup.voice.filipinoRecognizer, isTrue);
      },
    );

    test(
      'missing offline pack is detected from the on-device listen',
      () async {
        permissions.states[AppPermission.microphone] = PermissionState.granted;
        speech.queue.add(
          const SpeechResult(errorCode: 'error_language_unavailable'),
        );
        await setup.testSpeech();
        expect(speech.calls.single.onDevice, isTrue);
        expect(speech.calls.single.localeId, 'fil-PH');
        expect(setup.voice.offlinePack, isFalse);
        expect(tts.last, ReplyTemplates.speechPackMissing);
      },
    );

    test('hearing speech on-device means the pack is installed', () async {
      permissions.states[AppPermission.microphone] = PermissionState.granted;
      speech.queue.add(const SpeechResult(text: 'magandang umaga'));
      await setup.testSpeech();
      expect(setup.voice.offlinePack, isTrue);
      expect(setup.heard, 'magandang umaga');
    });
  });

  group('medicine schedules (name, times, duration; no dose)', () {
    test('a dose in the name is rejected with a spoken explanation', () async {
      final ok = await setup.proposeMedicine('Losartan 50mg', const [
        DailyTime(8, 0),
      ], null);
      expect(ok, isFalse);
      expect(setup.medicineError, ReplyTemplates.medicineDoseRejected);
      expect(setup.pendingMedicine, isNull);
    });

    test('a time is required and days must be 1 or more', () async {
      expect(await setup.proposeMedicine('Losartan', const [], 7), isFalse);
      expect(setup.medicineError, ReplyTemplates.medicineNeedsTime);
      expect(
        await setup.proposeMedicine('Losartan', const [DailyTime(8, 0)], 0),
        isFalse,
      );
      expect(setup.medicineError, ReplyTemplates.medicineBadDays);
    });

    test('an empty name uses Lai\'s suggestion from the time', () async {
      await setup.proposeMedicine('', const [DailyTime(20, 0)], null);
      expect(setup.pendingMedicine!.name, 'Gamot sa gabi');
    });

    test('repeat-back with the duration; "Hindi" discards', () async {
      await goTo(SetupStep.medicines);
      await setup.proposeMedicine('Gamot sa umaga', const [DailyTime(8, 0)], 7);
      expect(
        tts.last,
        'Itatala ko po: Gamot sa umaga, tuwing 8:00 ng umaga, sa loob ng 7 '
        'araw. Tama po ba?',
      );
      expect(feedback.played.last, FeedbackPattern.confirm);
      expect(setup.canProceed, isFalse); // must answer first
      await setup.rejectMedicine();
      expect(setup.schedules, isEmpty);
      expect(await medicines.listActive(), isEmpty);
    });

    test('"Oo" keeps it; finish writes schedule and reminders once', () async {
      await setup.proposeMedicine('Gamot sa presyon', const [
        DailyTime(8, 0),
        DailyTime(20, 0),
      ], null);
      await setup.confirmMedicine();
      expect(setup.schedules.single.isMaintenance, isTrue);
      expect(await medicines.listActive(), isEmpty); // not before finish

      setup.setConsent(true);
      expect(await setup.finish(), isTrue);
      expect(await medicines.listActive(), hasLength(1));
      expect(await medicineReminders(), hasLength(2));

      // Running Setup again replaces instead of duplicating.
      expect(await setup.finish(), isTrue);
      expect(await medicines.listActive(), hasLength(1));
      expect(await medicineReminders(), hasLength(2));
    });

    test('"Wala akong gamot" skips the step with no schedules', () async {
      await goTo(SetupStep.medicines);
      await setup.skipMedicines();
      expect(setup.step, SetupStep.practice);
      expect(tts.spoken, contains(ReplyTemplates.noMedicines));
      expect(setup.schedules, isEmpty);
    });

    test(
      'Susunod during the "Wala akong gamot" reply does not skip a step',
      () async {
        await goTo(SetupStep.medicines);
        final held = tts.hold = Completer<void>();
        final skipping = setup.skipMedicines(); // reply still playing
        tts.hold = null;
        await setup.next(); // the senior taps Susunod meanwhile
        expect(setup.step, SetupStep.practice);
        held.complete(); // the reply ends (or is cut off) late
        await skipping;
        expect(setup.step, SetupStep.practice);
      },
    );

    test('existing schedules load when Setup is reopened', () async {
      await medicines.add(
        Medicine.forDays(
          name: 'Metformin',
          times: const [DailyTime(7, 0)],
          start: clock.now(),
          days: 30,
        ),
      );
      await setup.start();
      expect(setup.schedules.single.name, 'Metformin');
    });
  });

  test('practice time is saved', () async {
    await goTo(SetupStep.practice);
    setup.setPracticeTime(17, 30);
    await setup.next();
    expect(setup.step, SetupStep.family);
    expect((await settingsRepo.load()).practiceTime, '17:30');
  });

  test('family number is optional but must be valid if given', () async {
    await goTo(SetupStep.family);
    await setup.next(); // empty is fine
    expect(setup.step, SetupStep.voiceCheck);
    await setup.back();

    setup.setFamilyPhone('abc');
    await setup.next();
    expect(setup.step, SetupStep.family);
    expect(setup.phoneError, ReplyTemplates.invalidPhone);

    setup.setFamilyPhone('0917 123 4567');
    setup.setFamilyName('Ate Liza');
    setup.setYourName('Rosa Santos');
    await setup.next();
    expect(setup.step, SetupStep.voiceCheck);
    expect(await setup.finish(), isTrue);
    final link = await family.load();
    expect(link.familyPhone, '0917 123 4567');
    expect(link.memberName, 'Ate Liza');
    expect(
      (await settingsRepo.load()).namesToMask,
      containsAll(['Ate Liza', 'Rosa Santos']),
    );
  });

  group('permissions', () {
    test('each request speaks its Filipino reason first', () async {
      await goTo(SetupStep.permissions);
      for (final p in AppPermission.values) {
        await setup.requestPermission(p);
        expect(tts.spoken, contains(SetupController.reasonFor(p)));
        expect(setup.permissionState(p), PermissionState.granted);
      }
      expect(permissions.requested, AppPermission.values);
    });

    test('a denied permission explains how to fix it', () async {
      permissions.refuse.add(AppPermission.exactAlarms);
      await goTo(SetupStep.permissions);
      await setup.requestPermission(AppPermission.exactAlarms);
      expect(
        setup.permissionState(AppPermission.exactAlarms),
        PermissionState.blocked,
      );
      expect(setup.needsFix, AppPermission.exactAlarms);
      expect(tts.last, ReplyTemplates.permissionDenied);
      await setup.openPhoneSettings();
      expect(permissions.settingsOpened, 1);

      permissions.states[AppPermission.exactAlarms] = PermissionState.granted;
      await setup.refreshPermissions();
      expect(setup.needsFix, isNull);
    });
  });

  test('finish stores consent date and form version', () async {
    await goTo(SetupStep.done);
    expect(await setup.finish(), isTrue);
    final saved = await settingsRepo.load();
    expect(saved.setupDone, isTrue);
    expect(saved.consentDate, clock.now());
    expect(saved.consentVersion, AppConfig.consentVersion);
    expect(settings.setupDone, isTrue);
  });

  test('reset starts Setup again from the first step', () async {
    await goTo(SetupStep.family);
    setup.setFamilyPhone('09171234567');
    setup.reset();
    expect(setup.step, SetupStep.language);
    expect(setup.familyPhone, isEmpty);
    expect(setup.schedules, isEmpty);
  });
}
