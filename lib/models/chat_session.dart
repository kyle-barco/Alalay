import 'validation_exception.dart';

/// Which history a session belongs to.
enum ChatSessionKind {
  /// A conversation on the Lai page ("Usapan").
  lai,

  /// Schema v9 only: what Lai said on the other screens. Since v10 those
  /// messages are notices inside the Lai chat, so nothing new uses this.
  assistant,
}

/// One conversation in Lai's history. A new one starts on "Bagong usapan"
/// or after a quiet spell; the phone keeps the newest few of each kind.
class ChatSession {
  const ChatSession({
    this.id,
    this.kind = ChatSessionKind.lai,
    this.title,
    required this.startedAt,
    required this.lastAt,
    this.messageCount = 0,
    this.pinned = false,
    this.archived = false,
  });

  static const int maxTitle = 80;

  final int? id;
  final ChatSessionKind kind;

  /// The first thing the senior said, shortened (doses already blanked);
  /// null until then (the history shows the date instead).
  final String? title;
  final DateTime startedAt;
  final DateTime lastAt;

  /// How many messages it holds; read from a join, never stored.
  final int messageCount;

  /// Kept at the top of the history ("Naka-pin") and never pruned.
  final bool pinned;

  /// Moved out of "Kamakailan" into "Naka-archive"; still kept.
  final bool archived;

  /// [text] cut to a title: one line, at most [maxTitle] characters, with
  /// any dose blanked.
  static String titleFrom(String text) {
    final line = text
        .replaceAll(dosePattern, '…')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (line.length <= maxTitle) return line;
    return '${line.substring(0, maxTitle - 1).trimRight()}…';
  }

  void validate() {
    final t = title;
    if (t != null) {
      if (t.trim().isEmpty) {
        throw const ValidationException('title', 'Empty title');
      }
      if (t.length > maxTitle) {
        throw const ValidationException('title', 'Title too long');
      }
      if (dosePattern.hasMatch(t)) {
        throw const ValidationException('title', 'Doses are never stored');
      }
    }
    if (lastAt.isBefore(startedAt)) {
      throw const ValidationException('last_at', 'Before the start');
    }
  }

  ChatSession copyWith({
    int? id,
    ChatSessionKind? kind,
    String? title,
    DateTime? startedAt,
    DateTime? lastAt,
    int? messageCount,
    bool? pinned,
    bool? archived,
  }) => ChatSession(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    startedAt: startedAt ?? this.startedAt,
    lastAt: lastAt ?? this.lastAt,
    messageCount: messageCount ?? this.messageCount,
    pinned: pinned ?? this.pinned,
    archived: archived ?? this.archived,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'kind': kind.name,
    'title': title,
    'started_at': DbCodec.fromDate(startedAt),
    'last_at': DbCodec.fromDate(lastAt),
    'pinned': DbCodec.fromBool(pinned),
    'archived': DbCodec.fromBool(archived),
  };

  factory ChatSession.fromMap(Map<String, dynamic> map) => ChatSession(
    id: map['id'] as int?,
    kind: ChatSessionKind.values.byName(map['kind'] as String),
    title: map['title'] as String?,
    startedAt: DbCodec.toDate(map['started_at'])!,
    lastAt: DbCodec.toDate(map['last_at'])!,
    messageCount: (map['message_count'] as int?) ?? 0,
    pinned: DbCodec.toBool(map['pinned']),
    archived: DbCodec.toBool(map['archived']),
  );
}
