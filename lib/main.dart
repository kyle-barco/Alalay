import 'package:flutter/material.dart';

import 'app.dart';
import 'repositories/settings_repository.dart';
import 'services/database/app_database.dart';
import 'utils/logger.dart';

/// Startup: open the encrypted database, load settings, then run the app.
///
/// Later phases add here, in order: Firebase + App Check (AI phase) and
/// notification initialization (Paalala phase).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final database = await AppDatabase.openEncrypted();
    final settings = await SettingsRepository(database).load();
    runApp(AlalayApp(database: database, initialSettings: settings));
  } catch (e, stack) {
    AppLogger.error('Startup failed', e, stack);
    runApp(const StartupErrorApp());
  }
}
