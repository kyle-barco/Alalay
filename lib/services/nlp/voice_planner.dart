import 'filipino_number_reader.dart';

/// A recorded phrase that can be joined with others.
typedef _Part = ({String id, List<String> words});

/// Decides which recordings say a sentence (custom-voice FR-1, FR-2, FR-5).
///
/// The answer is all or nothing: when one word has no recording, [plan]
/// returns null and another voice says the whole sentence, because a change of
/// voice in the middle of a sentence is easy to hear.
class VoicePlanner {
  /// [whole] and [parts] map a recording's ID to its exact words. `numbers`
  /// are the IDs that only [FilipinoNumberReader] may use.
  VoicePlanner({
    required Map<String, String> whole,
    required Map<String, String> parts,
    required this._numbers,
  }) {
    whole.forEach((id, text) => _whole[_oneSpaced(text)] = id);
    parts.forEach((id, text) {
      final words = _words(text);
      if (words.isEmpty) return;
      _parts.putIfAbsent(words.first, () => []).add((id: id, words: words));
    });
    for (final list in _parts.values) {
      list.sort((a, b) => b.words.length.compareTo(a.words.length));
    }
  }

  static const _reader = FilipinoNumberReader();
  static final RegExp _space = RegExp(r'\s+');
  static const _mark = r'[.,:;!?"“”()·-]+';
  static final RegExp _edgeMarks = RegExp('^$_mark|$_mark\$');

  final Map<String, String> _whole = {};
  final Map<String, List<_Part>> _parts = {};
  final Set<String> _numbers;

  /// The recordings to play in order, or null when recordings cannot say all
  /// of [text].
  List<String>? plan(String text) {
    final id = _whole[_oneSpaced(text)];
    if (id != null) return [id];
    final words = _words(text);
    if (words.isEmpty) return null;
    return _cover(words, 0, <int>{});
  }

  /// Covers [words] from [start] to the end. [deadEnds] holds the positions
  /// already known to lead nowhere, so a long text is never searched twice.
  List<String>? _cover(List<String> words, int start, Set<int> deadEnds) {
    if (start == words.length) return const [];
    if (deadEnds.contains(start)) return null;

    final number = _reader.readAt(words, start);
    if (number != null && _numbers.containsAll(number.clips)) {
      final rest = _cover(words, start + number.words, deadEnds);
      if (rest != null) return [...number.clips, ...rest];
    }
    for (final part in _parts[words[start]] ?? const <_Part>[]) {
      if (!_matches(words, start, part.words)) continue;
      final rest = _cover(words, start + part.words.length, deadEnds);
      if (rest != null) return [part.id, ...rest];
    }
    deadEnds.add(start);
    return null;
  }

  static bool _matches(List<String> words, int start, List<String> part) {
    if (start + part.length > words.length) return false;
    for (var i = 0; i < part.length; i++) {
      if (words[start + i] != part[i]) return false;
    }
    return true;
  }

  static String _oneSpaced(String text) => text.trim().replaceAll(_space, ' ');

  /// Lower-case words without the punctuation around them. "8:15" and
  /// "check-up" stay whole; "₱30" keeps its sign, so it is never a date.
  static List<String> _words(String text) => [
    for (final raw in text.split(_space))
      if (raw.replaceAll(_edgeMarks, '') case final w when w.isNotEmpty)
        w.toLowerCase(),
  ];
}
