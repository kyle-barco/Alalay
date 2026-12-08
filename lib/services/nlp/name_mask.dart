/// Hides personal names, email addresses, and phone numbers before text goes
/// to Gemini and puts them back in the answer (privacy rule 2).
class NameMask {
  NameMask(Iterable<String?> names) {
    final words = <String>{};
    for (final name in names) {
      for (final w in (name ?? '').split(RegExp(r'\s+'))) {
        final word = w.replaceAll(
          RegExp(r'[^\p{L}\p{N}\-]', unicode: true),
          '',
        );
        if (word.length >= 2 && !_titles.contains(word.toLowerCase())) {
          words.add(word);
        }
      }
    }
    // Longest first, so "Mariano" is not half-masked by "Maria".
    _names = words.toList()..sort((a, b) => b.length.compareTo(a.length));
  }

  /// Kinship words and titles that are not names on their own.
  static const Set<String> _titles = {
    'lola',
    'lolo',
    'nanay',
    'tatay',
    'nay',
    'tay',
    'inay',
    'itay',
    'mama',
    'papa',
    'ate',
    'kuya',
    'tita',
    'tito',
    'ma',
    'pa',
    'gng',
    'g',
    'bb',
    'mr',
    'mrs',
    'ms',
    'dr',
    'doc',
    'sir',
    'maam',
    'madam',
    'aling',
    'mang',
  };

  late final List<String> _names;
  final List<String> _emails = [];
  final List<String> _phones = [];

  static final RegExp _token = RegExp(r'\[PANGALAN(\d+)\]');
  static final RegExp _emailToken = RegExp(r'\[EMAIL(\d+)\]');
  static final RegExp _phoneToken = RegExp(r'\[TELEPONO(\d+)\]');

  static final RegExp _emailPattern = RegExp(
    r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b',
  );

  // Matches Philippine mobile numbers (09xx / +639xx) and international +xx numbers
  // without matching ordinary dates, times, or short quantities.
  static final RegExp _phonePattern = RegExp(
    r'(?<![\p{L}\p{N}])(?:\+?63[\s-]?9\d{2}|09\d{2}|\+\d{1,3}[\s-]?\d{2,4})[\s-]?\d{3}[\s-]?\d{4}(?![\p{L}\p{N}])',
    unicode: true,
  );

  String mask(String text) {
    var out = text;
    out = out.replaceAllMapped(_emailPattern, (m) {
      final value = m.group(0)!;
      var idx = _emails.indexOf(value);
      if (idx == -1) {
        _emails.add(value);
        idx = _emails.length - 1;
      }
      return '[EMAIL${idx + 1}]';
    });
    out = out.replaceAllMapped(_phonePattern, (m) {
      final value = m.group(0)!;
      var idx = _phones.indexOf(value);
      if (idx == -1) {
        _phones.add(value);
        idx = _phones.length - 1;
      }
      return '[TELEPONO${idx + 1}]';
    });
    for (var i = 0; i < _names.length; i++) {
      out = out.replaceAll(
        RegExp(
          '(?<![\\p{L}\\p{N}])${RegExp.escape(_names[i])}(?![\\p{L}\\p{N}])',
          caseSensitive: false,
          unicode: true,
        ),
        '[PANGALAN${i + 1}]',
      );
    }
    return out;
  }

  String unmask(String text) {
    var out = text.replaceAllMapped(_token, (m) {
      final i = int.parse(m.group(1)!) - 1;
      return i >= 0 && i < _names.length ? _names[i] : m.group(0)!;
    });
    out = out.replaceAllMapped(_emailToken, (m) {
      final i = int.parse(m.group(1)!) - 1;
      return i >= 0 && i < _emails.length ? _emails[i] : m.group(0)!;
    });
    out = out.replaceAllMapped(_phoneToken, (m) {
      final i = int.parse(m.group(1)!) - 1;
      return i >= 0 && i < _phones.length ? _phones[i] : m.group(0)!;
    });
    return out;
  }

  String? unmaskOrNull(String? text) => text == null ? null : unmask(text);
}
