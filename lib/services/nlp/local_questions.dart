import 'safety_rules.dart';

/// Questions Lai answers from the phone itself (clock, reminders, how to
/// use the app), online or offline, so they never wait for Gemini.
enum LocalQuestion {
  time,
  date,
  remindersToday,
  nextReminder,
  help,
  greeting,
  thanks,
}

/// Matches the whole sentence, so "anong oras ako uminom ng gamot" stays a
/// recall question and is not answered with the clock.
abstract final class LocalQuestions {
  static const String _tail = r"(?:\s+(?:po|ba|na|ngayon|lai|nga|kaya))*";

  static final List<(RegExp, LocalQuestion)> _rules = [
    (
      RegExp(
        '^(?:ano|anu|ano-?ano)(?:\\s+(?:ang|yung|po|ba))*\\s+(?:mga\\s+)?'
        '(?:paalala|gagawin|lakad)(?:\\s+(?:ko|natin))?$_tail\$|'
        r'^(?:may|meron)\s+(?:ba\s+)?(?:akong\s+)?paalala(?:\s+ba)?(?:\s+ako)?'
        '$_tail\$|'
        r'^(?:what are )?my reminders(?: for)? today$',
      ),
      LocalQuestion.remindersToday,
    ),
    (
      RegExp(
        '^(?:ano|kailan)(?:\\s+(?:ang|yung|po|ba))*\\s+'
        '(?:susunod|sunod)\\s+(?:na\\s+|kong\\s+)?paalala(?:\\s+ko)?$_tail\$|'
        r'^(?:what is )?my next reminder$',
      ),
      LocalQuestion.nextReminder,
    ),
    (
      RegExp(
        "^(?:anong|ano\\s+ang|ano'ng|anung)\\s+oras$_tail\$|"
        r'^what time is it(?: now)?$',
      ),
      LocalQuestion.time,
    ),
    (
      RegExp(
        "^(?:anong|ano\\s+ang|ano'ng|anung)\\s+(?:araw|petsa)"
        '(?:\\s+(?:ito|ngayon|natin))?$_tail\$|'
        r'^what (?:day|date) is it(?: today)?$',
      ),
      LocalQuestion.date,
    ),
    (
      RegExp(
        r'^(?:ano|anu)(?:\s+(?:ang|po|ba))*\s+(?:mga\s+)?'
        r'(?:kaya|magagawa|alam)\s+(?:mong|mo)(?:\s+gawin)?'
        '$_tail\$|'
        r'^paano\s+(?:kita|ka|ito)\s+(?:gagamitin|gamitin)'
        '$_tail\$|'
        r'^what can you do$',
      ),
      LocalQuestion.help,
    ),
    (
      RegExp(
        r'^(?:kumusta|kamusta|hello|hi|helo|magandang\s+'
        r'(?:umaga|hapon|gabi|tanghali))(?:\s+(?:ka|po|lai|kayo))*$',
      ),
      LocalQuestion.greeting,
    ),
    (
      RegExp(
        r'^(?:(?:maraming\s+)?salamat|thank\s+you|thanks)'
        r'(?:\s+(?:po|lai|ha|ng\s+marami))*$',
      ),
      LocalQuestion.thanks,
    ),
  ];

  static LocalQuestion? match(String text) {
    final s = SafetyRules.normalize(text);
    for (final (pattern, question) in _rules) {
      if (pattern.hasMatch(s)) return question;
    }
    return null;
  }
}
