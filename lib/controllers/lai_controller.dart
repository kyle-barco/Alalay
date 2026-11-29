import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../config/prompts.dart';
import '../models/memory.dart';
import '../models/parsed_intent.dart';
import '../models/reminder.dart';
import '../models/validation_exception.dart';
import '../repositories/family_repository.dart';
import '../repositories/memory_repository.dart';
import '../repositories/reminder_repository.dart';
import '../services/ai/ai_service.dart';
import '../services/ai/null_ai_service.dart';
import '../services/call_service.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/nlp/offline_intent_parser.dart';
import '../services/nlp/safety_rules.dart';
import '../services/permission_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/reply_templates.dart';
import 'paalala_controller.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// What a chat entry is, so the screen can draw the right extras under it.
enum LaiMessageKind {
  /// What the senior said.
  user,

  /// A normal Lai reply.
  reply,

  /// A refusal to give medical advice (LaiGuard).
  guard,

  /// A confirmed save, with the saved memory (LaiSaved).
  saved,

  /// A repeat-back question waiting for Oo or Hindi (LaiAsk).
  ask,
}

/// One entry of the chat on the Lai tab. Kept in memory only, so closing
/// the app clears it; nothing the senior said is stored here.
class LaiMessage {
  const LaiMessage({
    required this.kind,
    required this.text,
    required this.at,
    this.saved,
  });

  final LaiMessageKind kind;
  final String text;
  final DateTime at;
  final Memory? saved;

  bool get isUser => kind == LaiMessageKind.user;
}

/// One change waiting for the senior's "Oo" (CC-03). Nothing is written
/// until [apply] runs.
class _Pending {
  const _Pending(this.question, this.apply, {this.isSave = false});
  final String question;
  final Future<String> Function() apply;
  final bool isSave;
}

/// Lai: push-to-talk, then the offline rules (CH-12). Safety rules run
/// first (CH-11, CC-05). Every save, edit, delete and reminder is repeated
/// back and happens only after "Oo" (CC-03). The online Gemini path is added
/// later; this controller already works in airplane mode.
class LaiController extends ChangeNotifier with SpokenReplyMixin {
  LaiController({
    required this._memories,
    required this._reminders,
    required this._family,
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
  });

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;
  final AiService ai;
  final MemoryRepository _memories;
  final ReminderRepository _reminders;
  final FamilyRepository _family;
  final SettingsController _settings;
  final PaalalaController _paalala;
  final PermissionService _permissions;
  final SpeechService _speech;
  final CallService _calls;
  final SafetyRules _safety;
  final OfflineIntentParser _parser;
  final Clock _clock;

  static final RegExp _yes = RegExp(r'^(oo|opo|sige|yes|tama)(\s+po)?$');
  static final RegExp _no = RegExp(r'^(hindi|hindi po|ayoko|no|wag|huwag)$');

  bool _listening = false;
  bool _urgent = false;
  String _heard = '';
  String? _familyPhone;
  _Pending? _pending;
  AppScreen? _screenRequest;
  bool _cancelListen = false;
  final List<LaiMessage> _messages = [];

  static const int _maxMessages = 50;

  /// The memory "Mali" and "Burahin" refer to: the last one saved or recalled.
  Memory? _lastMemory;

  bool get listening => _listening;

  /// The chat so far, oldest first.
  List<LaiMessage> get messages => List.unmodifiable(_messages);

  /// The memory saved last, for the "Mali" button.
  Memory? get lastMemory => _lastMemory;
  bool get urgent => _urgent;
  String get heard => _heard;
  String? get pendingQuestion => _pending?.question;

  /// A screen Lai was asked to open; the view navigates, then calls [clearScreenRequest].
  AppScreen? get screenRequest => _screenRequest;
  bool get hasFamilyPhone => (_familyPhone ?? '').isNotEmpty;

  /// CH-01: one tap, listen until a short silence, then act on the text.
  Future<void> listen() async {
    if (_listening) return;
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

  /// Acts on one utterance. Never throws: a failure becomes a spoken reply.
  Future<void> handle(String text) async {
    _heard = text;
    _add(LaiMessage(kind: LaiMessageKind.user, text: text, at: _clock.now()));
    safeNotify();
    try {
      await _handle(text);
    } on ValidationException {
      await _lai(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
    } catch (_) {
      await _lai(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
    }
  }

  Future<void> _handle(String text) async {
    final said = SafetyRules.normalize(text);
    if (_pending != null) {
      if (_yes.hasMatch(said)) return confirm();
      if (_no.hasMatch(said)) return cancel();
    }

    // CH-11 and CC-05 first: no save, no AI.
    switch (_safety.check(text)) {
      case SafetyVerdict.urgent:
        _pending = null;
        _familyPhone ??= (await _family.load()).familyPhone;
        _urgent = true;
        safeNotify();
        return _lai(ReplyTemplates.urgent, pattern: FeedbackPattern.urgent);
      case SafetyVerdict.medical:
        _pending = null;
        return _lai(ReplyTemplates.medicalRefusal, kind: LaiMessageKind.guard);
      case SafetyVerdict.none:
        break;
    }

    final now = _clock.now();

    // Prepare context turns for AI multi-turn follow-ups (CH-06)
    final historyTurns = <String>[];
    for (final m
        in _messages.reversed
            .take(AppConfig.chatContextTurns * 2)
            .toList()
            .reversed) {
      if (m.isUser) {
        historyTurns.add('Senior: ${m.text}');
      } else {
        historyTurns.add('Alalay: ${m.text}');
      }
    }

    // Try AI intent extraction first if online AI is enabled
    ParsedIntent? intent;
    if (_settings.settings.onlineAi) {
      try {
        intent = await ai.extractIntent(
          IntentRequest(transcript: text, now: now, history: historyTurns),
        );
      } catch (_) {
        intent = null;
      }
    }

    // Fall back to offline parser if AI returns null or times out (CH-12, CC-07)
    intent ??= _parser.parse(text, now: now);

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
        return _recall(intent, now);
      case IntentType.setReminder:
        return _proposeReminder(intent, now);
      case IntentType.edit:
        return _proposeEdit(intent);
      case IntentType.delete:
        return _proposeDelete(intent);
      case IntentType.everydayQuestion:
        if (_settings.settings.onlineAi) {
          try {
            final reply = await ai.phraseEverydayReply(text);
            if (reply != null && reply.trim().isNotEmpty) {
              await _lai(reply);
              return;
            }
          } catch (_) {}
        }
        return _lai(ReplyTemplates.needInternet);
      case IntentType.openScreen:
        final screen = intent.screen;
        if (screen == null || screen == AppScreen.lai) {
          return _lai(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
        }
        _screenRequest = screen;
        safeNotify();
        return _lai(ReplyTemplates.openingScreen);
      case IntentType.medicalAdvice:
      case IntentType.urgent:
      case IntentType.unknown:
        return _lai(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
    }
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
    Memory? saved,
  }) {
    _add(LaiMessage(kind: kind, text: text, at: _clock.now(), saved: saved));
    return say(text, pattern: pattern);
  }

  void _add(LaiMessage m) {
    _messages.add(m);
    if (_messages.length > _maxMessages) _messages.removeAt(0);
    safeNotify();
  }

  /// "Oo": runs the pending change.
  Future<void> confirm() async {
    final p = _pending;
    if (p == null) return;
    _pending = null;
    safeNotify();
    try {
      final reply = await p.apply();
      await _lai(
        reply,
        pattern: FeedbackPattern.success,
        kind: p.isSave ? LaiMessageKind.saved : LaiMessageKind.reply,
        saved: p.isSave ? _lastMemory : null,
      );
    } catch (_) {
      await _lai(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
    }
  }

  /// "Hindi": nothing is written.
  Future<void> cancel() async {
    if (_pending == null) return;
    _pending = null;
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

  Future<void> _proposeReminder(ParsedIntent intent, DateTime now) async {
    final at = intent.dateTime;
    final title = intent.content;
    if (at == null || title == null || title.trim().isEmpty) {
      return _lai(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
    }
    if (at.isBefore(now)) {
      return _lai(ReplyTemplates.reminderPast, pattern: FeedbackPattern.error);
    }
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

  Future<void> _recall(ParsedIntent intent, DateTime now) async {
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
      // Never guess: no match means this fixed sentence.
      return _lai(ReplyTemplates.notFound);
    }
    _lastMemory = found;
    await _lai(ReplyTemplates.recall(found, now));
  }

  // ---- Urgent call buttons (the app never dials by itself) ----

  Future<void> callFamily() async {
    final phone = _familyPhone;
    if (phone == null || phone.isEmpty) return;
    await _calls.openDialer(phone);
  }

  Future<void> call911() => _calls.openDialer(CallService.emergencyNumber);

  void clearScreenRequest() => _screenRequest = null;

  void dismissUrgent() {
    _urgent = false;
    safeNotify();
  }
}
