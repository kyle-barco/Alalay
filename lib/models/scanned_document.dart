/// One recognized line of printed text with its position on the photo.
///
/// Positions let Basahin order text top to bottom, left to right.
class TextLine {
  const TextLine({
    required this.text,
    required this.top,
    required this.left,
    this.height = 0,
  });

  final String text;
  final double top;
  final double left;

  /// Line height in pixels; rows are grouped relative to it.
  final double height;
}

/// The result of reading one photo or screenshot in Basahin.
///
/// Only text is kept; the image itself is deleted right after OCR and is
/// never sent anywhere.
class ScannedDocument {
  ScannedDocument({required List<TextLine> lines, required this.capturedAt})
    : lines = List.unmodifiable(_ordered(lines));

  /// Lines whose tops differ by less than this (in pixels) count as one row
  /// when their height is unknown.
  static const double rowTolerance = 12;

  final List<TextLine> lines;
  final DateTime capturedAt;

  bool get isEmpty => lines.isEmpty;

  /// All text, one line per row, top to bottom.
  String get fullText => lines.map((l) => l.text).join('\n');

  /// Sorts lines into reading order: rows top to bottom, then left to right.
  static List<TextLine> _ordered(List<TextLine> input) {
    final sorted = [...input]..sort((a, b) => a.top.compareTo(b.top));
    final rows = <List<TextLine>>[];
    for (final line in sorted) {
      if (line.text.trim().isEmpty) continue;
      if (rows.isNotEmpty) {
        final first = rows.last.first;
        final tolerance = first.height > 0 ? first.height / 2 : rowTolerance;
        if ((line.top - first.top).abs() < tolerance) {
          rows.last.add(line);
          continue;
        }
      }
      rows.add([line]);
    }
    return [
      for (final row in rows)
        ...(row..sort((a, b) => a.left.compareTo(b.left))),
    ];
  }
}
