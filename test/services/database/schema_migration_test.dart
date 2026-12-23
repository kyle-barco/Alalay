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
          await db.execute(_v8ChatMessages);
        },
      ),
    );
    await v7.close();

    final v8 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: Schema.version,
        onUpgrade: (db, oldVersion, newVersion) async {
          // Only the v8 and v9 steps apply to these hand-made v7 tables.
          await Schema.onUpgrade(db, 7, newVersion);
        },
      ),
    );
    addTearDown(v8.close);
    final row = (await v8.query('settings')).single;
    expect(row['setup_tasks_done'], '');
    expect(AppSettings.fromMap(row).setupTasksDone, isEmpty);
  });

  Future<Database> openV8WithChat(
    String path,
    List<Map<String, Object?>> rows,
  ) async {
    final v8 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 8,
        onCreate: (db, _) async {
          await db.execute(_v8ChatMessages);
          for (final r in rows) {
            await db.insert('chat_messages', r);
          }
        },
      ),
    );
    await v8.close();
    return databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: Schema.version,
        onUpgrade: (db, oldVersion, newVersion) =>
            Schema.onUpgrade(db, 8, newVersion),
      ),
    );
  }

  test('v8 chat becomes one Lai session titled from its first user message '
      '(lai-sessions)', () async {
    final v9 = await openV8WithChat(p.join(dir.path, 'alalay_v8.db'), [
      {'kind': 'reply', 'text': 'Magandang araw po.', 'at': 1000},
      {'kind': 'user', 'text': 'Nasaan ang susi ko?', 'at': 2000},
      {'kind': 'reply', 'text': 'Nasa mesa po.', 'at': 3000},
    ]);
    addTearDown(v9.close);
    final session = (await v9.query('chat_sessions')).single;
    expect(session['kind'], 'lai');
    expect(session['title'], 'Nasaan ang susi ko?');
    expect(session['started_at'], 1000);
    expect(session['last_at'], 3000);
    final messages = await v9.query('chat_messages');
    expect(messages, hasLength(3));
    expect(messages.every((m) => m['session_id'] == session['id']), isTrue);
  });

  test('v9 Abiso sessions join the chat history as notices (v10)', () async {
    final path = p.join(dir.path, 'alalay_v9.db');
    final v9 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 9,
        onCreate: (db, _) async {
          await db.execute(_v8ChatMessages);
          await db.execute(
            'ALTER TABLE chat_messages ADD COLUMN session_id INTEGER',
          );
          await db.execute('''
            CREATE TABLE chat_sessions (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              kind TEXT NOT NULL CHECK (kind IN ('lai', 'assistant')),
              title TEXT, started_at INTEGER NOT NULL,
              last_at INTEGER NOT NULL)''');
          await db.insert('chat_sessions', {
            'id': 1,
            'kind': 'lai',
            'title': 'Nasaan ang susi ko?',
            'started_at': 1000,
            'last_at': 2000,
          });
          await db.insert('chat_sessions', {
            'id': 2,
            'kind': 'assistant',
            'started_at': 3000,
            'last_at': 3000,
          });
          await db.insert('chat_messages', {
            'kind': 'user',
            'text': 'Nasaan ang susi ko?',
            'at': 1000,
            'session_id': 1,
          });
          await db.insert('chat_messages', {
            'kind': 'reply',
            'text': 'May paalala po kayo.',
            'at': 3000,
            'session_id': 2,
          });
        },
      ),
    );
    await v9.close();
    final v10 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: Schema.version,
        onUpgrade: (db, oldVersion, newVersion) =>
            Schema.onUpgrade(db, 9, newVersion),
      ),
    );
    addTearDown(v10.close);
    final kinds = (await v10.query('chat_sessions')).map((r) => r['kind']);
    expect(kinds, ['lai', 'lai']);
    final messages = await v10.query('chat_messages', orderBy: 'id');
    expect(messages.map((m) => m['notice']), [0, 1]);
    // v11: every chat starts unpinned and not archived.
    final flags = await v10.query(
      'chat_sessions',
      columns: ['pinned', 'archived'],
    );
    expect(flags.map((r) => [r['pinned'], r['archived']]), [
      [0, 0],
      [0, 0],
    ]);
  });

  test('an empty v8 chat gets no session', () async {
    final v9 = await openV8WithChat(p.join(dir.path, 'alalay_v8e.db'), []);
    addTearDown(v9.close);
    expect(await v9.query('chat_sessions'), isEmpty);
  });

  test(
    'wipeAll clears all tables, compacts with VACUUM, and allows fresh load',
    () async {
      final path = p.join(dir.path, 'alalay_wipe.db');
      final db = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: Schema.version,
          onConfigure: Schema.onConfigure,
          onCreate: Schema.onCreate,
          onUpgrade: Schema.onUpgrade,
        ),
      );
      final database = AppDatabase(db);
      addTearDown(database.close);

      await db.insert(Schema.memories, {
        'category': 'item_location',
        'item': 'salamin',
        'place': 'mesa',
        'created_at': 1000,
        'source': 'lai',
      });
      final repo = SettingsRepository(database);
      await repo.save(const AppSettings(setupDone: true, seniorName: 'Lola'));

      await database.wipeAll();

      for (final table in Schema.allTables) {
        expect(await db.query(table), isEmpty);
      }
      final fresh = await repo.load();
      expect(fresh.setupDone, isFalse);
      expect(fresh.seniorName, isNull);
    },
  );

  test(
    'wipeAll clears all tables, compacts with VACUUM, and allows fresh load',
    () async {
      final path = p.join(dir.path, 'alalay_wipe.db');
      final db = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: Schema.version,
          onConfigure: Schema.onConfigure,
          onCreate: Schema.onCreate,
          onUpgrade: Schema.onUpgrade,
        ),
      );
      final database = AppDatabase(db);
      addTearDown(database.close);

      await db.insert(Schema.memories, {
        'category': 'item_location',
        'item': 'salamin',
        'place': 'mesa',
        'created_at': 1000,
        'source': 'lai',
      });
      final repo = SettingsRepository(database);
      await repo.save(const AppSettings(setupDone: true, seniorName: 'Lola'));

      await database.wipeAll();

      for (final table in Schema.allTables) {
        expect(await db.query(table), isEmpty);
      }
      final fresh = await repo.load();
      expect(fresh.setupDone, isFalse);
      expect(fresh.seniorName, isNull);
    },
  );

  test('an older app refuses a newer database and changes nothing', () async {
    final path = p.join(dir.path, 'alalay_newer.db');
    Future<Database> open(int version) => databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: Schema.onConfigure,
        onCreate: Schema.onCreate,
        onUpgrade: (_, _, _) async {},
        onDowngrade: Schema.onDowngrade,
      ),
    );
    final newer = await open(Schema.version + 1);
    await newer.insert(Schema.memories, {
      'category': 'item_location',
      'item': 'salamin',
      'place': 'mesa',
      'created_at': 1000,
      'source': 'lai',
    });
    await newer.close();

    await expectLater(open(Schema.version), throwsStateError);

    final again = await open(Schema.version + 1);
    addTearDown(again.close);
    expect(await again.getVersion(), Schema.version + 1);
    expect(await again.query(Schema.memories), hasLength(1));
  });
}

/// chat_messages as v7 and v8 created it (no session_id).
const String _v8ChatMessages = '''
  CREATE TABLE chat_messages (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    kind TEXT NOT NULL, text TEXT NOT NULL, at INTEGER NOT NULL,
    saved_category TEXT, fallback INTEGER NOT NULL DEFAULT 0,
    failed INTEGER NOT NULL DEFAULT 0)''';
