import '../models/app_settings.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';

/// Reads and writes the single `settings` row (id = 1).
class SettingsRepository {
  SettingsRepository(this._database);

  final AppDatabase _database;

  Database get _db => _database.db;

  /// Loads the settings, creating the default row on first launch.
  Future<AppSettings> load() async {
    final rows = await _db.query(Schema.settings, where: 'id = 1', limit: 1);
    if (rows.isNotEmpty) return AppSettings.fromMap(rows.first);
    const defaults = AppSettings();
    await _db.insert(Schema.settings, defaults.toMap());
    return defaults;
  }

  /// "Burahin lahat": deletes every row in every table in one transaction.
  /// The next launch starts at Setup.
  Future<void> eraseAllData() => _database.wipeAll();

  Future<AppSettings> save(AppSettings settings) async {
    settings.validate();
    await _db.insert(
      Schema.settings,
      settings.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return settings;
  }
}
