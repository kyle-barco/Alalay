import '../../models/reminder.dart';
import '../../utils/reply_templates.dart';

/// A recurring user-created reminder pattern with a missing occurrence today.
class ReminderPattern {
  const ReminderPattern({
    required this.key,
    required this.occurrenceKey,
    required this.title,
    required this.type,
    required this.hour,
    required this.minute,
    required this.occurrences,
    required this.question,
  });

  final String key;
  final String occurrenceKey;
  final String title;
  final ReminderType type;
  final int hour;
  final int minute;
  final int occurrences;
  final String question;
}

/// Detects recurring reminder-creation patterns across distinct days and
/// identifies when today's expected occurrence is missing.
class ReminderPatternDetector {
  const ReminderPatternDetector({this.threshold = 3});

  final int threshold;

  List<ReminderPattern> detect(
    List<Reminder> history, {
    List<Reminder> existingToday = const [],
    DateTime? now,
    Set<String> dismissedKeys = const {},
  }) {
    final current = (now ?? DateTime.now()).toLocal();
    final todayKey = '${current.year}-${current.month}-${current.day}';
    final todayNorms = <String>{
      for (final r in existingToday)
        if (_normalize(r.title).isNotEmpty)
          '${_normalize(r.title)}@${r.dueAt.toLocal().hour}',
    };

    final groups = <String, List<Reminder>>{};
    final seenDays = <String, Set<String>>{};

    for (final r in history) {
      final norm = _normalize(r.title);
      if (norm.isEmpty) continue;
      final local = r.dueAt.toLocal();
      final key = '$norm@${local.hour}';
      final occurrenceKey = '$key@$todayKey';
      if (dismissedKeys.contains(key) ||
          dismissedKeys.contains(occurrenceKey)) {
        continue;
      }
      if (todayNorms.contains(key)) continue;

      final dayKey = '${local.year}-${local.month}-${local.day}';
      if (dayKey == todayKey) continue;

      final days = seenDays.putIfAbsent(key, () => <String>{});
      if (days.add(dayKey)) {
        groups.putIfAbsent(key, () => <Reminder>[]).add(r);
      }
    }

    final patterns = <ReminderPattern>[];
    for (final entry in groups.entries) {
      final list = entry.value;
      if (list.length < threshold) continue;

      // Weekly check: if all historical occurrences share the same weekday,
      // only trigger when today is that weekday.
      final weekdays = list.map((r) => r.dueAt.toLocal().weekday).toSet();
      final isWeekly = weekdays.length == 1;
      if (isWeekly && weekdays.first != current.weekday) {
        continue;
      }

      final sample = list.first;
      final local = sample.dueAt.toLocal();
      final time = ReplyTemplates.clockPhrase(local);
      final title = sample.title.trim();
      final occurrenceKey = '${entry.key}@$todayKey';
      final question = isWeekly
          ? 'Napansin ko po na madalas kayong nagse-set ng paalala '
                'tungkol sa $title tuwing ${ReplyTemplates.dayName(current)}. '
                'Wala pa po kayong naidagdag na paalala para ngayon. '
                'Nakalimutan po ba ninyo itong i-set?'
          : 'Napansin ko po na madalas kayong nagse-set ng paalala '
                'para sa $title tuwing $time. '
                'Wala pa po kayong naidagdag na paalala para ngayong araw. '
                'Nakalimutan po ba ninyo itong i-set?';

      patterns.add(
        ReminderPattern(
          key: entry.key,
          occurrenceKey: occurrenceKey,
          title: title,
          type: sample.type,
          hour: local.hour,
          minute: local.minute,
          occurrences: list.length,
          question: question,
        ),
      );
    }
    return patterns;
  }

  static String _normalize(String title) =>
      title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), '').trim();
}
