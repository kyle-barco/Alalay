import '../../utils/reply_templates.dart';

/// Recordings for one time or date, and how many words of the text they cover.
typedef NumberReading = ({List<String> clips, int words});

/// Finds the recordings that say a clock time or a calendar date aloud in
/// Spanish-derived Filipino: "8:15 ng umaga" is alas-otso, kinse, ng umaga.
///
/// Reads complete times and dates only. A number on its own is never read,
/// because "10" may be a count ("sampu"), an amount or a dose.
class FilipinoNumberReader {
  const FilipinoNumberReader();

  static final RegExp _clock = RegExp(r'^(\d{1,2}):(\d{2})$');
  static final RegExp _day = RegExp(r'^\d{1,2}$');
  static final RegExp _year = RegExp(r'^\d{4}$');
  static const _dayParts = {'umaga', 'tanghali', 'hapon', 'gabi'};

  static final List<String> _weekdays = [
    for (final d in ReplyTemplates.daysFil) d.toLowerCase(),
  ];
  static final List<String> _months = [
    for (final m in ReplyTemplates.monthsFil) m.toLowerCase(),
  ];

  /// Reads the time or date that begins at [start], or returns null. [words]
  /// are lower-case, without the punctuation around them.
  NumberReading? readAt(List<String> words, int start) =>
      _time(words, start) ?? _date(words, start);

  /// "8:15 ng umaga" or "8:15 AM".
  NumberReading? _time(List<String> words, int start) {
    final match = _clock.firstMatch(words[start]);
    if (match == null || start + 1 >= words.length) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour < 1 || hour > 12 || minute > 59) return null;

    final String part;
    final int used;
    final next = words[start + 1];
    if (next == 'am' || next == 'pm') {
      part = _dayPartOf(hour, isPm: next == 'pm');
      used = 2;
    } else if (next == 'ng' &&
        start + 2 < words.length &&
        _dayParts.contains(words[start + 2])) {
      part = words[start + 2];
      used = 3;
    } else {
      return null;
    }

    return (
      clips: minute == 0
          ? ['time_${_two(hour)}_$part']
          : [
              'hour_${_two(hour)}',
              minute == 30 ? 'num_half' : 'num_${_two(minute)}',
              'day_part_$part',
            ],
      words: used,
    );
  }

  /// "Lunes, Nobyembre 30, 2026"; the weekday and the year may be missing,
  /// and the month may be short ("Nob 30"). "May 2" is a date only when a
  /// time follows, because "may 2 gamot" means there are two medicines.
  NumberReading? _date(List<String> words, int start) {
    final clips = <String>[];
    var i = start;
    final weekday = _weekdays.indexOf(words[i]);
    if (weekday >= 0) {
      clips.add('weekday_${weekday + 1}');
      i++;
    }
    if (i + 1 >= words.length || !_day.hasMatch(words[i + 1])) return null;
    final month = _months.indexWhere(
      (m) => m == words[i] || m.substring(0, 3) == words[i],
    );
    final day = int.parse(words[i + 1]);
    if (month < 0 || day < 1 || day > 31) return null;
    if (words[i] == 'may' &&
        (i + 2 >= words.length || _time(words, i + 2) == null)) {
      return null;
    }
    clips
      ..add('month_${_two(month + 1)}')
      ..add('num_${_two(day)}');
    i += 2;
    if (i < words.length && _year.hasMatch(words[i])) {
      clips.add('year_${words[i]}');
      i++;
    }
    return (clips: clips, words: i - start);
  }

  /// The same split of the day as [ReplyTemplates.clockPhrase].
  static String _dayPartOf(int hour, {required bool isPm}) {
    if (!isPm) return 'umaga';
    if (hour == 12) return 'tanghali';
    return hour < 6 ? 'hapon' : 'gabi';
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}
