import '../../models/memory.dart';
import '../../models/reminder.dart';
import '../../models/reminder_response.dart';
import '../../models/validation_exception.dart';
import '../../utils/reply_templates.dart';
import 'text_matcher.dart';

/// A fixed-template question and the words that make an answer correct.
class PracticeQuestion {
  const PracticeQuestion(this.question, this.keywords);

  final String question;
  final List<String> keywords;
}

/// Turns a saved memory into a Sanayin question (SA-03) and decides whether
/// it may still be practiced (SA-04). Pure: no AI, no database, works offline.
class PracticeQuestionBuilder {
  const PracticeQuestionBuilder([this._matcher = const TextMatcher()]);

  final TextMatcher _matcher;

  /// Item locations are practiced for this long (SA-04).
  static const int itemLocationDays = 3;

  /// Conversation notes are practiced for this long (SA-04).
  static const int noteDays = 7;

  static const List<String> _monthsEn = [
    'january',
    'february',
    'march',
    'april',
    'may',
    'june',
    'july',
    'august',
    'september',
    'october',
    'november',
    'december',
  ];

  /// The question for [m], or null when [m] must not be practiced (wrong
  /// category, expired, not the latest location, or it mentions a dose).
  /// [latest] is false when a newer save of the same item exists.
  PracticeQuestion? build(Memory m, DateTime now, {bool latest = true}) {
    final item = m.item?.trim() ?? '';
    final content = m.content?.trim() ?? '';
    final place = m.place?.trim() ?? '';
    if (dosePattern.hasMatch('$item $place $content')) return null;

    final date = m.eventDate;
    if (date != null && m.category != MemoryCategory.personalInfo) {
      final today = DateTime(now.year, now.month, now.day);
      if (item.isEmpty || date.isBefore(today)) return null;
      return PracticeQuestion(ReplyTemplates.practiceAskDate(item), [
        '${date.day}',
        ReplyTemplates.monthsFil[date.month - 1],
        _monthsEn[date.month - 1],
      ]);
    }

    final age = now.difference(m.createdAt);
    switch (m.category) {
      case MemoryCategory.personalInfo:
        if (item.isEmpty) return null;
        return _with(ReplyTemplates.practiceAskInfo(item), content);
      case MemoryCategory.itemLocation:
        if (!latest || age.inDays >= itemLocationDays || item.isEmpty) {
          return null;
        }
        return _with(ReplyTemplates.practiceAskLocation(item), place);
      case MemoryCategory.conversationNote:
        if (age.inDays >= noteDays) return null;
        return _with(ReplyTemplates.practiceAskNote(item), content);
      case MemoryCategory.homeCheck:
      case MemoryCategory.medicineLog:
      case MemoryCategory.document:
        return null;
    }
  }

  /// What the senior saved, shown after a miss ("Ang itinala ninyo: ...").
  String answerOf(Memory m) {
    final date = m.eventDate;
    if (date != null && m.category != MemoryCategory.personalInfo) {
      return ReplyTemplates.monthDay(date);
    }
    return (m.category == MemoryCategory.itemLocation ? m.place : m.content)
            ?.trim() ??
        '';
  }

  PracticeQuestion? _with(String question, String answer) {
    // "nasa" alone would make any location answer correct.
    final keywords = _matcher.tokens(answer).where((t) => t != 'nasa').toList();
    return keywords.isEmpty ? null : PracticeQuestion(question, keywords);
  }

  /// Generates a recall question from a past [Reminder] without assuming
  /// unconfirmed activities actually occurred.
  PracticeQuestion? buildFromReminder(
    Reminder r,
    DateTime now, {
    ReminderResponse? response,
  }) {
    final title = r.title.trim();
    if (title.isEmpty || r.dueAt.isAfter(now)) return null;
    final date = ReplyTemplates.monthDay(r.dueAt);
    if (r.type == ReminderType.medicine) {
      if (response != null && response.answer == ReminderAnswer.oo) {
        final time = ReplyTemplates.clockPhrase(response.answeredAt);
        return _with(
          'Noong $date, anong oras po ninyo minarkahang nainom ang $title?',
          time,
        );
      }
      return _with(
        'May paalala po kayo noong $date tungkol sa $title. '
            'Nainom po ba ninyo ito?',
        'oo',
      );
    }
    return _with(
      'Noong $date, may paalala po kayong $title. Natuloy po ba kayo?',
      'oo',
    );
  }
}
