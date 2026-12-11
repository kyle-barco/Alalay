import 'package:alalay/config/prompts.dart';
import 'package:alalay/controllers/lai_controller.dart';
import 'package:alalay/controllers/paalala_controller.dart';
import 'package:alalay/controllers/settings_controller.dart';
import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/document_answer.dart';
import 'package:alalay/models/parsed_intent.dart';
import 'package:alalay/repositories/chat_repository.dart';
import 'package:alalay/repositories/family_repository.dart';
import 'package:alalay/repositories/medicine_repository.dart';
import 'package:alalay/repositories/memory_repository.dart';
import 'package:alalay/repositories/reminder_repository.dart';
import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/ai/ai_service.dart';
import 'package:alalay/services/ai/gemini_client.dart';
import 'package:alalay/services/clock.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/nlp/date_parser.dart';
import 'package:alalay/services/nlp/offline_command_engine.dart';
import 'package:alalay/services/nlp/offline_intent_parser.dart';
import 'package:alalay/services/nlp/safety_rules.dart';
import 'package:alalay/services/nlp/synonyms.dart';
import 'package:alalay/services/nlp/text_matcher.dart';
import 'package:alalay/services/speech_service.dart';
import 'package:alalay/utils/reply_templates.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../helpers/test_database.dart';

class _SpyAiService implements AiService {
  static const String everydayReply = 'Ang Light Mode po ay maliwanag na tema.';
  int extractCalls = 0;
  int everydayCalls = 0;

  @override
  AiFailure? get lastFailure => null;

  @override
  Future<bool> reachable() async => true;

  @override
  Future<ParsedIntent?> extractIntent(IntentRequest request) async {
    extractCalls++;
    return ParsedIntent(
      intent: IntentType.everydayQuestion,
      originalText: request.transcript,
      path: IntentPath.ai,
    );
  }

  @override
  Future<String?> phraseEverydayReply(
    String question, {
    List<GeminiTurn> history = const [],
  }) async {
    everydayCalls++;
    return everydayReply;
  }

  @override
  Future<AiDocumentAnswer?> answerDocumentQuestion(
    String ocrText,
    String question,
  ) async => null;
}

void main() {
  late AppDatabase database;
  late SettingsRepository settingsRepo;
  late SettingsController settings;
  late FakeTts tts;
  late FakeSpeech speech;
  late FakeFeedback feedback;
  late _SpyAiService spyAi;
  late LaiController lai;
  final clock = FixedClock(DateTime(2026, 12, 11, 10));

  Future<LaiController> buildLai({
    required SettingsController settingsController,
    AiService? ai,
  }) async {
    const matcher = TextMatcher();
    final memories = MemoryRepository(database, Synonyms(matcher), matcher);
    final reminders = ReminderRepository(database, clock);
    final paalala = PaalalaController(
      reminders: reminders,
      medicines: MedicineRepository(database, clock),
      notifications: FakeNotifications(),
      settings: settingsController,
      speech: speech,
      tts: tts,
      feedback: feedback,
      clock: clock,
    );
    return LaiController(
      memories: memories,
      reminders: reminders,
      family: FamilyRepository(database),
      chat: ChatRepository(database),
      settings: settingsController,
      paalala: paalala,
      permissions: FakePermissions(),
      speech: speech,
      calls: FakeCalls(),
      safety: const SafetyRules(),
      parser: const OfflineIntentParser(DateParser()),
      commandEngine: const OfflineCommandEngine(matcher),
      clock: clock,
      tts: tts,
      feedback: feedback,
      ai: ai ?? spyAi,
    );
  }

  setUp(() async {
    database = await openTestDatabase();
    settingsRepo = SettingsRepository(database);
    tts = FakeTts();
    speech = FakeSpeech();
    feedback = FakeFeedback();
    spyAi = _SpyAiService();
    settings = SettingsController(
      settingsRepo,
      await settingsRepo.load(),
      tts,
      feedback,
    );
    lai = await buildLai(settingsController: settings);
  });

  tearDown(() => database.close());

  test(
    '1 & 2: typed and STT text-size commands mutate settings without Gemini',
    () async {
      // Typed: increase text size (1.0 -> 1.4).
      await lai.send('Lakihan ang sulat.');
      expect(settings.textScale, 1.4);
      expect(lai.messages.last.text, ReplyTemplates.cmdTextBigger);
      expect(tts.spoken.last, ReplyTemplates.cmdTextBigger);
      expect(spyAi.extractCalls, 0);

      // STT: decrease text size (1.4 -> 1.0).
      speech.queue.add(const SpeechResult(text: 'Paliitin ang text.'));
      await lai.listen();
      expect(settings.textScale, 1.0);
      expect(lai.messages.last.text, ReplyTemplates.cmdTextSmaller);
      expect(spyAi.extractCalls, 0);

      // Wake-word prefixed spoken command.
      speech.queue.add(const SpeechResult(text: 'Lai, lakihan ang sulat.'));
      await lai.listen();
      expect(settings.textScale, 1.4);
      expect(spyAi.extractCalls, 0);
    },
  );

  test(
    '3 & 4: Light Mode and Dark Mode commands update theme without Gemini',
    () async {
      await lai.send('Lai, paki-linawan ang screen.');
      expect(settings.settings.themeMode, AppThemeMode.light);
      expect(lai.messages.last.text, ReplyTemplates.cmdLightMode);
      expect(spyAi.extractCalls, 0);

      speech.queue.add(const SpeechResult(text: 'Gusto ko ng dark mode.'));
      await lai.listen();
      expect(settings.settings.themeMode, AppThemeMode.dark);
      expect(lai.messages.last.text, ReplyTemplates.cmdDarkMode);
      expect(spyAi.extractCalls, 0);

      await lai.send('Gawin mong light mode.');
      expect(settings.settings.themeMode, AppThemeMode.light);
      expect(spyAi.extractCalls, 0);
    },
  );

  test(
    '5: navigation commands request the intended screens and back',
    () async {
      await lai.send('Lai, pumunta ka sa Paalala.');
      expect(lai.screenRequest, AppScreen.paalala);
      expect(lai.messages.last.text, ReplyTemplates.cmdNavPaalala);
      lai.clearScreenRequest();

      await lai.send('Buksan ang Settings');
      expect(lai.screenRequest, AppScreen.settings);
      expect(lai.messages.last.text, ReplyTemplates.cmdNavSettings);
      lai.clearScreenRequest();

      speech.queue.add(const SpeechResult(text: 'Pumunta sa Sanayin'));
      await lai.listen();
      expect(lai.screenRequest, AppScreen.sanayin);
      lai.clearScreenRequest();

      await lai.send('Balik tayo');
      expect(lai.backRequest, isTrue);
      expect(lai.messages.last.text, ReplyTemplates.cmdNavBack);
      lai.clearBackRequest();
      expect(spyAi.extractCalls, 0);
    },
  );

  test('6: TTS volume and speed commands update speech settings', () async {
    await lai.send('Hinaan ang boses mo');
    expect(settings.settings.volume, 0.7);
    expect(tts.applied?.volume, 0.7);
    expect(lai.messages.last.text, ReplyTemplates.cmdVolumeDown);

    await lai.send('Lakasan mo ang boses mo.');
    expect(settings.settings.volume, 1.0);
    expect(tts.applied?.volume, 1.0);
    expect(lai.messages.last.text, ReplyTemplates.cmdVolumeUp);

    await lai.send('Bagalan mo ang pagsasalita');
    expect(settings.settings.speechRate, 0.3);
    expect(tts.applied?.speechRate, 0.3);
    expect(lai.messages.last.text, ReplyTemplates.cmdSpeedDown);
    expect(spyAi.extractCalls, 0);
  });

  test('7: negated commands do not change settings', () async {
    await lai.send('Huwag mong lakihan ang text.');
    expect(settings.textScale, AppSettings.defaultTextSize);
    expect(lai.messages.last.text, ReplyTemplates.unchanged);
    expect(spyAi.extractCalls, 0);
  });

  test(
    '8: questions about settings route to Gemini and do not mutate theme',
    () async {
      await lai.send('Ano ang Light Mode?');
      expect(settings.settings.themeMode, AppThemeMode.system);
      expect(spyAi.extractCalls, 1);
      expect(spyAi.everydayCalls, 1);
      expect(lai.messages.last.text, _SpyAiService.everydayReply);
    },
  );

  test(
    '9 & 10: offline mode executes local commands and falls back on unknown',
    () async {
      await settings.setOnlineAi(false);

      await lai.send('Lakihan ang sulat');
      expect(settings.textScale, 1.4);
      expect(lai.messages.last.text, ReplyTemplates.cmdTextBigger);
      expect(lai.messages.last.fallback, isFalse);

      await lai.send('blargle flargle xyz');
      expect(lai.messages.last.text, ReplyTemplates.pakiulit);
      expect(spyAi.extractCalls, 0);
    },
  );

  test(
    '11: online mode handles local commands first without Gemini calls',
    () async {
      await settings.setOnlineAi(true);

      await lai.send('Hindi ko mabasa, palakihin mo.');
      expect(settings.textScale, 1.4);
      expect(spyAi.extractCalls, 0);

      // Non-command conversational turn still uses Gemini.
      await lai.send('Ano ang magandang ulam ngayon?');
      expect(spyAi.extractCalls, 1);
      expect(spyAi.everydayCalls, 1);
    },
  );

  test(
    '12: updated settings persist across app restart (new SettingsController)',
    () async {
      await lai.send('Lakihan ang sulat.');
      await lai.send('Gawin mong light mode.');
      await lai.send('Hinaan ang boses mo.');

      final restartedSettings = SettingsController(
        SettingsRepository(database),
        await SettingsRepository(database).load(),
        FakeTts(),
        FakeFeedback(),
      );
      expect(restartedSettings.textScale, 1.4);
      expect(restartedSettings.settings.themeMode, AppThemeMode.light);
      expect(restartedSettings.settings.volume, 0.7);
    },
  );

  test(
    '13: ambiguous visibility asks for clarification; follow-up repeats step',
    () async {
      await lai.send('Hindi ko makita nang maayos');
      expect(settings.textScale, AppSettings.defaultTextSize);
      expect(settings.settings.themeMode, AppThemeMode.system);
      expect(lai.messages.last.text, ReplyTemplates.cmdClarifyVisibility);
      expect(spyAi.extractCalls, 0);

      // Decrease text size from 1.4 -> 1.0 -> 0.85 via "Isa pa".
      await settings.setTextSize(1.4);
      await lai.send('Paliitin ang text');
      expect(settings.textScale, 1.0);
      await lai.send('Isa pa');
      expect(settings.textScale, 0.85);
      expect(spyAi.extractCalls, 0);
    },
  );
}
