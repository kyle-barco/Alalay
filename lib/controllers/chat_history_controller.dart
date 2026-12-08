import 'package:flutter/foundation.dart';

import '../models/chat_session.dart';
import '../repositories/chat_repository.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/tts_service.dart';
import '../utils/logger.dart';
import '../utils/reply_templates.dart';
import 'lai_controller.dart';
import 'spoken_reply_mixin.dart';

/// Lai's history panel: her past chats (with the "Abiso" notices said on
/// other screens kept inside them). A chat can be continued, or deleted
/// after Oo / Hindi (CC-03).
class ChatHistoryController extends ChangeNotifier with SpokenReplyMixin {
  ChatHistoryController({
    required this._chat,
    required this._lai,
    required this._clock,
    required this.tts,
    required this.feedback,
  });

  final ChatRepository _chat;
  final LaiController _lai;
  final Clock _clock;
  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;

  List<ChatSession> _sessions = const [];
  bool _loading = false;
  bool _failed = false;
  ChatSession? _pendingDelete;

  List<ChatSession> get sessions => _sessions;

  /// "Naka-pin": kept at the top.
  List<ChatSession> get pinned => [
    for (final s in _sessions)
      if (s.pinned && !s.archived) s,
  ];

  /// "Kamakailan": the rest, newest first.
  List<ChatSession> get recent => [
    for (final s in _sessions)
      if (!s.pinned && !s.archived) s,
  ];

  /// "Naka-archive": folded at the bottom until opened.
  List<ChatSession> get archived => [
    for (final s in _sessions)
      if (s.archived) s,
  ];

  bool _archiveOpen = false;
  bool get archiveOpen => _archiveOpen;

  void toggleArchiveSection() {
    _archiveOpen = !_archiveOpen;
    safeNotify();
  }

  bool get loading => _loading;

  /// The history could not be read; the screen says so.
  bool get failed => _failed;

  /// The chat Lai is showing now, marked in the list.
  int? get openSessionId => _lai.sessionId;

  DateTime get now => _clock.now();

  /// "Burahin ko po ba ...?" while a delete waits for Oo or Hindi.
  String? get pendingQuestion =>
      _pendingDelete == null ? null : ReplyTemplates.confirmDeleteSession;

  /// The question shows in the pinned Oo / Hindi card, not floating.
  @override
  bool get captionInline => _pendingDelete != null;

  @override
  bool get captionLogged => false;

  Future<void> load() async {
    _loading = true;
    safeNotify();
    try {
      _sessions = await _chat.sessions();
      _failed = false;
    } catch (e, stack) {
      AppLogger.error('Lai history unavailable', e, stack);
      _sessions = const [];
      _failed = true;
    }
    _loading = false;
    safeNotify();
  }

  /// "Bagong usapan" from the history screen.
  Future<void> startNew() => _lai.startNewSession();

  /// Continues a Lai chat on the Lai page.
  Future<void> continueChat(ChatSession session) =>
      _lai.openSession(session.id!);

  /// "I-pin" / "Alisin sa pin". A pinned chat leaves the archive.
  Future<void> togglePin(ChatSession session) async {
    final pin = !session.pinned;
    try {
      await _chat.setPinned(session.id!, pin);
      if (pin && session.archived) await _chat.setArchived(session.id!, false);
    } catch (e, stack) {
      AppLogger.error('Lai session not pinned', e, stack);
      await say(ReplyTemplates.sessionChangeFailed);
      return;
    }
    _swap(session.copyWith(pinned: pin, archived: pin ? false : null));
    await say(
      pin ? ReplyTemplates.sessionPinned : ReplyTemplates.sessionUnpinned,
    );
  }

  /// "I-archive" / "Ibalik". An archived chat is unpinned.
  Future<void> toggleArchive(ChatSession session) async {
    final archive = !session.archived;
    try {
      await _chat.setArchived(session.id!, archive);
      if (archive && session.pinned) await _chat.setPinned(session.id!, false);
    } catch (e, stack) {
      AppLogger.error('Lai session not archived', e, stack);
      await say(ReplyTemplates.sessionChangeFailed);
      return;
    }
    _swap(session.copyWith(archived: archive, pinned: archive ? false : null));
    await say(
      archive
          ? ReplyTemplates.sessionArchived
          : ReplyTemplates.sessionUnarchived,
    );
  }

  /// "Palitan ang pangalan": a blank name changes nothing.
  Future<void> rename(ChatSession session, String title) async {
    if (title.trim().isEmpty || title.trim() == session.title) return;
    try {
      _swap(await _chat.rename(session, title));
    } catch (e, stack) {
      AppLogger.error('Lai session not renamed', e, stack);
      await say(ReplyTemplates.sessionChangeFailed);
      return;
    }
    await say(ReplyTemplates.sessionRenamed);
  }

  void _swap(ChatSession changed) {
    _sessions = [
      for (final s in _sessions)
        if (s.id == changed.id) changed else s,
    ];
    safeNotify();
  }

  Future<void> askDelete(ChatSession session) async {
    _pendingDelete = session;
    await say(ReplyTemplates.confirmDeleteSession);
  }

  Future<void> confirmDelete() async {
    final session = _pendingDelete;
    if (session == null) return;
    _pendingDelete = null;
    safeNotify();
    try {
      await _chat.deleteSession(session.id!);
    } catch (e, stack) {
      AppLogger.error('Lai session not deleted', e, stack);
      await say(ReplyTemplates.sessionDeleteFailed);
      return;
    }
    _lai.sessionDeleted(session.id!);
    _sessions = [
      for (final s in _sessions)
        if (s.id != session.id) s,
    ];
    await say(ReplyTemplates.sessionDeleted);
  }

  Future<void> cancelDelete() async {
    if (_pendingDelete == null) return;
    _pendingDelete = null;
    await say(ReplyTemplates.sessionKept);
  }
}
