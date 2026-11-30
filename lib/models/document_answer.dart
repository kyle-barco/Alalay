import 'validation_exception.dart';

/// An answer to a question asked about a scanned document from Gemini AI.
class AiDocumentAnswer {
  const AiDocumentAnswer({
    required this.found,
    this.answer,
    this.quotedLine,
    this.dates = const [],
  });

  final bool found;
  final String? answer;
  final String? quotedLine;
  final List<String> dates;

  void validate() {
    if (found && (quotedLine == null || quotedLine!.trim().isEmpty)) {
      throw const ValidationException(
        'quotedLine',
        'Required when found is true',
      );
    }
  }

  AiDocumentAnswer copyWith({
    bool? found,
    String? answer,
    String? quotedLine,
    List<String>? dates,
  }) => AiDocumentAnswer(
    found: found ?? this.found,
    answer: answer ?? this.answer,
    quotedLine: quotedLine ?? this.quotedLine,
    dates: dates ?? this.dates,
  );

  Map<String, dynamic> toMap() => {
    'found': DbCodec.fromBool(found),
    'answer': answer,
    'quoted_line': quotedLine,
    'dates': dates.join(','),
  };

  factory AiDocumentAnswer.fromMap(Map<String, dynamic> map) =>
      AiDocumentAnswer(
        found: DbCodec.toBool(map['found']),
        answer: map['answer'] as String?,
        quotedLine: map['quoted_line'] as String?,
        dates:
            (map['dates'] as String?)
                ?.split(',')
                .where((s) => s.isNotEmpty)
                .toList() ??
            const [],
      );
}
