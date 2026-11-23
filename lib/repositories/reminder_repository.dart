import '../models/reminder.dart';
import '../models/reminder_response.dart';
import '../services/database/app_database.dart';
import '../services/database/schema.dart';

/// Reads and writes `reminders` and `reminder_responses`.
class ReminderRepository {
  ReminderRepository(this._database);

  final AppDatabase _database;

  Database get _db => _database.db;

  /// Validates and inserts a reminder. The row id doubles as the
  /// notification id, so each occurrence has its own alarm.
  Future<Reminder> insert(Reminder reminder) async {
    reminder.validate();
    late Reminder saved;
    await _db.transaction((txn) async {
      final id = await txn.insert(
        Schema.reminders,
        reminder.toMap()..remove('id'),
      );
      saved = reminder.copyWith(id: id, notificationId: id);
      await txn.update(
        Schema.reminders,
        {'notification_id': id},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    return saved;
  }

  /// Replaces the Setup medicine schedule in one transaction: removes the
  /// pending daily medicine reminders and inserts [replacements]. Running
  /// Setup again therefore never duplicates medicines.
  Future<List<Reminder>> replaceMedicineSchedule(
    List<Reminder> replacements,
  ) async {
    for (final r in replacements) {
      r.validate();
    }
    final saved = <Reminder>[];
    await _db.transaction((txn) async {
      await txn.delete(
        Schema.reminders,
        where: 'type = ? AND status = ? AND repeat_rule IS NOT NULL',
        whereArgs: [ReminderType.medicine.dbValue, ReminderStatus.pending.dbValue],
      );
      for (final r in replacements) {
        final id = await txn.insert(Schema.reminders, r.toMap()..remove('id'));
        await txn.update(
          Schema.reminders,
          {'notification_id': id},
          where: 'id = ?',
          whereArgs: [id],
        );
        saved.add(r.copyWith(id: id, notificationId: id));
      }
    });
    return saved;
  }

  /// Pending daily medicine reminders (the current Setup schedule).
  Future<List<Reminder>> medicineSchedule() => _queryPending(
    extraWhere: ' AND type = ? AND repeat_rule IS NOT NULL',
    extraArgs: [ReminderType.medicine.dbValue],
  );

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

  /// Pending reminders of [type] due at or before [until] — for example the
  /// medicine reminder that "Nakainom na ako" should close.
  Future<List<Reminder>> pendingDueBy(ReminderType type, DateTime until) =>
      _queryPending(
        extraWhere: ' AND type = ? AND due_at <= ?',
        extraArgs: [type.dbValue, until.millisecondsSinceEpoch],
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
