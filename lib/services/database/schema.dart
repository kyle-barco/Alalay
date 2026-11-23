import 'package:sqflite_sqlcipher/sqlite_api.dart';

/// Table definitions and migrations for the single Alalay database.
///
/// The schema version is stored in `PRAGMA user_version` (sqflite does this
/// for the `version` argument). To change the schema:
/// 1. increase [version];
/// 2. add a `case` to [onUpgrade] for the new version;
/// 3. update [onCreate] so fresh installs get the same result.
abstract final class Schema {
  static const int version = 1;

  static const String memories = 'memories';
  static const String reminders = 'reminders';
  static const String reminderResponses = 'reminder_responses';
  static const String practiceItems = 'practice_items';
  static const String practiceLogs = 'practice_logs';
  static const String settings = 'settings';
  static const String aiInteractions = 'ai_interactions';

  /// All tables, children first (safe order for deleting everything).
  static const List<String> allTables = [
    practiceLogs,
    practiceItems,
    reminderResponses,
    reminders,
    aiInteractions,
    memories,
    settings,
  ];

  static Future<void> onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> onCreate(Database db, int version) async {
    final batch = db.batch();
    _createV1(batch);
    await batch.commit(noResult: true);
  }

  static Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Example for the next schema change:
    // if (oldVersion < 2) {
    //   await db.execute('ALTER TABLE memories ADD COLUMN ...');
    // }
  }

  static void _createV1(Batch batch) {
    batch.execute('''
      CREATE TABLE $memories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL CHECK (category IN ('item_location',
          'home_check', 'medicine_log', 'conversation_note', 'personal_info',
          'document')),
        item TEXT,
        item_normalized TEXT,
        place TEXT,
        content TEXT,
        event_date INTEGER,
        created_at INTEGER NOT NULL,
        source TEXT NOT NULL CHECK (source IN ('chat', 'basahin', 'paalala')),
        active INTEGER NOT NULL DEFAULT 1
      )''');
    batch.execute('''
      CREATE INDEX idx_memories_recall
        ON $memories (category, item_normalized, created_at)''');

    batch.execute('''
      CREATE TABLE $reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK (type IN ('medicine', 'appointment', 'bill',
          'custom')),
        title TEXT NOT NULL,
        due_at INTEGER NOT NULL,
        repeat_rule TEXT,
        status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending',
          'confirmed', 'missed')),
        linked_memory_id INTEGER REFERENCES $memories (id) ON DELETE SET NULL,
        notification_id INTEGER,
        attempts INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute('''
      CREATE INDEX idx_reminders_status_due ON $reminders (status, due_at)''');

    batch.execute('''
      CREATE TABLE $reminderResponses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reminder_id INTEGER NOT NULL
          REFERENCES $reminders (id) ON DELETE CASCADE,
        answer TEXT NOT NULL CHECK (answer IN ('oo', 'hindi_pa', 'mamaya_na',
          'none')),
        answered_at INTEGER NOT NULL
      )''');

    batch.execute('''
      CREATE TABLE $practiceItems (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        linked_memory_id INTEGER NOT NULL
          REFERENCES $memories (id) ON DELETE CASCADE,
        question TEXT NOT NULL,
        answer_keywords TEXT NOT NULL,
        box INTEGER NOT NULL DEFAULT 1 CHECK (box BETWEEN 1 AND 5),
        next_due INTEGER NOT NULL,
        retired INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute('''
      CREATE INDEX idx_practice_due ON $practiceItems (retired, next_due)''');

    batch.execute('''
      CREATE TABLE $practiceLogs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        practice_item_id INTEGER NOT NULL
          REFERENCES $practiceItems (id) ON DELETE CASCADE,
        asked_at INTEGER NOT NULL,
        result TEXT NOT NULL CHECK (result IN ('correct', 'wrong', 'forgot'))
      )''');

    batch.execute('''
      CREATE TABLE $settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        language TEXT NOT NULL DEFAULT 'fil',
        text_size REAL NOT NULL,
        speech_rate REAL NOT NULL,
        pitch REAL NOT NULL,
        volume REAL NOT NULL DEFAULT 1.0,
        vibration_enabled INTEGER NOT NULL DEFAULT 1,
        practice_time TEXT NOT NULL DEFAULT '09:00',
        family_phone TEXT,
        consent_date INTEGER,
        consent_version TEXT,
        participant_code TEXT,
        setup_done INTEGER NOT NULL DEFAULT 0,
        test_mode INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE $aiInteractions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at INTEGER NOT NULL,
        task TEXT NOT NULL CHECK (task IN ('intent', 'document', 'reply')),
        path TEXT NOT NULL CHECK (path IN ('ai', 'rules')),
        intent TEXT,
        latency_ms INTEGER,
        success INTEGER NOT NULL,
        prompt_version TEXT,
        test_input TEXT,
        test_output TEXT
      )''');
  }
}
