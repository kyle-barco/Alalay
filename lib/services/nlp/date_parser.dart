/// A date (and maybe a time) found in text, with its position.
class DateMatch {
  const DateMatch({
    required this.date,
    required this.start,
    required this.end,
    this.hasTime = false,
  });

  final DateTime date;
  final int start;
  final int end;
  final bool hasTime;

  @override
  String toString() => 'DateMatch($date, $start-$end, time: $hasTime)';
}

/// The result of reading a spoken "when" ("bukas ng alas tres").
class WhenResult {
  const WhenResult({
    required this.dateTime,
    required this.hasDate,
    required this.hasTime,
  });

  final DateTime dateTime;

  /// A day was said ("bukas", "Nobyembre 30", "sa Lunes").
  final bool hasDate;

  /// A time was said ("alas tres", "3pm"). Without one the reminder needs
  /// a follow-up question.
  final bool hasTime;
}

/// Offline Filipino and English date and time parser (pure Dart).
///
/// Dates on documents: numeric (11/30/26, 2026-11-30), English and Filipino
/// month names (Nov 30, 2026 · 30 Nobyembre 2026 · ika-30 ng Nobyembre),
/// and month-year expiry dates (EXP 11/2027, Nov 2027 = end of that month).
///
/// Spoken times: "alas tres ng hapon", "alas-otso", "3pm", "10:30 AM",
/// "8:00 ng umaga", plus "bukas", "sa makalawa", "mamaya", weekday names.
///
/// Numeric dates are read month first (11/30/26), the usual order on
/// Philippine bills; a first number above 12 is read as the day.
class DateParser {
  const DateParser();

  static const Map<String, int> months = {
    // English
    'january': 1, 'jan': 1, 'february': 2, 'feb': 2, 'march': 3, 'mar': 3,
    'april': 4, 'apr': 4, 'may': 5, 'june': 6, 'jun': 6, 'july': 7,
    'jul': 7, 'august': 8, 'aug': 8, 'september': 9, 'sep': 9, 'sept': 9,
    'october': 10, 'oct': 10, 'november': 11, 'nov': 11, 'december': 12,
    'dec': 12,
    // Filipino
    'enero': 1, 'ene': 1, 'pebrero': 2, 'peb': 2, 'marso': 3, 'abril': 4,
    'abr': 4, 'mayo': 5, 'hunyo': 6, 'hun': 6, 'hulyo': 7, 'hul': 7,
    'agosto': 8, 'ago': 8, 'setyembre': 9, 'set': 9, 'oktubre': 10,
    'okt': 10, 'nobyembre': 11, 'nob': 11, 'disyembre': 12, 'dis': 12,
  };

  /// Month words that are also everyday words ("may" = there is, "set",
  /// "mar"); they count as months only when a year is written too.
  static const Set<String> _ambiguousMonths = {'may', 'mar', 'set', 'ago'};

  static final String _monthAlt =
      (months.keys.toList()..sort((a, b) => b.length.compareTo(a.length))).join(
        '|',
      );

  static final RegExp _iso = RegExp(r'\b(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})\b');
  static final RegExp _numeric = RegExp(
    r'\b(\d{1,2})[/.-](\d{1,2})[/.-](\d{4}|\d{2})\b',
  );
  static final RegExp _monthFirst = RegExp(
    '\\b($_monthAlt)\\.?\\s*(\\d{1,2})(?:st|nd|rd|th)?\\b(?:,?\\s*(\\d{4})\\b)?',
    caseSensitive: false,
  );
  static final RegExp _dayFirst = RegExp(
    '\\b(?:ika-?\\s*)?(\\d{1,2})(?:st|nd|rd|th)?(?:\\s+ng\\s+|\\s+de\\s+|\\s*-\\s*|\\s+)'
    '($_monthAlt)\\b\\.?(?:,?[\\s-]*(\\d{4})\\b)?',
    caseSensitive: false,
  );
  static final RegExp _monthYearNumeric = RegExp(r'\b(\d{1,2})[/-](\d{4})\b');
  static final RegExp _monthYearWord = RegExp(
    '\\b($_monthAlt)\\.?,?\\s+(\\d{4})\\b',
    caseSensitive: false,
  );

  /// Every date written in [text], in order, without overlaps.
  List<DateMatch> findDates(String text, {required DateTime now}) {
    final lower = text.toLowerCase();
    final found = <DateMatch>[];

    void add(int start, int end, DateTime? date) {
      if (date == null) return;
      if (found.any((m) => start < m.end && end > m.start)) return;
      found.add(DateMatch(date: date, start: start, end: end));
    }

    for (final m in _iso.allMatches(lower)) {
      add(m.start, m.end, _build(_int(m, 1), _int(m, 2), _int(m, 3)));
    }
    for (final m in _numeric.allMatches(lower)) {
      var month = _int(m, 1);
      var day = _int(m, 2);
      if (month > 12 && day <= 12) {
        final swap = month;
        month = day;
        day = swap;
      }
      add(m.start, m.end, _build(_year(m.group(3)!), month, day));
    }
    for (final m in _monthFirst.allMatches(lower)) {
      final word = m.group(1)!;
      final yearText = m.group(3);
      if (yearText == null && _ambiguousMonths.contains(word)) continue;
      final month = months[word]!;
      final day = _int(m, 2);
      final year = yearText == null
          ? _guessYear(month, day, now)
          : int.parse(yearText);
      add(m.start, m.end, _build(year, month, day));
    }
    for (final m in _dayFirst.allMatches(lower)) {
      final word = m.group(2)!;
      final yearText = m.group(3);
      if (yearText == null && _ambiguousMonths.contains(word)) continue;
      final month = months[word]!;
      final day = _int(m, 1);
      final year = yearText == null
          ? _guessYear(month, day, now)
          : int.parse(yearText);
      add(m.start, m.end, _build(year, month, day));
    }
    for (final m in _monthYearWord.allMatches(lower)) {
      add(
        m.start,
        m.end,
        _endOfMonth(int.parse(m.group(2)!), months[m.group(1)!]!),
      );
    }
    for (final m in _monthYearNumeric.allMatches(lower)) {
      final month = _int(m, 1);
      if (month < 1 || month > 12) continue;
      add(m.start, m.end, _endOfMonth(int.parse(m.group(2)!), month));
    }

    found.sort((a, b) => a.start.compareTo(b.start));
    return found;
  }

  // ---- Times ----

  static const Map<String, int> _spanishHours = {
    'una': 1,
    'dos': 2,
    'tres': 3,
    'kwatro': 4,
    'kuwatro': 4,
    'singko': 5,
    'sais': 6,
    'siyete': 7,
    'syete': 7,
    'otso': 8,
    'nuwebe': 9,
    'nwebe': 9,
    'diyes': 10,
    'dyes': 10,
    'onse': 11,
    'dose': 12,
  };

  static final RegExp _alas = RegExp(
    r'\balas[-\s]*(una|dos|tres|kwatro|kuwatro|singko|sais|siyete|syete|'
    r'otso|nuwebe|nwebe|diyes|dyes|onse|dose|\d{1,2})'
    r'(?:\s*(y\s*medya|imedya|y\s*kinse|kinse)|:(\d{2}))?\b',
    caseSensitive: false,
  );
  static final RegExp _ampm = RegExp(
    r'\b(\d{1,2})(?::(\d{2}))?\s*(a\.?\s?m\.?|p\.?\s?m\.?)(?=\s|$|[,.;!?])',
    caseSensitive: false,
  );
  static final RegExp _clock = RegExp(r'\b(\d{1,2}):(\d{2})\b(?![/.-]\d)');
  static final RegExp _period = RegExp(
    r'\b(?:ng|sa|nang)\s+(umaga|madaling[-\s]araw|tanghali|hapon|gabi)\b|'
    r'\b(morning|afternoon|evening|tonight|noon)\b|'
    r'\bngayong\s+(umaga|tanghali|hapon|gabi)\b',
    caseSensitive: false,
  );

  /// The time of day said or written in [text], or null.
  ({int hour, int minute})? findTime(String text) {
    final lower = text.toLowerCase();
    final period = _periodOf(lower);

    final ampm = _ampm.firstMatch(lower);
    if (ampm != null) {
      var hour = _int(ampm, 1);
      final minute = ampm.group(2) == null ? 0 : _int(ampm, 2);
      final pm = ampm.group(3)!.startsWith('p');
      if (hour < 1 || hour > 12 || minute > 59) return null;
      if (pm && hour < 12) hour += 12;
      if (!pm && hour == 12) hour = 0;
      return (hour: hour, minute: minute);
    }

    final alas = _alas.firstMatch(lower);
    if (alas != null) {
      final word = alas.group(1)!;
      final hour = _spanishHours[word] ?? int.tryParse(word);
      if (hour == null || hour < 1 || hour > 12) return null;
      var minute = 0;
      final extra = alas.group(2) ?? '';
      if (extra.contains('medya')) minute = 30;
      if (extra.contains('kinse')) minute = 15;
      if (alas.group(3) != null) minute = _int(alas, 3);
      if (minute > 59) return null;
      return (hour: _resolveHour(hour, period), minute: minute);
    }

    final clock = _clock.firstMatch(lower);
    if (clock != null) {
      final hour = _int(clock, 1);
      final minute = _int(clock, 2);
      if (hour > 23 || minute > 59) return null;
      if (hour >= 13 || hour == 0) return (hour: hour, minute: minute);
      return (hour: _resolveHour(hour, period), minute: minute);
    }
    return null;
  }

  /// Twelve-hour [hour] plus a spoken period. Without a period, 1 to 6 are
  /// read as afternoon (few people set a 3 a.m. reminder) and 7 to 11 as
  /// morning; Lai repeats the time back, so a wrong guess is caught.
  static int _resolveHour(int hour, String? period) {
    switch (period) {
      case 'umaga' || 'madaling araw' || 'morning':
        return hour == 12 ? 0 : hour;
      case 'tanghali' || 'noon':
        return hour == 12 ? 12 : (hour < 6 ? hour + 12 : hour);
      case 'hapon' || 'gabi' || 'afternoon' || 'evening' || 'tonight':
        return hour < 12 ? hour + 12 : hour;
      default:
        if (hour == 12) return 12;
        return hour <= 6 ? hour + 12 : hour;
    }
  }

  static String? _periodOf(String lower) {
    final m = _period.firstMatch(lower);
    if (m == null) return null;
    final word = (m.group(1) ?? m.group(2) ?? m.group(3))!;
    return word.replaceAll('-', ' ');
  }

  // ---- Spoken "when" ----

  static const Map<String, int> _weekdays = {
    'lunes': DateTime.monday,
    'monday': DateTime.monday,
    'martes': DateTime.tuesday,
    'tuesday': DateTime.tuesday,
    'miyerkules': DateTime.wednesday,
    'miyerkoles': DateTime.wednesday,
    'wednesday': DateTime.wednesday,
    'huwebes': DateTime.thursday,
    'thursday': DateTime.thursday,
    'biyernes': DateTime.friday,
    'friday': DateTime.friday,
    'sabado': DateTime.saturday,
    'saturday': DateTime.saturday,
    'linggo': DateTime.sunday,
    'sunday': DateTime.sunday,
  };

  static final RegExp _weekday = RegExp(
    r'\b(?:sa|ngayong|this|next|on)?\s*(lunes|martes|miyerkules|miyerkoles|'
    r'huwebes|biyernes|sabado|linggo|monday|tuesday|wednesday|thursday|'
    r'friday|saturday|sunday)\b',
    caseSensitive: false,
  );

  /// Reads a spoken or typed "when" relative to [now]. Returns null when
  /// neither a day nor a time is mentioned.
  ///
  /// * Only a day: 8:00 in the morning of that day ([WhenResult.hasTime]
  ///   is false so Lai can ask for the time).
  /// * Only a time: today, or tomorrow if that time has passed.
  WhenResult? parseWhen(String text, {required DateTime now}) {
    final lower = text.toLowerCase();
    final today = DateTime(now.year, now.month, now.day);
    DateTime? day;

    final absolute = findDates(text, now: now);
    if (absolute.isNotEmpty) {
      final d = absolute.first.date;
      day = DateTime(d.year, d.month, d.day);
    } else if (RegExp(r'\b(sa\s+)?makalawa\b').hasMatch(lower)) {
      day = today.add(const Duration(days: 2));
    } else if (RegExp(r'\b(bukas|tomorrow)\b').hasMatch(lower)) {
      day = DateTime(today.year, today.month, today.day + 1);
    } else if (RegExp(r'\b(next\s+week|sa\s+susunod\s+na\s+linggo)\b')
        .hasMatch(lower)) {
      day = DateTime(today.year, today.month, today.day + 7);
    } else if (RegExp(r'\b(mamaya|mamayang|ngayon|ngayong|today|tonight)\b')
        .hasMatch(lower)) {
      day = today;
    } else {
      final w = _weekday.firstMatch(lower);
      if (w != null) {
        final target = _weekdays[w.group(1)!]!;
        var ahead = (target - today.weekday) % 7;
        if (ahead == 0) ahead = 7;
        day = DateTime(today.year, today.month, today.day + ahead);
      }
    }

    final time = findTime(text);
    if (day == null && time == null) return null;
    if (time == null) {
      return WhenResult(
        dateTime: DateTime(day!.year, day.month, day.day, 8),
        hasDate: true,
        hasTime: false,
      );
    }
    var base = day ?? today;
    var at = DateTime(base.year, base.month, base.day, time.hour, time.minute);
    if (day == null && !at.isAfter(now)) {
      base = DateTime(today.year, today.month, today.day + 1);
      at = DateTime(base.year, base.month, base.day, time.hour, time.minute);
    }
    return WhenResult(dateTime: at, hasDate: day != null, hasTime: true);
  }

  // ---- Helpers ----

  static int _int(RegExpMatch m, int group) => int.parse(m.group(group)!);

  static int _year(String text) =>
      text.length == 2 ? 2000 + int.parse(text) : int.parse(text);

  /// A date written without a year: this year, unless that is more than a
  /// month ago (then next year).
  static int _guessYear(int month, int day, DateTime now) {
    final candidate = DateTime(now.year, month, day);
    return candidate.isBefore(now.subtract(const Duration(days: 31)))
        ? now.year + 1
        : now.year;
  }

  static DateTime? _build(int year, int month, int day) {
    if (year < 1900 || year > 2200) return null;
    if (month < 1 || month > 12 || day < 1) return null;
    if (day > DateTime(year, month + 1, 0).day) return null;
    return DateTime(year, month, day);
  }

  static DateTime? _endOfMonth(int year, int month) {
    if (year < 1900 || year > 2200 || month < 1 || month > 12) return null;
    return DateTime(year, month + 1, 0);
  }
}
