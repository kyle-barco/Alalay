import 'dart:io';

import 'package:alalay/repositories/settings_repository.dart';
import 'package:alalay/services/database/app_database.dart';
import 'package:alalay/services/database/schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A development phone that ran schema v1 opens the app after the update.
void main() {
  late Directory dir;

  setUp(() async {
    sqfliteFfiInit();
    dir = await Directory.systemTemp.createTemp('alalai_migration');
  });

  tearDown(() => dir.delete(recursive: true));

  test('v1 database upgrades to v2 and Setup runs again', () async {
    final path = p.join(dir.path, 'alalay.db');

    // The parts of v1 that matter: old CHECK constraints and a finished
    // Setup.
    final v1 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE memories (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              category TEXT NOT NULL, item TEXT, item_normalized TEXT,
              place TEXT, content TEXT, event_date INTEGER,
              created_at INTEGER NOT NULL,
              source TEXT NOT NULL CHECK (source IN ('chat', 'basahin',
                'paalala')),
              active INTEGER NOT NULL DEFAULT 1)''');
          await db.execute('''
            CREATE TABLE settings (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              language TEXT NOT NULL DEFAULT 'fil', text_size REAL NOT NULL,
              speech_rate REAL NOT NULL, pitch REAL NOT NULL,
              family_phone TEXT, setup_done INTEGER NOT NULL DEFAULT 0)''');
          await db.insert('settings', {
            'id': 1,
            'text_size': 1.6,
            'speech_rate': 0.45,
            'pitch': 1.0,
            'setup_done': 1,
          });
        },
      ),
    );
    await v1.close();

    final v2 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: Schema.version,
        onConfigure: Schema.onConfigure,
        onCreate: Schema.onCreate,
        onUpgrade: Schema.onUpgrade,
      ),
    );
    final database = AppDatabase(v2);
    addTearDown(database.close);

    final pragma = await v2.rawQuery('PRAGMA user_version');
    expect(pragma.first.values.first, Schema.version);
    final names = (await v2.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    )).map((r) => r['name']).toSet();
    expect(names, containsAll(Schema.allTables));

    // New memory source is accepted.
    await v2.insert('memories', {
      'category': 'item_location',
      'item': 'salamin',
      'place': 'ref',
      'created_at': 0,
      'source': 'lai',
    });

    final settings = await SettingsRepository(database).load();
    expect(settings.setupDone, isFalse);
  });
}
