import 'package:alalay/config/app_config.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/controllers/setup_controller.dart';
import 'package:alalay/models/app_permission.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/medicine_entry.dart';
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
  late ReminderRepository reminders;
  late SettingsController settings;
  late SetupController setup;
  late FakeTts tts;
  late FakeSpeech speech;
  late FakeFeedback feedback;
  late FakePermissions permissions;
  final clock = FixedClock(DateTime(2026, 11, 23, 10));

  setUp(() async {
    database = await openTestDatabase();
    settingsRepo = SettingsRepository(database);
    reminders = ReminderRepository(database);
    tts = FakeTts();
    speech = FakeSpeech();
    feedback = FakeFeedback();
    permissions = FakePermissions();
    settings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      feedback,
    );
    setup = SetupController(
      settings: settings,
      reminders: reminders,
      tts: tts,
      feedback: feedback,
      speech: speech,
      permissions: permissions,
      clock: clock,
    );
  });

  tearDown(() => database.close());

  Future<void> goTo(SetupStep step) async {
    setup.setConsent(true);
    setup.setFamilyPhone('09171234567');
    while (setup.step != step) {
      await setup.next();
    }
  }

  test('every step prompt is spoken, captioned and vibrated (CC-01)', () async {
    await setup.start();
    expect(tts.last, ReplyTemplates.setupWelcome);
    expect(setup.caption, ReplyTemplates.setupWelcome);
    expect(feedback.played, contains(FeedbackPattern.reply));

    await setup.next();
    expect(setup.step, SetupStep.consent);
    expect(tts.last, ReplyTemplates.setupConsent);
  });

  test('Ulitin and Mas mabagal replay the caption (CC-02)', () async {
    await setup.start();
    await setup.repeatCaption();
    await setup.repeatSlower();
    expect(tts.spoken.sublist(tts.spoken.length - 2), [
      ReplyTemplates.setupWelcome,
      ReplyTemplates.setupWelcome,
    ]);
    expect(tts.slowerFlags.last, isTrue);
  });

  test('language choice is saved; Filipino is the default (SU-01)', () async {
    expect(setup.settings.language, AppLanguage.filipino);
    await setup.chooseLanguage(AppLanguage.english);
    expect((await settingsRepo.load()).language, AppLanguage.english);
    expect(tts.applied!.language, AppLanguage.english);
  });

  test('cannot pass consent or finish without accepting (SU-06)', () async {
    await setup.start();
    await setup.next(); // -> consent
    await setup.next(); // blocked
    expect(setup.step, SetupStep.consent);
    expect(tts.last, ReplyTemplates.setupConsentRequired);
    expect(await setup.finish(), isFalse);
    expect((await settingsRepo.load()).setupDone, isFalse);
  });

  test('reading check sets the app text size (SU-02)', () async {
    await setup.chooseTextSize(1.9);
    expect(settings.textScale, 1.9);
    expect((await settingsRepo.load()).textSize, 1.9);
  });

  test('listening check adjusts, saves and replays the sample (SU-03)',
      () async {
    final before = setup.settings;
    await setup.softer();
    await setup.slower();
    await setup.higherPitch();
    final saved = await settingsRepo.load();
    expect(saved.volume, closeTo(before.volume - SetupController.volumeStep, 1e-9));
    expect(saved.speechRate,
        closeTo(before.speechRate - SetupController.rateStep, 1e-9));
    expect(saved.pitch, closeTo(before.pitch + SetupController.pitchStep, 1e-9));
    expect(tts.applied!.pitch, saved.pitch);
    expect(tts.last, ReplyTemplates.listeningSample);
  });

  group('voice and speech pack check (SU-08)', () {
    test('reports voice and recognizer, asking for the microphone first',
        () async {
      tts.filipinoVoice = false;
      await setup.runVoiceCheck();
      expect(permissions.requested, [AppPermission.microphone]);
      expect(setup.voice.filipinoVoice, isFalse);
      expect(setup.voice.filipinoRecognizer, isTrue);
    });

    test('missing offline pack is detected from the on-device listen',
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
    });

    test('hearing speech on-device means the pack is installed', () async {
      permissions.states[AppPermission.microphone] = PermissionState.granted;
      speech.queue.add(const SpeechResult(text: 'magandang umaga'));
      await setup.testSpeech();
      expect(setup.voice.offlinePack, isTrue);
      expect(setup.heard, 'magandang umaga');
    });

    test('silence leaves the pack unknown and asks to repeat', () async {
      permissions.states[AppPermission.microphone] = PermissionState.granted;
      await setup.testSpeech();
      expect(setup.voice.offlinePack, isNull);
      expect(tts.last, ReplyTemplates.speechNotHeard);
    });
  });

  group('medicines (SU-04, CC-03)', () {
    test('a dose is rejected with a spoken explanation', () async {
      final ok = await setup.proposeMedicine(
        'Losartan 50mg',
        const [DailyTime(8, 0)],
      );
      expect(ok, isFalse);
      expect(setup.medicineError, ReplyTemplates.medicineDoseRejected);
      expect(setup.pendingMedicine, isNull);
    });

    test('repeat-back first; "Hindi" discards; nothing written early',
        () async {
      await goTo(SetupStep.medicines);
      await setup.proposeMedicine('Losartan', const [DailyTime(8, 0)]);
      expect(
        tts.last,
        'Itatala ko po: Losartan, tuwing 8:00 ng umaga. Tama po ba?',
      );
      expect(feedback.played.last, FeedbackPattern.confirm);
      expect(setup.canProceed, isFalse); // must answer first
      await setup.rejectMedicine();
      expect(setup.medicines, isEmpty);
      expect(await reminders.medicineSchedule(), isEmpty);
    });

    test('"Oo" keeps it; finish writes daily reminders once', () async {
      await setup.proposeMedicine(
        'Losartan',
        const [DailyTime(8, 0), DailyTime(20, 0)],
      );
      await setup.confirmMedicine();
      expect(setup.medicines.single.name, 'Losartan');
      expect(await reminders.medicineSchedule(), isEmpty);

      setup.setConsent(true);
      setup.setFamilyPhone('09171234567');
      expect(await setup.finish(), isTrue);
      expect(await reminders.medicineSchedule(), hasLength(2));

      // Running Setup again replaces instead of duplicating.
      expect(await setup.finish(), isTrue);
      expect(await reminders.medicineSchedule(), hasLength(2));
    });

    test('existing schedule is loaded when Setup is reopened', () async {
      await reminders.replaceMedicineSchedule(
        MedicineEntry(name: 'Metformin', times: const [DailyTime(7, 0)])
            .toReminders(clock.now()),
      );
      await setup.start();
      expect(setup.medicines.single.name, 'Metformin');
    });
  });

  test('practice time and family phone are validated and saved (SU-05)',
      () async {
    await goTo(SetupStep.practiceFamily);
    setup.setFamilyPhone('abc');
    setup.setPracticeTime(17, 30);
    await setup.next();
    expect(setup.step, SetupStep.practiceFamily);
    expect(setup.phoneError, ReplyTemplates.invalidPhone);

    setup.setFamilyPhone('0917 123 4567');
    await setup.next();
    expect(setup.step, SetupStep.permissions);
    final saved = await settingsRepo.load();
    expect(saved.familyPhone, '0917 123 4567');
    expect(saved.practiceTime, '17:30');
  });

  group('permissions (SU-07)', () {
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
      expect(setup.permissionState(AppPermission.exactAlarms),
          PermissionState.blocked);
      expect(setup.needsFix, AppPermission.exactAlarms);
      expect(tts.last, ReplyTemplates.permissionDenied);
      await setup.openPhoneSettings();
      expect(permissions.settingsOpened, 1);

      // Granted on the system screen -> refresh clears the fix message.
      permissions.states[AppPermission.exactAlarms] = PermissionState.granted;
      await setup.refreshPermissions();
      expect(setup.needsFix, isNull);
    });
  });

  test('finish stores consent date and form version (SU-06)', () async {
    await goTo(SetupStep.done);
    expect(await setup.finish(), isTrue);
    final saved = await settingsRepo.load();
    expect(saved.setupDone, isTrue);
    expect(saved.consentDate, clock.now());
    expect(saved.consentVersion, AppConfig.consentVersion);
    expect(settings.setupDone, isTrue);
  });
}
