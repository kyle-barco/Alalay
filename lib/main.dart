import 'package:flutter/material.dart';

import 'app.dart';
import 'repositories/settings_repository.dart';
import 'routes/app_routes.dart';
import 'services/database/app_database.dart';
import 'services/notification_service.dart';
import 'utils/logger.dart';

/// Startup: open the encrypted database, load settings, set up reminders,
/// then run the app.
///
/// A later phase adds Firebase + App Check (AI phase) before `runApp`.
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
    runApp(
      AlalayApp(
        database: database,
        initialSettings: settings,
        notifications: notifications,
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
