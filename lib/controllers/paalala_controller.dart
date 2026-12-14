import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/memory.dart';
import '../models/medicine.dart';
import '../models/reminder.dart';
import '../models/reminder_response.dart';
import '../repositories/medicine_repository.dart';
import '../repositories/reminder_repository.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/nlp/reminder_pattern_detector.dart';
import '../services/notification_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/logger.dart';
import '../utils/reply_templates.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// Where the Paalala alert screen is.
enum PaalalaPhase { idle, asking, listening, saved, notPending }

/// The tabs of the reminder list.
enum PaalalaTab { today, medicines, dates }

/// How a reminder stands, for the status pill.
enum ReminderOutcome { answered, upcoming, waiting, missed, expired }

/// One reminder with what happened to it.
class ReminderEntry {
  const ReminderEntry(this.reminder, this.outcome, {this.answeredAt});

  final Reminder reminder;
  final ReminderOutcome outcome;

  /// When the senior said "Oo", if they did.
  final DateTime? answeredAt;
}

/// One alarm to schedule: a reminder attempt or the lead-time check-in.
typedef _Alarm = ({
  int id,
  int reminderId,
  DateTime at,
  ReminderType type,
  String title,
  String body,
});

/// Paalala: keeps every pending reminder scheduled as system alarms, and
/// runs the alert flow (question, "Oo" / "Hindi pa" / "Mamaya na", PA-01 to
/// PA-08). The database is the source of truth; alarms are rebuilt from it.
class PaalalaController extends ChangeNotifier with SpokenReplyMixin {
  PaalalaController({
    required this._reminders,
    required this._medicines,
    required this._notifications,
    required this._settings,
    required this._speech,
    required this.tts,
    required this.feedback,
    required this._clock,
  });

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;
  final ReminderRepository _reminders;
  final MedicineRepository _medicines;
  final NotificationService _notifications;
  final SettingsController _settings;
  final SpeechService _speech;
  final Clock _clock;

  /// Medicine reminders are kept as concrete rows this far ahead (FR-2).
  static const Duration window = Duration(days: 7);

  Reminder? _current;
  PaalalaPhase _phase = PaalalaPhase.idle;
  bool _exactDenied = false;
  bool _toldAboutExact = false;
  Future<void> _syncChain = Future<void>.value();

  Reminder? get current => _current;

  /// The full-screen alarm shows its own large caption.
  @override
  bool get captionInline => _current != null;

  PaalalaTab _tab = PaalalaTab.today;
  ReminderPattern? _activePattern;
  final Set<String> _dismissedPatterns = <String>{};
  List<ReminderEntry> _todayEntries = const [];
  List<Medicine> _medicineList = const [];
  List<ReminderEntry> _dateEntries = const [];
  List<ReminderEntry> _historyEntries = const [];

  PaalalaTab get tab => _tab;
  ReminderPattern? get activePattern => _activePattern;

  void dismissPattern() {
    final p = _activePattern;
    if (p == null) return;
    _dismissedPatterns.add(p.occurrenceKey);
    _activePattern = null;
    safeNotify();
  }

  /// "Oo, idagdag": creates today's missing reminder and schedules it.
  Future<void> acceptActivePattern() async {
    final p = _activePattern;
    if (p == null) return;
    final now = _clock.now();
    var dueAt = DateTime(now.year, now.month, now.day, p.hour, p.minute);
    if (!dueAt.isAfter(now)) {
      dueAt = now.add(const Duration(minutes: 1));
    }
    try {
      final reminder = Reminder(type: p.type, title: p.title, dueAt: dueAt)
        ..validate();
      await _reminders.insert(reminder);
      await _recordHandledPattern(p.occurrenceKey);
      _activePattern = null;
      await sync();
      await loadList();
      final time = ReplyTemplates.clockPhrase(dueAt);
      await say(
        'Sige po! Naidagdag ko na sa Paalala ang inyong ${p.title} ngayong $time.',
        pattern: FeedbackPattern.success,
      );
    } catch (e, s) {
      AppLogger.error('Accept pattern failed', e, s);
      await say(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
    }
    safeNotify();
  }

  /// "Hindi, salamat": declines only this occurrence without disabling future days.
  Future<void> declineActivePattern() async {
    final p = _activePattern;
    if (p == null) return;
    await _recordHandledPattern(p.occurrenceKey);
    _activePattern = null;
    safeNotify();
    await say('Sige po, hindi ko na po ito idaragdag.');
  }

  Future<void> _loadHandledPatterns() async {}

  Future<void> _recordHandledPattern(String occurrenceKey) async {
    _dismissedPatterns.add(occurrenceKey);
  }

  List<ReminderEntry> get todayEntries => _todayEntries;
  List<Medicine> get medicineList => _medicineList;
  List<ReminderEntry> get dateEntries => _dateEntries;
  List<ReminderEntry> get historyEntries => _historyEntries;
  DateTime get now => _clock.now();

  void setTab(PaalalaTab t) {
    _tab = t;
    safeNotify();
  }

  /// Loads the reminder list: today, the medicines and the coming dates.
  Future<void> loadList() async {
    try {
      final n = _clock.now();
      _todayEntries = await _entries(await _reminders.forDay(n), n);
      _medicineList = await _medicines.listActive(acceptedOnly: true);
      final upcoming = await _reminders.upcomingDates(n);
      _dateEntries = await _entries(
        upcoming.where((r) => r.type != ReminderType.medicine).toList(),
        n,
      );
    } catch (e, s) {
      AppLogger.error('Paalala list failed', e, s);
    }
    safeNotify();
  }

  /// Loads Kasaysayan: answered, missed and expired reminders.
  Future<void> loadHistory() async {
    try {
      final n = _clock.now();
      await _loadHandledPatterns();
      final hist = await _reminders.history();
      final today = await _reminders.forDay(n);
      _historyEntries = await _entries(hist, n);
      final patterns = const ReminderPatternDetector().detect(
        hist,
        existingToday: today,
        now: n,
        dismissedKeys: _dismissedPatterns,
      );
      _activePattern = patterns.isNotEmpty ? patterns.first : null;
    } catch (e, s) {
      AppLogger.error('Paalala history failed', e, s);
    }
    safeNotify();
  }

  Future<List<ReminderEntry>> _entries(List<Reminder> list, DateTime n) async {
    final out = <ReminderEntry>[];
    for (final r in list) {
      DateTime? answeredAt;
      for (final resp in await _reminders.responsesFor(r.id!)) {
        if (resp.answer == ReminderAnswer.oo) answeredAt = resp.answeredAt;
      }
      final outcome = switch (r.status) {
        ReminderStatus.confirmed => ReminderOutcome.answered,
        ReminderStatus.missed => ReminderOutcome.missed,
        ReminderStatus.expired => ReminderOutcome.expired,
        ReminderStatus.pending =>
          r.dueAt.isAfter(n)
              ? ReminderOutcome.upcoming
              : ReminderOutcome.waiting,
      };
      out.add(ReminderEntry(r, outcome, answeredAt: answeredAt));
    }
    return out;
  }

  PaalalaPhase get phase => _phase;

  /// True when Android does not allow exact alarms, so reminders may be late.
  bool get exactAlarmsDenied => _exactDenied;

  FeedbackPattern _patternOf(Reminder r) => r.type == ReminderType.medicine
      ? FeedbackPattern.medicine
      : FeedbackPattern.appointment;

  // ---- Keeping alarms in step with the database ----

  /// Reconciles missed reminders, tops up the medicine window and schedules
  /// every pending reminder with its repeats. Safe to call any time; calls
  /// run one after another. Call it on start, on resume and after any
  /// reminder is created.
  Future<void> sync() => _syncChain = _syncChain
      .then((_) => _sync())
      .catchError((Object e, StackTrace s) {
        AppLogger.error('Paalala sync failed', e, s);
      });

  Future<void> _sync() async {
    final now = _clock.now();
    // Re-reads the time zone so new alarms use today's local time. shortcut:
    // rows keep their stored instant, so a time-zone change while travelling
    // moves the wall-clock time; upgrade by shifting rows by the offset change.
    await _notifications.refreshTimeZone();

    await _reconcileMissed(now);
    await _topUpMedicineWindow(now);

    final exact = await _notifications.canScheduleExact();
    _exactDenied = !exact;
    final alarms = <_Alarm>[];
    for (final r in await _reminders.listPending()) {
      alarms.addAll(_alarmsOf(r, now));
    }
    // Schedule a lead-time check-in notification (30 min before usual time)
    // when a recurring pattern has a missing occurrence today.
    final hist = await _reminders.history();
    final today = await _reminders.forDay(now);
    final patterns = const ReminderPatternDetector().detect(
      hist,
      existingToday: today,
      now: now,
      dismissedKeys: _dismissedPatterns,
    );
    _activePattern = patterns.isNotEmpty ? patterns.first : null;
    if (_activePattern != null) {
      final p = _activePattern!;
      final usual = DateTime(now.year, now.month, now.day, p.hour, p.minute);
      final leadTime = usual.subtract(const Duration(minutes: 30));
      if (leadTime.isAfter(now)) {
        final id = 900000 + (p.occurrenceKey.hashCode & 0xFFFF);
        alarms.add((
          id: id,
          reminderId: id,
          type: p.type,
          at: leadTime,
          title: 'Paalala po',
          body: p.question,
        ));
      }
    }
    final wanted = <int>{};
    for (final a in keepSoonest(
      alarms,
      _notifications.maxPending,
      (a) => a.at,
    )) {
      wanted.add(a.id);
      await _notifications.schedule(
        id: a.id,
        reminderId: a.reminderId,
        at: a.at,
        type: a.type,
        title: a.title,
        body: a.body,
        exact: exact,
      );
    }
    // Alarms whose reminder was deleted or answered must not fire.
    final stale = (await _notifications.pendingIds()).where(
      (id) =>
          !wanted.contains(id) &&
          id != NotificationService.practiceDailyId &&
          id != NotificationService.practiceLaterId,
    );
    await _notifications.cancel(stale);

    safeNotify();
    if (_exactDenied && !_toldAboutExact) {
      _toldAboutExact = true;
      await say(
        ReplyTemplates.exactAlarmDenied,
        pattern: FeedbackPattern.error,
      );
    }
  }

  /// A pending reminder whose last repeat is more than one interval old was
  /// never answered: it becomes missed with a `none` response (PA-05).
  Future<void> _reconcileMissed(DateTime now) async {
    for (final r in await _reminders.listPending()) {
      final lastAlarm = r.dueAt.add(
        Reminder.repeatInterval * (Reminder.maxRepeats - r.attempts),
      );
      if (lastAlarm.add(Reminder.repeatInterval).isAfter(now)) continue;
      await _reminders.recordAnswer(
        updated: r.markMissed(),
        response: ReminderResponse(
          reminderId: r.id!,
          answer: ReminderAnswer.none,
          answeredAt: now,
        ),
      );
    }
  }

  /// Makes sure every active daily medicine time has concrete rows for the
  /// next [window], so doses keep their alarms even if the app is not opened
  /// for days (FR-2).
  Future<void> _topUpMedicineWindow(DateTime now) async {
    final horizon = now.add(window);
    for (final tail in await _reminders.latestDailyMedicineReminders()) {
      final medicine = await _medicines.getById(tail.linkedMedicineId!);
      if (medicine == null) continue;
      var next = tail.nextOccurrence();
      while (next != null && next.dueAt.isBefore(horizon)) {
        if (!medicine.isActiveOn(next.dueAt)) break;
        if (!next.isInPast(now)) await _reminders.insert(next);
        next = next.nextOccurrence();
      }
    }
  }

  /// The alarms for attempt [Reminder.attempts] to [Reminder.maxRepeats] of
  /// [r], skipping times already past.
  List<_Alarm> _alarmsOf(Reminder r, DateTime now) {
    final alarms = <_Alarm>[];
    for (var a = r.attempts; a <= Reminder.maxRepeats; a++) {
      final at = r.dueAt.add(Reminder.repeatInterval * (a - r.attempts));
      if (at.isBefore(now)) continue;
      alarms.add((
        id: r.alarmId(a),
        reminderId: r.id!,
        at: at,
        type: r.type,
        title: ReplyTemplates.alertTitle(r.type),
        body: ReplyTemplates.alertQuestion(r.type, r.title),
      ));
    }
    return alarms;
  }

  /// [alarms] unchanged when they fit in [max] (or there is no limit);
  /// otherwise the [max] soonest. iOS keeps only 64 pending notifications,
  /// so the furthest alarms wait for a later [sync] (on start, on resume
  /// and after each answer) instead of being dropped by the system.
  @visibleForTesting
  static List<T> keepSoonest<T>(
    List<T> alarms,
    int? max,
    DateTime Function(T alarm) timeOf,
  ) {
    if (max == null || alarms.length <= max) return alarms;
    return ([
      ...alarms,
    ]..sort((a, b) => timeOf(a).compareTo(timeOf(b)))).take(max).toList();
  }

  // ---- The alert screen ----

  /// Opened from the menu rather than from an alert: shows the next
  /// reminder without asking about it.
  Future<void> loadUpcoming() async {
    _current = await _reminders.nextPending(_clock.now());
    _phase = PaalalaPhase.idle;
    safeNotify();
  }

  /// Shows and speaks the question for [reminderId] (PA-02).
  Future<void> open(int reminderId) async {
    final r = await _reminders.getById(reminderId);
    _current = r;
    if (r == null || !r.isPending) {
      _phase = PaalalaPhase.notPending;
      safeNotify();
      await say(ReplyTemplates.reminderAlreadyAnswered);
      return;
    }
    _phase = PaalalaPhase.asking;
    safeNotify();
    await say(
      ReplyTemplates.alertQuestion(r.type, r.title),
      pattern: _patternOf(r),
    );
  }

  /// Saves the senior's answer (PA-04): "Oo" confirms and logs a medicine;
  /// "Hindi pa" and "Mamaya na" ask again in 10 minutes, up to 3 times.
  Future<void> answer(ReminderAnswer answer) async {
    final r = _current;
    if (r == null || !r.isPending || answer == ReminderAnswer.none) return;
    try {
      await _saveAnswer(r, answer);
    } catch (e, s) {
      // The alarms stay as they were, so the question comes again.
      AppLogger.error('Paalala answer failed', e, s);
      await say(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
    }
  }

  Future<void> _saveAnswer(Reminder r, ReminderAnswer answer) async {
    final now = _clock.now();
    final confirmed = answer == ReminderAnswer.oo;
    final updated = confirmed ? r.confirm() : r.snooze(now);
    await _reminders.recordAnswer(
      updated: updated,
      response: ReminderResponse(
        reminderId: r.id!,
        answer: answer,
        answeredAt: now,
      ),
      medicineLog: confirmed && r.type == ReminderType.medicine
          ? Memory(
              category: MemoryCategory.medicineLog,
              item: r.title,
              content: 'nakainom na',
              createdAt: now,
              source: MemorySource.paalala,
            )
          : null,
    );
    _current = updated;
    _phase = PaalalaPhase.saved;
    // Old alarms go; sync schedules the repeats from now and the next dose.
    await _notifications.cancel([
      for (var a = 0; a <= Reminder.maxRepeats; a++) r.alarmId(a),
    ]);
    await sync();
    await say(
      confirmed
          ? ReplyTemplates.reminderConfirmed(r.type)
          : updated.isPending
          ? ReplyTemplates.reminderSnoozed
          : ReplyTemplates.reminderGivenUp,
      pattern: FeedbackPattern.success,
    );
  }

  /// Answers by voice. Anything unclear is asked again, never guessed.
  Future<void> listen() async {
    if (_phase != PaalalaPhase.asking) return;
    _phase = PaalalaPhase.listening;
    safeNotify();
    final text = await _speech.init()
        ? (await _speech.listenOnce(
            localeId: _settings.settings.language.speechLocale,
          )).text
        : '';
    _phase = PaalalaPhase.asking;
    final heard = ReminderAnswer.fromSpoken(text);
    if (heard == null) {
      safeNotify();
      await say(
        ReplyTemplates.reminderNotUnderstood,
        pattern: FeedbackPattern.error,
      );
      return;
    }
    await answer(heard);
  }

  /// "Nakainom na ako": confirms the nearest medicine reminder that is due
  /// now or earlier (CH-09, used by the chatbot later). Returns it, or null.
  Future<Reminder?> confirmNearestMedicine() async {
    final due = await _reminders.pendingDueBy(
      ReminderType.medicine,
      _clock.now().add(Reminder.repeatInterval),
    );
    if (due.isEmpty) return null;
    _current = due.last;
    _phase = PaalalaPhase.asking;
    // Throws on failure, so Lai answers with its own error reply.
    await _saveAnswer(due.last, ReminderAnswer.oo);
    return due.last;
  }
}
