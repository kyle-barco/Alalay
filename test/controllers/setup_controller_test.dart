import 'package:alalay/config/app_config.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/controllers/setup_controller.dart';
import 'package:alalay/models/app_permission.dart';
import 'package:alalay/models/app_settings.dart';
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
      tts: tts,
      feedback: feedback,
      speech: speech,
      permissions: permissions,
      clock: clock,
    );
  });

  tearDown(() => database.close());

  /// The permissions step cannot be passed until these are granted.
  void grantRequired() {
    for (final p in SetupController.requiredPermissions) {
      permissions.states[p] = PermissionState.granted;
    }
  }

  Future<void> goTo(SetupStep step) async {
    setup.setConsent(true);
    grantRequired();
    while (setup.step != step) {
      await setup.next();
    }
  }

  group('on an iPhone', () {
    const androidOnly = {
      AppPermission.exactAlarms,
      AppPermission.batteryExemption,
      AppPermission.fullScreenAlerts,
    };

    test('the permissions step hides Android-only rows', () {
      permissions.notOnThisPhone.addAll(androidOnly);
      expect(setup.shownPermissions, [
        AppPermission.microphone,
        AppPermission.notifications,
        AppPermission.camera,
      ]);
    });

    test('microphone and notifications are enough to go on', () async {
      permissions.notOnThisPhone.addAll(androidOnly);
      await setup.refreshPermissions();
      expect(setup.requiredPermissionsGranted, isFalse);
      permissions.states[AppPermission.microphone] = PermissionState.granted;
      permissions.states[AppPermission.notifications] = PermissionState.granted;
      await setup.refreshPermissions();
      expect(setup.requiredPermissionsGranted, isTrue);
    });

    test('an Android phone still shows every row', () {
      expect(setup.shownPermissions, SetupController.permissionOrder);
    });
  });

  test('every step prompt is spoken, captioned and vibrated', () async {
    await setup.start();
    expect(tts.last, ReplyTemplates.setupWelcome);
    expect(setup.caption, ReplyTemplates.setupWelcome);
    expect(feedback.played, contains(FeedbackPattern.reply));

    await setup.next();
    expect(setup.step, SetupStep.permissions);
    expect(tts.last, ReplyTemplates.setupPermissions);
  });

  test('the short Setup: five numbered steps, permissions first', () async {
    expect(SetupStep.values, [
      SetupStep.language,
      SetupStep.permissions,
      SetupStep.reading,
      SetupStep.listening,
      SetupStep.downloads,
      SetupStep.consent,
      SetupStep.done,
    ]);
    expect(setup.stepCount, 5);
    final numbers = <int>[];
    setup.setConsent(true);
    grantRequired();
    while (setup.step != SetupStep.done) {
      numbers.add(setup.stepNumber);
      await setup.next();
    }
    expect(numbers, [0, 1, 2, 3, 4, 5]);
    expect(tts.spoken, contains(ReplyTemplates.setupDownloads));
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
    grantRequired();
    // Consent is the last numbered step (Terms, step 5 of 5).
    while (setup.step != SetupStep.consent) {
      await setup.next();
    }
    await setup.next(); // blocked
    expect(setup.step, SetupStep.consent);
    expect(tts.last, ReplyTemplates.setupConsentRequired);
    expect(await setup.finish(), isFalse);
    expect((await settingsRepo.load()).setupDone, isFalse);
  });

  test('reading check sets the app text size', () async {
    await setup.chooseTextSize(1.2);
    expect(settings.textScale, 1.2);
    expect((await settingsRepo.load()).textSize, 1.2);
  });

  test(
    'the reading check offers three sizes and applies each at once',
    () async {
      expect(SetupController.readingOptions, [0.85, 1.0, 1.4]);
      for (final size in SetupController.readingOptions) {
        await setup.chooseTextSize(size);
        expect(settings.textScale, size);
        expect(setup.chosenTextSize, size);
      }
    },
  );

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
      expect(setup.voice.filipinoRecognizer, isTrue);
      expect(setup.heard, 'magandang umaga');
      expect(setup.testingSpeech, isFalse);
    });

    test('uses online recognition when offline pack is known absent and preserves offlinePack=false', () async {
      permissions.states[AppPermission.microphone] = PermissionState.granted;
      speech.filipinoLocale = true;
      speech.offlineInstalled = false;
      await setup.runVoiceCheck();
      expect(setup.voice.filipinoRecognizer, isTrue);
      expect(setup.voice.offlinePack, isFalse);

      speech.queue.add(const SpeechResult(text: 'magandang umaga'));
      await setup.testSpeech();
      expect(speech.calls.single.onDevice, isFalse);
      expect(speech.calls.single.localeId, 'fil-PH');
      expect(setup.heard, 'magandang umaga');
      expect(setup.voice.offlinePack, isFalse);
      expect(tts.last, ReplyTemplates.speechTestHeard('magandang umaga'));
    });

    test(
      'distinguishes silence timeout from no-match and recognizer errors',
      () async {
        permissions.states[AppPermission.microphone] = PermissionState.granted;
        speech.offlineInstalled = false;

        // Genuine silence timeout -> "Andyan pa po ba kayo?"
        speech.queue.add(const SpeechResult(errorCode: 'error_speech_timeout'));
        await setup.testSpeech();
        expect(tts.last, ReplyTemplates.stillThere(AppLanguage.filipino));
        expect(setup.testingSpeech, isFalse);

        // Unrecognized speech -> speechNotHeard (NOT inactivity prompt)
        speech.queue.add(const SpeechResult(errorCode: 'error_no_match'));
        await setup.testSpeech();
        expect(tts.last, ReplyTemplates.speechNotHeard);
        expect(setup.testingSpeech, isFalse);

        // Recognizer error -> speechNotHeard (NOT inactivity prompt)
        speech.queue.add(const SpeechResult(errorCode: 'error_audio_error'));
        await setup.testSpeech();
        expect(tts.last, ReplyTemplates.speechNotHeard);
        expect(setup.testingSpeech, isFalse);

        // User can retry and succeed immediately afterward
        speech.queue.add(const SpeechResult(text: 'kumusta po'));
        await setup.testSpeech();
        expect(setup.heard, 'kumusta po');
        expect(tts.last, ReplyTemplates.speechTestHeard('kumusta po'));
        expect(setup.testingSpeech, isFalse);
      },
    );

    test('denied microphone permission does not start speech test', () async {
      permissions.states[AppPermission.microphone] = PermissionState.denied;
      permissions.deny.add(AppPermission.microphone);
      await setup.testSpeech();
      expect(speech.calls, isEmpty);
      expect(setup.testingSpeech, isFalse);
    });

    test('offline fallback failure in airplane mode keeps filipinoRecognizer true and reports missing pack', () async {
      permissions.states[AppPermission.microphone] = PermissionState.granted;
      speech.filipinoLocale = true;
      speech.offlineInstalled = false;
      await setup.runVoiceCheck();
      expect(setup.voice.filipinoRecognizer, isTrue);
      expect(setup.voice.offlinePack, isFalse);

      // Online listen falls back internally to on-device and reports missing pack
      speech.queue.add(
        const SpeechResult(
          errorCode: 'error_language_unavailable',
          usedOnDevice: true,
        ),
      );
      await setup.testSpeech();
      expect(setup.voice.filipinoRecognizer, isTrue);
      expect(setup.voice.offlinePack, isFalse);
      expect(tts.last, ReplyTemplates.speechPackMissing);
    });

    test('offline fallback failure in airplane mode keeps filipinoRecognizer true and reports missing pack', () async {
      permissions.states[AppPermission.microphone] = PermissionState.granted;
      speech.filipinoLocale = true;
      speech.offlineInstalled = false;
      await setup.runVoiceCheck();
      expect(setup.voice.filipinoRecognizer, isTrue);
      expect(setup.voice.offlinePack, isFalse);

      // Online listen falls back internally to on-device and reports missing pack
      speech.queue.add(
        const SpeechResult(
          errorCode: 'error_language_unavailable',
          usedOnDevice: true,
        ),
      );
      await setup.testSpeech();
      expect(setup.voice.filipinoRecognizer, isTrue);
      expect(setup.voice.offlinePack, isFalse);
      expect(tts.last, ReplyTemplates.speechPackMissing);
    });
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

    test('Susunod stays off until every required permission is granted, '
        'optional ones do not block', () async {
      await setup.next(); // permissions, nothing granted yet
      expect(setup.step, SetupStep.permissions);
      expect(setup.canProceed, isFalse);
      expect(setup.forwardEnabled, isFalse);

      await setup.next();
      expect(setup.step, SetupStep.permissions);
      expect(tts.last, ReplyTemplates.setupPermissionsRequired);

      for (final p in SetupController.requiredPermissions) {
        expect(setup.forwardEnabled, isFalse);
        await setup.togglePermission(p);
      }
      expect(setup.isGranted(AppPermission.camera), isFalse);
      expect(setup.isGranted(AppPermission.fullScreenAlerts), isFalse);
      expect(setup.forwardEnabled, isTrue);
      await setup.next();
      expect(setup.step, SetupStep.reading);
    });

    test(
      'the checkbox spins while asking, then stops, even when denied',
      () async {
        permissions.refuse.add(AppPermission.microphone);
        await setup.next();
        final seen = <AppPermission?>[];
        setup.addListener(() => seen.add(setup.requesting));
        await setup.requestPermission(AppPermission.microphone);
        expect(seen.first, AppPermission.microphone);
        expect(setup.requesting, isNull);
        expect(setup.isGranted(AppPermission.microphone), isFalse);
      },
    );

    test('rows tapped while another is loading wait their turn', () async {
      await setup.next();
      final first = setup.togglePermission(AppPermission.microphone);
      final second = setup.togglePermission(AppPermission.notifications);
      final again = setup.togglePermission(AppPermission.notifications);
      expect(setup.isPending(AppPermission.microphone), isTrue);
      expect(setup.isPending(AppPermission.notifications), isTrue);
      await Future.wait([first, second, again]);
      expect(permissions.requested, [
        AppPermission.microphone,
        AppPermission.notifications,
      ]);
      expect(setup.isGranted(AppPermission.notifications), isTrue);
      expect(setup.isPending(AppPermission.notifications), isFalse);
    });

    test(
      'tapping a blocked row opens Settings; a granted row does nothing',
      () async {
        permissions.refuse.add(AppPermission.notifications);
        await setup.next();
        await setup.togglePermission(AppPermission.notifications);
        expect(
          setup.permissionState(AppPermission.notifications),
          PermissionState.blocked,
        );
        expect(permissions.settingsOpened, 1);
        await setup.togglePermission(AppPermission.notifications);
        expect(permissions.settingsOpened, 2);
        expect(permissions.requested, [AppPermission.notifications]);

        await setup.togglePermission(AppPermission.camera);
        final asked = permissions.requested.length;
        await setup.togglePermission(AppPermission.camera);
        expect(permissions.requested.length, asked);
      },
    );

    test('a denied permission explains how to fix it', () async {
      permissions.deny.add(AppPermission.exactAlarms);
      await goTo(SetupStep.permissions);
      await setup.requestPermission(AppPermission.exactAlarms);
      expect(
        setup.permissionState(AppPermission.exactAlarms),
        PermissionState.denied,
      );
      expect(setup.needsFix, AppPermission.exactAlarms);
      expect(tts.last, ReplyTemplates.permissionDenied);
      expect(permissions.settingsOpened, 0);
      await setup.openPhoneSettings();
      expect(permissions.settingsOpened, 1);

      permissions.states[AppPermission.exactAlarms] = PermissionState.granted;
      await setup.refreshPermissions();
      expect(setup.needsFix, isNull);
    });
  });

  test('a permission Android no longer asks for opens Settings at once '
      '(camera after Do not allow)', () async {
    permissions.refuse.add(AppPermission.camera);
    await goTo(SetupStep.permissions);
    await setup.togglePermission(AppPermission.camera);
    expect(
      setup.permissionState(AppPermission.camera),
      PermissionState.blocked,
    );
    expect(tts.spoken, contains(ReplyTemplates.permissionBlocked));
    expect(permissions.settingsOpened, 1);
    expect(setup.requesting, isNull);
  });

  test('finish stores consent date and form version', () async {
    await goTo(SetupStep.done);
    expect(await setup.finish(), isTrue);
    final saved = await settingsRepo.load();
    expect(saved.setupDone, isTrue);
    // The personal tasks are left for the Home cards.
    expect(saved.setupTasksDone, isEmpty);
    expect(saved.consentDate, clock.now());
    expect(saved.consentVersion, AppConfig.consentVersion);
    expect(settings.setupDone, isTrue);
  });

  test('reset starts Setup again from the first step', () async {
    await goTo(SetupStep.listening);
    setup.reset();
    expect(setup.step, SetupStep.language);
  });
}
