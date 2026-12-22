import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/family_link.dart';
import '../models/medicine.dart';
import '../models/validation_exception.dart';
import '../repositories/family_repository.dart';
import '../repositories/medicine_repository.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/privacy/lock_service.dart';
import '../services/tts_service.dart';
import '../utils/logger.dart';
import '../utils/reply_templates.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// The personal tasks offered on Home after the short Setup ("Ihanda ang
/// Alalay"), one card at a time: medicines (SU-04), family and names, the
/// practice time (SU-05) and the phone lock. Each task opens on its own
/// screen and is saved there with Tapos, or with its "none" answer.
class SetupTaskController extends ChangeNotifier with SpokenReplyMixin {
  SetupTaskController({
    required this._settings,
    required this._medicines,
    required this._family,
    required this.tts,
    required this.feedback,
    required this._lock,
    required this._clock,
  }) {
    _settings.addListener(_onSettings);
  }

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;

  final SettingsController _settings;
  final MedicineRepository _medicines;
  final FamilyRepository _family;
  final LockService _lock;
  final Clock _clock;

  /// Longest schedule accepted, in days.
  static const int maxDays = 365;

  // ---- The Home card ----

  /// Tasks put off with "Mamaya na" in this app session only.
  final Set<SetupTask> _later = {};

  Set<SetupTask> get _done => _settings.settings.setupTasksDone;

  List<SetupTask> get _remaining => [
    for (final t in SetupTask.values)
      if (!_done.contains(t)) t,
  ];

  /// The task the Home card shows; null hides the card (all done, or all
  /// remaining put off until the app opens again).
  SetupTask? get nextTask {
    if (!_settings.settings.setupDone) return null;
    for (final t in _remaining) {
      if (!_later.contains(t)) return t;
    }
    return null;
  }

  int get doneCount => _done.length;
  int get total => SetupTask.values.length;

  /// "Mamaya na": show the next task instead, until the app restarts.
  void later() {
    final t = nextTask;
    if (t == null) return;
    _later.add(t);
    safeNotify();
  }

  /// After "Burahin lahat": nothing is put off and no task is open.
  void reset() {
    _later.clear();
    _active = null;
    _pendingMedicine = null;
    _schedules.clear();
    safeNotify();
  }

  void _onSettings() => safeNotify();

  @override
  void dispose() {
    _settings.removeListener(_onSettings);
    super.dispose();
  }

  // ---- The open task ----
  SetupTask? _active;
  bool _saving = false;
  bool _loading = false;

  SetupTask? get active => _active;
  bool get saving => _saving;

  /// Each task's spoken instruction stays on its page.
  @override
  bool get captionInline => true;

  /// True while [open] reads what is already saved; the form waits for it.
  bool get loading => _loading;

  /// Loads what is already saved for [task] and speaks its prompt.
  Future<void> open(SetupTask task) async {
    _active = task;
    _saving = false;
    _pendingMedicine = null;
    _medicineError = null;
    _phoneError = null;
    _pinError = null;
    _pinDraft = '';
    _pinAgainDraft = '';
    final s = _settings.settings;
    _practiceHour = s.practiceHour;
    _practiceMinute = s.practiceMinute;
    _sharedPhone = s.sharedPhone;
    _lockMethod = s.lockMethod;
    _yourName = s.seniorName ?? '';
    _loading = true;
    safeNotify();
    try {
      switch (task) {
        case SetupTask.medicines:
          final existing = await _medicines.listActive();
          _schedules
            ..clear()
            ..addAll(
              existing.where((m) => m.addedBy == MedicineAddedBy.senior),
            );
        case SetupTask.family:
          final link = await _family.load();
          _familyPhone = link.familyPhone ?? '';
          _familyName = link.memberName ?? '';
        case SetupTask.phoneLock:
          _pinSet = await _lock.hasPin();
        case SetupTask.practice:
          break;
      }
    } catch (e) {
      AppLogger.warn('Setup task load failed: $e');
    }
    _loading = false;
    safeNotify();
    await say(switch (task) {
      SetupTask.medicines => ReplyTemplates.setupMedicines,
      SetupTask.family => ReplyTemplates.setupFamily,
      SetupTask.practice => ReplyTemplates.setupPractice,
      SetupTask.phoneLock => ReplyTemplates.setupPhone,
    });
  }

  /// Back without Tapos: nothing is marked done, a pending medicine is
  /// dropped. Pass [notify] false from a widget's dispose, where listeners
  /// must not be rebuilt.
  void close({bool notify = true}) {
    _active = null;
    _pendingMedicine = null;
    if (notify) safeNotify();
  }

  /// Whether Tapos is allowed now.
  bool get canFinish {
    if (_saving) return false;
    return switch (_active) {
      SetupTask.medicines => _pendingMedicine == null,
      SetupTask.family =>
        _familyPhone.isEmpty || AppSettings.isValidPhone(_familyPhone),
      null => false,
      _ => true,
    };
  }

  /// Tapos: saves the open task and marks it done. Returns false (and says
  /// why) when something is missing or the save failed; the task stays
  /// undone then.
  Future<bool> finish() async {
    final task = _active;
    if (task == null || _saving) return false;
    if (task == SetupTask.family && !canFinish) {
      _phoneError = ReplyTemplates.invalidPhone;
      safeNotify();
      await say(ReplyTemplates.invalidPhone, pattern: FeedbackPattern.error);
      return false;
    }
    if (task == SetupTask.medicines && _pendingMedicine != null) return false;
    if (task == SetupTask.phoneLock && _sharedPhone && !_pinSet) {
      if (!await savePin(_pinDraft, _pinAgainDraft)) return false;
    }
    _saving = true;
    safeNotify();
    try {
      switch (task) {
        case SetupTask.medicines: // SU-04
          await _medicines.replaceSeniorSchedules(_schedules);
        case SetupTask.family: // SU-05
          await _saveFamily();
        case SetupTask.practice: // SU-05
          await _settings.update(
            (s) => s.copyWith(
              practiceHour: _practiceHour,
              practiceMinute: _practiceMinute,
            ),
          );
        case SetupTask.phoneLock:
          if (!_sharedPhone) {
            await _lock.clearPin();
            _pinSet = false;
          }
          await _settings.update(
            (s) => s.copyWith(
              sharedPhone: _sharedPhone,
              lockMethod: _sharedPhone ? _lockMethod : LockMethod.none,
            ),
          );
      }
      await _settings.update(
        (s) => s.copyWith(setupTasksDone: {...s.setupTasksDone, task}),
      );
    } catch (e) {
      AppLogger.warn('Setup task save failed: $e');
      _saving = false;
      safeNotify();
      await say(ReplyTemplates.settingNotSaved, pattern: FeedbackPattern.error);
      return false;
    }
    _saving = false;
    _active = null;
    _later.remove(task);
    safeNotify();
    await say(ReplyTemplates.setupTaskDone, pattern: FeedbackPattern.success);
    return true;
  }

  Future<void> _saveFamily() async {
    final link = await _family.load();
    await _family.save(
      FamilyLink(
        memberName: _familyName,
        pairingId: link.pairingId,
        familyPhone: _familyPhone,
        seniorConsentDate: link.seniorConsentDate,
        familyConsentDate: link.familyConsentDate,
        sharedItems: link.sharedItems,
        urgentAlertEnabled: link.urgentAlertEnabled && _familyPhone.isNotEmpty,
        familyMayAddMedicine: link.familyMayAddMedicine,
      ),
    );
    await _settings.update(
      (s) => s.copyWith(
        seniorName: _yourName.isEmpty ? s.seniorName : _yourName,
        namesToMask: {
          ...s.namesToMask,
          if (_yourName.isNotEmpty) _yourName,
          if (_familyName.isNotEmpty) _familyName,
        }.toList(),
      ),
    );
  }

  // ---- Medicine schedules (name, times, duration; never doses) ----
  final List<Medicine> _schedules = [];
  Medicine? _pendingMedicine;
  String? _medicineError;

  List<Medicine> get schedules => List.unmodifiable(_schedules);
  Medicine? get pendingMedicine => _pendingMedicine;
  String? get medicineError => _medicineError;

  /// Lai's suggested name for these times ("Gamot sa umaga").
  static String suggestName(List<DailyTime> times) =>
      Medicine.suggestName(times);

  /// Validates a schedule and asks the repeat-back question. An empty
  /// [name] uses the suggested name. [days] null means maintenance.
  Future<bool> proposeMedicine(
    String name,
    List<DailyTime> times,
    int? days,
  ) async {
    final chosenName = name.trim().isEmpty ? suggestName(times) : name;
    if (days != null && (days < 1 || days > maxDays)) {
      return _rejectMedicine(ReplyTemplates.medicineBadDays);
    }
    final medicine = Medicine.forDays(
      name: chosenName,
      times: times,
      start: _clock.now(),
      days: days,
    );
    try {
      medicine.validate();
    } on ValidationException catch (e) {
      return _rejectMedicine(
        e.field == 'name' && dosePattern.hasMatch(chosenName)
            ? ReplyTemplates.medicineDoseRejected
            : ReplyTemplates.medicineNeedsTime,
      );
    }
    _medicineError = null;
    _pendingMedicine = medicine;
    safeNotify();
    await say(pendingMedicineQuestion!, pattern: FeedbackPattern.confirm);
    return true;
  }

  Future<bool> _rejectMedicine(String message) async {
    _medicineError = message;
    safeNotify();
    await say(message, pattern: FeedbackPattern.error);
    return false;
  }

  /// "Itatala ko po: Gamot sa umaga, tuwing 8:00 ng umaga, sa loob ng 7
  /// araw. Tama po ba?"
  String? get pendingMedicineQuestion {
    final m = _pendingMedicine;
    if (m == null) return null;
    return ReplyTemplates.confirmMedicine(m.name, [
      for (final t in m.times)
        ReplyTemplates.clockPhrase(DateTime(2000, 1, 1, t.hour, t.minute)),
    ], m.durationDays);
  }

  /// "Oo": keep the schedule (written to the database by Tapos).
  Future<void> confirmMedicine() async {
    final m = _pendingMedicine;
    if (m == null) return;
    _schedules.removeWhere((s) => s.name.toLowerCase() == m.name.toLowerCase());
    _schedules.add(m);
    _pendingMedicine = null;
    safeNotify();
    await say(ReplyTemplates.saved, pattern: FeedbackPattern.success);
  }

  /// "Hindi": discard the proposed schedule.
  Future<void> rejectMedicine() async {
    _pendingMedicine = null;
    safeNotify();
    await say(ReplyTemplates.cancelled);
  }

  void removeMedicine(Medicine m) {
    _schedules.remove(m);
    safeNotify();
  }

  /// "Wala akong gamot": saves no schedules and finishes the task.
  Future<bool> skipMedicines() async {
    _schedules.clear();
    _pendingMedicine = null;
    safeNotify();
    await say(ReplyTemplates.noMedicines);
    return finish();
  }

  // ---- Practice time ----
  int _practiceHour = 9;
  int _practiceMinute = 0;
  int get practiceHour => _practiceHour;
  int get practiceMinute => _practiceMinute;

  void setPracticeTime(int hour, int minute) {
    _practiceHour = hour;
    _practiceMinute = minute;
    safeNotify();
  }

  // ---- Family number and names to mask ----
  String _familyPhone = '';
  String _familyName = '';
  String _yourName = '';
  String? _phoneError;
  String get familyPhone => _familyPhone;
  String get familyName => _familyName;
  String get yourName => _yourName;
  String? get phoneError => _phoneError;

  void setFamilyPhone(String phone) {
    _familyPhone = phone.trim();
    if (_familyPhone.isEmpty || AppSettings.isValidPhone(_familyPhone)) {
      _phoneError = null;
    }
    safeNotify();
  }

  void setFamilyName(String name) {
    _familyName = name.trim();
    safeNotify();
  }

  void setYourName(String name) {
    _yourName = name.trim();
    safeNotify();
  }

  /// "Wala po akong ilalagay": no family number for now; finishes the task.
  /// The senior's own name, if typed, is still kept.
  Future<bool> skipFamily() async {
    _familyPhone = '';
    _familyName = '';
    _phoneError = null;
    safeNotify();
    return finish();
  }

  // ---- Own or shared phone ----
  bool _sharedPhone = false;
  LockMethod _lockMethod = LockMethod.none;
  bool _pinSet = false;
  bool? _fingerprintAvailable;
  String? _pinError;
  String _pinDraft = '';
  String _pinAgainDraft = '';

  bool get sharedPhone => _sharedPhone;
  LockMethod get lockMethod => _lockMethod;
  bool get pinSet => _pinSet;
  bool? get fingerprintAvailable => _fingerprintAvailable;
  String? get pinError => _pinError;

  /// "May kahati po" asks for the PIN; "Ako lang po" unlocks on Tapos.
  Future<void> setSharedPhone(bool shared) async {
    _sharedPhone = shared;
    _pinError = null;
    if (!shared) {
      _lockMethod = LockMethod.none;
      _pinDraft = '';
      _pinAgainDraft = '';
      safeNotify();
      return;
    }
    if (_lockMethod == LockMethod.none) _lockMethod = LockMethod.pin;
    safeNotify();
    _fingerprintAvailable ??= await _lock.canUseFingerprint();
    safeNotify();
    await say(
      _pinSet ? ReplyTemplates.pinSaved : ReplyTemplates.setupLock,
      pattern: FeedbackPattern.confirm,
    );
  }

  void setPinDraft(String pin) {
    _pinDraft = pin;
    if (_pinError != null) {
      _pinError = null;
      safeNotify();
    }
  }

  void setPinAgainDraft(String pin) {
    _pinAgainDraft = pin;
    if (_pinError != null) {
      _pinError = null;
      safeNotify();
    }
  }

  /// Optional fingerprint on top of the PIN, so a failed sensor never
  /// locks the senior out.
  Future<void> toggleFingerprint() async {
    if (_lockMethod == LockMethod.fingerprint) {
      _lockMethod = LockMethod.pin;
      safeNotify();
      return;
    }
    _fingerprintAvailable ??= await _lock.canUseFingerprint();
    if (_fingerprintAvailable != true) {
      _lockMethod = LockMethod.pin;
      safeNotify();
      await say(
        ReplyTemplates.fingerprintMissing,
        pattern: FeedbackPattern.error,
      );
      return;
    }
    _lockMethod = LockMethod.fingerprint;
    safeNotify();
  }

  /// Saves the PIN once both entries match.
  Future<bool> savePin(String pin, String again) async {
    if (!LockService.pinPattern.hasMatch(pin)) {
      _pinError = ReplyTemplates.pinInvalid;
    } else if (pin != again) {
      _pinError = ReplyTemplates.pinMismatch;
    } else {
      _pinError = null;
    }
    if (_pinError != null) {
      safeNotify();
      await say(_pinError!, pattern: FeedbackPattern.error);
      return false;
    }
    try {
      await _lock.setPin(pin);
    } catch (e) {
      AppLogger.warn('PIN save failed: $e');
      await say(ReplyTemplates.settingNotSaved, pattern: FeedbackPattern.error);
      return false;
    }
    _pinSet = true;
    _pinDraft = '';
    _pinAgainDraft = '';
    safeNotify();
    await say(ReplyTemplates.pinSaved, pattern: FeedbackPattern.success);
    return true;
  }
}
