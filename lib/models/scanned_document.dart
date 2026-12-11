import 'detected_date.dart';

/// Supported Philippine document types detected offline in Basahin.
enum DocumentType {
  bill,
  receipt,
  medicineLabel,
  notice,
  message,
  form,
  unknown,
}

/// One recognized word span within a [TextLine], with optional bounding box.
class TextWord {
  const TextWord({
    required this.text,
    this.left = 0,
    this.top = 0,
    this.width = 0,
    this.height = 0,
  });

  final String text;
  final double left;
  final double top;
  final double width;
  final double height;
}

/// Potential monetary amount extracted from a scanned document.
class CandidateAmount {
  const CandidateAmount({
    required this.amount,
    required this.line,
    required this.isAmountDue,
  });

  final double amount;
  final String line;
  final bool isAmountDue;
}

/// Potential phone number extracted from a scanned document.
class CandidatePhoneNumber {
  const CandidatePhoneNumber({
    required this.raw,
    required this.normalized,
    required this.sourceLine,
    this.label,
  });

  final String raw;
  final String normalized;
  final String sourceLine;
  final String? label;
}

/// Potential location or address extracted from a scanned document.
class CandidateLocation {
  const CandidateLocation({
    required this.text,
    required this.sourceLine,
    this.label,
  });

  final String text;
  final String sourceLine;
  final String? label;
}

/// One recognized line of printed text with its position on the photo.
///
/// Positions let Basahin order text top to bottom, left to right, grouped
/// by OCR block when available.
class TextLine {
  const TextLine({
    required this.text,
    required this.top,
    required this.left,
    this.height = 0,
    this.width = 0,
    this.blockIndex = 0,
    this.words = const [],
  });

  final String text;
  final double top;
  final double left;

  /// Line height in pixels; rows are grouped relative to it.
  final double height;

  /// Line width in pixels, when reported by the OCR engine.
  final double width;

  /// Index of the OCR block this line belongs to (for multi-column sorting).
  final int blockIndex;

  /// Word spans within this line, when reported by the OCR engine.
  final List<TextWord> words;
}

/// The result of reading one photo or screenshot in Basahin.
///
/// Only text is kept; the image itself is deleted right after OCR and is
/// never sent anywhere.
class ScannedDocument {
  ScannedDocument({
    required List<TextLine> lines,
    required this.capturedAt,
    String? rawText,
    this.detectedType = DocumentType.unknown,
    List<DetectedDate> extractedDates = const [],
    List<CandidateAmount> candidateAmounts = const [],
    List<CandidatePhoneNumber> candidatePhoneNumbers = const [],
    List<CandidateLocation> candidateLocations = const [],
  }) : lines = List.unmodifiable(_ordered(lines)),
       rawText = rawText ?? lines.map((l) => l.text).join('\n'),
       extractedDates = List.unmodifiable(extractedDates),
       candidateAmounts = List.unmodifiable(candidateAmounts),
       candidatePhoneNumbers = List.unmodifiable(candidatePhoneNumbers),
       candidateLocations = List.unmodifiable(candidateLocations);

  /// Lines whose tops differ by less than this (in pixels) count as one row
  /// when their height is unknown.
  static const double rowTolerance = 12;

  final List<TextLine> lines;
  final DateTime capturedAt;

  /// Original recognized OCR text before line/block sorting.
  final String rawText;

  /// Detected document category.
  final DocumentType detectedType;

  /// Dates extracted from the document (with [DetectedDate.isFuture]).
  final List<DetectedDate> extractedDates;

  /// Potential monetary amounts extracted from the document.
  final List<CandidateAmount> candidateAmounts;

  /// Potential phone numbers extracted from the document.
  final List<CandidatePhoneNumber> candidatePhoneNumbers;

  /// Potential locations or addresses extracted from the document.
  final List<CandidateLocation> candidateLocations;

  bool get isEmpty => lines.isEmpty;

  /// All text, one line per row, top to bottom.
  String get fullText => lines.map((l) => l.text).join('\n');

  /// Returns a copy with normalized/extracted metadata attached.
  ScannedDocument copyWith({
    List<TextLine>? lines,
    DateTime? capturedAt,
    String? rawText,
    DocumentType? detectedType,
    List<DetectedDate>? extractedDates,
    List<CandidateAmount>? candidateAmounts,
    List<CandidatePhoneNumber>? candidatePhoneNumbers,
    List<CandidateLocation>? candidateLocations,
  }) {
    return ScannedDocument(
      lines: lines ?? this.lines,
      capturedAt: capturedAt ?? this.capturedAt,
      rawText: rawText ?? this.rawText,
      detectedType: detectedType ?? this.detectedType,
      extractedDates: extractedDates ?? this.extractedDates,
      candidateAmounts: candidateAmounts ?? this.candidateAmounts,
      candidatePhoneNumbers:
          candidatePhoneNumbers ?? this.candidatePhoneNumbers,
      candidateLocations: candidateLocations ?? this.candidateLocations,
    );
  }

  /// Sorts lines into reading order: if multiple OCR blocks are present,
  /// groups lines by block and orders blocks top-to-bottom, left-to-right;
  /// within each group/single-block, sorts rows top-to-bottom, left-to-right.
  static List<TextLine> _ordered(List<TextLine> input) {
    final nonEmpty = input.where((l) => l.text.trim().isNotEmpty).toList();
    if (nonEmpty.isEmpty) return const [];

    final blockIds = nonEmpty.map((l) => l.blockIndex).toSet();
    if (blockIds.length <= 1) {
      return _sortRows(nonEmpty);
    }

    final byBlock = <int, List<TextLine>>{};
    for (final line in nonEmpty) {
      byBlock.putIfAbsent(line.blockIndex, () => []).add(line);
    }

    final blocks = byBlock.values.map(_sortRows).toList()
      ..sort((a, b) {
        final topA = a.first.top;
        final topB = b.first.top;
        final tol = a.first.height > 0 ? a.first.height / 2 : rowTolerance;
        if ((topA - topB).abs() < tol) {
          return a.first.left.compareTo(b.first.left);
        }
        return topA.compareTo(topB);
      });

    return [for (final block in blocks) ...block];
  }

  static List<TextLine> _sortRows(List<TextLine> input) {
    final sorted = [...input]..sort((a, b) => a.top.compareTo(b.top));
    final rows = <List<TextLine>>[];
    for (final line in sorted) {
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
