import '../models/family_link.dart';
import '../models/family_message.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';

/// Reads and writes `family_link` (one row) and `family_messages`.
///
/// Sprint 1 stores the family phone number used by the call button; the
/// pairing and the Firestore sync are added in Sprint 2.
class FamilyRepository {
  FamilyRepository(this._database);

  final AppDatabase _database;

  Database get _db => _database.db;

  /// The family link, or an empty one if nothing is saved yet.
  Future<FamilyLink> load() async {
    final rows = await _db.query(Schema.familyLink, where: 'id = 1', limit: 1);
    return rows.isEmpty ? const FamilyLink() : FamilyLink.fromMap(rows.first);
  }

  Future<FamilyLink> save(FamilyLink link) async {
    link.validate();
    await _db.insert(
      Schema.familyLink,
      link.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return link;
  }

  Future<FamilyMessage> addMessage(FamilyMessage message) async {
    final id = await _db.insert(
      Schema.familyMessages,
      message.toMap()..remove('id'),
    );
    return FamilyMessage.fromMap({...message.toMap(), 'id': id});
  }

  /// Messages, newest first.
  Future<List<FamilyMessage>> messages({int limit = 50}) async {
    final rows = await _db.query(
      Schema.familyMessages,
      orderBy: 'sent_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(FamilyMessage.fromMap).toList();
  }

  /// Removes messages older than the 30-day retention.
  Future<int> deleteExpired(DateTime now) => _db.delete(
    Schema.familyMessages,
    where: 'sent_at < ?',
    whereArgs: [now.subtract(FamilyMessage.retention).millisecondsSinceEpoch],
  );
}
