import '../config/app_config.dart';
import '../models/lai_message.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';

/// The Lai chat history. Keeps only the newest [AppConfig.chatHistoryLimit]
/// messages; "Burahin lahat" clears it with every other table.
class ChatRepository {
  const ChatRepository(this._database);

  final AppDatabase _database;

  Database get _db => _database.db;

  /// The newest messages, oldest first.
  Future<List<LaiMessage>> recent({
    int limit = AppConfig.chatHistoryLimit,
  }) async {
    final rows = await _db.query(
      Schema.chatMessages,
      orderBy: 'id DESC',
      limit: limit,
    );
    return rows.reversed.map(LaiMessage.fromMap).toList();
  }

  /// Saves [message] and drops the oldest ones over the limit.
  Future<LaiMessage> insert(LaiMessage message) async {
    message.validate();
    final id = await _db.insert(
      Schema.chatMessages,
      message.toMap()..remove('id'),
    );
    await _db.delete(
      Schema.chatMessages,
      where:
          'id NOT IN (SELECT id FROM ${Schema.chatMessages} '
          'ORDER BY id DESC LIMIT ?)',
      whereArgs: [AppConfig.chatHistoryLimit],
    );
    return message.copyWith(id: id);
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

  Future<void> clear() => _db.delete(Schema.chatMessages);
}
