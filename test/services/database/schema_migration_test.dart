import 'dart:io';

import 'package:alalay/models/app_settings.dart';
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
    expect(settings.eveningHour, 19);
    expect(settings.morningHour, 8);
  });

  test('v2 database upgrades to v3 and keeps its settings', () async {
    final path = p.join(dir.path, 'alalay_v2.db');
    final v2 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: Schema.onConfigure,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE settings (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              language TEXT NOT NULL DEFAULT 'fil', text_size REAL NOT NULL,
              speech_rate REAL NOT NULL, pitch REAL NOT NULL,
              practice_time TEXT NOT NULL DEFAULT '09:00',
              setup_done INTEGER NOT NULL DEFAULT 0)''');
          await db.execute('''
            CREATE TABLE practice_logs (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              practice_item_id INTEGER NOT NULL, asked_at INTEGER NOT NULL,
              result TEXT NOT NULL)''');
          await db.insert('practice_logs', {
            'practice_item_id': 1,
            'asked_at': 0,
            'result': 'correct',
          });
          await db.insert('settings', {
            'id': 1,
            'text_size': 1.8,
            'speech_rate': 0.45,
            'pitch': 1.0,
            'practice_time': '10:30',
            'setup_done': 1,
          });
        },
      ),
    );
    await v2.close();

    final v3 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: Schema.version,
        onConfigure: Schema.onConfigure,
        onCreate: Schema.onCreate,
        onUpgrade: Schema.onUpgrade,
      ),
    );
    final database = AppDatabase(v3);
    addTearDown(database.close);

    final settings = await SettingsRepository(database).load();
    expect(settings.textSize, 1.8);
    expect(settings.setupDone, isTrue);
    expect(settings.practiceHour, 10);
    expect(settings.practiceMinute, 30);
    expect((settings.eveningHour, settings.eveningMinute), (19, 0));
    expect((settings.morningHour, settings.morningMinute), (8, 0));

    // Sanayin (SA-09): old log rows keep their data and get box 1.
    final logs = await v3.query('practice_logs');
    expect(logs.single['box'], 1);
    expect(logs.single['result'], 'correct');

    // v5: the senior-name column exists and is empty after the upgrade.
    expect(settings.seniorName, isNull);

    // v6: the look follows the phone until the senior picks one.
    expect(settings.themeMode, AppThemeMode.system);

    // v7: the Lai chat table exists and starts empty.
    expect(await v3.query(Schema.chatMessages), isEmpty);

    // v8: Setup was already finished, so every Home setup card is done.
    expect(settings.setupTasksDone, SetupTask.values.toSet());
  });

  test('v7 database with Setup unfinished gets no setup cards done', () async {
    final path = p.join(dir.path, 'alalay_v7.db');
    final v7 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 7,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE settings (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              language TEXT NOT NULL DEFAULT 'fil', text_size REAL NOT NULL,
              speech_rate REAL NOT NULL, pitch REAL NOT NULL,
              setup_done INTEGER NOT NULL DEFAULT 0)''');
          await db.insert('settings', {
            'id': 1,
            'text_size': 1.0,
            'speech_rate': 0.45,
            'pitch': 1.0,
            'setup_done': 0,
          });
        },
      ),
    );
    await v7.close();

    final v8 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: Schema.version,
        onUpgrade: (db, oldVersion, newVersion) async {
          // Only the v8 step applies to this hand-made v7 table.
          await Schema.onUpgrade(db, 7, newVersion);
        },
      ),
    );
    addTearDown(v8.close);
    final row = (await v8.query('settings')).single;
    expect(row['setup_tasks_done'], '');
    expect(AppSettings.fromMap(row).setupTasksDone, isEmpty);
  });
}
