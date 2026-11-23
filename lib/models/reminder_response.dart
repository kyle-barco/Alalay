import 'validation_exception.dart';

/// The senior's answer to a Paalala alert.
enum ReminderAnswer {
  oo('oo'),
  hindiPa('hindi_pa'),
  mamayaNa('mamaya_na'),

  /// The alert timed out with no answer.
  none('none');

  const ReminderAnswer(this.dbValue);
  final String dbValue;

  static ReminderAnswer fromDb(String value) => values.firstWhere(
    (a) => a.dbValue == value,
    orElse: () => throw ValidationException('answer', 'Unknown: $value'),
  );
}

/// One logged answer; the source of the reminder confirmation rate.
class ReminderResponse {
  const ReminderResponse({
    this.id,
    required this.reminderId,
    required this.answer,
    required this.answeredAt,
  });

  final int? id;
  final int reminderId;
  final ReminderAnswer answer;
  final DateTime answeredAt;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'reminder_id': reminderId,
    'answer': answer.dbValue,
    'answered_at': DbCodec.fromDate(answeredAt),
  };

  factory ReminderResponse.fromMap(Map<String, Object?> map) =>
      ReminderResponse(
        id: map['id'] as int?,
        reminderId: map['reminder_id'] as int,
        answer: ReminderAnswer.fromDb(map['answer'] as String),
        answeredAt: DbCodec.toDate(map['answered_at'])!,
      );
}
