import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

void main() {
  late AppDatabase database;
  late SettingsRepository repository;
  late SettingsController controller;
  late FakeTts tts;
  late FakeFeedback feedback;

  setUp(() async {
    database = await openTestDatabase();
    repository = SettingsRepository(database);
    tts = FakeTts();
    feedback = FakeFeedback();
    controller = SettingsController(
      repository,
      await repository.load(),
      tts,
      feedback,
    );
  });

  tearDown(() => database.close());

  test('initial settings are applied to TTS at once (SU-03)', () async {
    await pumpEventQueue();
    expect(tts.applied, isNotNull);
  });

  test('setTextSize clamps, saves and notifies', () async {
    var notified = 0;
    controller.addListener(() => notified++);

    await controller.setTextSize(9);
    expect(controller.textScale, AppSettings.maxTextSize);
    expect((await repository.load()).textSize, AppSettings.maxTextSize);
    expect(notified, 1);
  });

  test('voice settings are clamped, saved and sent to TTS', () async {
    await controller.setSpeechRate(0.01);
    await controller.setPitch(5);
    await controller.setVolume(-1);
    final s = controller.settings;
    expect(s.speechRate, AppSettings.minSpeechRate);
    expect(s.pitch, AppSettings.maxPitch);
    expect(s.volume, 0);
    expect(tts.applied!.speechRate, AppSettings.minSpeechRate);
    expect((await repository.load()).pitch, AppSettings.maxPitch);
  });

  test('vibration toggle reaches the feedback service (SE-01)', () async {
    await controller.setVibration(false);
    expect(feedback.enabled, isFalse);
    expect((await repository.load()).vibrationEnabled, isFalse);
  });

  test('reload picks up changes written elsewhere', () async {
    await repository.save(controller.settings.copyWith(setupDone: true));
    expect(controller.setupDone, isFalse);
    await controller.reload();
    expect(controller.setupDone, isTrue);
  });

  test('setThemeMode saves the look and notifies', () async {
    var notified = 0;
    controller.addListener(() => notified++);

    expect(controller.settings.themeMode, AppThemeMode.system);
    expect(await controller.setThemeMode(AppThemeMode.dark), isTrue);
    expect(controller.settings.themeMode, AppThemeMode.dark);
    expect((await repository.load()).themeMode, AppThemeMode.dark);
    expect(notified, 1);
  });

  test('setThemeMode keeps the old look when saving fails', () async {
    await database.close();
    expect(await controller.setThemeMode(AppThemeMode.dark), isFalse);
    expect(controller.settings.themeMode, AppThemeMode.system);
    database = await openTestDatabase();
  });
}
