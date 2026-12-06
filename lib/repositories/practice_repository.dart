import '../models/memory.dart';
import '../models/practice_item.dart';
import '../models/practice_log.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';
import '../services/nlp/practice_question_builder.dart';

/// Reads and writes `practice_items` and `practice_logs`.
class PracticeRepository {
  PracticeRepository(
    this._database, [
    this._builder = const PracticeQuestionBuilder(),
  ]);

  final AppDatabase _database;
  final PracticeQuestionBuilder _builder;

  /// At most this many questions per day.
  static const int dailyLimit = 3;

  Database get _db => _database.db;

  Future<PracticeItem> insert(PracticeItem item) async {
    item.validate();
    final id = await _db.insert(
      Schema.practiceItems,
      item.toMap()..remove('id'),
    );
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

  /// Up to [limit] due items: strictly lowest box first (SA-02), then recent
  /// misses, then most overdue, with category diversity within each box.
  Future<List<PracticeItem>> dueItems(
    DateTime now, {
    int limit = dailyLimit,
  }) async {
    if (limit <= 0) return const [];
    final missWindowStart = now
        .subtract(const Duration(days: 14))
        .millisecondsSinceEpoch;
    final rows = await _db.rawQuery(
      '''
      SELECT p.*,
             m.category AS memory_category,
             (SELECT COUNT(*)
              FROM ${Schema.practiceLogs} l
              WHERE l.practice_item_id = p.id
                AND l.asked_at >= ?
                AND l.result IN ('wrong', 'forgot')) AS recent_misses
      FROM ${Schema.practiceItems} p
      LEFT JOIN ${Schema.memories} m
        ON p.source = 'memory' AND p.source_id = m.id
      WHERE p.retired = 0 AND p.next_due <= ?
      ORDER BY p.box ASC, recent_misses DESC, p.next_due ASC, p.id ASC
      ''',
      [missWindowStart, now.millisecondsSinceEpoch],
    );
    if (rows.isEmpty) return const [];

    final picked = <PracticeItem>[];
    final seenCategories = <String>{};
    final deferred = <Map<String, Object?>>[];
    var currentBox = rows.first['box'] as int;

    void flushDeferred() {
      for (final row in deferred) {
        if (picked.length >= limit) break;
        picked.add(PracticeItem.fromMap(row));
      }
      deferred.clear();
    }

    for (final row in rows) {
      if (picked.length >= limit) break;
      final box = row['box'] as int;
      if (box != currentBox) {
        flushDeferred();
        if (picked.length >= limit) break;
        currentBox = box;
      }
      final cat =
          row['memory_category'] as String? ?? '${row['source']}:${row['id']}';
      if (seenCategories.add(cat)) {
        picked.add(PracticeItem.fromMap(row));
      } else {
        deferred.add(row);
      }
    }
    flushDeferred();
    return picked;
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
    log.validate();
    final id = await _db.insert(Schema.practiceLogs, log.toMap()..remove('id'));
    return PracticeLog(
      id: id,
      practiceItemId: log.practiceItemId,
      askedAt: log.askedAt,
      box: log.box,
      result: log.result,
    );
  }

  /// Saves an answer: the item's new box and its log row, in one transaction
  /// so a killed app never keeps one without the other (NF-11). Pass a null
  /// [updated] to log without moving the item (the end-of-session retest).
  Future<void> recordAnswer({
    PracticeItem? updated,
    required PracticeLog log,
  }) async {
    log.validate();
    updated?.validate();
    return _db.transaction((txn) async {
      if (updated != null) {
        await txn.update(
          Schema.practiceItems,
          updated.toMap(),
          where: 'id = ?',
          whereArgs: [updated.id],
        );
      }
      await txn.insert(Schema.practiceLogs, log.toMap()..remove('id'));
    });
  }

  /// Keeps items in step with [memories] (active, newest first): adds a
  /// question for each practicable memory that has none, and retires items
  /// whose memory is no longer practicable (SA-03, SA-04).
  Future<void> sync(List<Memory> memories, DateTime now) async {
    final seenLocations = <String>{};
    for (final m in memories) {
      final key = m.itemNormalized;
      // Newest first, so the first save of an item is its latest location.
      final latest =
          m.category != MemoryCategory.itemLocation ||
          key == null ||
          seenLocations.add(key);
      final q = _builder.build(m, now, latest: latest);
      final items = await forSource(PracticeSource.memory, m.id!);
      final active = items.any((i) => !i.retired);
      if (q == null) {
        if (active) await retireForSource(PracticeSource.memory, m.id!);
      } else if (!active) {
        await insert(
          PracticeItem(
            source: PracticeSource.memory,
            sourceId: m.id!,
            question: q.question,
            answerKeywords: q.keywords,
            nextDue: now,
          ),
        );
      }
    }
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
