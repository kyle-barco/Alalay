import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'repositories/ai_interaction_repository.dart';
import 'repositories/settings_repository.dart';
import 'routes/app_routes.dart';
import 'services/ai/ai_service.dart';
import 'services/ai/gemini_service.dart';
import 'services/ai/null_ai_service.dart';
import 'services/clock.dart';
import 'services/database/app_database.dart';
import 'services/notification_service.dart';
import 'utils/logger.dart';

/// Startup: open the encrypted database, load settings, initialize Firebase + App Check,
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

    // Initialize Firebase + App Check safely.
    // If not configured, gracefully falls back to NullAiService.
    AiService aiService = const NullAiService();
    try {
      await Firebase.initializeApp();
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kReleaseMode
            ? const AndroidPlayIntegrityProvider()
            : const AndroidDebugProvider(),
      );
      final aiLogRepo = AiInteractionRepository(database, const SystemClock());
      aiService = GeminiAiService(
        onLog: aiLogRepo.record,
        countCallsToday: aiLogRepo.aiCallsToday,
        testMode: settings.testMode,
      );
    } catch (e) {
      AppLogger.warn('Firebase AI unavailable; using offline rules: $e');
    }

    runApp(
      AlalayApp(
        database: database,
        initialSettings: settings,
        notifications: notifications,
        ai: aiService,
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
