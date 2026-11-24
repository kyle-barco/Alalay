import 'reminder.dart';
import 'validation_exception.dart';

/// A time of day, without Flutter's TimeOfDay (models stay pure Dart).
class DailyTime implements Comparable<DailyTime> {
  const DailyTime(this.hour, this.minute);

  final int hour;
  final int minute;

  bool get isValid => hour >= 0 && hour < 24 && minute >= 0 && minute < 60;

  /// The next moment at this time, today if still ahead, otherwise tomorrow.
  DateTime nextAfter(DateTime now) {
    final today = DateTime(now.year, now.month, now.day, hour, minute);
    return today.isAfter(now)
        ? today
        : DateTime(now.year, now.month, now.day + 1, hour, minute);
  }

  /// "08:00" (the storage format).
  String get stored =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static DailyTime? tryParse(String value) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value.trim());
    if (m == null) return null;
    final t = DailyTime(int.parse(m.group(1)!), int.parse(m.group(2)!));
    return t.isValid ? t : null;
  }

  @override
  int compareTo(DailyTime other) =>
      (hour * 60 + minute).compareTo(other.hour * 60 + other.minute);

  @override
  bool operator ==(Object other) =>
      other is DailyTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => hour * 60 + minute;

  @override
  String toString() => stored;
}

/// Who entered the schedule. Only the senior or the paired family member
/// may enter medicine schedules; family-added ones need the senior's "Oo".
enum MedicineAddedBy {
  senior('senior'),
  family('family');

  const MedicineAddedBy(this.dbValue);
  final String dbValue;

  static MedicineAddedBy fromDb(String value) => values.firstWhere(
    (a) => a.dbValue == value,
    orElse: () => throw ValidationException('added_by', 'Unknown: $value'),
  );
}

/// One named medicine schedule ("Gamot sa umaga", 8:00, for 7 days).
///
/// There is deliberately no dose field anywhere: only a name (what it is
/// for), the times of day and how long the schedule runs. Each time becomes
/// a daily medicine reminder until [endDate]; a null [endDate] means a
/// maintenance medicine with no end.
class Medicine {
  Medicine({
    this.id,
    required String name,
    required List<DailyTime> times,
    required this.startDate,
    this.endDate,
    this.addedBy = MedicineAddedBy.senior,
    this.accepted = true,
    this.active = true,
  }) : name = name.trim(),
       times = List.unmodifiable({...times}.toList()..sort());

  static const int maxNameLength = 60;

  final int? id;

  /// What the medicine is for, or the schedule's name. Required.
  final String name;
  final List<DailyTime> times;

  /// First day of the schedule (date only).
  final DateTime startDate;

  /// Last day of the schedule (date only), or null for maintenance.
  final DateTime? endDate;
  final MedicineAddedBy addedBy;

  /// False until the senior accepts a family-added schedule.
  final bool accepted;
  final bool active;

  bool get isMaintenance => endDate == null;

  /// Builds a schedule that runs for [days] days from [start] (inclusive),
  /// or a maintenance schedule when [days] is null.
  factory Medicine.forDays({
    required String name,
    required List<DailyTime> times,
    required DateTime start,
    int? days,
    MedicineAddedBy addedBy = MedicineAddedBy.senior,
  }) {
    final startDay = DateTime(start.year, start.month, start.day);
    return Medicine(
      name: name,
      times: times,
      startDate: startDay,
      endDate: days == null
          ? null
          : DateTime(startDay.year, startDay.month, startDay.day + days - 1),
      addedBy: addedBy,
      accepted: addedBy == MedicineAddedBy.senior,
    );
  }

  /// "Gamot sa umaga" from the first time of day. Lai suggests this name
  /// when the senior does not give one.
  static String suggestName(List<DailyTime> times) {
    if (times.isEmpty) return 'Gamot';
    final first = ([...times]..sort()).first;
    final part = switch (first.hour) {
      < 11 => 'umaga',
      < 14 => 'tanghali',
      < 18 => 'hapon',
      _ => 'gabi',
    };
    return 'Gamot sa $part';
  }

  /// True on every day from [startDate] to [endDate], if accepted and active.
  bool isActiveOn(DateTime date) {
    if (!active || !accepted) return false;
    final day = DateTime(date.year, date.month, date.day);
    if (day.isBefore(startDate)) return false;
    final end = endDate;
    return end == null || !day.isAfter(end);
  }

  /// Number of days the schedule runs, or null for maintenance.
  int? get durationDays => endDate == null
      ? null
      : DateTime.utc(endDate!.year, endDate!.month, endDate!.day)
                .difference(
                  DateTime.utc(startDate.year, startDate.month, startDate.day),
                )
                .inDays +
            1;

  void validate() {
    if (name.isEmpty) {
      throw const ValidationException('name', 'Medicine name required');
    }
    if (name.length > maxNameLength) {
      throw const ValidationException('name', 'Medicine name too long');
    }
    if (dosePattern.hasMatch(name)) {
      throw const ValidationException('name', 'Doses are never stored');
    }
    if (times.isEmpty) {
      throw const ValidationException('times', 'At least one time required');
    }
    if (times.any((t) => !t.isValid)) {
      throw const ValidationException('times', 'Invalid time');
    }
    final end = endDate;
    if (end != null && end.isBefore(startDate)) {
      throw const ValidationException('end_date', 'Ends before it starts');
    }
  }

  /// The first pending reminder for each time, on or after [now], linked to
  /// this medicine. Empty when the schedule is not active from now on.
  List<Reminder> firstReminders(DateTime now) {
    validate();
    final result = <Reminder>[];
    for (final t in times) {
      var due = t.nextAfter(now);
      if (due.isBefore(startDate)) {
        due = DateTime(
          startDate.year,
          startDate.month,
          startDate.day,
          t.hour,
          t.minute,
        );
      }
      if (!isActiveOn(due)) continue;
      result.add(
        Reminder(
          type: ReminderType.medicine,
          title: name,
          dueAt: due,
          repeatRule: Reminder.dailyRule(t.hour, t.minute),
          linkedMedicineId: id,
        ),
      );
    }
    return result;
  }

  Medicine copyWith({
    int? id,
    String? name,
    List<DailyTime>? times,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    bool? accepted,
    bool? active,
  }) => Medicine(
    id: id ?? this.id,
    name: name ?? this.name,
    times: times ?? this.times,
    startDate: startDate ?? this.startDate,
    endDate: clearEndDate ? null : (endDate ?? this.endDate),
    addedBy: addedBy,
    accepted: accepted ?? this.accepted,
    active: active ?? this.active,
  );

  static const String _separator = '|';

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'times': times.map((t) => t.stored).join(_separator),
    'start_date': DbCodec.fromDate(startDate),
    'end_date': DbCodec.fromDate(endDate),
    'added_by': addedBy.dbValue,
    'accepted': DbCodec.fromBool(accepted),
    'active': DbCodec.fromBool(active),
  };

  factory Medicine.fromMap(Map<String, Object?> map) => Medicine(
    id: map['id'] as int?,
    name: map['name'] as String,
    times: (map['times'] as String)
        .split(_separator)
        .map(DailyTime.tryParse)
        .whereType<DailyTime>()
        .toList(),
    startDate: DbCodec.toDate(map['start_date'])!,
    endDate: DbCodec.toDate(map['end_date']),
    addedBy: MedicineAddedBy.fromDb(map['added_by'] as String),
    accepted: DbCodec.toBool(map['accepted']),
    active: DbCodec.toBool(map['active']),
  );

  @override
  String toString() =>
      'Medicine($id, "$name", $times, $startDate..${endDate ?? 'maintenance'})';
}
