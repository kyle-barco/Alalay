/// Hides personal names before text goes to Gemini and puts them back in
/// the answer (privacy rule 2). Each name becomes `[PANGALAN1]`,
/// `[PANGALAN2]` ..., so a save like "ang anak ko ay si Maria" keeps the name
/// on the phone while Gemini only sees the token.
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

  static final RegExp _token = RegExp(r'\[PANGALAN(\d+)\]');

  String mask(String text) {
    var out = text;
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

  String unmask(String text) => text.replaceAllMapped(_token, (m) {
    final i = int.parse(m.group(1)!) - 1;
    return i >= 0 && i < _names.length ? _names[i] : m.group(0)!;
  });

  String? unmaskOrNull(String? text) => text == null ? null : unmask(text);
}
