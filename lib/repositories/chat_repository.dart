import '../config/app_config.dart';
import '../models/chat_session.dart';
import '../models/lai_message.dart';
import '../models/validation_exception.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';

/// Lai's history, in sessions: each chat, with what Lai said on the other
/// screens meanwhile kept in it as notices ("Abiso"). Keeps the newest
/// [AppConfig.sessionKeep] sessions and the newest
/// [AppConfig.chatHistoryLimit] messages in each. "Burahin lahat" clears it
/// with every other table.
class ChatRepository {
  const ChatRepository(this._database);

  final AppDatabase _database;

  Database get _db => _database.db;

  // ---- Sessions ----

  /// Starts an empty session at [at] and drops the oldest beyond the limit.
  Future<ChatSession> startSession(DateTime at) async {
    final session = ChatSession(startedAt: at, lastAt: at);
    session.validate();
    final id = await _db.insert(
      Schema.chatSessions,
      session.toMap()..remove('id'),
    );
    await _pruneSessions();
    return session.copyWith(id: id);
  }

  /// The sessions, newest first, with their message counts. Empty sessions
  /// (started but never used) are left out.
  Future<List<ChatSession>> sessions() async {
    final rows = await _db.rawQuery(
      'SELECT s.*, COUNT(m.id) AS message_count '
      'FROM ${Schema.chatSessions} s '
      'JOIN ${Schema.chatMessages} m ON m.session_id = s.id '
      'GROUP BY s.id ORDER BY s.last_at DESC, s.id DESC',
    );
    return rows.map(ChatSession.fromMap).toList();
  }

  /// The newest session that is not archived, or null if there is none.
  Future<ChatSession?> latest() async {
    final rows = await _db.query(
      Schema.chatSessions,
      where: 'archived = 0',
      orderBy: 'last_at DESC, id DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : ChatSession.fromMap(rows.single);
  }

  Future<ChatSession?> session(int id) async {
    final rows = await _db.query(
      Schema.chatSessions,
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : ChatSession.fromMap(rows.single);
  }

  /// Removes a session and its messages together.
  Future<void> deleteSession(int id) => _db.transaction((txn) async {
    await txn.delete(
      Schema.chatMessages,
      where: 'session_id = ?',
      whereArgs: [id],
    );
    await txn.delete(Schema.chatSessions, where: 'id = ?', whereArgs: [id]);
  });

  /// Renames a chat; the title is cut to one line, with doses blanked.
  Future<ChatSession> rename(ChatSession session, String title) async {
    final named = session.copyWith(title: ChatSession.titleFrom(title));
    named.validate();
    await _db.update(
      Schema.chatSessions,
      {'title': named.title},
      where: 'id = ?',
      whereArgs: [session.id],
    );
    return named;
  }

  /// Pins a chat to the top of the history (pinned chats are never
  /// pruned), or unpins it.
  Future<void> setPinned(int id, bool pinned) => _db.update(
    Schema.chatSessions,
    {'pinned': DbCodec.fromBool(pinned)},
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Moves a chat to "Naka-archive", or back.
  Future<void> setArchived(int id, bool archived) => _db.update(
    Schema.chatSessions,
    {'archived': DbCodec.fromBool(archived)},
    where: 'id = ?',
    whereArgs: [id],
  );

  /// Keeps the newest [AppConfig.sessionKeep] unpinned sessions.
  Future<void> _pruneSessions() async {
    final old =
        'SELECT id FROM ${Schema.chatSessions} WHERE pinned = 0 '
        'ORDER BY last_at DESC, id DESC LIMIT -1 OFFSET ?';
    final args = [AppConfig.sessionKeep];
    await _db.transaction((txn) async {
      await txn.delete(
        Schema.chatMessages,
        where: 'session_id IN ($old)',
        whereArgs: args,
      );
      await txn.delete(
        Schema.chatSessions,
        where: 'id IN ($old)',
        whereArgs: args,
      );
    });
  }

  // ---- Messages ----

  /// The newest messages of a session, oldest first.
  Future<List<LaiMessage>> messages(
    int sessionId, {
    int limit = AppConfig.chatHistoryLimit,
  }) async {
    final rows = await _db.query(
      Schema.chatMessages,
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'id DESC',
      limit: limit,
    );
    return rows.reversed.map(LaiMessage.fromMap).toList();
  }

  /// Saves [message] in its session (which must be set), moves the
  /// session's last time on, titles it from the first thing the senior
  /// said, and drops the session's oldest messages over the limit.
  Future<LaiMessage> insert(LaiMessage message) async {
    message.validate();
    final sessionId = message.sessionId;
    if (sessionId == null) {
      throw ArgumentError.value(message, 'message', 'No session');
    }
    return _db.transaction((txn) async {
      final id = await txn.insert(
        Schema.chatMessages,
        message.toMap()..remove('id'),
      );
      await txn.rawUpdate(
        'UPDATE ${Schema.chatSessions} SET last_at = MAX(last_at, ?) '
        'WHERE id = ?',
        [message.at.millisecondsSinceEpoch, sessionId],
      );
      if (message.isUser) {
        await txn.update(
          Schema.chatSessions,
          {'title': ChatSession.titleFrom(message.text)},
          where: 'id = ? AND title IS NULL',
          whereArgs: [sessionId],
        );
      }
      await txn.delete(
        Schema.chatMessages,
        where:
            'session_id = ? AND id NOT IN (SELECT id FROM '
            '${Schema.chatMessages} WHERE session_id = ? '
            'ORDER BY id DESC LIMIT ?)',
        whereArgs: [sessionId, sessionId, AppConfig.chatHistoryLimit],
      );
      return message.copyWith(id: id);
    });
  }

  Future<void> update(LaiMessage message) async {
    message.validate();
    await _db.update(
      Schema.chatMessages,
      message.toMap(),
      where: 'id = ?',
      whereArgs: [message.id],
    );
  }
}
