import 'reminder.dart';

/// What a date on a document means, from the words near it.
enum DateLabel {
  /// "Due Date", "Pay before", "Huling araw ng bayad".
  dueDate,

  /// "Check-up", "Follow-up", "Balik", "Next visit".
  checkup,

  /// "Exp", "Expiry", "Best before", "Use by".
  expiry,

  /// No label nearby (offline Basahin uses this when no rule matches).
  generic,
}

/// A date found in scanned text, with the line it came from.
class DetectedDate {
  const DetectedDate({
    required this.date,
    required this.label,
    required this.sourceLine,
    this.hasTime = false,
  });

  final DateTime date;
  final DateLabel label;

  /// The OCR line the date was read from (shown with the reminder offer).
  final String sourceLine;

  /// True when a time of day was written too ("10:00 AM").
  final bool hasTime;

  /// True when this date is in the future relative to [now].
  bool isFuture(DateTime now) {
    final day = DateTime(date.year, date.month, date.day);
    final today = DateTime(now.year, now.month, now.day);
    return day.isAfter(today) || (hasTime && date.isAfter(now));
  }

  /// Only future dates get a reminder offer; expiry dates never do.
  bool offersReminder(DateTime now) {
    if (label == DateLabel.expiry) return false;
    return isFuture(now);
  }

  /// The reminder type for this date.
  ReminderType get reminderType => switch (label) {
    DateLabel.dueDate => ReminderType.bill,
    DateLabel.checkup => ReminderType.appointment,
    _ => ReminderType.custom,
  };

  @override
  bool operator ==(Object other) =>
      other is DetectedDate &&
      other.date == date &&
      other.label == label &&
      other.sourceLine == sourceLine;

  @override
  int get hashCode => Object.hash(date, label, sourceLine);

  @override
  String toString() => 'DetectedDate($date, ${label.name}, "$sourceLine")';
}
