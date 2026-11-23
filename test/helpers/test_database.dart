import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/database/schema.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens a fresh, unencrypted in-memory database with the real schema.
///
/// SQLCipher only runs on the phone; on the laptop the same schema and
/// repositories run on plain SQLite through sqflite_common_ffi.
Future<AppDatabase> openTestDatabase() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: Schema.version,
      onConfigure: Schema.onConfigure,
      onCreate: Schema.onCreate,
      onUpgrade: Schema.onUpgrade,
      singleInstance: false,
    ),
  );
  return AppDatabase(db);
}
