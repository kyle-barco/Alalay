import 'validation_exception.dart';

enum ReminderType {
  medicine('medicine'),
  appointment('appointment'),
  bill('bill'),
  custom('custom');

  const ReminderType(this.dbValue);
  final String dbValue;

  static ReminderType fromDb(String value) => values.firstWhere(
    (t) => t.dbValue == value,
    orElse: () => throw ValidationException('type', 'Unknown: $value'),
  );
}

enum ReminderStatus {
  pending('pending'),
  confirmed('confirmed'),
  missed('missed');

  const ReminderStatus(this.dbValue);
  final String dbValue;

  static ReminderStatus fromDb(String value) => values.firstWhere(
    (s) => s.dbValue == value,
    orElse: () => throw ValidationException('status', 'Unknown: $value'),
  );
}

/// One scheduled reminder occurrence.
///
/// State machine:
/// * `pending` -> [confirm] -> `confirmed`
/// * `pending` -> [snooze] (Hindi pa / Mamaya na / no answer) -> `pending`,
///   due again in [repeatInterval]; after [maxRepeats] repeats -> `missed`
/// * `pending` -> [markMissed] -> `missed`
///
/// Daily reminders ("tuwing 8 ng umaga") keep their time of day in
/// [repeatRule] as `daily@HH:mm`. When an occurrence is confirmed or missed,
/// [nextOccurrence] gives the next day's pending reminder.
class Reminder {
  const Reminder({
    this.id,
    required this.type,
    required this.title,
    required this.dueAt,
    this.repeatRule,
    this.status = ReminderStatus.pending,
    this.linkedMemoryId,
    this.notificationId,
    this.attempts = 0,
  });

  /// Time between repeats when the senior does not confirm.
  static const Duration repeatInterval = Duration(minutes: 10);

  /// Number of repeats before the reminder is marked missed.
  static const int maxRepeats = 3;

  static final RegExp _dailyRule = RegExp(r'^daily@([01]\d|2[0-3]):([0-5]\d)$');

  final int? id;
  final ReminderType type;
  final String title;
  final DateTime dueAt;

  /// null (one-off) or `daily@HH:mm`.
  final String? repeatRule;
  final ReminderStatus status;
  final int? linkedMemoryId;

  /// Id used with flutter_local_notifications to cancel or reschedule.
  final int? notificationId;

  /// How many times this occurrence has already been repeated.
  final int attempts;

  bool get isPending => status == ReminderStatus.pending;
  bool get isRepeating => repeatRule != null;
  bool get repeatsExhausted => attempts >= maxRepeats;

  /// Builds a daily repeat rule such as `daily@08:00`.
  static String dailyRule(int hour, int minute) =>
      'daily@${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}';

  void validate() {
    if (title.trim().isEmpty) {
      throw const ValidationException('title', 'Title required');
    }
    if (dosePattern.hasMatch(title)) {
      // Rule 5: medicine reminders never mention a dose.
      throw const ValidationException('title', 'Doses are never stored');
    }
    if (repeatRule != null && !_dailyRule.hasMatch(repeatRule!)) {
      throw ValidationException('repeat_rule', 'Unsupported: $repeatRule');
    }
    if (attempts < 0 || attempts > maxRepeats) {
      throw ValidationException('attempts', 'Out of range: $attempts');
    }
  }

  /// "Oo": the senior confirmed.
  Reminder confirm() => _copy(status: ReminderStatus.confirmed);

  /// "Hindi pa", "Mamaya na" or no answer: ask again in 10 minutes.
  /// After [maxRepeats] repeats the reminder becomes missed instead.
  Reminder snooze(DateTime now) {
    if (!isPending) return this;
    if (repeatsExhausted) return markMissed();
    return _copy(dueAt: now.add(repeatInterval), attempts: attempts + 1);
  }

  Reminder markMissed() => _copy(status: ReminderStatus.missed);

  /// The next pending occurrence of a daily reminder, or null for one-offs.
  Reminder? nextOccurrence() {
    final match = repeatRule == null ? null : _dailyRule.firstMatch(repeatRule!);
    if (match == null) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final next = DateTime(dueAt.year, dueAt.month, dueAt.day + 1, hour, minute);
    return Reminder(
      type: type,
      title: title,
      dueAt: next,
      repeatRule: repeatRule,
      linkedMemoryId: linkedMemoryId,
    );
  }

  Reminder copyWith({
    int? id,
    String? title,
    DateTime? dueAt,
    int? linkedMemoryId,
    int? notificationId,
  }) => _copy(
    id: id,
    title: title,
    dueAt: dueAt,
    linkedMemoryId: linkedMemoryId,
    notificationId: notificationId,
  );

  Reminder _copy({
    int? id,
    String? title,
    DateTime? dueAt,
    ReminderStatus? status,
    int? linkedMemoryId,
    int? notificationId,
    int? attempts,
  }) {
    return Reminder(
      id: id ?? this.id,
      type: type,
      title: title ?? this.title,
      dueAt: dueAt ?? this.dueAt,
      repeatRule: repeatRule,
      status: status ?? this.status,
      linkedMemoryId: linkedMemoryId ?? this.linkedMemoryId,
      notificationId: notificationId ?? this.notificationId,
      attempts: attempts ?? this.attempts,
    );
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'type': type.dbValue,
    'title': title.trim(),
    'due_at': DbCodec.fromDate(dueAt),
    'repeat_rule': repeatRule,
    'status': status.dbValue,
    'linked_memory_id': linkedMemoryId,
    'notification_id': notificationId,
    'attempts': attempts,
  };

  factory Reminder.fromMap(Map<String, Object?> map) => Reminder(
    id: map['id'] as int?,
    type: ReminderType.fromDb(map['type'] as String),
    title: map['title'] as String,
    dueAt: DbCodec.toDate(map['due_at'])!,
    repeatRule: map['repeat_rule'] as String?,
    status: ReminderStatus.fromDb(map['status'] as String),
    linkedMemoryId: map['linked_memory_id'] as int?,
    notificationId: map['notification_id'] as int?,
    attempts: (map['attempts'] as int?) ?? 0,
  );

  @override
  String toString() =>
      'Reminder($id, ${type.dbValue}, "$title", $dueAt, ${status.dbValue}, '
      'attempts: $attempts)';
}
