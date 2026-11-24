import '../models/practice_item.dart';
import '../models/practice_log.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';

/// Reads and writes `practice_items` and `practice_logs`.
class PracticeRepository {
  PracticeRepository(this._database);

  final AppDatabase _database;

  /// At most this many questions per day.
  static const int dailyLimit = 3;

  Database get _db => _database.db;

  Future<PracticeItem> insert(PracticeItem item) async {
    item.validate();
    final id = await _db.insert(Schema.practiceItems, item.toMap()..remove('id'));
    return item.copyWith(id: id);
  }

  Future<PracticeItem> update(PracticeItem item) async {
    if (item.id == null) throw ArgumentError('PracticeItem has no id');
    item.validate();
    await _db.update(
      Schema.practiceItems,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
    return item;
  }

  Future<PracticeItem?> getById(int id) async {
    final rows = await _db.query(
      Schema.practiceItems,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : PracticeItem.fromMap(rows.first);
  }

  /// Up to [limit] due items, lowest box first, then the most overdue.
  Future<List<PracticeItem>> dueItems(
    DateTime now, {
    int limit = dailyLimit,
  }) async {
    final rows = await _db.query(
      Schema.practiceItems,
      where: 'retired = 0 AND next_due <= ?',
      whereArgs: [now.millisecondsSinceEpoch],
      orderBy: 'box ASC, next_due ASC, id ASC',
      limit: limit,
    );
    return rows.map(PracticeItem.fromMap).toList();
  }

  Future<List<PracticeItem>> forSource(
    PracticeSource source,
    int sourceId,
  ) async {
    final rows = await _db.query(
      Schema.practiceItems,
      where: 'source = ? AND source_id = ?',
      whereArgs: [source.dbValue, sourceId],
    );
    return rows.map(PracticeItem.fromMap).toList();
  }

  /// Retires every active item built from one source row (for example when
  /// the item location changed or the date passed).
  Future<int> retireForSource(PracticeSource source, int sourceId) =>
      _db.update(
        Schema.practiceItems,
        {'retired': 1},
        where: 'source = ? AND source_id = ? AND retired = 0',
        whereArgs: [source.dbValue, sourceId],
      );

  Future<PracticeLog> addLog(PracticeLog log) async {
    final id = await _db.insert(Schema.practiceLogs, log.toMap()..remove('id'));
    return PracticeLog(
      id: id,
      practiceItemId: log.practiceItemId,
      askedAt: log.askedAt,
      result: log.result,
    );
  }

  /// Number of questions already answered since [since] (today's count).
  Future<int> logsSince(DateTime since) async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS n FROM ${Schema.practiceLogs} WHERE asked_at >= ?',
      [since.millisecondsSinceEpoch],
    );
    return rows.first['n'] as int;
  }

  /// Every log, for the researcher CSV export.
  Future<List<PracticeLog>> allLogs() async {
    final rows = await _db.query(
      Schema.practiceLogs,
      orderBy: 'asked_at ASC, id ASC',
    );
    return rows.map(PracticeLog.fromMap).toList();
  }
}
