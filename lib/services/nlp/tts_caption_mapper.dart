/// Mapped character range `[start, end)` within an OCR caption line.
class CaptionWordSpan {
  const CaptionWordSpan(this.start, this.end);

  final int start;
  final int end;

  @override
  bool operator ==(Object other) =>
      other is CaptionWordSpan && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'CaptionWordSpan($start, $end)';
}

/// Maps [TtsProgress] word offsets from the TTS engine onto the displayed
/// OCR caption line, handling whitespace/punctuation differences and falling
/// back to `null` (line-level highlight) when offsets are invalid.
class TtsCaptionMapper {
  const TtsCaptionMapper();

  static final RegExp _wordToken = RegExp(r'[\p{L}\p{N}]+', unicode: true);

  CaptionWordSpan? mapProgress({
    required String lineText,
    required String spokenText,
    required int start,
    required int end,
  }) {
    if (lineText.isEmpty || spokenText.isEmpty) return null;
    if (start < 0 || end <= start || end > spokenText.length) return null;

    if (spokenText == lineText) {
      return CaptionWordSpan(start, end);
    }

    final rawWord = spokenText.substring(start, end).trim();
    if (rawWord.isEmpty) return null;

    final target = _stripPunctuation(rawWord).toLowerCase();
    if (target.isEmpty) return null;

    CaptionWordSpan? best;
    var bestDistance = 1 << 30;
    for (final match in _wordToken.allMatches(lineText)) {
      if (match.group(0)!.toLowerCase() == target) {
        final dist = (match.start - start).abs();
        if (dist < bestDistance) {
          bestDistance = dist;
          best = CaptionWordSpan(match.start, match.end);
        }
      }
    }
    return best;
  }

  static String _stripPunctuation(String s) =>
      _wordToken.allMatches(s).map((m) => m.group(0)!).join();
}
