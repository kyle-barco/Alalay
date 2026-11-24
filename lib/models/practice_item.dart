import 'validation_exception.dart';

/// What a Sanayin question was built from.
enum PracticeSource {
  memory('memory'),
  medicine('medicine'),
  reminder('reminder');

  const PracticeSource(this.dbValue);
  final String dbValue;

  static PracticeSource fromDb(String value) => values.firstWhere(
    (s) => s.dbValue == value,
    orElse: () => throw ValidationException('source', 'Unknown: $value'),
  );
}

/// A Sanayin recall question scheduled with Leitner boxes.
///
/// * A correct answer moves the item up one box (Box 5 stays at Box 5).
/// * A wrong answer or "Hindi ko po maalala" sends it back to Box 1.
/// * The next question is due after: Box 1 = 1 day, Box 2 = 2 days,
///   Box 3 = 4 days, Box 4 = 7 days, Box 5 = 14 days.
///
/// Questions come only from fixed templates filled with the senior's own
/// saved records; the AI never writes them.
class PracticeItem {
  const PracticeItem({
    this.id,
    required this.source,
    required this.sourceId,
    required this.question,
    required this.answerKeywords,
    this.box = 1,
    required this.nextDue,
    this.retired = false,
  });

  static const int minBox = 1;
  static const int maxBox = 5;

  /// Days until the next question, by box.
  static const Map<int, int> intervalDays = {1: 1, 2: 2, 3: 4, 4: 7, 5: 14};

  final int? id;
  final PracticeSource source;

  /// Row id in memories, medicines or reminders, depending on [source].
  final int sourceId;
  final String question;

  /// Normalized keywords; an answer is correct when it matches them.
  final List<String> answerKeywords;
  final int box;
  final DateTime nextDue;

  /// Retired items are never asked again (source edited, deleted or
  /// expired).
  final bool retired;

  static Duration intervalFor(int box) => Duration(days: intervalDays[box]!);

  bool isDue(DateTime now) => !retired && !nextDue.isAfter(now);

  void validate() {
    if (question.trim().isEmpty) {
      throw const ValidationException('question', 'Question required');
    }
    if (answerKeywords.where((k) => k.trim().isNotEmpty).isEmpty) {
      throw const ValidationException('answer_keywords', 'Keywords required');
    }
    if (box < minBox || box > maxBox) {
      throw ValidationException('box', 'Box must be 1 to 5, got $box');
    }
  }

  /// Correct answer: up one box, scheduled by the new box's interval.
  PracticeItem afterCorrect(DateTime now) {
    final newBox = box >= maxBox ? maxBox : box + 1;
    return _copy(box: newBox, nextDue: now.add(intervalFor(newBox)));
  }

  /// Wrong answer or "Hindi ko po maalala": back to Box 1.
  PracticeItem afterWrong(DateTime now) =>
      _copy(box: minBox, nextDue: now.add(intervalFor(minBox)));

  /// "Mamaya na lang": not answered, so the box does not change.
  PracticeItem postpone(DateTime until) => _copy(nextDue: until);

  PracticeItem retire() => _copy(retired: true);

  PracticeItem copyWith({int? id}) => _copy(id: id);

  PracticeItem _copy({int? id, int? box, DateTime? nextDue, bool? retired}) {
    return PracticeItem(
      id: id ?? this.id,
      source: source,
      sourceId: sourceId,
      question: question,
      answerKeywords: answerKeywords,
      box: box ?? this.box,
      nextDue: nextDue ?? this.nextDue,
      retired: retired ?? this.retired,
    );
  }

  /// Keywords are stored as one `|`-separated string.
  static const String _separator = '|';

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'source': source.dbValue,
    'source_id': sourceId,
    'question': question.trim(),
    'answer_keywords': answerKeywords
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .join(_separator),
    'box': box,
    'next_due': DbCodec.fromDate(nextDue),
    'retired': DbCodec.fromBool(retired),
  };

  factory PracticeItem.fromMap(Map<String, Object?> map) => PracticeItem(
    id: map['id'] as int?,
    source: PracticeSource.fromDb(map['source'] as String),
    sourceId: map['source_id'] as int,
    question: map['question'] as String,
    answerKeywords: (map['answer_keywords'] as String)
        .split(_separator)
        .where((k) => k.isNotEmpty)
        .toList(),
    box: map['box'] as int,
    nextDue: DbCodec.toDate(map['next_due'])!,
    retired: DbCodec.toBool(map['retired']),
  );

  @override
  String toString() =>
      'PracticeItem($id, ${source.dbValue}:$sourceId, box: $box, '
      'due: $nextDue)';
}
