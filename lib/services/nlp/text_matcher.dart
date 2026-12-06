/// Text normalization and dependency-free fuzzy matching.
///
/// Used by recall search, Sanayin answer checking and (later) the grounding
/// check on Gemini's quoted lines.
///
/// Fuzzy rule (Levenshtein distance):
/// * words of 1 to 3 letters must match exactly;
/// * words of 4 to 7 letters may differ by 1 edit;
/// * words of 8 or more letters may differ by 2 edits.
class TextMatcher {
  const TextMatcher();

  /// Filler words removed before matching ("yung salamin ko po" -> "salamin").
  static const Set<String> stopWords = {
    'po',
    'opo',
    'yung',
    'iyong',
    'ung',
    'sa',
    'ang',
    'ng',
    'nang',
    'ko',
    'mo',
    'mga',
    'aking',
    'akin',
    'si',
    'ni',
    'kay',
    'nga',
    'ba',
    'naman',
    'the',
    'my',
    'a',
    'an',
  };

  static final RegExp _punctuation = RegExp(
    r'''[^\p{L}\p{N}\s]''',
    unicode: true,
  );
  static final RegExp _spaces = RegExp(r'\s+');

  /// Lower case, strip accents, punctuation and filler words.
  String normalize(String text) => tokens(text).join(' ');

  /// The normalized words of [text], filler words removed.
  List<String> tokens(String text) {
    final cleaned = _stripAccents(text.toLowerCase())
        // "'yung" and "naka-lock" -> "yung", "nakalock"
        .replaceAll(RegExp(r"['’-]"), '')
        .replaceAll(_punctuation, ' ');
    return cleaned
        .split(_spaces)
        .where((w) => w.isNotEmpty && !stopWords.contains(w))
        .toList();
  }

  /// Like [tokens] but keeps filler words; used for line matching where
  /// every word counts.
  List<String> rawTokens(String text) {
    final cleaned = _stripAccents(text.toLowerCase())
        .replaceAll(RegExp(r"['’-]"), '')
        .replaceAll(_punctuation, ' ');
    return cleaned.split(_spaces).where((w) => w.isNotEmpty).toList();
  }

  /// Classic Levenshtein edit distance.
  int levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var previous = List<int>.generate(b.length + 1, (i) => i);
    var current = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      current[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        current[j] = _min3(
          previous[j] + 1,
          current[j - 1] + 1,
          previous[j - 1] + cost,
        );
      }
      final swap = previous;
      previous = current;
      current = swap;
    }
    return previous[b.length];
  }

  /// Allowed edits for a word of this length.
  int allowedDistance(int length) {
    if (length <= 3) return 0;
    if (length <= 7) return 1;
    return 2;
  }

  /// Normalizes common Filipino/Taglish speech-to-text phonetic variants
  /// (`p/f`, `b/v`, `e/i`, `o/u`, `d/r`) before Levenshtein comparison.
  static String phoneticNormalize(String word) {
    if (word.isEmpty) return word;
    final buffer = StringBuffer();
    for (var i = 0; i < word.length; i++) {
      final ch = word[i];
      buffer.write(switch (ch) {
        'f' => 'p',
        'v' => 'b',
        'e' => 'i',
        'o' => 'u',
        'r' => 'd',
        _ => ch,
      });
    }
    return buffer.toString();
  }

  /// True when two single (already normalized) words match fuzzily.
  bool wordsMatch(String a, String b) {
    if (a == b) return true;
    final pa = phoneticNormalize(a);
    final pb = phoneticNormalize(b);
    if (pa == pb) return true;
    final shorter = pa.length < pb.length ? pa.length : pb.length;
    final allowed = allowedDistance(shorter);
    if (allowed == 0) return false;
    if ((pa.length - pb.length).abs() > allowed) return false;
    return levenshtein(pa, pb) <= allowed;
  }

  /// True when every word of [query] fuzzily matches some word of
  /// [candidate]. "susi" matches "susi ng bahay"; "salamim" matches "salamin".
  bool phraseMatches(String query, String candidate) {
    final q = tokens(query);
    if (q.isEmpty) return false;
    final c = tokens(candidate);
    return q.every((qw) => c.any((cw) => wordsMatch(qw, cw)));
  }

  /// True when [text] contains [keyword] (one word or a phrase), fuzzily.
  bool containsKeyword(String text, String keyword) =>
      phraseMatches(keyword, text);

  /// Keyword Recall / Overlap Coefficient: share (0.0 to 1.0) of expected
  /// [keywords] that fuzzily appear in [answer]. Extra conversational or polite
  /// words in [answer] do not penalize the score.
  double keywordRecall(String answer, List<String> keywords) {
    final usable = keywords.where((k) => tokens(k).isNotEmpty).toList();
    if (usable.isEmpty) return 0;
    final matched = usable.where((k) => containsKeyword(answer, k)).length;
    return matched / usable.length;
  }

  /// Sanayin answer check: does the spoken [answer] match enough expected
  /// [keywords]? With [requireAll] true, every keyword must match; otherwise
  /// [keywordRecall] must reach [minRecall] (default 0.5).
  bool answerMatches(
    String answer,
    List<String> keywords, {
    bool requireAll = false,
    double minRecall = 0.5,
  }) {
    final usable = keywords.where((k) => tokens(k).isNotEmpty).toList();
    if (usable.isEmpty) return false;
    final recall = keywordRecall(answer, usable);
    return requireAll ? recall >= 1.0 : recall >= minRecall;
  }

  /// Share (0.0 to 1.0) of [line]'s words that fuzzily appear, in order,
  /// in [text]. Used to verify a quoted line against noisy OCR text.
  double lineCoverage(String line, String text) {
    final lineWords = rawTokens(line);
    if (lineWords.isEmpty) return 0;
    final textWords = rawTokens(text);
    var matched = 0;
    var cursor = 0;
    for (final w in lineWords) {
      for (var j = cursor; j < textWords.length; j++) {
        if (wordsMatch(w, textWords[j])) {
          matched++;
          cursor = j + 1;
          break;
        }
      }
    }
    return matched / lineWords.length;
  }

  static int _min3(int a, int b, int c) {
    final ab = a < b ? a : b;
    return ab < c ? ab : c;
  }

  static const Map<String, String> _accents = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ñ': 'n',
  };

  static String _stripAccents(String text) {
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_accents[ch] ?? ch);
    }
    return buffer.toString();
  }
}
