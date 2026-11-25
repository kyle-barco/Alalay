import '../models/memory.dart';
import '../models/practice_item.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';
import '../services/nlp/synonyms.dart';
import '../services/nlp/text_matcher.dart';

/// Reads and writes the `memories` table. The only place memory SQL lives.
class MemoryRepository {
  MemoryRepository(this._database, this._synonyms, this._matcher);

  final AppDatabase _database;
  final Synonyms _synonyms;
  final TextMatcher _matcher;

  /// How many recent rows the fuzzy fallback scans.
  static const int fuzzyScanLimit = 500;

  Database get _db => _database.db;

  /// Validates, fills `item_normalized`, inserts, and returns the saved row.
  Future<Memory> save(Memory memory) async {
    final prepared = _prepare(memory);
    final id = await _db.insert(
      Schema.memories,
      prepared.toMap()..remove('id'),
    );
    return prepared.copyWith(id: id);
  }

  /// Validates and inserts inside an existing transaction (used by
  /// [ReminderRepository.recordAnswer] so a medicine log and its answer are
  /// written together). shortcut: `item_normalized` is only lower-cased here,
  /// not synonym-resolved; fine for medicine names, upgrade if another
  /// caller needs recall by synonym.
  static Future<Memory> insertIn(Transaction txn, Memory memory) async {
    memory.validate();
    final item = memory.item?.trim().toLowerCase();
    final prepared = memory.copyWith(
      itemNormalized: item == null || item.isEmpty ? null : item,
    );
    final id = await txn.insert(
      Schema.memories,
      prepared.toMap()..remove('id'),
    );
    return prepared.copyWith(id: id);
  }

  /// Validates and updates an existing memory (edit in the Library).
  /// Practice questions built from the old text are retired.
  Future<Memory> update(Memory memory) async {
    if (memory.id == null) throw ArgumentError('Memory has no id');
    final prepared = _prepare(memory);
    await _db.transaction((txn) async {
      await txn.update(
        Schema.memories,
        prepared.toMap(),
        where: 'id = ?',
        whereArgs: [memory.id],
      );
      await _retirePractice(txn, memory.id!);
    });
    return prepared;
  }

  /// Saves [replacement] and marks [oldId] inactive in one transaction
  /// ("Mali, nasa mesa pala").
  Future<Memory> replace(int oldId, Memory replacement) async {
    final prepared = _prepare(replacement);
    late int id;
    await _db.transaction((txn) async {
      await txn.update(
        Schema.memories,
        {'active': 0},
        where: 'id = ?',
        whereArgs: [oldId],
      );
      await _retirePractice(txn, oldId);
      id = await txn.insert(Schema.memories, prepared.toMap()..remove('id'));
    });
    return prepared.copyWith(id: id);
  }

  /// Permanently deletes a memory ("Mali" undo, or Burahin in the Library).
  /// Its practice items are retired; linked reminders keep running but
  /// lose the link.
  Future<void> delete(int id) => _db.transaction((txn) async {
    await _retirePractice(txn, id);
    await txn.delete(Schema.memories, where: 'id = ?', whereArgs: [id]);
  });

  Future<void> _retirePractice(Transaction txn, int memoryId) => txn.update(
    Schema.practiceItems,
    {'retired': 1},
    where: 'source = ? AND source_id = ? AND retired = 0',
    whereArgs: [PracticeSource.memory.dbValue, memoryId],
  );

  Future<Memory?> getById(int id) async {
    final rows = await _db.query(
      Schema.memories,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Memory.fromMap(rows.first);
  }

  /// Active memories grouped by category, each group newest first (the
  /// Library).
  Future<Map<MemoryCategory, List<Memory>>> groupedByCategory() async {
    final all = await listActive();
    final grouped = <MemoryCategory, List<Memory>>{};
    for (final m in all) {
      grouped.putIfAbsent(m.category, () => []).add(m);
    }
    return grouped;
  }

  /// Active memories, newest first, optionally for one category.
  Future<List<Memory>> listActive({MemoryCategory? category}) async {
    final rows = await _db.query(
      Schema.memories,
      where: category == null ? 'active = 1' : 'active = 1 AND category = ?',
      whereArgs: category == null ? null : [category.dbValue],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Memory.fromMap).toList();
  }

  /// The most recent active memory about [item] ("Nasaan ang salamin ko?").
  ///
  /// 1. Exact match on the synonym-resolved name (indexed).
  /// 2. Otherwise, a fuzzy match over recent rows ("salamim", "susi" ->
  ///    "susi ng bahay").
  Future<Memory?> findLatestByItem(
    String item, {
    List<MemoryCategory>? categories,
  }) async {
    final canonical = _synonyms.canonicalize(item);
    if (canonical.isEmpty) return null;

    final catFilter = _categoryFilter(categories);
    final exact = await _db.query(
      Schema.memories,
      where: 'active = 1 AND item_normalized = ?${catFilter.sql}',
      whereArgs: [canonical, ...catFilter.args],
      orderBy: 'created_at DESC, id DESC',
      limit: 1,
    );
    if (exact.isNotEmpty) return Memory.fromMap(exact.first);

    final recent = await _db.query(
      Schema.memories,
      where: 'active = 1 AND item_normalized IS NOT NULL${catFilter.sql}',
      whereArgs: catFilter.args,
      orderBy: 'created_at DESC, id DESC',
      limit: fuzzyScanLimit,
    );
    for (final row in recent) {
      final candidate = row['item_normalized'] as String;
      if (_matcher.phraseMatches(canonical, candidate)) {
        return Memory.fromMap(row);
      }
    }
    return null;
  }

  /// The most recent active memory whose item, place or content mentions
  /// every word of [query] (used for notes: "Ano ang sabi ng doktor?").
  Future<Memory?> findLatestByText(
    String query, {
    List<MemoryCategory>? categories,
  }) async {
    final words = _matcher.tokens(query);
    if (words.isEmpty) return null;
    final catFilter = _categoryFilter(categories);
    final recent = await _db.query(
      Schema.memories,
      where: 'active = 1${catFilter.sql}',
      whereArgs: catFilter.args,
      orderBy: 'created_at DESC, id DESC',
      limit: fuzzyScanLimit,
    );
    for (final row in recent) {
      final haystack = [
        row['item'],
        row['place'],
        row['content'],
      ].whereType<String>().join(' ');
      if (_matcher.phraseMatches(query, haystack)) return Memory.fromMap(row);
    }
    return null;
  }

  /// Latest medicine log for [medicineName] at or after [since]
  /// ("Nakainom na ba ako ng gamot ngayong umaga?").
  Future<Memory?> latestMedicineLog({
    String? medicineName,
    required DateTime since,
  }) async {
    final rows = await _db.query(
      Schema.memories,
      where: 'active = 1 AND category = ? AND created_at >= ?',
      whereArgs: [
        MemoryCategory.medicineLog.dbValue,
        since.millisecondsSinceEpoch,
      ],
      orderBy: 'created_at DESC, id DESC',
    );
    for (final row in rows) {
      if (medicineName == null ||
          _matcher.phraseMatches(medicineName, row['item'] as String? ?? '')) {
        return Memory.fromMap(row);
      }
    }
    return null;
  }

  Memory _prepare(Memory memory) {
    memory.validate();
    final item = memory.item;
    final normalized = item == null ? '' : _synonyms.canonicalize(item);
    return Memory(
      id: memory.id,
      category: memory.category,
      item: memory.item,
      itemNormalized: normalized.isEmpty ? null : normalized,
      place: memory.place,
      content: memory.content,
      eventDate: memory.eventDate,
      createdAt: memory.createdAt,
      source: memory.source,
      active: memory.active,
    );
  }

  ({String sql, List<Object> args}) _categoryFilter(
    List<MemoryCategory>? categories,
  ) {
    if (categories == null || categories.isEmpty) return (sql: '', args: []);
    final marks = List.filled(categories.length, '?').join(', ');
    return (
      sql: ' AND category IN ($marks)',
      args: categories.map((c) => c.dbValue).toList(),
    );
  }
}
