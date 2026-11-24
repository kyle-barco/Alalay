import 'validation_exception.dart';

enum FamilyMessageType {
  dailySummary('daily_summary'),
  urgentAlert('urgent_alert'),
  familyReply('family_reply'),
  medicineChange('medicine_change');

  const FamilyMessageType(this.dbValue);
  final String dbValue;

  static FamilyMessageType fromDb(String value) => values.firstWhere(
    (t) => t.dbValue == value,
    orElse: () => throw ValidationException('type', 'Unknown: $value'),
  );
}

/// One Family Summary item, kept on the phone as the history of what was
/// sent or received. The Firestore copy is deleted after [retention].
class FamilyMessage {
  const FamilyMessage({
    this.id,
    required this.type,
    required this.sentAt,
    this.seenAt,
    this.body,
  });

  /// Firestore items are deleted after this.
  static const Duration retention = Duration(days: 30);

  final int? id;
  final FamilyMessageType type;
  final DateTime sentAt;
  final DateTime? seenAt;

  /// The short text shown and read aloud (a family reply, a summary line).
  final String? body;

  bool get isSeen => seenAt != null;

  bool isExpired(DateTime now) => now.difference(sentAt) > retention;

  FamilyMessage markSeen(DateTime at) =>
      FamilyMessage(id: id, type: type, sentAt: sentAt, seenAt: at, body: body);

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'type': type.dbValue,
    'sent_at': DbCodec.fromDate(sentAt),
    'seen_at': DbCodec.fromDate(seenAt),
    'body': DbCodec.emptyToNull(body),
  };

  factory FamilyMessage.fromMap(Map<String, Object?> map) => FamilyMessage(
    id: map['id'] as int?,
    type: FamilyMessageType.fromDb(map['type'] as String),
    sentAt: DbCodec.toDate(map['sent_at'])!,
    seenAt: DbCodec.toDate(map['seen_at']),
    body: map['body'] as String?,
  );
}
