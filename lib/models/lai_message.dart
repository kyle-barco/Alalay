import 'memory.dart';
import 'validation_exception.dart';

/// What a chat entry is, so the screen can draw the right extras under it.
enum LaiMessageKind {
  /// What the senior said.
  user,

  /// A normal Lai reply.
  reply,

  /// A refusal to give medical advice (LaiGuard).
  guard,

  /// A confirmed save (LaiSaved).
  saved,

  /// A repeat-back question waiting for Oo or Hindi (LaiAsk).
  ask,
}

/// One entry of the chat on the Lai tab, kept in the encrypted database so
/// the conversation survives restarts and online/offline switches.
class LaiMessage {
  const LaiMessage({
    this.id,
    this.sessionId,
    required this.kind,
    required this.text,
    required this.at,
    this.savedCategory,
    this.fallback = false,
    this.failed = false,
    this.notice = false,
  });

  /// Builds a message with any dose in [text] blanked out: Alalay never
  /// stores a dose, even inside something the senior said.
  factory LaiMessage.safe({
    required LaiMessageKind kind,
    required String text,
    required DateTime at,
    MemoryCategory? savedCategory,
    bool fallback = false,
    bool failed = false,
  }) => LaiMessage(
    kind: kind,
    text: text.replaceAll(dosePattern, '…'),
    at: at,
    savedCategory: savedCategory,
    fallback: fallback,
    failed: failed,
  );

  static const int maxText = 2000;

  final int? id;

  /// The [ChatSession] it belongs to; set by the repository on insert.
  final int? sessionId;
  final LaiMessageKind kind;
  final String text;
  final DateTime at;

  /// The category of the memory a [LaiMessageKind.saved] entry confirmed.
  final MemoryCategory? savedCategory;

  /// Answered by the phone's rules because Gemini could not be reached.
  final bool fallback;

  /// Lai could not answer; the screen offers "Subukan ulit".
  final bool failed;

  /// Something Lai said on another screen ("Abiso"), kept in the chat.
  final bool notice;

  bool get isUser => kind == LaiMessageKind.user;

  void validate() {
    if (text.trim().isEmpty) {
      throw const ValidationException('text', 'Empty message');
    }
    if (text.length > maxText) {
      throw const ValidationException('text', 'Message too long');
    }
    if (dosePattern.hasMatch(text)) {
      throw const ValidationException('text', 'Doses are never stored');
    }
  }

  LaiMessage copyWith({
    int? id,
    int? sessionId,
    LaiMessageKind? kind,
    String? text,
    DateTime? at,
    MemoryCategory? savedCategory,
    bool? fallback,
    bool? failed,
    bool? notice,
  }) => LaiMessage(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    kind: kind ?? this.kind,
    text: text ?? this.text,
    at: at ?? this.at,
    savedCategory: savedCategory ?? this.savedCategory,
    fallback: fallback ?? this.fallback,
    failed: failed ?? this.failed,
    notice: notice ?? this.notice,
  );

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'session_id': sessionId,
    'kind': kind.name,
    'text': text,
    'at': DbCodec.fromDate(at),
    'saved_category': savedCategory?.dbValue,
    'fallback': DbCodec.fromBool(fallback),
    'failed': DbCodec.fromBool(failed),
    'notice': DbCodec.fromBool(notice),
  };

  factory LaiMessage.fromMap(Map<String, dynamic> map) {
    final category = map['saved_category'] as String?;
    return LaiMessage(
      id: map['id'] as int?,
      sessionId: map['session_id'] as int?,
      kind: LaiMessageKind.values.byName(map['kind'] as String),
      text: map['text'] as String,
      at: DbCodec.toDate(map['at'])!,
      savedCategory: category == null ? null : MemoryCategory.fromDb(category),
      fallback: DbCodec.toBool(map['fallback']),
      failed: DbCodec.toBool(map['failed']),
      notice: DbCodec.toBool(map['notice']),
    );
  }
}
