import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/theme.dart';
import 'controllers/settings_controller.dart';
import 'controllers/setup_controller.dart';
import 'models/app_settings.dart';
import 'repositories/memory_repository.dart';
import 'repositories/practice_repository.dart';
import 'repositories/reminder_repository.dart';
import 'repositories/settings_repository.dart';
import 'routes/app_routes.dart';
import 'services/clock.dart';
import 'services/database/app_database.dart';
import 'services/feedback_service.dart';
import 'services/nlp/synonyms.dart';
import 'services/nlp/text_matcher.dart';
import 'services/permission_service.dart';
import 'services/speech_service.dart';
import 'services/tts_service.dart';
import 'utils/strings_fil.dart';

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
  });

  final AppDatabase database;
  final AppSettings initialSettings;
  final Clock clock;
  final TtsService? tts;
  final SpeechService? speech;
  final FeedbackService? feedback;
  final PermissionService? permissions;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ---- Services (Model) ----
        Provider<AppDatabase>.value(value: database),
        Provider<Clock>.value(value: clock),
        Provider<TextMatcher>(create: (_) => const TextMatcher()),
        Provider<Synonyms>(create: (c) => Synonyms(c.read<TextMatcher>())),
        Provider<TtsService>(create: (_) => tts ?? FlutterTtsService()),
        Provider<SpeechService>(create: (_) => speech ?? SpeechToTextService()),
        Provider<FeedbackService>(create: (_) => feedback ?? FeedbackService()),
        Provider<PermissionService>(
          create: (_) => permissions ?? PermissionService(),
        ),

        // ---- Repositories (Model) ----
        Provider<MemoryRepository>(
          create: (c) => MemoryRepository(
            c.read<AppDatabase>(),
            c.read<Synonyms>(),
            c.read<TextMatcher>(),
          ),
        ),
        Provider<ReminderRepository>(
          create: (c) => ReminderRepository(c.read<AppDatabase>()),
        ),
        Provider<PracticeRepository>(
          create: (c) => PracticeRepository(c.read<AppDatabase>()),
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
          ),
        ),
        ChangeNotifierProvider<SetupController>(
          create: (c) => SetupController(
            settings: c.read<SettingsController>(),
            reminders: c.read<ReminderRepository>(),
            tts: c.read<TtsService>(),
            feedback: c.read<FeedbackService>(),
            speech: c.read<SpeechService>(),
            permissions: c.read<PermissionService>(),
            clock: c.read<Clock>(),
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
    return MaterialApp(
      title: StringsFil.appName,
      debugShowCheckedModeBanner: false,
      theme: AlalayTheme.light(),
      navigatorKey: AppRoutes.navigatorKey,
      initialRoute: AppRoutes.initialRoute(setupDone: setupDone),
      onGenerateInitialRoutes: AppRoutes.onGenerateInitialRoutes,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      // The Setup reading check sets this scale for the whole app (SU-02).
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child ?? const SizedBox.shrink(),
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
