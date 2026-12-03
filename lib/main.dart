import 'package:flutter/material.dart';

import 'app.dart';
import 'config/app_config.dart';
import 'repositories/ai_interaction_repository.dart';
import 'repositories/settings_repository.dart';
import 'routes/app_routes.dart';
import 'services/ai/ai_service.dart';
import 'services/ai/gemini_client.dart';
import 'services/ai/gemini_service.dart';
import 'services/ai/edge_ai_engine.dart';
import 'services/ai/local_llm_service.dart';
import 'services/ai/null_ai_service.dart';
import 'services/ai/null_local_llm_service.dart';
import 'services/clock.dart';
import 'services/database/app_database.dart';
import 'services/notification_service.dart';
import 'utils/logger.dart';

/// Startup: open the encrypted database, load settings, pick the AI service,
/// set up reminders, then run the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final database = await AppDatabase.openEncrypted();
    final settings = await SettingsRepository(database).load();
    final notifications = FlutterNotificationService();
    try {
      await notifications.init();
    } catch (e, stack) {
      // The app is still useful without alarms; Paalala reports the problem.
      AppLogger.error('Notifications failed to start', e, stack);
    }

    // Gemini only when a key was passed at build time
    // (--dart-define-from-file=secrets.json); otherwise offline rules only.
    AiService aiService = const NullAiService();
    if (AppConfig.geminiApiKey.isNotEmpty) {
      final aiLogRepo = AiInteractionRepository(database, const SystemClock());
      AppLogger.info('Gemini online AI on (${AppConfig.geminiModel}).');
      aiService = GeminiAiService(
        client: HttpGeminiClient(AppConfig.geminiApiKey),
        onLog: aiLogRepo.record,
        countCallsToday: aiLogRepo.aiCallsToday,
        testMode: settings.testMode,
      );
    } else {
      AppLogger.warn('No GEMINI_API_KEY; Lai uses offline rules only.');
    }

    // The on-device model only when the build knows where to download it
    // from. A plugin failure leaves Lai on its "internet is needed" answer.
    LocalLlmService localLlm = const NullLocalLlmService();
    if (AppConfig.localModelUrl.isNotEmpty &&
        AppConfig.localModelSha256.isNotEmpty) {
      try {
        await EdgeAiEngine.init();
        localLlm = EdgeAiLocalLlmService(EdgeAiEngine());
      } catch (e, stack) {
        AppLogger.error('Offline model engine failed to start', e, stack);
      }
    }

    runApp(
      AlalayApp(
        database: database,
        initialSettings: settings,
        notifications: notifications,
        ai: aiService,
        localLlm: localLlm,
      ),
    );
    await _routeReminderTaps(notifications);
  } catch (e, stack) {
    AppLogger.error('Startup failed', e, stack);
    runApp(const StartupErrorApp());
  }
}

/// Opens the Paalala screen when a reminder notification is tapped, both
/// while the app runs (stream) and when the tap started it (cold start).
/// The one place the global navigator key is used.
Future<void> _routeReminderTaps(NotificationService notifications) async {
  void open(int id) => id == NotificationService.practiceTap
      ? AppRoutes.navigatorKey.currentState?.pushNamed(AppRoutes.sanayin)
      : AppRoutes.navigatorKey.currentState?.pushNamed(
          AppRoutes.paalala,
          arguments: id,
        );
  notifications.taps.listen(open);
  try {
    final launchId = await notifications.launchReminderId();
    if (launchId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => open(launchId));
    }
  } catch (e, stack) {
    AppLogger.error('Launch notification unavailable', e, stack);
  }
}
