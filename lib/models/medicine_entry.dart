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

  @override
  int compareTo(DailyTime other) =>
      (hour * 60 + minute).compareTo(other.hour * 60 + other.minute);

  @override
  bool operator ==(Object other) =>
      other is DailyTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => hour * 60 + minute;

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// One maintenance medicine entered by the helper in Setup (SU-04).
///
/// There is deliberately no dose field anywhere: only the name and the
/// times of day. Each time becomes a daily medicine reminder.
class MedicineEntry {
  MedicineEntry({required String name, required List<DailyTime> times})
    : name = name.trim(),
      times = List.unmodifiable({...times}.toList()..sort());

  static const int maxNameLength = 60;

  final String name;
  final List<DailyTime> times;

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
  }

  /// One pending daily reminder per time, each due at its next occurrence.
  List<Reminder> toReminders(DateTime now) {
    validate();
    return [
      for (final t in times)
        Reminder(
          type: ReminderType.medicine,
          title: name,
          dueAt: t.nextAfter(now),
          repeatRule: Reminder.dailyRule(t.hour, t.minute),
        ),
    ];
  }

  /// Rebuilds entries from saved daily medicine reminders (grouped by name).
  static List<MedicineEntry> fromReminders(Iterable<Reminder> reminders) {
    final byName = <String, List<DailyTime>>{};
    final rule = RegExp(r'^daily@(\d\d):(\d\d)$');
    for (final r in reminders) {
      if (r.type != ReminderType.medicine || r.repeatRule == null) continue;
      final m = rule.firstMatch(r.repeatRule!);
      if (m == null) continue;
      byName
          .putIfAbsent(r.title, () => [])
          .add(DailyTime(int.parse(m.group(1)!), int.parse(m.group(2)!)));
    }
    return [
      for (final e in byName.entries) MedicineEntry(name: e.key, times: e.value),
    ];
  }
}
