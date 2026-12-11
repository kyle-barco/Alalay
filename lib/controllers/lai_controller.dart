import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../config/prompts.dart';
import '../models/lai_message.dart';
import '../models/memory.dart';
import '../models/offline_command.dart';
import '../models/parsed_intent.dart';
import '../models/reminder.dart';
import '../models/scanned_document.dart';
import '../models/validation_exception.dart';
import '../repositories/chat_repository.dart';
import '../repositories/family_repository.dart';
import '../repositories/memory_repository.dart';
import '../repositories/reminder_repository.dart';
import '../services/ai/ai_service.dart';
import '../services/ai/document_answerer.dart';
import '../services/ai/gemini_client.dart';
import '../services/ai/local_llm_service.dart';
import '../services/ai/null_ai_service.dart';
import '../services/ai/null_local_llm_service.dart';
import '../services/call_service.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/nlp/document_rules.dart';
import '../services/nlp/local_questions.dart';
import '../services/nlp/offline_command_engine.dart';
import '../services/nlp/date_parser.dart';
import '../services/nlp/offline_intent_parser.dart';
import '../services/nlp/safety_rules.dart';
import '../services/nlp/scam_detector.dart';
import '../services/permission_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/logger.dart';
import '../utils/reply_templates.dart';
import '../utils/strings_fil.dart';
import 'local_command_registry.dart';
import 'paalala_controller.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

export '../models/lai_message.dart';

/// One change waiting for the senior's "Oo" (CC-03). Nothing is written
/// until [apply] runs.
class _Pending {
  const _Pending(this.question, this.apply, {this.isSave = false});
  final String question;
  final Future<String> Function() apply;
  final bool isSave;
}

class _PendingReminder {
  const _PendingReminder({this.title, this.dueAt, this.repeatRule});
  final String? title;
  final DateTime? dueAt;
  final String? repeatRule;
}

/// Lai: push-to-talk or typed messages. Safety rules run first (CH-11,
/// CC-05), then questions the phone can answer itself, then Gemini when it
/// can be reached and the offline rules when it cannot (CH-12). Every save,
/// edit, delete and reminder is repeated back and happens only after "Oo"
/// (CC-03). The chat is kept in the encrypted database.
class LaiController extends ChangeNotifier with SpokenReplyMixin {
  LaiController({
    required this._memories,
    required this._reminders,
    required this._family,
    required this._chat,
    required this._settings,
    required this._paalala,
    required this._permissions,
    required this._speech,
    required this._calls,
    required this._safety,
    required this._parser,
    required this._clock,
    required this.tts,
    required this.feedback,
    this.ai = const NullAiService(),
    this.local = const NullLocalLlmService(),
    this._documents = const DocumentRules(),
    this._scam = const ScamDetector(),
    this._commandEngine = const OfflineCommandEngine(),
  }) {
    _commandRegistry = LocalCommandRegistry(
      settings: _settings,
      onOpenScreen: _requestScreen,
      onNavigateBack: _requestBack,
    );
    _ready = _loadHistory();
  }

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;
  final AiService ai;

  /// The on-device model: answers everyday questions when Gemini cannot.
  final LocalLlmService local;
  final MemoryRepository _memories;
  final ReminderRepository _reminders;
  final FamilyRepository _family;
  final ChatRepository _chat;
  final SettingsController _settings;
  final PaalalaController _paalala;
  final PermissionService _permissions;
  final SpeechService _speech;
  final CallService _calls;
  final SafetyRules _safety;
  final OfflineIntentParser _parser;
  final Clock _clock;
  final DocumentRules _documents;
  final ScamDetector _scam;
  final OfflineCommandEngine _commandEngine;
  late final LocalCommandRegistry _commandRegistry;

  static final RegExp _yes = RegExp(r'^(oo|opo|sige|yes|tama)(\s+po)?$');
  static final RegExp _no = RegExp(
    r'^(hindi|hindi\s+na|ayoko|ayoko\s+na|no|wag|huwag|wag\s+na|huwag\s+na|'
    r'kanselahin|cancel|never\s*mind)(\s+po)?$',
  );
  static final RegExp _correctionPrefix = RegExp(
    r'^(?:mali|hindi|ay)\b',
  );

  late final Future<void> _ready;
  bool _listening = false;
  bool _busy = false;
  bool _thinking = false;
  bool _online = false;
  bool _urgent = false;
  String _heard = '';
  String? _familyPhone;
  _Pending? _pending;
  _PendingReminder? _pendingReminder;
  AppScreen? _screenRequest;
  bool _backRequest = false;
  CommandContext? _commandContext;
  bool _cancelListen = false;
  final List<LaiMessage> _messages = [];

  /// A photo sent with the + button: its text stays in memory only, never
  /// in the database, and goes with the chat (lai-photo FR-7).
  ScannedDocument? _doc;

  /// Replies that quote the photo: shown, but not saved or sent as chat
  /// context.
  final Set<LaiMessage> _unsaved = Set.identity();

  /// The open chat session: started on the first message of a new chat, or
  /// chosen from the history. Shared, so two quick messages never start two.
  Future<int>? _session;
  int? _sessionId;

  /// When the open chat last moved; a quiet spell of
  /// [AppConfig.sessionIdle] starts a new chat.
  DateTime? _lastAt;

  /// Set while a turn is answered by the rules because Gemini was wanted
  /// but could not be used; the replies get the "Offline na sagot" tag.
  bool _turnFallback = false;

  /// The memory "Mali" and "Burahin" refer to: the last one saved or recalled.
  Memory? _lastMemory;

  bool get listening => _listening;

  /// True from the senior's message until Lai answers; new messages wait.
  bool get busy => _busy;

  /// True until Lai's first reply to the current message appears, for
  /// the "Nag-iisip po" bubble.
  bool get thinking => _thinking;

  /// Whether Gemini answered or could be reached at the last check.
  bool get online => _online;

  /// True when this build has no Gemini key at all (not an internet problem).
  bool get aiMissing => ai.lastFailure == AiFailure.notConfigured;

  /// The chat so far, oldest first.
  List<LaiMessage> get messages => List.unmodifiable(_messages);

  /// The open session's id, or null for a new chat not yet saved.
  int? get sessionId => _sessionId;

  /// The memory saved last, for the "Mali" button.
  Memory? get lastMemory => _lastMemory;
  bool get urgent => _urgent;
  String get heard => _heard;
  String? get pendingQuestion => _pending?.question;

  /// A screen Lai was asked to open; the view navigates, then calls [clearScreenRequest].
  AppScreen? get screenRequest => _screenRequest;

  /// True when Lai was asked to go back ("Balik tayo"); cleared by the overlay.
  bool get backRequest => _backRequest;
  bool get hasFamilyPhone => (_familyPhone ?? '').isNotEmpty;

  /// Reopens the newest chat unless it has been quiet too long; then the
  /// Lai page starts empty and the old chat waits in the history.
  Future<void> _loadHistory() async {
    try {
      final last = await _chat.latest();
      if (last == null || _idleSince(last.lastAt)) return;
      final messages = await _chat.messages(last.id!);
      // A chat opened or started meanwhile wins.
      if (_session != null) return;
      _useSession(last.id!, last.lastAt);
      _messages.insertAll(0, messages);
      safeNotify();
    } catch (e, stack) {
      AppLogger.error('Lai history unavailable', e, stack);
    }
  }

  bool _idleSince(DateTime at) =>
      _clock.now().difference(at) >= AppConfig.sessionIdle;

  void _useSession(int id, DateTime lastAt) {
    _session = Future.value(id);
    _sessionId = id;
    _lastAt = lastAt;
  }

  /// Clears the screen for a new chat; the session is made on its first
  /// message. A question waiting for Oo goes with the old chat.
  void _resetChat() {
    _messages.clear();
    _session = null;
    _sessionId = null;
    _lastAt = null;
    _pending = null;
    _pendingReminder = null;
    _commandContext = null;
    _thinking = false;
    _doc = null;
    _unsaved.clear();
  }

  /// The Lai page was opened: after a quiet spell, show a new empty chat
  /// (unless Lai is in the middle of something).
  Future<void> resumeChat() async {
    await _ready;
    final last = _lastAt;
    if (last == null ||
        _busy ||
        _pending != null ||
        _pendingReminder != null ||
        !_idleSince(last)) {
      return;
    }
    _resetChat();
    safeNotify();
  }

  /// "Bagong usapan": a new, empty chat. Nothing is deleted, so there is
  /// nothing to confirm; the old chat stays in the history.
  Future<void> startNewSession() async {
    await _ready;
    if (_busy) return;
    await stopSpeaking();
    _resetChat();
    safeNotify();
  }

  /// Continues a chat chosen from the history.
  Future<void> openSession(int id) async {
    await _ready;
    if (_busy) return;
    try {
      final messages = await _chat.messages(id);
      await stopSpeaking();
      _resetChat();
      // Continuing counts as activity, so it does not roll over at once.
      _useSession(id, _clock.now());
      _messages.addAll(messages);
      safeNotify();
    } catch (e, stack) {
      AppLogger.error('Lai session not opened', e, stack);
      await _lai(ReplyTemplates.historyUnavailable);
    }
  }

  /// Something Lai said on another screen ("Abiso"): kept in the chat as a
  /// notice, in the same session and under the same quiet-spell rule.
  Future<void> addNotice(String text) async {
    await _ready;
    await _add(
      LaiMessage.safe(
        kind: LaiMessageKind.reply,
        text: text,
        at: _clock.now(),
      ).copyWith(notice: true),
    );
  }

  /// The empty chat's greeting: "Magandang umaga, Lola Rosa", or
  /// "Magandang umaga po" until a name is known.
  String get greeting {
    final h = _clock.now().hour;
    final base = h < 12
        ? StringsFil.greetMorning
        : h < 18
        ? StringsFil.greetAfternoon
        : StringsFil.greetEvening;
    final who = _settings.settings.seniorName?.trim() ?? '';
    return who.isEmpty ? '$base po' : '$base, $who';
  }

  /// Whether a photo sent with + is open in this chat.
  bool get hasDocument => _doc != null;

  /// The photo's text, for "Buksan sa Basahin".
  ScannedDocument? get document => _doc;

  /// A photo read with the + button (lai-photo): a short summary in the
  /// chat, a scam warning first when it looks like one (BA-11). The text
  /// is kept in memory only.
  Future<void> attachDocument(ScannedDocument doc) async {
    if (_busy || doc.isEmpty) return;
    _busy = true;
    _thinking = true;
    safeNotify();
    try {
      await _ready;
      await stopSpeaking();
      await _add(
        LaiMessage.safe(
          kind: LaiMessageKind.user,
          text: StringsFil.photoSent,
          at: _clock.now(),
        ),
      );
      _doc = doc;
      _pending = null;
      _pendingReminder = null;
      if (_scam.check(doc).isScam) {
        await _lai(ReplyTemplates.scamWarning, pattern: FeedbackPattern.error);
      } else if (_documents.isMedicineLabel(doc)) {
        await _lai(ReplyTemplates.photoMedicineLabel);
      } else {
        final summary = _documents.summarize(doc, now: _clock.now());
        await _lai(
          ReplyTemplates.photoSummary(summary.title, summary.content),
          save: false,
        );
      }
    } catch (e, stack) {
      AppLogger.error('Lai photo failed', e, stack);
      await _lai(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
    } finally {
      _busy = false;
      _thinking = false;
      safeNotify();
    }
  }

  /// A question about the photo: only the photo's own lines answer it
  /// (BA-06); a reply that quotes it is not saved. False when the photo
  /// does not say, and [orSay] is false (nothing is said then).
  Future<bool> _askDocument(
    ScannedDocument doc,
    String question, {
    bool orSay = true,
  }) async {
    final reply = await DocumentAnswerer(
      ai: ai,
      rules: _documents,
      safety: _safety,
    ).answer(doc, question, now: _clock.now());
    switch (reply.kind) {
      case DocumentReplyKind.urgent:
        await _urgentAlert();
      case DocumentReplyKind.labelWords:
        await _lai(ReplyTemplates.readLabel(reply.text!), save: false);
      case DocumentReplyKind.medicalRefusal:
        await _lai(ReplyTemplates.medicalRefusal, kind: LaiMessageKind.guard);
      case DocumentReplyKind.quote:
        await _lai(ReplyTemplates.documentAnswer(reply.text!), save: false);
      case DocumentReplyKind.notFound:
        if (!orSay) return false;
        await _lai(ReplyTemplates.photoNotFound);
    }
    return true;
  }

  /// A session was deleted from the history; if it is the open one, the
  /// page shows a new chat.
  void sessionDeleted(int id) {
    if (_sessionId != id) return;
    _resetChat();
    safeNotify();
  }

  Future<int> _sessionFor(DateTime at) {
    final open = _session;
    if (open != null) return open;
    final started = _chat.startSession(at).then((s) {
      _sessionId = s.id;
      return s.id!;
    });
    _session = started;
    started.catchError((Object _) {
      if (identical(_session, started)) _session = null;
      return 0;
    });
    return started;
  }

  /// Checks whether Gemini can be used now, for the header status.
  Future<bool> refreshStatus() async {
    var online = false;
    if (_settings.settings.onlineAi) {
      try {
        online = await ai.reachable();
      } catch (_) {}
    }
    _online = online;
    safeNotify();
    return online;
  }

  /// CH-01: one tap, listen until a short silence, then act on the text.
  Future<void> listen() async {
    if (_listening || _busy) return;
    await stopSpeaking();
    var mic = await _permissions.status(AppPermission.microphone);
    if (mic != PermissionState.granted) {
      mic = await _permissions.request(AppPermission.microphone);
    }
    if (mic != PermissionState.granted) {
      await _lai(
        ReplyTemplates.permissionDenied,
        pattern: FeedbackPattern.error,
      );
      return;
    }
    _listening = true;
    _heard = '';
    safeNotify();
    final result = await _speech.listenOnce(
      localeId: _settings.settings.language.speechLocale,
      onPartial: (text) {
        _heard = text;
        safeNotify();
      },
    );
    _listening = false;
    safeNotify();
    AppLogger.info(
      'Lai speech: hasText=${result.hasText} error=${result.errorCode}',
    );
    if (_cancelListen) {
      _cancelListen = false;
      _heard = '';
      safeNotify();
      return;
    }
    if (!result.hasText) {
      await _lai(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
      return;
    }
    await handle(result.text);
  }

  /// "Tapos na": stop listening now and act on what was heard.
  Future<void> stopListening() => _speech.stop();

  /// "Kanselahin": stop listening and drop what was heard.
  Future<void> cancelListening() async {
    if (!_listening) return;
    _cancelListen = true;
    await _speech.stop();
  }

  /// A typed message from the text box.
  Future<void> send(String typed) async {
    final text = typed.trim();
    if (text.isEmpty) return;
    await stopSpeaking();
    await handle(text);
  }

  /// Acts on one utterance. Never throws: a failure becomes a spoken reply.
  /// Ignored while an earlier message is still being answered.
  Future<void> handle(String text) async {
    if (_busy) return;
    _busy = true;
    _thinking = true;
    _heard = text;
    safeNotify();
    try {
      await _ready;
      final user = await _add(
        LaiMessage.safe(
          kind: LaiMessageKind.user,
          text: text,
          at: _clock.now(),
        ),
      );
      await _respond(text, before: _messages.indexOf(user));
    } finally {
      _busy = false;
      _thinking = false;
      safeNotify();
    }
  }

  /// "Subukan ulit" on a reply Lai could not give: asks again, without
  /// repeating the senior's message in the chat.
  Future<void> retry(LaiMessage failed) async {
    if (_busy || !failed.failed) return;
    final at = _messages.indexOf(failed);
    if (at < 0) return;
    final userAt = _messages.lastIndexWhere((m) => m.isUser, at);
    if (userAt < 0) return;
    _busy = true;
    safeNotify();
    try {
      await _replace(failed, failed.copyWith(failed: false));
      await _respond(_messages[userAt].text, before: userAt);
    } finally {
      _busy = false;
      _thinking = false;
      safeNotify();
    }
  }

  Future<void> _respond(String text, {required int before}) async {
    _turnFallback = false;
    _thinking = true;
    safeNotify();
    try {
      await _handle(text, before);
    } on ValidationException {
      await _lai(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
    } catch (e, stack) {
      AppLogger.error('Lai failed to answer', e, stack);
      await _lai(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
    } finally {
      _turnFallback = false;
      _thinking = false;
    }
  }

  Future<void> _handle(String text, int before) async {
    final said = SafetyRules.normalize(text);

    // CH-11 and CC-05 first: no save, no AI, even mid-follow-up.
    switch (_safety.check(text)) {
      case SafetyVerdict.urgent:
        return _urgentAlert();
      case SafetyVerdict.medical:
        _pending = null;
        _pendingReminder = null;
        // A medicine label in the chat: its own words, no advice (BA-09).
        final doc = _doc;
        if (doc != null && _documents.isMedicineLabel(doc)) {
          await _askDocument(doc, text);
          return;
        }
        return _lai(ReplyTemplates.medicalRefusal, kind: LaiMessageKind.guard);
      case SafetyVerdict.none:
        break;
    }

    if (_pending != null) {
      if (_yes.hasMatch(said)) return confirm();
      if (_no.hasMatch(said)) return cancel();
    }
    if (_pendingReminder != null) {
      if (_no.hasMatch(said)) {
        _pendingReminder = null;
        _pending = null;
        safeNotify();
        return _lai(ReplyTemplates.cancelled);
      }
      if (await _handlePendingReminder(text, said, _clock.now())) {
        return;
      }
      _pendingReminder = null;
      _pending = null;
    }

    // Clock, reminders, greetings: the phone knows these, online or not.
    final local = LocalQuestions.match(text);
    if (local != null) {
      _pending = null;
      return _answerLocal(local);
    }

    final now = _clock.now();

    // Local application commands (accessibility, TTS, navigation) run before
    // Gemini and before OfflineIntentParser, identically for typed and STT.
    final command = _commandEngine.evaluate(
      text,
      context: _commandContext,
      now: now,
    );
    if (command.shouldExecute) {
      _pending = null;
      final intent = command.intent!;
      final result = await _commandRegistry.execute(intent);
      if (result.executed) {
        _commandContext = CommandContext(
          subject: intent.subject,
          lastIntent: intent,
          updatedAt: now,
        );
      }
      AppLogger.info(
        'Lai local command: intent=${intent.wireName} '
        'executed=${result.executed} ctx=${command.usedContext}',
      );
      return _lai(
        result.reply,
        pattern: result.isError ? FeedbackPattern.error : FeedbackPattern.reply,
        fallback: false,
      );
    }
    if (command.needsClarification) {
      _pending = null;
      final prompt = switch (command.clarification) {
        CommandClarification.visibility => ReplyTemplates.cmdClarifyVisibility,
        CommandClarification.followUp => ReplyTemplates.cmdClarifyFollowUp,
        CommandClarification.ambiguousCommand ||
        null => ReplyTemplates.cmdClarifyAmbiguous,
      };
      return _lai(prompt, fallback: false);
    }
    if (command.negated) {
      _pending = null;
      return _lai(ReplyTemplates.unchanged, fallback: false);
    }
    // Unrelated utterance or question about settings: clear stale command
    // context so later turns cannot accidentally repeat an older adjustment.
    _commandContext = null;

    final wantAi = _settings.settings.onlineAi;
    final history = _history(before);

    // Gemini reads the sentence with the chat so far (CH-06). The request
    // itself decides online or offline: a DNS pre-check can fail on a phone
    // that has working internet.
    ParsedIntent? intent;
    // Switched off by the senior: reported like "no internet" (as before).
    AiFailure? failure = wantAi ? null : AiFailure.offline;
    if (wantAi) {
      try {
        // The AI adapter hides the senior's names (privacy rule 2).
        intent = await ai.extractIntent(
          IntentRequest(
            transcript: text,
            now: now,
            history: [
              for (final t in history)
                '${t.fromUser ? 'Senior' : 'Alalay'}: ${t.text}',
            ],
          ),
        );
      } catch (_) {
        intent = null;
      }
      failure = intent == null ? ai.lastFailure ?? AiFailure.failed : null;
      _online = failure == null || failure.serverReached;
      safeNotify();
    }

    // Offline, or Gemini failed: the rules answer (CH-12, CC-07).
    _turnFallback = wantAi && intent == null;
    intent ??= _parser.parse(text, now: now);
    AppLogger.info(
      'Lai turn: onlineAi=$wantAi intent=${intent.intent.wireValue} '
      'path=${intent.path.dbValue} failure=${failure?.name ?? 'none'}',
    );

    _pending = null;
    safeNotify();
    switch (intent.intent) {
      case IntentType.saveItemLocation:
      case IntentType.saveHomeCheck:
      case IntentType.saveConversationNote:
      case IntentType.savePersonalInfo:
        return _proposeSave(intent, now);
      case IntentType.logMedicine:
        return _proposeSave(intent, now, closeMedicineReminder: true);
      case IntentType.recall:
        // With a photo open, "Ano ang ... dito?" may be about it: what was
        // saved answers first (CH-04), then the photo, then "not found".
        final doc = _doc;
        if (doc == null) {
          await _recall(intent, now);
          return;
        }
        if (await _recall(intent, now, orSay: false)) return;
        if (await _askDocument(doc, text, orSay: false)) return;
        return _lai(ReplyTemplates.notFound);
      case IntentType.setReminder:
        return _proposeReminder(intent, now);
      case IntentType.edit:
        return _proposeEdit(intent);
      case IntentType.delete:
        return _proposeDelete(intent);
      case IntentType.everydayQuestion:
        // With a photo in the chat, a question is about the photo.
        final doc = _doc;
        if (doc != null) {
          await _askDocument(doc, text);
          return;
        }
        return _everyday(text, history, failure: failure);
      case IntentType.openScreen:
        final screen = intent.screen;
        if (screen == null) {
          return _lai(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
        }
        _requestScreen(screen);
        return _lai(ReplyTemplates.openingScreen);
      // Gemini catches what the keyword rules miss ("Saket ulo"): handle it
      // exactly like the rules would (CH-11, CC-05).
      case IntentType.medicalAdvice:
        return _lai(ReplyTemplates.medicalRefusal, kind: LaiMessageKind.guard);
      case IntentType.urgent:
        return _urgentAlert();
      case IntentType.unknown:
        final doc = _doc;
        if (doc != null) {
          await _askDocument(doc, text);
          return;
        }
        // The rules could not tell: an everyday question for the phone's own
        // model, if the senior downloaded it (CH-10).
        final onPhone = await _onPhoneAnswer(text, history);
        if (onPhone != null) return _lai(onPhone, fallback: true);
        if (!_turnFallback) {
          return _lai(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
        }
        // The rules could not tell; Gemini may, once it can be reached.
        return _lai(
          _failureReply(failure),
          pattern: FeedbackPattern.error,
          failed: true,
        );
    }
  }

  /// CH-11: the urgent reply and the call-family / 911 sheet.
  Future<void> _urgentAlert() async {
    _pending = null;
    _pendingReminder = null;
    _familyPhone ??= (await _family.load()).familyPhone;
    _urgent = true;
    safeNotify();
    return _lai(ReplyTemplates.urgent, pattern: FeedbackPattern.urgent);
  }

  /// The spoken reason a Gemini turn could not be answered.
  static String _failureReply(AiFailure? failure) => switch (failure) {
    AiFailure.offline => ReplyTemplates.offlineNeedInternet,
    AiFailure.timeout => ReplyTemplates.aiSlow,
    AiFailure.notConfigured => ReplyTemplates.aiNotConfigured,
    AiFailure.rejected => ReplyTemplates.aiKeyProblem,
    AiFailure.limited => ReplyTemplates.aiBusy,
    AiFailure.failed || null => ReplyTemplates.aiFailed,
  };

  /// CH-10: Gemini answers with the chat as context; if that fails the
  /// reply offers "Subukan ulit". [failure] is why the intent call already
  /// failed: only a null or an unusable answer is worth a second request.
  Future<void> _everyday(
    String text,
    List<GeminiTurn> history, {
    required AiFailure? failure,
  }) async {
    String? reply;
    if (failure == null || failure == AiFailure.failed) {
      try {
        reply = await ai.phraseEverydayReply(text, history: history);
      } catch (_) {
        reply = null;
      }
      if (reply == null) failure = ai.lastFailure ?? AiFailure.failed;
    }
    if (reply != null && reply.trim().isNotEmpty) {
      _online = true;
      return _lai(reply);
    }
    _online = failure?.serverReached ?? false;
    final onPhone = await _onPhoneAnswer(text, history);
    if (onPhone != null) return _lai(onPhone, fallback: true);
    return _lai(
      _failureReply(failure),
      pattern: FeedbackPattern.error,
      failed: true,
    );
  }

  /// An everyday answer from the model on this phone; callers tag it
  /// "Offline na sagot". Null when it is not installed, too slow or its
  /// answer is unusable; the caller then keeps its usual reply. Nothing
  /// leaves the phone, so names are not masked.
  Future<String?> _onPhoneAnswer(String text, List<GeminiTurn> history) async {
    try {
      final reply = await local.reply(text, history: history);
      if (reply == null || reply.trim().isEmpty) return null;
      return reply;
    } catch (_) {
      return null;
    }
  }

  /// The turns before message [before], oldest first, for Gemini. Failed
  /// replies and questions waiting for Oo add nothing and are left out.
  List<GeminiTurn> _history(int before) {
    final turns = <GeminiTurn>[];
    for (var i = before - 1; i >= 0; i--) {
      final m = _messages[i];
      if (m.failed || m.kind == LaiMessageKind.ask || _unsaved.contains(m)) {
        continue;
      }
      turns.insert(0, GeminiTurn(fromUser: m.isUser, text: m.text));
      if (turns.length >= AppConfig.chatContextTurns * 2) break;
    }
    return turns;
  }

  Future<void> _answerLocal(LocalQuestion q) async {
    final now = _clock.now();
    final text = switch (q) {
      LocalQuestion.time => ReplyTemplates.localTime(now),
      LocalQuestion.date => ReplyTemplates.localDate(now),
      LocalQuestion.remindersToday => ReplyTemplates.remindersToday(
        await _reminders.pendingBetween(
          now,
          DateTime(now.year, now.month, now.day + 1),
        ),
      ),
      LocalQuestion.nextReminder => ReplyTemplates.nextReminder(
        await _reminders.nextPending(now),
      ),
      LocalQuestion.help => ReplyTemplates.localHelp,
      LocalQuestion.greeting => ReplyTemplates.localGreeting,
      LocalQuestion.thanks => ReplyTemplates.localThanks,
    };
    return _lai(text);
  }

  // ---- Chat history ----

  /// Adds a chat entry at once and saves it; a database failure is logged
  /// and the chat carries on in memory.
  Future<LaiMessage> _add(LaiMessage m, {bool save = true}) async {
    // A quiet spell starts a new chat, unless a question still waits.
    final last = _lastAt;
    if (last != null &&
        _pending == null &&
        _pendingReminder == null &&
        m.at.difference(last) >= AppConfig.sessionIdle) {
      _resetChat();
    }
    _lastAt = m.at;
    _messages.add(m);
    if (!m.isUser && !m.notice) _thinking = false;
    if (_messages.length > AppConfig.chatHistoryLimit) _messages.removeAt(0);
    safeNotify();
    if (!save) {
      _unsaved.add(m);
      return m;
    }
    try {
      final sessionId = await _sessionFor(m.at);
      final saved = await _chat.insert(m.copyWith(sessionId: sessionId));
      final i = _messages.indexOf(m);
      if (i >= 0) _messages[i] = saved;
      return saved;
    } catch (e, stack) {
      AppLogger.error('Lai message not saved', e, stack);
      return m;
    }
  }

  Future<void> _replace(LaiMessage old, LaiMessage next) async {
    final i = _messages.indexOf(old);
    if (i >= 0) _messages[i] = next;
    safeNotify();
    if (next.id == null) return;
    try {
      await _chat.update(next);
    } catch (e, stack) {
      AppLogger.error('Lai message not updated', e, stack);
    }
  }

  /// "Burahin lahat" emptied the database: drop what is still in memory, so
  /// the next person never sees the old chat.
  void forget() {
    _resetChat();
    _lastMemory = null;
    safeNotify();
  }

  // ---- Confirm-first changes (CC-03) ----

  Future<void> _ask(
    String question,
    Future<String> Function() apply, {
    bool isSave = false,
  }) async {
    _pending = _Pending(question, apply, isSave: isSave);
    safeNotify();
    await _lai(
      question,
      pattern: FeedbackPattern.confirm,
      kind: LaiMessageKind.ask,
    );
  }

  /// Adds a chat entry and speaks it, with a caption and vibration.
  Future<void> _lai(
    String text, {
    FeedbackPattern pattern = FeedbackPattern.reply,
    LaiMessageKind kind = LaiMessageKind.reply,
    MemoryCategory? savedCategory,
    bool failed = false,
    bool? fallback,
    bool save = true,
  }) async {
    await _add(
      LaiMessage.safe(
        kind: kind,
        text: text,
        at: _clock.now(),
        savedCategory: savedCategory,
        fallback: fallback ?? _turnFallback,
        failed: failed,
      ),
      save: save,
    );
    await say(text, pattern: pattern);
  }

  /// "Oo": runs the pending change.
  Future<void> confirm() async {
    final p = _pending;
    if (p == null) return;
    _pending = null;
    _pendingReminder = null;
    safeNotify();
    try {
      final reply = await p.apply();
      await _lai(
        reply,
        pattern: FeedbackPattern.success,
        kind: p.isSave ? LaiMessageKind.saved : LaiMessageKind.reply,
        savedCategory: p.isSave ? _lastMemory?.category : null,
      );
    } catch (_) {
      await _lai(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
    }
  }

  /// "Hindi": nothing is written.
  Future<void> cancel() async {
    if (_pending == null) return;
    _pending = null;
    _pendingReminder = null;
    safeNotify();
    await _lai(ReplyTemplates.cancelled);
  }

  Future<void> _proposeSave(
    ParsedIntent intent,
    DateTime now, {
    bool closeMedicineReminder = false,
  }) async {
    final memory = intent.toMemory(now); // validates, rejects doses
    await _ask(ReplyTemplates.confirmSave(memory), () async {
      _lastMemory = await _memories.save(memory);
      if (closeMedicineReminder) {
        // CH-09: "Nakainom na ako" also closes the pending medicine reminder.
        await _paalala.confirmNearestMedicine();
      }
      return ReplyTemplates.savedMemory(memory);
    }, isSave: true);
  }

  static bool _isMissingReminderTitle(String? title) {
    if (title == null) return true;
    final normalized = SafetyRules.normalize(title);
    return normalized.isEmpty ||
        normalized == 'paalala' ||
        normalized == 'reminder';
  }

  static DateTime _mergeDateTime(
    DateTime? existing,
    WhenResult when,
    DateTime now,
  ) {
    if (existing == null || (when.hasDate && when.hasTime)) {
      return when.dateTime;
    }
    if (when.hasTime && !when.hasDate) {
      final combined = DateTime(
        existing.year,
        existing.month,
        existing.day,
        when.dateTime.hour,
        when.dateTime.minute,
      );
      if (combined.isAfter(now)) return combined;
      return when.dateTime;
    }
    // Date only: keep the previously chosen time of day.
    return DateTime(
      when.dateTime.year,
      when.dateTime.month,
      when.dateTime.day,
      existing.hour,
      existing.minute,
    );
  }

  /// Resolves a follow-up turn while [_pendingReminder] is active.
  /// Returns true if handled (including re-asking on an incomplete answer),
  /// or false if the user clearly switched to an unrelated request.
  Future<bool> _handlePendingReminder(
    String text,
    String said,
    DateTime now,
  ) async {
    final pr = _pendingReminder;
    if (pr == null) return false;

    // Clear topic switch (clock, greetings, open screen, recall, delete).
    if (LocalQuestions.match(text) != null) return false;
    final parsed = _parser.parse(text, now: now);
    if (parsed.intent == IntentType.openScreen ||
        parsed.intent == IntentType.recall ||
        parsed.intent == IntentType.delete) {
      return false;
    }

    final when = const DateParser().parseWhen(text, now: now);
    final hasWhen = when?.hasTime == true || when?.hasDate == true;
    final task = OfflineIntentParser.extractReminderTask(text);
    final hasTask = !_isMissingReminderTitle(task);
    final isCorrection = _correctionPrefix.hasMatch(said);

    // 1. Missing task (schedule already known, or neither yet).
    if (_isMissingReminderTitle(pr.title)) {
      if (hasTask) {
        final dueAt = hasWhen
            ? _mergeDateTime(pr.dueAt, when!, now)
            : pr.dueAt;
        _pending = null;
        await _proposeReminder(
          ParsedIntent(
            intent: IntentType.setReminder,
            path: IntentPath.rules,
            content: task,
            dateTime: dueAt,
            repeatRule: pr.repeatRule,
            originalText: text,
          ),
          now,
        );
        return true;
      }
      if (hasWhen) {
        final nextDue = _mergeDateTime(pr.dueAt, when!, now);
        _pending = null;
        await _proposeReminder(
          ParsedIntent(
            intent: IntentType.setReminder,
            path: IntentPath.rules,
            content: null,
            dateTime: nextDue,
            repeatRule: pr.repeatRule,
            originalText: text,
          ),
          now,
        );
        return true;
      }
      // Incomplete / unclear answer: keep context and ask again.
      await _lai(
        pr.dueAt != null
            ? ReplyTemplates.askReminderWhatFor(pr.dueAt!)
            : ReplyTemplates.askReminderWhat,
      );
      return true;
    }

    // 2. Missing schedule (task already known).
    if (pr.dueAt == null) {
      if (hasWhen) {
        final nextTitle = (isCorrection && hasTask) ? task : pr.title!;
        _pending = null;
        await _proposeReminder(
          ParsedIntent(
            intent: IntentType.setReminder,
            path: IntentPath.rules,
            content: nextTitle,
            dateTime: when!.dateTime,
            repeatRule: pr.repeatRule,
            originalText: text,
          ),
          now,
        );
        return true;
      }
      if (isCorrection && hasTask) {
        _pendingReminder = _PendingReminder(
          title: task,
          repeatRule: pr.repeatRule,
        );
        await _lai(ReplyTemplates.askReminderWhenFor(task));
        return true;
      }
      // Incomplete / unclear schedule answer: retain task and re-ask when.
      await _lai(ReplyTemplates.askReminderWhenFor(pr.title!));
      return true;
    }

    // 3. Complete pending reminder waiting for confirmation: handle
    //    schedule or task corrections; otherwise treat as a new request.
    if (hasWhen) {
      final nextDue = _mergeDateTime(pr.dueAt, when!, now);
      final nextTitle = (isCorrection && hasTask) ? task : pr.title!;
      _pending = null;
      await _proposeReminder(
        ParsedIntent(
          intent: IntentType.setReminder,
          path: IntentPath.rules,
          content: nextTitle,
          dateTime: nextDue,
          repeatRule: pr.repeatRule,
          originalText: text,
        ),
        now,
      );
      return true;
    }
    if (isCorrection && hasTask) {
      _pending = null;
      await _proposeReminder(
        ParsedIntent(
          intent: IntentType.setReminder,
          path: IntentPath.rules,
          content: task,
          dateTime: pr.dueAt,
          repeatRule: pr.repeatRule,
          originalText: text,
        ),
        now,
      );
      return true;
    }
    return false;
  }

  Future<void> _proposeReminder(ParsedIntent intent, DateTime now) async {
    final at = intent.dateTime?.toLocal();
    final rawTitle = (intent.content ?? intent.item)?.trim();
    final title = _isMissingReminderTitle(rawTitle) ? null : rawTitle;
    if (title == null) {
      if (at != null && at.isBefore(now)) {
        _pendingReminder = _PendingReminder(repeatRule: intent.repeatRule);
        return _lai(
          ReplyTemplates.reminderPast,
          pattern: FeedbackPattern.error,
        );
      }
      _pendingReminder = _PendingReminder(
        dueAt: at,
        repeatRule: intent.repeatRule,
      );
      return _lai(
        at != null
            ? ReplyTemplates.askReminderWhatFor(at)
            : ReplyTemplates.askReminderWhat,
      );
    }
    if (at == null) {
      _pendingReminder = _PendingReminder(
        title: title,
        repeatRule: intent.repeatRule,
      );
      return _lai(ReplyTemplates.askReminderWhenFor(title));
    }
    if (at.isBefore(now)) {
      _pendingReminder = _PendingReminder(
        title: title,
        repeatRule: intent.repeatRule,
      );
      return _lai(ReplyTemplates.reminderPast, pattern: FeedbackPattern.error);
    }
    _pendingReminder = _PendingReminder(
      title: title,
      dueAt: at,
      repeatRule: intent.repeatRule,
    );
    final reminder = Reminder(
      type: OfflineIntentParser.reminderTypeFor(title),
      title: title,
      dueAt: at,
      repeatRule: intent.repeatRule,
    )..validate();
    await _ask(ReplyTemplates.confirmReminder(title, at), () async {
      await _reminders.insert(reminder);
      await _paalala.sync();
      return ReplyTemplates.reminderSet(at);
    });
  }

  Future<void> _proposeEdit(ParsedIntent intent) async {
    final target = _lastMemory;
    if (target == null) return _lai(ReplyTemplates.notFound);
    final replacement = Memory(
      id: target.id,
      category: target.category,
      item: target.item,
      place: intent.place ?? target.place,
      content: intent.place == null
          ? (intent.content ?? target.content)
          : target.content,
      eventDate: target.eventDate,
      createdAt: target.createdAt,
      source: target.source,
      active: target.active,
    )..validate();
    await _ask(ReplyTemplates.confirmEdit(replacement), () async {
      _lastMemory = await _memories.update(replacement);
      return ReplyTemplates.edited;
    });
  }

  Future<void> _proposeDelete(ParsedIntent intent) async {
    final name = intent.item;
    final target = name == null
        ? _lastMemory
        : await _memories.findLatestByItem(name) ??
              await _memories.findLatestByText(name);
    if (target == null) return _lai(ReplyTemplates.notFound);
    await _askDelete(target);
  }

  /// "Mali": takes back the memory saved last, after the usual repeat-back.
  Future<void> undoLastSave() async {
    final target = _lastMemory;
    if (target == null) return _lai(ReplyTemplates.notFound);
    await _askDelete(target);
  }

  Future<void> _askDelete(Memory target) async {
    await _ask(ReplyTemplates.confirmDelete(target), () async {
      await _memories.delete(target.id!);
      if (_lastMemory?.id == target.id) _lastMemory = null;
      return ReplyTemplates.deleted;
    });
  }

  // ---- Recall (CH-04, CH-05, CC-04) ----

  /// Says the latest matching memory. False when nothing matches and
  /// [orSay] is false (nothing is said then).
  Future<bool> _recall(
    ParsedIntent intent,
    DateTime now, {
    bool orSay = true,
  }) async {
    Memory? found;
    if (intent.category == MemoryCategory.medicineLog) {
      found = await _memories.latestMedicineLog(
        medicineName: intent.medicineName,
        since: DateTime(now.year, now.month, now.day),
      );
    } else if (intent.item != null) {
      final cats = intent.category == null ? null : [intent.category!];
      found =
          await _memories.findLatestByItem(intent.item!, categories: cats) ??
          await _memories.findLatestByText(intent.item!, categories: cats);
    }
    if (found == null) {
      if (!orSay) return false;
      // Never guess: no match means this fixed sentence.
      await _lai(ReplyTemplates.notFound);
      return true;
    }
    _lastMemory = found;
    await _lai(ReplyTemplates.recall(found, now));
    return true;
  }

  // ---- Urgent call buttons (the app never dials by itself) ----

  Future<void> callFamily() async {
    final phone = _familyPhone;
    if (phone == null || phone.isEmpty) return;
    await _calls.openDialer(phone);
  }

  Future<void> call911() => _calls.openDialer(CallService.emergencyNumber);

  void _requestScreen(AppScreen screen) {
    _screenRequest = screen;
    safeNotify();
  }

  void _requestBack() {
    _backRequest = true;
    safeNotify();
  }

  void clearScreenRequest() => _screenRequest = null;

  void clearBackRequest() => _backRequest = false;

  void dismissUrgent() {
    _urgent = false;
    safeNotify();
  }
}
