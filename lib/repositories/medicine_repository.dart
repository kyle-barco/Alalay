import '../models/medicine.dart';
import '../models/practice_item.dart';
import '../models/reminder.dart';
import '../services/clock.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';
import 'reminder_repository.dart';

/// Reads and writes `medicines` and the daily reminders each schedule owns.
///
/// A schedule and its reminders are always written in one transaction, so
/// a closed or killed app never leaves a schedule without its reminders.
class MedicineRepository {
  MedicineRepository(this._database, this._clock);

  final AppDatabase _database;
  final Clock _clock;

  Database get _db => _database.db;

  /// Saves a new schedule and its first reminders. Family-added schedules
  /// are stored unaccepted and get reminders only after [accept].
  Future<Medicine> add(Medicine medicine) async {
    medicine.validate();
    late Medicine saved;
    await _db.transaction((txn) async {
      saved = await _insert(txn, medicine);
    });
    return saved;
  }

  /// Replaces every senior-entered schedule (Setup can run again without
  /// duplicating medicines). Pending reminders of the old schedules are
  /// removed; answered ones stay for the study's confirmation rate.
  Future<List<Medicine>> replaceSeniorSchedules(
    List<Medicine> schedules,
  ) async {
    for (final m in schedules) {
      m.validate();
    }
    final saved = <Medicine>[];
    await _db.transaction((txn) async {
      final old = await txn.query(
        Schema.medicines,
        columns: ['id'],
        where: 'added_by = ? AND active = 1',
        whereArgs: [MedicineAddedBy.senior.dbValue],
      );
      for (final row in old) {
        await _deactivate(txn, row['id'] as int);
      }
      for (final m in schedules) {
        saved.add(await _insert(txn, m));
      }
    });
    return saved;
  }

  /// The senior said "Oo" to a family-added schedule: activate it and
  /// create its reminders.
  Future<Medicine> accept(int id) async {
    late Medicine accepted;
    await _db.transaction((txn) async {
      final rows = await txn.query(
        Schema.medicines,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) throw ArgumentError('No medicine $id');
      accepted = Medicine.fromMap(rows.first).copyWith(accepted: true);
      await txn.update(
        Schema.medicines,
        {'accepted': 1},
        where: 'id = ?',
        whereArgs: [id],
      );
      await _insertReminders(txn, accepted);
    });
    return accepted;
  }

  /// Stops a schedule: it stays in the table for history, its pending
  /// reminders are removed and its practice items retired.
  Future<void> remove(int id) => _db.transaction((txn) => _deactivate(txn, id));

  Future<Medicine?> getById(int id) async {
    final rows = await _db.query(
      Schema.medicines,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Medicine.fromMap(rows.first);
  }

  /// Active schedules, accepted or waiting for the senior's "Oo".
  Future<List<Medicine>> listActive({bool acceptedOnly = false}) async {
    final rows = await _db.query(
      Schema.medicines,
      where: acceptedOnly ? 'active = 1 AND accepted = 1' : 'active = 1',
      orderBy: 'id ASC',
    );
    return rows.map(Medicine.fromMap).toList();
  }

  /// Schedules that are running on [date] (Sanayin and Paalala use this).
  Future<List<Medicine>> activeOn(DateTime date) async {
    final all = await listActive(acceptedOnly: true);
    return all.where((m) => m.isActiveOn(date)).toList();
  }

  Future<Medicine> _insert(Transaction txn, Medicine medicine) async {
    final id = await txn.insert(
      Schema.medicines,
      medicine.toMap()..remove('id'),
    );
    final saved = medicine.copyWith(id: id);
    if (saved.accepted) await _insertReminders(txn, saved);
    return saved;
  }

  Future<void> _insertReminders(Transaction txn, Medicine medicine) async {
    for (final r in medicine.firstReminders(_clock.now())) {
      await ReminderRepository.insertIn(txn, r);
    }
  }

  Future<void> _deactivate(Transaction txn, int id) async {
    await txn.update(
      Schema.medicines,
      {'active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
    await txn.delete(
      Schema.reminders,
      where: 'linked_medicine_id = ? AND status = ?',
      whereArgs: [id, ReminderStatus.pending.dbValue],
    );
    await txn.update(
      Schema.practiceItems,
      {'retired': 1},
      where: 'source = ? AND source_id = ? AND retired = 0',
      whereArgs: [PracticeSource.medicine.dbValue, id],
    );
  }
}
