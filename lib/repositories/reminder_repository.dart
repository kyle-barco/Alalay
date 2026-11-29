import '../models/memory.dart';
import '../models/reminder.dart';
import '../models/reminder_response.dart';
import '../models/validation_exception.dart';
import '../services/clock.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';
import 'memory_repository.dart';

/// Reads and writes `reminders` and `reminder_responses`.
class ReminderRepository {
  ReminderRepository(this._database, this._clock);

  final AppDatabase _database;
  final Clock _clock;

  Database get _db => _database.db;

  /// Validates and inserts a reminder. Past times are never inserted
  /// (Level 3: never schedule a past date). The row id doubles as the
  /// notification id, so each occurrence has its own alarm.
  Future<Reminder> insert(Reminder reminder) async {
    reminder.validate();
    if (reminder.isInPast(_clock.now())) {
      throw const ValidationException('due_at', 'Reminders are never past');
    }
    late Reminder saved;
    await _db.transaction((txn) async {
      saved = await insertIn(txn, reminder);
    });
    return saved;
  }

  /// Inserts inside an existing transaction (used by MedicineRepository so
  /// a schedule and its reminders are written together).
  static Future<Reminder> insertIn(Transaction txn, Reminder reminder) async {
    final id = await txn.insert(
      Schema.reminders,
      reminder.toMap()..remove('id'),
    );
    await txn.update(
      Schema.reminders,
      {'notification_id': id},
      where: 'id = ?',
      whereArgs: [id],
    );
    return reminder.copyWith(id: id, notificationId: id);
  }

  Future<Reminder> update(Reminder reminder) async {
    if (reminder.id == null) throw ArgumentError('Reminder has no id');
    reminder.validate();
    await _db.update(
      Schema.reminders,
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
    return reminder;
  }

  Future<void> delete(int id) =>
      _db.delete(Schema.reminders, where: 'id = ?', whereArgs: [id]);

  Future<Reminder?> getById(int id) async {
    final rows = await _db.query(
      Schema.reminders,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Reminder.fromMap(rows.first);
  }

  /// All pending reminders, soonest first (used to reschedule on boot).
  Future<List<Reminder>> listPending() => _queryPending();

  /// The next pending reminder at or after [now] (Home screen card).
  Future<Reminder?> nextPending(DateTime now) async {
    final list = await _queryPending(
      extraWhere: ' AND due_at >= ?',
      extraArgs: [now.millisecondsSinceEpoch],
      limit: 1,
    );
    return list.isEmpty ? null : list.first;
  }

  /// Every reminder due on [day], any status, earliest first ("Ngayong araw").
  Future<List<Reminder>> forDay(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final rows = await _db.query(
      Schema.reminders,
      where: 'due_at >= ? AND due_at < ?',
      whereArgs: [start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
      orderBy: 'due_at ASC, id ASC',
    );
    return rows.map(Reminder.fromMap).toList();
  }

  /// Pending reminders that are not medicine doses, from [now] on ("Mga
  /// petsa": check-ups, bills, home checks).
  Future<List<Reminder>> upcomingDates(DateTime now, {int limit = 30}) async {
    final rows = await _db.query(
      Schema.reminders,
      where: "status = 'pending' AND type != 'medicine' AND due_at >= ?",
      whereArgs: [now.millisecondsSinceEpoch],
      orderBy: 'due_at ASC, id ASC',
      limit: limit,
    );
    return rows.map(Reminder.fromMap).toList();
  }

  /// Reminders that were answered, missed or expired, newest first
  /// (Kasaysayan).
  Future<List<Reminder>> history({int limit = 50}) async {
    final rows = await _db.query(
      Schema.reminders,
      where: "status != 'pending'",
      orderBy: 'due_at DESC, id DESC',
      limit: limit,
    );
    return rows.map(Reminder.fromMap).toList();
  }

  /// Pending reminders due in [from, to) – "2 pa ngayong araw".
  Future<List<Reminder>> pendingBetween(DateTime from, DateTime to) =>
      _queryPending(
        extraWhere: ' AND due_at >= ? AND due_at < ?',
        extraArgs: [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
      );

  /// Pending reminders of [type] due at or before [until] — for example the
  /// medicine reminder that "Nakainom na ako" should close.
  Future<List<Reminder>> pendingDueBy(ReminderType type, DateTime until) =>
      _queryPending(
        extraWhere: ' AND type = ? AND due_at <= ?',
        extraArgs: [type.dbValue, until.millisecondsSinceEpoch],
      );

  /// Pending reminders that belong to a medicine schedule.
  Future<List<Reminder>> pendingForMedicine(int medicineId) => _queryPending(
    extraWhere: ' AND linked_medicine_id = ?',
    extraArgs: [medicineId],
  );

  Future<List<Reminder>> forMemory(int memoryId) async {
    final rows = await _db.query(
      Schema.reminders,
      where: 'linked_memory_id = ?',
      whereArgs: [memoryId],
      orderBy: 'due_at ASC',
    );
    return rows.map(Reminder.fromMap).toList();
  }

  /// Writes one answer atomically (NF-11): the new reminder state, the
  /// response row and, for "Oo" on a medicine, its `medicine_log` memory.
  /// Either all of it is saved or none of it.
  Future<void> recordAnswer({
    required Reminder updated,
    required ReminderResponse response,
    Memory? medicineLog,
  }) async {
    if (updated.id == null) throw ArgumentError('Reminder has no id');
    updated.validate();
    await _db.transaction((txn) async {
      await txn.update(
        Schema.reminders,
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [updated.id],
      );
      await txn.insert(
        Schema.reminderResponses,
        response.toMap()..remove('id'),
      );
      if (medicineLog != null) {
        await MemoryRepository.insertIn(txn, medicineLog);
      }
    });
  }

  /// The latest occurrence (any status but expired) of every daily medicine
  /// reminder, one per medicine and time. Used to top up the 7-day window.
  Future<List<Reminder>> latestDailyMedicineReminders() async {
    final rows = await _db.rawQuery(
      'SELECT *, MAX(due_at) FROM ${Schema.reminders} '
      'WHERE repeat_rule IS NOT NULL AND linked_medicine_id IS NOT NULL '
      'AND status != ? GROUP BY linked_medicine_id, repeat_rule',
      [ReminderStatus.expired.dbValue],
    );
    return rows.map(Reminder.fromMap).toList();
  }

  Future<ReminderResponse> addResponse(ReminderResponse response) async {
    final id = await _db.insert(
      Schema.reminderResponses,
      response.toMap()..remove('id'),
    );
    return ReminderResponse(
      id: id,
      reminderId: response.reminderId,
      answer: response.answer,
      answeredAt: response.answeredAt,
    );
  }

  Future<List<ReminderResponse>> responsesFor(int reminderId) async {
    final rows = await _db.query(
      Schema.reminderResponses,
      where: 'reminder_id = ?',
      whereArgs: [reminderId],
      orderBy: 'answered_at ASC, id ASC',
    );
    return rows.map(ReminderResponse.fromMap).toList();
  }

  /// Every response, for the researcher CSV export.
  Future<List<ReminderResponse>> allResponses() async {
    final rows = await _db.query(
      Schema.reminderResponses,
      orderBy: 'answered_at ASC, id ASC',
    );
    return rows.map(ReminderResponse.fromMap).toList();
  }

  Future<List<Reminder>> _queryPending({
    String extraWhere = '',
    List<Object> extraArgs = const [],
    int? limit,
  }) async {
    final rows = await _db.query(
      Schema.reminders,
      where: 'status = ?$extraWhere',
      whereArgs: [ReminderStatus.pending.dbValue, ...extraArgs],
      orderBy: 'due_at ASC, id ASC',
      limit: limit,
    );
    return rows.map(Reminder.fromMap).toList();
  }
}
