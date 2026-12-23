import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'controllers/assistant_bubble_controller.dart';
import 'controllers/chat_history_controller.dart';
import 'controllers/basahin_controller.dart';
import 'controllers/home_controller.dart';
import 'controllers/lai_controller.dart';
import 'controllers/library_controller.dart';
import 'controllers/paalala_controller.dart';
import 'controllers/pakinggan_controller.dart';
import 'controllers/profile_controller.dart';
import 'controllers/screen_reader_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/sanayin_controller.dart';
import 'controllers/setup_controller.dart';
import 'controllers/setup_task_controller.dart';
import 'controllers/shell_controller.dart';
import 'models/app_settings.dart';
import 'repositories/ai_interaction_repository.dart';
import 'repositories/chat_repository.dart';
import 'repositories/family_repository.dart';
import 'repositories/medicine_repository.dart';
import 'repositories/memory_repository.dart';
import 'repositories/practice_repository.dart';
import 'repositories/reminder_repository.dart';
import 'repositories/settings_repository.dart';
import 'routes/app_routes.dart';
import 'services/ai/ai_service.dart';
import 'services/ai/gemini_client.dart';
import 'services/ai/gemini_service.dart';
import 'services/ai/local_llm_service.dart';
import 'services/ai/null_ai_service.dart';
import 'services/ai/null_local_llm_service.dart';
import 'services/call_service.dart';
import 'services/camera_service.dart';
import 'services/clock.dart';
import 'services/database/app_database.dart';
import 'services/feedback_service.dart';
import 'services/nlp/date_parser.dart';
import 'services/nlp/document_rules.dart';
import 'services/nlp/offline_command_engine.dart';
import 'services/nlp/offline_intent_parser.dart';
import 'services/nlp/safety_rules.dart';
import 'services/nlp/synonyms.dart';
import 'services/nlp/text_matcher.dart';
import 'services/notification_service.dart';
import 'services/ocr_service.dart';
import 'services/permission_service.dart';
import 'services/privacy/lock_service.dart';
import 'services/speech_service.dart';
import 'services/tts_service.dart';
import 'services/voice/clip_player.dart';
import 'services/voice/recorded_voice_tts_service.dart';
import 'utils/strings_fil.dart';
import 'views/widgets/lai_bubble_overlay.dart';
import 'views/widgets/status_bar_icons.dart';
import 'views/widgets/content_column.dart';

/// Root widget. All wiring happens here, once, in this order:
/// services -> repositories -> controllers.
///
/// Device services can be replaced (tests pass fakes); by default the real
/// plugin-backed implementations are used.
class AlalayApp extends StatelessWidget {
  const AlalayApp({
    super.key,
    required this.database,
    required this.initialSettings,
    this.clock = const SystemClock(),
    this.tts,
    this.speech,
    this.feedback,
    this.permissions,
    this.ocr,
    this.camera,
    this.lock,
    this.calls,
    this.notifications,
    this.ai,
    this.gemini,
    this.localLlm,
  });

  final AppDatabase database;
  final AppSettings initialSettings;
  final Clock clock;
  final TtsService? tts;
  final SpeechService? speech;
  final FeedbackService? feedback;
  final PermissionService? permissions;
  final OcrService? ocr;
  final CameraService? camera;
  final LockService? lock;
  final CallService? calls;
  final NotificationService? notifications;
  final AiService? ai;

  /// Gemini transport, when a key was built in. Ignored when [ai] is given.
  final GeminiClient? gemini;
  final LocalLlmService? localLlm;

  AiService _gemini(BuildContext c) {
    final client = gemini;
    if (client == null) return const NullAiService();
    final settings = c.read<SettingsController>();
    final log = c.read<AiInteractionRepository>();
    return GeminiAiService(
      client: client,
      onLog: log.record,
      countCallsToday: log.aiCallsToday,
      testMode: () => settings.settings.testMode,
      names: () => [
        settings.settings.seniorName,
        ...settings.settings.namesToMask,
      ],
      enabled: () => settings.settings.onlineAi,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ---- Services (Model) ----
        Provider<AppDatabase>.value(value: database),
        Provider<Clock>.value(value: clock),
        Provider<TextMatcher>(create: (_) => const TextMatcher()),
        Provider<Synonyms>(create: (c) => Synonyms(c.read<TextMatcher>())),
        Provider<DateParser>(create: (_) => const DateParser()),
        Provider<DocumentRules>(
          create: (c) => DocumentRules(c.read<DateParser>()),
        ),
        Provider<SafetyRules>(create: (_) => const SafetyRules()),
        Provider<OfflineIntentParser>(
          create: (c) => OfflineIntentParser(c.read<DateParser>()),
        ),
        Provider<OfflineCommandEngine>(
          create: (c) => OfflineCommandEngine(c.read<TextMatcher>()),
        ),
        Provider<TtsService>(
          create: (_) =>
              tts ??
              RecordedVoiceTtsService(
                fallback: FlutterTtsService(),
                player: JustAudioClipPlayer(),
              ),
        ),
        Provider<SpeechService>(create: (_) => speech ?? SpeechToTextService()),
        Provider<FeedbackService>(create: (_) => feedback ?? FeedbackService()),
        Provider<PermissionService>(
          create: (_) => permissions ?? ConcretePermissionService(),
        ),
        Provider<OcrService>(
          create: (_) => ocr ?? OcrService(),
          dispose: (_, s) => s.dispose(),
        ),
        Provider<CameraService>(
          create: (c) => camera ?? CameraService(c.read<OcrService>()),
          dispose: (_, s) => s.close(),
        ),
        Provider<LockService>(create: (_) => lock ?? LockService()),
        Provider<CallService>(create: (_) => calls ?? CallService()),
        Provider<NotificationService>(
          create: (_) => notifications ?? FlutterNotificationService(),
        ),
        Provider<LocalLlmService>(
          create: (_) => localLlm ?? const NullLocalLlmService(),
        ),

        // ---- Repositories (Model) ----
        Provider<AiInteractionRepository>(
          create: (c) =>
              AiInteractionRepository(c.read<AppDatabase>(), c.read<Clock>()),
        ),
        Provider<MemoryRepository>(
          create: (c) => MemoryRepository(
            c.read<AppDatabase>(),
            c.read<Synonyms>(),
            c.read<TextMatcher>(),
          ),
        ),
        Provider<ReminderRepository>(
          create: (c) =>
              ReminderRepository(c.read<AppDatabase>(), c.read<Clock>()),
        ),
        Provider<MedicineRepository>(
          create: (c) =>
              MedicineRepository(c.read<AppDatabase>(), c.read<Clock>()),
        ),
        Provider<PracticeRepository>(
          create: (c) => PracticeRepository(c.read<AppDatabase>()),
        ),
        Provider<ChatRepository>(
          create: (c) => ChatRepository(c.read<AppDatabase>()),
        ),
        Provider<FamilyRepository>(
          create: (c) => FamilyRepository(c.read<AppDatabase>()),
        ),
        Provider<SettingsRepository>(
          create: (c) => SettingsRepository(c.read<AppDatabase>()),
        ),

        // ---- Controllers ----
        ChangeNotifierProvider<SettingsController>(
          lazy: false,
          create: (c) => SettingsController(
            c.read<SettingsRepository>(),
            initialSettings,
            c.read<TtsService>(),
            c.read<FeedbackService>(),
            local: c.read<LocalLlmService>(),
          ),
        ),
        // After SettingsController: Gemini masks the senior's names and
        // obeys the online-AI switch as they are now (privacy rule 2).
        Provider<AiService>(create: (c) => ai ?? _gemini(c)),
        ChangeNotifierProvider<ShellController>(
          create: (c) => ShellController(clock: c.read<Clock>()),
        ),
        ChangeNotifierProvider<ScreenReaderController>(
          create: (c) => ScreenReaderController(
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
          ),
        ),
        ChangeNotifierProvider<SetupController>(
          create: (c) => SetupController(
            settings: c.read<SettingsController>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
            speech: c.read<SpeechService>(),
            permissions: c.read<PermissionService>(),
            clock: c.read<Clock>(),
          ),
        ),
        ChangeNotifierProvider<SetupTaskController>(
          create: (c) => SetupTaskController(
            settings: c.read<SettingsController>(),
            medicines: c.read<MedicineRepository>(),
            family: c.read<FamilyRepository>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
            lock: c.read<LockService>(),
            clock: c.read<Clock>(),
          ),
        ),
        ChangeNotifierProvider<HomeController>(
          create: (c) => HomeController(
            reminders: c.read<ReminderRepository>(),
            medicines: c.read<MedicineRepository>(),
            practice: c.read<PracticeRepository>(),
            clock: c.read<Clock>(),
          ),
        ),
        ChangeNotifierProvider<LibraryController>(
          create: (c) => LibraryController(
            memories: c.read<MemoryRepository>(),
            medicines: c.read<MedicineRepository>(),
            settings: c.read<SettingsController>(),
            lock: c.read<LockService>(),
            clock: c.read<Clock>(),
            speech: c.read<SpeechService>(),
            permissions: c.read<PermissionService>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
          ),
        ),
        ChangeNotifierProvider<ProfileController>(
          create: (c) => ProfileController(
            settings: c.read<SettingsController>(),
            settingsRepository: c.read<SettingsRepository>(),
            family: c.read<FamilyRepository>(),
            lock: c.read<LockService>(),
            notifications: c.read<NotificationService>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
          ),
        ),
        ChangeNotifierProvider<PaalalaController>(
          create: (c) => PaalalaController(
            reminders: c.read<ReminderRepository>(),
            medicines: c.read<MedicineRepository>(),
            notifications: c.read<NotificationService>(),
            settings: c.read<SettingsController>(),
            speech: c.read<SpeechService>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
            clock: c.read<Clock>(),
          ),
        ),
        ChangeNotifierProvider<BasahinController>(
          create: (c) => BasahinController(
            camera: c.read<CameraService>(),
            ocr: c.read<OcrService>(),
            rules: c.read<DocumentRules>(),
            safety: c.read<SafetyRules>(),
            memories: c.read<MemoryRepository>(),
            reminders: c.read<ReminderRepository>(),
            family: c.read<FamilyRepository>(),
            settings: c.read<SettingsController>(),
            paalala: c.read<PaalalaController>(),
            permissions: c.read<PermissionService>(),
            speech: c.read<SpeechService>(),
            calls: c.read<CallService>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
            clock: c.read<Clock>(),
            ai: c.read<AiService>(),
          ),
        ),
        ChangeNotifierProvider<LaiController>(
          create: (c) => LaiController(
            memories: c.read<MemoryRepository>(),
            reminders: c.read<ReminderRepository>(),
            family: c.read<FamilyRepository>(),
            chat: c.read<ChatRepository>(),
            settings: c.read<SettingsController>(),
            paalala: c.read<PaalalaController>(),
            permissions: c.read<PermissionService>(),
            speech: c.read<SpeechService>(),
            calls: c.read<CallService>(),
            safety: c.read<SafetyRules>(),
            parser: c.read<OfflineIntentParser>(),
            commandEngine: c.read<OfflineCommandEngine>(),
            clock: c.read<Clock>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
            ai: c.read<AiService>(),
            local: c.read<LocalLlmService>(),
            documents: c.read<DocumentRules>(),
          ),
        ),
        ChangeNotifierProvider<SanayinController>(
          create: (c) => SanayinController(
            practice: c.read<PracticeRepository>(),
            memories: c.read<MemoryRepository>(),
            notifications: c.read<NotificationService>(),
            settings: c.read<SettingsController>(),
            speech: c.read<SpeechService>(),
            clock: c.read<Clock>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
            reminders: c.read<ReminderRepository>(),
          ),
        ),
        ChangeNotifierProvider<PakingganController>(
          create: (c) => PakingganController(
            speech: c.read<SpeechService>(),
            permissions: c.read<PermissionService>(),
            memories: c.read<MemoryRepository>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
            clock: c.read<Clock>(),
          ),
        ),
        // Lai's history screen (lai-sessions).
        ChangeNotifierProvider<ChatHistoryController>(
          create: (c) => ChatHistoryController(
            chat: c.read<ChatRepository>(),
            lai: c.read<LaiController>(),
            clock: c.read<Clock>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
          ),
        ),
        // Lai's floating message follows every controller that speaks
        // outside the chat page. Setup, Setup tasks and Sanayin keep their
        // own caption on the page.
        ChangeNotifierProvider<AssistantBubbleController>(
          create: (c) => AssistantBubbleController(
            lai: c.read<LaiController>(),
            shell: c.read<ShellController>(),
            sources: [
              c.read<LibraryController>(),
              c.read<ProfileController>(),
              c.read<PaalalaController>(),
              c.read<BasahinController>(),
              c.read<PakingganController>(),
              c.read<ChatHistoryController>(),
            ],
          ),
        ),
      ],
      child: _AlalayMaterialApp(setupDone: initialSettings.setupDone),
    );
  }
}

class _AlalayMaterialApp extends StatelessWidget {
  const _AlalayMaterialApp({required this.setupDone});

  /// Read once at startup: picks the first screen.
  final bool setupDone;

  @override
  Widget build(BuildContext context) {
    final textScale = context.select<SettingsController, double>(
      (s) => s.textScale,
    );
    final themeMode = context.select<SettingsController, AppThemeMode>(
      (s) => s.settings.themeMode,
    );
    return MaterialApp(
      title: StringsFil.appName,
      debugShowCheckedModeBanner: false,
      theme: AlalayTheme.light(),
      darkTheme: AlalayTheme.dark(),
      themeMode: switch (themeMode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      navigatorKey: AppRoutes.navigatorKey,
      navigatorObservers: [AppRoutes.observer],
      initialRoute: AppRoutes.initialRoute(setupDone: setupDone),
      onGenerateInitialRoutes: AppRoutes.onGenerateInitialRoutes,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      // The Setup reading check sets this scale for the whole app.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        // On an iPad or tablet everything, Lai's layer too, stays in a
        // phone-wide column.
        child: StatusBarIcons(
          child: ContentColumn(
            // Lai's floating message and listening card lie over every screen.
            child: LaiBubbleOverlay(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
    );
  }
}

/// Shown if the database cannot be opened at startup.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AlalayTheme.light(),
      home: const Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(AlalayTheme.gutter),
              child: Text(
                StringsFil.startupError,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
