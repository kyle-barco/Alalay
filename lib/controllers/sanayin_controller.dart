import 'package:flutter/foundation.dart';

import '../models/memory.dart';
import '../models/practice_item.dart';
import '../models/practice_log.dart';
import '../repositories/memory_repository.dart';
import '../repositories/practice_repository.dart';
import '../repositories/reminder_repository.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/nlp/practice_question_builder.dart';
import '../services/nlp/text_matcher.dart';
import '../services/notification_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/logger.dart';
import '../utils/reply_templates.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// Where the practice session is.
enum SanayinPhase { idle, invited, asking, listening, feedback, done }

/// Sanayin: the daily invitation and a short recall session (SA-01 to
/// SA-09). Questions come from templates filled with saved memories; the
/// database is the source of truth, so a killed app loses no answer.
class SanayinController extends ChangeNotifier with SpokenReplyMixin {
  SanayinController({
    required this._practice,
    required this._memories,
    required this._notifications,
    required this._settings,
    required this._speech,
    required this._clock,
    required this.tts,
    required this.feedback,
    this._matcher = const TextMatcher(),
    PracticeQuestionBuilder builder = const PracticeQuestionBuilder(),
    ReminderRepository? reminders,
  }) : _builder = builder,
       _reminders = reminders {
    _settings.addListener(_onSettings);
  }

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;
  final PracticeRepository _practice;
  final MemoryRepository _memories;
  final NotificationService _notifications;
  final SettingsController _settings;
  final SpeechService _speech;
  final Clock _clock;
  final TextMatcher _matcher;
  final PracticeQuestionBuilder _builder;
  final ReminderRepository? _reminders;

  /// Returns a recall question from past [Reminder] history, if available.
  Future<PracticeQuestion?> nextReminderQuestion() async {
    final repo = _reminders;
    if (repo == null) return null;
    final history = await repo.history(limit: 10);
    final now = _clock.now();
    for (final r in history) {
      final q = _builder.buildFromReminder(r, now);
      if (q != null) return q;
    }
    return null;
  }

  /// "Mamaya na lang" asks again after this long (ASSUMPTION in the PRD).
  static const Duration postponeFor = Duration(hours: 2);

  final List<PracticeItem> _queue = [];
  final List<PracticeItem> _retest = [];
  PracticeItem? _current;
  String _savedAnswer = '';
  MemoryCategory _savedCategory = MemoryCategory.itemLocation;
  bool _isRetest = false;
  SanayinPhase _phase = SanayinPhase.idle;
  int _total = 0;
  int _asked = 0;
  bool? _lastCorrect;
  String? _scheduledFor;
  int _hintCount = 0;
  String? _hintText;

  static const int maxHints = 2;

  SanayinPhase get phase => _phase;

  /// The practice screen shows each question beside Lai's avatar.
  @override
  bool get captionInline => true;
  PracticeItem? get current => _current;
  String? get hintText => _hintText;
  bool get hasHint => _hintText != null;

  /// "Tanong 2 sa 3": the question being asked, and how many there are.
  /// A missed one asked again at the end keeps the last number.
  int get questionNumber => _asked.clamp(0, _total);
  int get questionTotal => _total;

  /// Whether the answer just given was right; null before the first answer.
  bool? get lastCorrect => _lastCorrect;

  /// What the questions still to come are about, for the invitation card.
  List<PracticeSource> get queuedSources => [for (final i in _queue) i.source];

  /// Rough session length ("mga 2 minuto").
  int get estimatedMinutes => (_total * 2 / 3).ceil();

  /// When the next invitation comes: tomorrow at the practice time.
  DateTime get nextPracticeAt {
    final n = _clock.now();
    final s = _settings.settings;
    return DateTime(
      n.year,
      n.month,
      n.day + 1,
      s.practiceHour,
      s.practiceMinute,
    );
  }

  // ---- The daily invitation ----

  /// Schedules the daily invitation at the practice time (SA-01). Safe to
  /// call any time; the same alarm id replaces the old one.
  Future<void> sync() async {
    try {
      final s = _settings.settings;
      final now = _clock.now();
      var at = DateTime(
        now.year,
        now.month,
        now.day,
        s.practiceHour,
        s.practiceMinute,
      );
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      await _notifications.schedulePractice(
        id: NotificationService.practiceDailyId,
        at: at,
        title: ReplyTemplates.practiceAlertTitle,
        body: ReplyTemplates.practiceInvite,
        exact: await _notifications.canScheduleExact(),
        daily: true,
      );
      _scheduledFor = s.practiceTime;
    } catch (e, stack) {
      AppLogger.error('Sanayin alarm failed', e, stack);
    }
  }

  /// Reschedules when the practice time is changed in Settings.
  void _onSettings() {
    if (_settings.settings.practiceTime != _scheduledFor) sync();
  }

  // ---- The session ----

  /// Opens a session: adds questions for new memories, takes up to three
  /// due items (lowest box first) and invites the senior (SA-01, SA-02).
  Future<void> start() async {
    try {
      final now = _clock.now();
      await _practice.sync(await _memories.listActive(), now);
      _queue
        ..clear()
        ..addAll(await _practice.dueItems(now));
      _retest.clear();
      _total = _queue.length;
      _asked = 0;
      _lastCorrect = null;
      _current = null;
      if (_queue.isEmpty) {
        _phase = SanayinPhase.done;
        safeNotify();
        await say(ReplyTemplates.practiceNothingDue);
        return;
      }
      _phase = SanayinPhase.invited;
      safeNotify();
      await say(
        ReplyTemplates.practiceInvite,
        pattern: FeedbackPattern.confirm,
      );
    } catch (e, stack) {
      await _fail(e, stack);
    }
  }

  /// "Oo" to the invitation.
  Future<void> accept() async {
    if (_phase != SanayinPhase.invited) return;
    await _next();
  }

  /// "Mamaya na lang": the items stay due and the invitation comes again
  /// later today (SA-01). The box does not change.
  /// shortcut: no cap on how often this can be repeated; add one if the
  /// pilot shows seniors postponing all day.
  Future<void> later() async {
    if (_phase != SanayinPhase.invited) return;
    try {
      final until = _clock.now().add(postponeFor);
      for (final item in _queue) {
        await _practice.update(item.postpone(until));
      }
      _queue.clear();
      await _notifications.schedulePractice(
        id: NotificationService.practiceLaterId,
        at: until,
        title: ReplyTemplates.practiceAlertTitle,
        body: ReplyTemplates.practiceInvite,
        exact: await _notifications.canScheduleExact(),
        daily: false,
      );
      _phase = SanayinPhase.done;
      safeNotify();
      await say(ReplyTemplates.practiceLater);
    } catch (e, stack) {
      await _fail(e, stack);
    }
  }

  /// A spoken or typed answer (SA-06). Blank answers are ignored.
  /// On a miss, offers a category hint up to [maxHints] times before
  /// revealing the answer.
  Future<void> answer(String text) async {
    final item = _current;
    if (_phase != SanayinPhase.asking || item == null) return;
    if (text.trim().isEmpty) return;
    final ok = _matcher.answerMatches(text, item.answerKeywords);
    if (ok) {
      await _record(PracticeResult.correct);
      return;
    }
    if (_hintCount < maxHints) {
      await _offerHint();
      return;
    }
    await _record(PracticeResult.wrong);
  }

  /// "Hindi ko po maalala": offers a category hint up to [maxHints] times
  /// before recording a miss and revealing the answer.
  Future<void> dontRemember() async {
    final item = _current;
    if (_phase != SanayinPhase.asking || item == null) return;
    if (_hintCount < maxHints) {
      await _offerHint();
      return;
    }
    await _record(PracticeResult.forgot);
  }

  /// Reveals the answer immediately when the senior taps "Ipakita ang sagot".
  Future<void> revealAnswer() async {
    if (_phase != SanayinPhase.asking || _current == null) return;
    await _record(PracticeResult.wrong);
  }

  Future<void> _offerHint() async {
    _hintCount++;
    _hintText = _categoryLabel(_savedCategory);
    safeNotify();
    await say(
      ReplyTemplates.practiceHintCategory(_hintText!),
      pattern: FeedbackPattern.reply,
    );
  }

  String _categoryLabel(MemoryCategory category) => switch (category) {
    MemoryCategory.personalInfo => 'impormasyon tungkol sa inyo',
    MemoryCategory.conversationNote => 'usapan',
    MemoryCategory.itemLocation => 'lugar ng gamit',
    MemoryCategory.homeCheck => 'tsek sa bahay',
    MemoryCategory.medicineLog => 'gamot',
    MemoryCategory.document => 'dokumento',
  };

  /// Answers by voice. Nothing heard is asked again, never scored.
  Future<void> listen() async {
    if (_phase != SanayinPhase.asking) return;
    _phase = SanayinPhase.listening;
    safeNotify();
    final text = await _speech.init()
        ? (await _speech.listenOnce(
            localeId: _settings.settings.language.speechLocale,
          )).text
        : '';
    _phase = SanayinPhase.asking;
    if (text.trim().isEmpty) {
      safeNotify();
      await say(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
      return;
    }
    await answer(text);
  }

  /// Asks the next item: due items first, then each missed one once more
  /// (SA-08). Skips items whose memory was deleted or retired meanwhile.
  Future<void> _next() async {
    while (true) {
      final PracticeItem? picked;
      if (_queue.isNotEmpty) {
        picked = _queue.removeAt(0);
        _isRetest = false;
      } else if (_retest.isNotEmpty) {
        picked = _retest.removeAt(0);
        _isRetest = true;
      } else {
        picked = null;
      }
      if (picked == null) {
        _current = null;
        _phase = SanayinPhase.done;
        safeNotify();
        await say(
          ReplyTemplates.practiceDone,
          pattern: FeedbackPattern.success,
        );
        return;
      }
      final fresh = await _practice.getById(picked.id!);
      final memory = await _memories.getById(picked.sourceId);
      if (fresh == null || fresh.retired || memory == null || !memory.active) {
        continue;
      }
      _current = _isRetest ? picked : fresh;
      if (!_isRetest) _asked++;
      _hintCount = 0;
      _hintText = null;
      _savedAnswer = _builder.answerOf(memory);
      _savedCategory = memory.category;
      _phase = SanayinPhase.asking;
      safeNotify();
      await say(picked.question, pattern: FeedbackPattern.confirm);
      return;
    }
  }

  /// Logs the answer and moves the item (SA-05, SA-09), then gives kind
  /// feedback with no score (SA-07). A miss is asked again at the end; that
  /// second answer is logged but moves no box (SA-08).
  Future<void> _record(PracticeResult result) async {
    final item = _current!;
    final now = _clock.now();
    final correct = result == PracticeResult.correct;
    _phase = SanayinPhase.feedback;
    _lastCorrect = correct;
    safeNotify();
    try {
      PracticeItem? updated;
      if (!_isRetest) {
        updated = correct ? item.afterCorrect(now) : item.afterWrong(now);
        if (!correct) _retest.add(updated);
      }
      await _practice.recordAnswer(
        updated: updated,
        log: PracticeLog(
          practiceItemId: item.id!,
          askedAt: now,
          box: item.box,
          result: result,
        ),
      );
      await say(
        correct
            ? ReplyTemplates.practiceCorrect
            : ReplyTemplates.practiceWrong(_savedAnswer),
        pattern: correct ? FeedbackPattern.success : FeedbackPattern.reply,
      );
      await _next();
    } catch (e, stack) {
      await _fail(e, stack);
    }
  }

  Future<void> _fail(Object e, StackTrace stack) async {
    AppLogger.error('Sanayin failed', e, stack);
    _phase = SanayinPhase.done;
    safeNotify();
    await say(ReplyTemplates.practiceError, pattern: FeedbackPattern.error);
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettings);
    super.dispose();
  }
}
