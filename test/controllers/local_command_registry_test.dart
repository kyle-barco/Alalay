import 'package:alalay/controllers/local_command_registry.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/offline_command.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

class _FailingSettingsRepository extends SettingsRepository {
  _FailingSettingsRepository(super.db);

  @override
  Future<AppSettings> save(AppSettings settings) =>
      Future.error(StateError('disk full'));
}

void main() {
  late AppDatabase database;
  late SettingsRepository settingsRepo;
  late SettingsController settings;
  late FakeTts tts;
  late FakeFeedback feedback;
  late List<AppScreen> openedScreens;
  late int backCount;
  late LocalCommandRegistry registry;

  setUp(() async {
    database = await openTestDatabase();
    settingsRepo = SettingsRepository(database);
    tts = FakeTts();
    feedback = FakeFeedback();
    settings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      feedback,
    );
    openedScreens = [];
    backCount = 0;
    registry = LocalCommandRegistry(
      settings: settings,
      onOpenScreen: openedScreens.add,
      onNavigateBack: () => backCount++,
    );
  });

  tearDown(() => database.close());

  test('text size increase, decrease, limits, and reset persist', () async {
    expect(settings.textScale, AppSettings.defaultTextSize); // 1.0

    final up = await registry.execute(AppCommandIntent.increaseTextSize);
    expect(up.executed, isTrue);
    expect(up.reply, ReplyTemplates.cmdTextBigger);
    expect(settings.textScale, 1.4);

    // Already at largest preset (1.4): inform senior.
    final atMax = await registry.execute(AppCommandIntent.increaseTextSize);
    expect(atMax.executed, isTrue);
    expect(atMax.reply, ReplyTemplates.cmdTextAtMax);
    expect(settings.textScale, 1.4);

    final down1 = await registry.execute(AppCommandIntent.decreaseTextSize);
    expect(down1.reply, ReplyTemplates.cmdTextSmaller);
    expect(settings.textScale, 1.0);

    final down2 = await registry.execute(AppCommandIntent.decreaseTextSize);
    expect(down2.reply, ReplyTemplates.cmdTextSmaller);
    expect(settings.textScale, 0.85);

    final atMin = await registry.execute(AppCommandIntent.decreaseTextSize);
    expect(atMin.reply, ReplyTemplates.cmdTextAtMin);
    expect(settings.textScale, 0.85);

    final reset = await registry.execute(AppCommandIntent.resetTextSize);
    expect(reset.reply, ReplyTemplates.cmdTextReset);
    expect(settings.textScale, AppSettings.defaultTextSize);

    // Verify persistence across reload.
    final reloaded = await settingsRepo.load();
    expect(reloaded.textSize, AppSettings.defaultTextSize);
  });

  test('light mode and dark mode update settings and persist', () async {
    final light = await registry.execute(AppCommandIntent.setLightMode);
    expect(light.executed, isTrue);
    expect(light.reply, ReplyTemplates.cmdLightMode);
    expect(settings.settings.themeMode, AppThemeMode.light);
    expect((await settingsRepo.load()).themeMode, AppThemeMode.light);

    final dark = await registry.execute(AppCommandIntent.setDarkMode);
    expect(dark.executed, isTrue);
    expect(dark.reply, ReplyTemplates.cmdDarkMode);
    expect(settings.settings.themeMode, AppThemeMode.dark);
    expect((await settingsRepo.load()).themeMode, AppThemeMode.dark);
  });

  test('TTS volume steps, limits, and reset update TtsService', () async {
    // Default volume is 1.0 (max preset).
    final atMax = await registry.execute(AppCommandIntent.increaseTtsVolume);
    expect(atMax.reply, ReplyTemplates.cmdVolumeAtMax);
    expect(settings.settings.volume, 1.0);

    final down1 = await registry.execute(AppCommandIntent.decreaseTtsVolume);
    expect(down1.reply, ReplyTemplates.cmdVolumeDown);
    expect(settings.settings.volume, 0.7);
    expect(tts.applied?.volume, 0.7);

    final down2 = await registry.execute(AppCommandIntent.decreaseTtsVolume);
    expect(down2.reply, ReplyTemplates.cmdVolumeDown);
    expect(settings.settings.volume, 0.4);

    final atMin = await registry.execute(AppCommandIntent.decreaseTtsVolume);
    expect(atMin.reply, ReplyTemplates.cmdVolumeAtMin);

    final up = await registry.execute(AppCommandIntent.increaseTtsVolume);
    expect(up.reply, ReplyTemplates.cmdVolumeUp);
    expect(settings.settings.volume, 0.7);

    final reset = await registry.execute(AppCommandIntent.resetTtsVolume);
    expect(reset.reply, ReplyTemplates.cmdVolumeReset);
    expect(settings.settings.volume, AppSettings.defaultVolume);
    expect(tts.applied?.volume, AppSettings.defaultVolume);
  });

  test('TTS speed steps, limits, and reset update TtsService', () async {
    // Default speechRate is 0.45 (middle preset).
    final up = await registry.execute(AppCommandIntent.increaseTtsSpeed);
    expect(up.reply, ReplyTemplates.cmdSpeedUp);
    expect(settings.settings.speechRate, 0.6);
    expect(tts.applied?.speechRate, 0.6);

    final atMax = await registry.execute(AppCommandIntent.increaseTtsSpeed);
    expect(atMax.reply, ReplyTemplates.cmdSpeedAtMax);

    final down1 = await registry.execute(AppCommandIntent.decreaseTtsSpeed);
    expect(down1.reply, ReplyTemplates.cmdSpeedDown);
    expect(settings.settings.speechRate, 0.45);

    final down2 = await registry.execute(AppCommandIntent.decreaseTtsSpeed);
    expect(down2.reply, ReplyTemplates.cmdSpeedDown);
    expect(settings.settings.speechRate, 0.3);

    final atMin = await registry.execute(AppCommandIntent.decreaseTtsSpeed);
    expect(atMin.reply, ReplyTemplates.cmdSpeedAtMin);

    final reset = await registry.execute(AppCommandIntent.resetTtsSpeed);
    expect(reset.reply, ReplyTemplates.cmdSpeedReset);
    expect(settings.settings.speechRate, AppSettings.defaultSpeechRate);
  });

  test('navigation intents invoke screen and back callbacks', () async {
    expect(
      (await registry.execute(AppCommandIntent.navigateHome)).reply,
      ReplyTemplates.cmdNavHome,
    );
    expect(
      (await registry.execute(AppCommandIntent.navigatePaalala)).reply,
      ReplyTemplates.cmdNavPaalala,
    );
    expect(
      (await registry.execute(AppCommandIntent.navigateSanayin)).reply,
      ReplyTemplates.cmdNavSanayin,
    );
    expect(
      (await registry.execute(AppCommandIntent.navigateMagsalita)).reply,
      ReplyTemplates.cmdNavMagsalita,
    );
    expect(
      (await registry.execute(AppCommandIntent.navigateLai)).reply,
      ReplyTemplates.cmdNavLai,
    );
    expect(
      (await registry.execute(AppCommandIntent.navigateSettings)).reply,
      ReplyTemplates.cmdNavSettings,
    );
    expect(
      (await registry.execute(AppCommandIntent.navigateBack)).reply,
      ReplyTemplates.cmdNavBack,
    );

    expect(openedScreens, [
      AppScreen.home,
      AppScreen.paalala,
      AppScreen.sanayin,
      AppScreen.lai,
      AppScreen.lai,
      AppScreen.settings,
    ]);
    expect(backCount, 1);
  });

  test('save failure does not announce false success', () async {
    final failingSettings = SettingsController(
      _FailingSettingsRepository(database),
      const AppSettings(),
      tts,
      feedback,
    );
    final failingRegistry = LocalCommandRegistry(
      settings: failingSettings,
      onOpenScreen: (_) {},
      onNavigateBack: () {},
    );

    final textRes = await failingRegistry.execute(
      AppCommandIntent.increaseTextSize,
    );
    expect(textRes.executed, isFalse);
    expect(textRes.isError, isTrue);
    expect(textRes.reply, ReplyTemplates.settingNotSaved);

    final themeRes = await failingRegistry.execute(
      AppCommandIntent.setLightMode,
    );
    expect(themeRes.executed, isFalse);
    expect(themeRes.isError, isTrue);
    expect(themeRes.reply, ReplyTemplates.settingNotSaved);
  });
}
