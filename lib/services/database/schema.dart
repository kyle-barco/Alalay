import 'package:sqflite_sqlcipher/sqlite_api.dart';

import '../../models/chat_session.dart';

/// Table definitions and migrations for the single AlalAi database.
///
/// The schema version is stored in `PRAGMA user_version` (sqflite does this
/// for the `version` argument). To change the schema:
/// 1. increase [version];
/// 2. add an `if (oldVersion < N)` step to [onUpgrade] that keeps the data;
/// 3. update [onCreate] so fresh installs get the same result.
///
/// Never edit a migration that has shipped to a respondent's phone.
abstract final class Schema {
  static const int version = 11;

  static const String memories = 'memories';
  static const String medicines = 'medicines';
  static const String reminders = 'reminders';
  static const String reminderResponses = 'reminder_responses';
  static const String practiceItems = 'practice_items';
  static const String practiceLogs = 'practice_logs';
  static const String familyLink = 'family_link';
  static const String familyMessages = 'family_messages';
  static const String settings = 'settings';
  static const String aiInteractions = 'ai_interactions';
  static const String chatMessages = 'chat_messages';
  static const String chatSessions = 'chat_sessions';

  /// All tables, children first (safe order for deleting everything).
  static const List<String> allTables = [
    practiceLogs,
    practiceItems,
    reminderResponses,
    reminders,
    medicines,
    aiInteractions,
    chatMessages,
    chatSessions,
    familyMessages,
    familyLink,
    memories,
    settings,
  ];

  /// The version 1 tables, children first.
  static const List<String> _v1Tables = [
    'practice_logs',
    'practice_items',
    'reminder_responses',
    'reminders',
    'ai_interactions',
    'memories',
    'settings',
  ];

  static Future<void> onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> onCreate(Database db, int version) async {
    final batch = db.batch();
    _createTables(batch);
    await batch.commit(noResult: true);
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      // Version 1 followed the earlier PRD and only ever ran on the team's
      // development phones before Sprint 1 of the finalized concept, so it
      // holds no study data. Its CHECK constraints (memory sources, reminder
      // types and states) and the practice_items link cannot be altered in
      // place, so the tables are rebuilt. Setup runs again afterwards.
      // From version 2 on, every migration must keep the data.
      final batch = db.batch();
      for (final table in _v1Tables) {
        batch.execute('DROP TABLE IF EXISTS $table');
      }
      _createTables(batch);
      await batch.commit(noResult: true);
    } else {
      // A v1 upgrade above already gets every later column from
      // _createTables.
      if (oldVersion < 3) {
        // Paalala (PA-07): date-reminder times. Keeps all data.
        await db.execute(
          "ALTER TABLE $settings ADD COLUMN date_reminder_evening "
          "TEXT NOT NULL DEFAULT '19:00'",
        );
        await db.execute(
          "ALTER TABLE $settings ADD COLUMN date_reminder_morning "
          "TEXT NOT NULL DEFAULT '08:00'",
        );
      }
      if (oldVersion < 4) {
        // Sanayin (SA-09): the box an item was in when asked.
        await db.execute(
          'ALTER TABLE $practiceLogs ADD COLUMN box INTEGER NOT NULL '
          'DEFAULT 1',
        );
      }
      if (oldVersion < 5) {
        // Home, Profile and Sanayin greet the senior by name. Keeps all data.
        await db.execute('ALTER TABLE $settings ADD COLUMN senior_name TEXT');
      }
      if (oldVersion < 6) {
        // "Itsura ng app": light, dark or follow the phone. Keeps all data.
        await db.execute(
          "ALTER TABLE $settings ADD COLUMN theme_mode TEXT NOT NULL "
          "DEFAULT 'system'",
        );
      }
      if (oldVersion < 7) {
        // Lai keeps the chat across restarts. New table, keeps all data.
        await db.execute(_chatMessagesTable);
      }
      if (oldVersion < 8) {
        // Setup split: personal tasks moved to Home cards. People who
        // finished the old Setup already gave all four. Keeps all data.
        await db.execute(
          "ALTER TABLE $settings ADD COLUMN setup_tasks_done TEXT NOT NULL "
          "DEFAULT ''",
        );
        await db.execute(
          "UPDATE $settings SET setup_tasks_done = "
          "'medicines,family,practice,phoneLock' WHERE setup_done = 1",
        );
      }
      if (oldVersion < 9) {
        // Lai session history: the chat so far becomes one Lai session.
        // Keeps all data.
        await db.execute(_chatSessionsTable);
        if (oldVersion >= 7) {
          // Created above with the column when upgrading from before v7.
          await db.execute(
            'ALTER TABLE $chatMessages ADD COLUMN session_id INTEGER',
          );
        }
        await db.execute(_chatSessionIndex);
        await _moveChatIntoOneSession(db);
      }
      if (oldVersion < 10) {
        // One history: what Lai said on other screens ("Abiso") joins the
        // chat as notices. Keeps all data.
        if (oldVersion >= 7) {
          // Created above with the column when upgrading from before v7.
          await db.execute(
            'ALTER TABLE $chatMessages ADD COLUMN notice INTEGER NOT NULL '
            'DEFAULT 0',
          );
        }
        await db.execute(
          'UPDATE $chatMessages SET notice = 1 WHERE session_id IN '
          "(SELECT id FROM $chatSessions WHERE kind = 'assistant')",
        );
        await db.execute("UPDATE $chatSessions SET kind = 'lai'");
      }
      if (oldVersion < 11 && oldVersion >= 9) {
        // Pinned and archived chats in the history panel. (From before v9
        // the table was just created with both columns.)
        await db.execute(
          'ALTER TABLE $chatSessions ADD COLUMN pinned INTEGER NOT NULL '
          'DEFAULT 0',
        );
        await db.execute(
          'ALTER TABLE $chatSessions ADD COLUMN archived INTEGER NOT NULL '
          'DEFAULT 0',
        );
      }
    }
  }

  /// An older app opened a database that a newer app already changed.
  /// Refuses, and leaves the file as it is: without this, sqflite saves the
  /// lower version, and the next update runs old migrations again and fails.
  static Future<void> onDowngrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async => throw StateError(
    'Database v$oldVersion is newer than this app (v$newVersion).',
  );

  /// The Lai chat. Text has doses blanked out before it is written; no
  /// foreign keys, so erasing memories never breaks the chat.
  static const String _chatMessagesTable =
      '''
      CREATE TABLE $chatMessages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kind TEXT NOT NULL CHECK (kind IN ('user', 'reply', 'guard', 'saved',
          'ask')),
        text TEXT NOT NULL,
        at INTEGER NOT NULL,
        saved_category TEXT,
        fallback INTEGER NOT NULL DEFAULT 0,
        failed INTEGER NOT NULL DEFAULT 0,
        session_id INTEGER,
        notice INTEGER NOT NULL DEFAULT 0
      )''';

  static const String _chatSessionsTable =
      '''
      CREATE TABLE $chatSessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kind TEXT NOT NULL CHECK (kind IN ('lai', 'assistant')),
        title TEXT,
        started_at INTEGER NOT NULL,
        last_at INTEGER NOT NULL,
        pinned INTEGER NOT NULL DEFAULT 0,
        archived INTEGER NOT NULL DEFAULT 0
      )''';

  static const String _chatSessionIndex =
      'CREATE INDEX idx_chat_messages_session '
      'ON $chatMessages (session_id, id)';

  /// v9: the one chat kept before sessions becomes a single Lai session,
  /// titled from its first user message.
  static Future<void> _moveChatIntoOneSession(Database db) async {
    final span = (await db.rawQuery(
      'SELECT MIN(at) AS first, MAX(at) AS last, COUNT(*) AS n '
      'FROM $chatMessages',
    )).single;
    if ((span['n'] as int? ?? 0) == 0) return;
    final firstUser = await db.query(
      chatMessages,
      columns: ['text'],
      where: "kind = 'user'",
      orderBy: 'id',
      limit: 1,
    );
    final id = await db.insert(chatSessions, {
      'kind': 'lai',
      'title': firstUser.isEmpty
          ? null
          : ChatSession.titleFrom(firstUser.single['text'] as String),
      'started_at': span['first'],
      'last_at': span['last'],
    });
    await db.update(chatMessages, {'session_id': id});
  }

  /// The current (latest) table definitions, used by onCreate and by the
  /// destructive v1 rebuild.
  static void _createTables(Batch batch) {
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
        source TEXT NOT NULL CHECK (source IN ('lai', 'basahin', 'paalala')),
        active INTEGER NOT NULL DEFAULT 1
      )''');
    batch.execute('''
      CREATE INDEX idx_memories_recall
        ON $memories (category, item_normalized, created_at)''');

    // No dose column, by design.
    batch.execute('''
      CREATE TABLE $medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        times TEXT NOT NULL,
        start_date INTEGER NOT NULL,
        end_date INTEGER,
        added_by TEXT NOT NULL CHECK (added_by IN ('senior', 'family')),
        accepted INTEGER NOT NULL DEFAULT 1,
        active INTEGER NOT NULL DEFAULT 1
      )''');

    batch.execute('''
      CREATE TABLE $reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK (type IN ('medicine', 'appointment', 'bill',
          'home_check', 'custom')),
        title TEXT NOT NULL,
        due_at INTEGER NOT NULL,
        repeat_rule TEXT,
        status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending',
          'confirmed', 'missed', 'expired')),
        linked_memory_id INTEGER REFERENCES $memories (id) ON DELETE SET NULL,
        linked_medicine_id INTEGER
          REFERENCES $medicines (id) ON DELETE SET NULL,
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

    // source_id points into memories, medicines or reminders depending on
    // source, so it has no foreign key; repositories retire the item when
    // its source is edited, deleted or expires.
    batch.execute('''
      CREATE TABLE $practiceItems (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        source TEXT NOT NULL CHECK (source IN ('memory', 'medicine',
          'reminder')),
        source_id INTEGER NOT NULL,
        question TEXT NOT NULL,
        answer_keywords TEXT NOT NULL,
        box INTEGER NOT NULL DEFAULT 1 CHECK (box BETWEEN 1 AND 5),
        next_due INTEGER NOT NULL,
        retired INTEGER NOT NULL DEFAULT 0
      )''');
    batch.execute('''
      CREATE INDEX idx_practice_due ON $practiceItems (retired, next_due)''');
    batch.execute(
      '''
      CREATE INDEX idx_practice_source ON $practiceItems (source, source_id)''',
    );

    batch.execute('''
      CREATE TABLE $practiceLogs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        practice_item_id INTEGER NOT NULL
          REFERENCES $practiceItems (id) ON DELETE CASCADE,
        asked_at INTEGER NOT NULL,
        box INTEGER NOT NULL DEFAULT 1,
        result TEXT NOT NULL CHECK (result IN ('correct', 'wrong', 'forgot'))
      )''');

    batch.execute('''
      CREATE TABLE $familyLink (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        member_name TEXT,
        pairing_id TEXT,
        family_phone TEXT,
        senior_consent_date INTEGER,
        family_consent_date INTEGER,
        shared_items TEXT NOT NULL DEFAULT '',
        urgent_alert INTEGER NOT NULL DEFAULT 0,
        family_may_add_medicine INTEGER NOT NULL DEFAULT 0
      )''');

    batch.execute('''
      CREATE TABLE $familyMessages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK (type IN ('daily_summary', 'urgent_alert',
          'family_reply', 'medicine_change')),
        sent_at INTEGER NOT NULL,
        seen_at INTEGER,
        body TEXT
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
        date_reminder_evening TEXT NOT NULL DEFAULT '19:00',
        date_reminder_morning TEXT NOT NULL DEFAULT '08:00',
        auto_save INTEGER NOT NULL DEFAULT 1,
        online_ai INTEGER NOT NULL DEFAULT 1,
        names_to_mask TEXT NOT NULL DEFAULT '',
        senior_name TEXT,
        theme_mode TEXT NOT NULL DEFAULT 'system',
        shared_phone INTEGER NOT NULL DEFAULT 0,
        lock TEXT NOT NULL DEFAULT 'none' CHECK (lock IN ('none',
          'fingerprint', 'pin')),
        consent_date INTEGER,
        consent_version TEXT,
        participant_code TEXT,
        setup_done INTEGER NOT NULL DEFAULT 0,
        setup_tasks_done TEXT NOT NULL DEFAULT '',
        test_mode INTEGER NOT NULL DEFAULT 0
      )''');

    // Evaluation and usage tracking. No transcript or document text is
    // stored here outside the researcher's test mode.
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

    batch.execute(_chatMessagesTable);
    batch.execute(_chatSessionsTable);
    batch.execute(_chatSessionIndex);
  }
}
