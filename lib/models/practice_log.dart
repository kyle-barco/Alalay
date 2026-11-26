import 'validation_exception.dart';

enum PracticeResult {
  correct('correct'),
  wrong('wrong'),

  /// "Hindi ko po maalala".
  forgot('forgot');

  const PracticeResult(this.dbValue);
  final String dbValue;

  static PracticeResult fromDb(String value) => values.firstWhere(
    (r) => r.dbValue == value,
    orElse: () => throw ValidationException('result', 'Unknown: $value'),
  );
}

/// One Sanayin answer; the source of recall accuracy (SA-09).
class PracticeLog {
  const PracticeLog({
    this.id,
    required this.practiceItemId,
    required this.askedAt,
    required this.box,
    required this.result,
  });

  final int? id;
  final int practiceItemId;
  final DateTime askedAt;

  /// The Leitner box the item was in when it was asked.
  final int box;
  final PracticeResult result;

  void validate() {
    if (box < 1 || box > 5) {
      throw ValidationException('box', 'Box must be 1 to 5, got $box');
    }
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'practice_item_id': practiceItemId,
    'asked_at': DbCodec.fromDate(askedAt),
    'box': box,
    'result': result.dbValue,
  };

  factory PracticeLog.fromMap(Map<String, Object?> map) => PracticeLog(
    id: map['id'] as int?,
    practiceItemId: map['practice_item_id'] as int,
    askedAt: DbCodec.toDate(map['asked_at'])!,
    box: map['box'] as int,
    result: PracticeResult.fromDb(map['result'] as String),
  );
}
