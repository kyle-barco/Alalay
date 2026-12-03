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

  group('offline model', () {
    late FakeLocalLlm model;
    late SettingsController withModel;

    setUp(() async {
      model = FakeLocalLlm(isInstalled: false);
      withModel = SettingsController(
        repository,
        await repository.load(),
        tts,
        feedback,
        local: model,
      );
      await pumpEventQueue();
    });

    test('starts as not installed and available', () {
      expect(withModel.modelAvailable, isTrue);
      expect(withModel.modelInstalled, isFalse);
      expect(withModel.modelDownloading, isFalse);
    });

    test('a download reports progress and ends installed', () async {
      final progress = <double>[];
      withModel.addListener(() => progress.add(withModel.modelProgress));
      expect(await withModel.downloadModel(), isTrue);
      expect(withModel.modelInstalled, isTrue);
      expect(withModel.modelDownloading, isFalse);
      expect(withModel.modelFailed, isFalse);
      expect(progress, contains(0.5));
    });

    test('a failed download is flagged and tried again cleanly', () async {
      model.downloadResult = false;
      expect(await withModel.downloadModel(), isFalse);
      expect(withModel.modelInstalled, isFalse);
      expect(withModel.modelFailed, isTrue);

      model.downloadResult = true;
      expect(await withModel.downloadModel(), isTrue);
      expect(withModel.modelFailed, isFalse);
    });

    test('a download that throws is caught', () async {
      model.shouldThrow = true;
      expect(await withModel.downloadModel(), isFalse);
      expect(withModel.modelFailed, isTrue);
      expect(withModel.modelDownloading, isFalse);
    });

    test('remove deletes the model', () async {
      await withModel.downloadModel();
      await withModel.removeModel();
      expect(model.removals, 1);
      expect(withModel.modelInstalled, isFalse);
    });

    test('nothing to download without a model URL', () async {
      final none = SettingsController(
        repository,
        await repository.load(),
        tts,
        feedback,
      );
      expect(none.modelAvailable, isFalse);
      expect(await none.downloadModel(), isFalse);
    });
  });
}
