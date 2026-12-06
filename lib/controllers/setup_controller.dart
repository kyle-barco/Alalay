import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/app_settings.dart';
import '../models/family_link.dart';
import '../models/medicine.dart';
import '../models/validation_exception.dart';
import '../repositories/family_repository.dart';
import '../repositories/medicine_repository.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/permission_service.dart';
import '../services/privacy/lock_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/reply_templates.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// The Setup steps, in order. The senior completes Setup and consents on
/// their own; a family member may be present but is not required.
enum SetupStep {
  language,
  phone,
  reading,
  listening,
  medicines,
  practice,
  family,
  voiceCheck,
  permissions,
  consent,
  done,
}

/// Result of the Filipino voice / speech pack check.
class VoiceCheckResult {
  const VoiceCheckResult({
    this.filipinoVoice,
    this.filipinoRecognizer,
    this.offlinePack,
  });

  /// null = not checked yet.
  final bool? filipinoVoice;
  final bool? filipinoRecognizer;

  /// null = unknown until the speech test hears something or fails.
  final bool? offlinePack;

  VoiceCheckResult copyWith({
    bool? filipinoVoice,
    bool? filipinoRecognizer,
    bool? offlinePack,
  }) => VoiceCheckResult(
    filipinoVoice: filipinoVoice ?? this.filipinoVoice,
    filipinoRecognizer: filipinoRecognizer ?? this.filipinoRecognizer,
    offlinePack: offlinePack ?? this.offlinePack,
  );
}

/// Runs the Setup flow. Settings such as text size and voice apply live
/// (so the senior sees and hears the result at once); the medicine
/// schedules, family number and consent are written together in [finish].
class SetupController extends ChangeNotifier with SpokenReplyMixin {
  SetupController({
    required SettingsController settings,
    required this._medicines,
    required this._family,
    required this.tts,
    required this.feedback,
    required this._speech,
    required this._permissions,
    required this._lock,
    required this._clock,
  }) : _settings = settings {
    final s = settings.settings;
    _practiceHour = s.practiceHour;
    _practiceMinute = s.practiceMinute;
    _consentAccepted = s.hasConsent;
    _sharedPhone = s.sharedPhone;
    _lockMethod = s.lockMethod;
  }

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;

  final SettingsController _settings;
  final MedicineRepository _medicines;
  final FamilyRepository _family;
  final SpeechService _speech;
  final PermissionService _permissions;
  final LockService _lock;
  final Clock _clock;

  /// Text sizes offered by the reading check, smallest first. The last one
  /// is the emergency size and needs an Oo before it applies.
  static const List<double> readingOptions = AppSettings.textPresets;

  static const double volumeStep = 0.2;
  static const double rateStep = 0.05;
  static const double pitchStep = 0.1;

  /// Longest schedule accepted in Setup, in days.
  static const int maxDays = 365;

  SetupStep _step = SetupStep.language;
  bool _consentAccepted = false;
  bool _sharedPhone = false;
  LockMethod _lockMethod = LockMethod.none;
  bool _pinSet = false;
  bool? _fingerprintAvailable;
  String? _pinError;
  String _pinDraft = '';
  String _pinAgainDraft = '';
  double? _chosenTextSize;
  bool _pendingEmergencySize = false;
  VoiceCheckResult _voice = const VoiceCheckResult();
  bool _testingSpeech = false;
  String _heard = '';
  final List<Medicine> _schedules = [];
  bool _noMedicines = false;
  Medicine? _pendingMedicine;
  String? _medicineError;
  int _practiceHour = 9;
  int _practiceMinute = 0;
  String _familyPhone = '';
  String _familyName = '';
  String _yourName = '';
  String? _phoneError;
  final Map<AppPermission, PermissionState> _permissionStates = {};
  AppPermission? _needsFix;
  bool _finishing = false;
  bool _started = false;

  // ---- State read by the view ----
  SetupStep get step => _step;

  /// The number shown as "Hakbang n sa 8". The voice check and the
  /// permissions are two screens of step 7 ("Ihanda natin ang phone"); the
  /// welcome and the last screen carry no number.
  static const Map<SetupStep, int> _numbers = {
    SetupStep.phone: 1,
    SetupStep.reading: 2,
    SetupStep.listening: 3,
    SetupStep.medicines: 4,
    SetupStep.practice: 5,
    SetupStep.family: 6,
    SetupStep.voiceCheck: 7,
    SetupStep.permissions: 7,
    SetupStep.consent: 8,
  };

  int get stepNumber => _numbers[_step] ?? 0;
  int get stepCount => 8;
  bool get isNumbered => stepNumber > 0;
  bool get isFirstStep => _step == SetupStep.values.first;
  AppSettings get settings => _settings.settings;
  bool get consentAccepted => _consentAccepted;
  bool get sharedPhone => _sharedPhone;
  LockMethod get lockMethod => _lockMethod;
  bool get pinSet => _pinSet;
  bool? get fingerprintAvailable => _fingerprintAvailable;
  String? get pinError => _pinError;
  double? get chosenTextSize => _chosenTextSize;

  /// The emergency size was tapped and waits for Oo / Hindi.
  bool get pendingEmergencySize => _pendingEmergencySize;
  VoiceCheckResult get voice => _voice;
  bool get testingSpeech => _testingSpeech;
  String get heard => _heard;
  List<Medicine> get schedules => List.unmodifiable(_schedules);
  bool get noMedicines => _noMedicines;
  Medicine? get pendingMedicine => _pendingMedicine;
  String? get medicineError => _medicineError;
  int get practiceHour => _practiceHour;
  int get practiceMinute => _practiceMinute;
  String get familyPhone => _familyPhone;
  String get familyName => _familyName;
  String get yourName => _yourName;
  String? get phoneError => _phoneError;
  PermissionState? permissionState(AppPermission p) => _permissionStates[p];
  AppPermission? get needsFix => _needsFix;
  bool get finishing => _finishing;

  /// Whether "Ituloy" is allowed on the current step.
  bool get canProceed => switch (_step) {
    SetupStep.consent => _consentAccepted,
    SetupStep.medicines => _pendingMedicine == null,
    SetupStep.family =>
      _familyPhone.isEmpty || AppSettings.isValidPhone(_familyPhone),
    SetupStep.done => false,
    _ => true,
  };

  /// Setup cannot finish without consent.
  bool get canFinish => _consentAccepted && !_finishing;

  // ---- Navigation ----

  /// Clears every answer so Setup can run again (after "Burahin lahat").
  void reset() {
    final s = _settings.settings;
    _step = SetupStep.language;
    _consentAccepted = s.hasConsent;
    _sharedPhone = s.sharedPhone;
    _lockMethod = s.lockMethod;
    _pinSet = false;
    _pinError = null;
    _pinDraft = '';
    _pinAgainDraft = '';
    _chosenTextSize = null;
    _pendingEmergencySize = false;
    _voice = const VoiceCheckResult();
    _heard = '';
    _schedules.clear();
    _noMedicines = false;
    _pendingMedicine = null;
    _medicineError = null;
    _practiceHour = s.practiceHour;
    _practiceMinute = s.practiceMinute;
    _familyPhone = '';
    _familyName = '';
    _yourName = '';
    _phoneError = null;
    _permissionStates.clear();
    _needsFix = null;
    _started = false;
    safeNotify();
  }

  /// Loads any existing schedules and family number, then speaks the first
  /// prompt.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    final existing = await _medicines.listActive();
    _schedules
      ..clear()
      ..addAll(existing.where((m) => m.addedBy == MedicineAddedBy.senior));
    final link = await _family.load();
    _familyPhone = link.familyPhone ?? '';
    _familyName = link.memberName ?? '';
    _pinSet = await _lock.hasPin();
    safeNotify();
    await _announceStep();
  }

  Future<void> next() async {
    if (!canProceed) {
      switch (_step) {
        case SetupStep.consent:
          await say(
            ReplyTemplates.setupConsentRequired,
            pattern: FeedbackPattern.error,
          );
        case SetupStep.family:
          _phoneError = ReplyTemplates.invalidPhone;
          await say(
            ReplyTemplates.invalidPhone,
            pattern: FeedbackPattern.error,
          );
        default:
          break;
      }
      return;
    }
    if (_step == SetupStep.phone) {
      // Magpatuloy saves the typed PIN; a bad PIN keeps the senior here.
      if (_sharedPhone && !_pinSet) {
        if (!await savePin(_pinDraft, _pinAgainDraft)) return;
        _pinDraft = '';
        _pinAgainDraft = '';
      }
      await _savePhoneChoice();
    }
    if (_step == SetupStep.reading) _pendingEmergencySize = false;
    if (_step == SetupStep.practice) await _savePractice();
    _step = SetupStep.values[_step.index + 1];
    _needsFix = null;
    safeNotify();
    if (_step == SetupStep.permissions) await refreshPermissions();
    await _announceStep();
  }

  Future<void> back() async {
    if (isFirstStep) return;
    _step = SetupStep.values[_step.index - 1];
    _needsFix = null;
    safeNotify();
    await _announceStep();
  }

  Future<void> _announceStep() => say(switch (_step) {
    SetupStep.language => ReplyTemplates.setupWelcome,
    SetupStep.consent => ReplyTemplates.setupConsent,
    SetupStep.phone => ReplyTemplates.setupPhone,
    SetupStep.reading => ReplyTemplates.setupReading,
    SetupStep.listening => ReplyTemplates.setupListening,
    SetupStep.voiceCheck => ReplyTemplates.setupVoiceCheck,
    SetupStep.medicines => ReplyTemplates.setupMedicines,
    SetupStep.practice => ReplyTemplates.setupPractice,
    SetupStep.family => ReplyTemplates.setupFamily,
    SetupStep.permissions => ReplyTemplates.setupPermissions,
    SetupStep.done => ReplyTemplates.setupDone,
  });

  // ---- Language ----
  Future<void> chooseLanguage(AppLanguage language) async {
    await _settings.setLanguage(language);
    safeNotify();
  }

  // ---- Consent ----
  void setConsent(bool accepted) {
    _consentAccepted = accepted;
    safeNotify();
  }

  // ---- Own or shared phone ----
  /// "May kahati po" asks for the PIN at once; "Ako lang po" deletes any
  /// PIN right away, so nothing stays locked on a phone the senior owns.
  Future<void> setSharedPhone(bool shared) async {
    _sharedPhone = shared;
    _pinError = null;
    if (!shared) {
      _lockMethod = LockMethod.none;
      _pinDraft = '';
      _pinAgainDraft = '';
      safeNotify();
      try {
        await _lock.clearPin();
        _pinSet = false;
      } catch (_) {
        await say(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
      }
    } else {
      if (_lockMethod == LockMethod.none) _lockMethod = LockMethod.pin;
      safeNotify();
      _fingerprintAvailable ??= await _lock.canUseFingerprint();
      safeNotify();
      await say(
        _pinSet ? ReplyTemplates.pinSaved : ReplyTemplates.setupLock,
        pattern: FeedbackPattern.confirm,
      );
    }
    safeNotify();
  }

  /// The PIN typed so far; saved when the senior taps Magpatuloy.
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

  /// Optional fingerprint on top of the PIN. Fingerprint always comes with
  /// a PIN, so a failed sensor never locks the senior out.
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
    await _lock.setPin(pin);
    _pinSet = true;
    safeNotify();
    await say(ReplyTemplates.pinSaved, pattern: FeedbackPattern.success);
    return true;
  }

  Future<void> _savePhoneChoice() async {
    if (!_sharedPhone) await _lock.clearPin();
    if (!_sharedPhone) _pinSet = false;
    await _settings.update(
      (s) => s.copyWith(sharedPhone: _sharedPhone, lockMethod: _lockMethod),
    );
  }

  // ---- Reading check ----
  /// The senior taps the smallest line they can read. The emergency size
  /// stretches every screen, so it waits for an Oo first.
  Future<void> chooseTextSize(double size) async {
    if (size == AppSettings.emergencyTextSize) {
      _pendingEmergencySize = true;
      safeNotify();
      await say(
        ReplyTemplates.largestTextConfirm,
        // A yes/no question; the long urgent buzz stays for real alerts.
        pattern: FeedbackPattern.confirm,
      );
      return;
    }
    _pendingEmergencySize = false;
    await _applyTextSize(size);
  }

  Future<void> confirmEmergencySize() async {
    if (!_pendingEmergencySize) return;
    _pendingEmergencySize = false;
    await _applyTextSize(AppSettings.emergencyTextSize);
  }

  void cancelEmergencySize() {
    _pendingEmergencySize = false;
    safeNotify();
  }

  Future<void> _applyTextSize(double size) async {
    _chosenTextSize = size;
    safeNotify();
    await _settings.setTextSize(size);
    await say(
      ReplyTemplates.setupReadingChosen,
      pattern: FeedbackPattern.success,
    );
  }

  // ---- Listening check ----
  Future<void> playSample() => say(ReplyTemplates.listeningSample);

  Future<void> louder() =>
      _adjust((s) => _settings.setVolume(s.volume + volumeStep));
  Future<void> softer() =>
      _adjust((s) => _settings.setVolume(s.volume - volumeStep));
  Future<void> faster() =>
      _adjust((s) => _settings.setSpeechRate(s.speechRate + rateStep));
  Future<void> slower() =>
      _adjust((s) => _settings.setSpeechRate(s.speechRate - rateStep));
  Future<void> higherPitch() =>
      _adjust((s) => _settings.setPitch(s.pitch + pitchStep));
  Future<void> lowerPitch() =>
      _adjust((s) => _settings.setPitch(s.pitch - pitchStep));

  /// The volume slider (0 to 1); the sample plays when it is let go.
  Future<void> setVolumeValue(double v) async {
    await _settings.setVolume(v);
    safeNotify();
  }

  int get ratePreset => AppSettings.nearestPreset(
    AppSettings.speechRatePresets,
    _settings.settings.speechRate,
  );
  int get pitchPreset => AppSettings.nearestPreset(
    AppSettings.pitchPresets,
    _settings.settings.pitch,
  );
  Future<void> chooseRatePreset(int i) =>
      _adjust((_) => _settings.setSpeechRate(AppSettings.speechRatePresets[i]));
  Future<void> choosePitchPreset(int i) =>
      _adjust((_) => _settings.setPitch(AppSettings.pitchPresets[i]));

  Future<void> _adjust(Future<void> Function(AppSettings s) change) async {
    await change(_settings.settings);
    safeNotify();
    await playSample();
  }

  // ---- Voice and speech pack check ----
  /// Checks for an installed Filipino TTS voice and recognizer locale.
  Future<void> runVoiceCheck() async {
    final voiceOk = await tts.isFilipinoVoiceAvailable();
    _voice = _voice.copyWith(filipinoVoice: voiceOk);
    safeNotify();

    final mic = await _ensurePermission(AppPermission.microphone);
    if (mic) {
      final recognizer = await _speech.hasFilipinoLocale();
      _voice = _voice.copyWith(filipinoRecognizer: recognizer);
      safeNotify();
    }
  }

  /// Listens once with on-device recognition. A "language unavailable"
  /// error means the offline Filipino pack is missing.
  Future<void> testSpeech() async {
    if (_testingSpeech) return;
    if (!await _ensurePermission(AppPermission.microphone)) return;
    _testingSpeech = true;
    _heard = '';
    safeNotify();
    await say(ReplyTemplates.speechTestPrompt);
    final result = await _speech.listenOnce(
      localeId: settings.language.speechLocale,
      onDevice: true,
      onPartial: (text) {
        _heard = text;
        safeNotify();
      },
    );
    _testingSpeech = false;
    if (result.languageUnavailable) {
      _voice = _voice.copyWith(offlinePack: false);
      safeNotify();
      await say(
        ReplyTemplates.speechPackMissing,
        pattern: FeedbackPattern.error,
      );
    } else if (result.hasText) {
      _heard = result.text;
      _voice = _voice.copyWith(offlinePack: true);
      safeNotify();
      await say(
        ReplyTemplates.speechTestHeard(result.text),
        pattern: FeedbackPattern.success,
      );
    } else {
      safeNotify();
      await say(ReplyTemplates.speechNotHeard, pattern: FeedbackPattern.error);
    }
  }

  // ---- Medicine schedules (name, times, duration; never doses) ----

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
    _noMedicines = false;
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

  /// "Oo": keep the schedule (written to the database in [finish]).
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

  /// "Wala akong gamot": the step is skipped with no schedules.
  Future<void> skipMedicines() async {
    _schedules.clear();
    _pendingMedicine = null;
    _noMedicines = true;
    safeNotify();
    final from = _step;
    await say(ReplyTemplates.noMedicines);
    // Susunod may have advanced already while the reply played.
    if (_step == from) await next();
  }

  // ---- Practice time ----
  void setPracticeTime(int hour, int minute) {
    _practiceHour = hour;
    _practiceMinute = minute;
    safeNotify();
  }

  Future<void> _savePractice() => _settings.update(
    (s) => s.copyWith(
      practiceHour: _practiceHour,
      practiceMinute: _practiceMinute,
    ),
  );

  // ---- Family number and names to mask ----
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

  // ---- Permissions ----
  Future<void> refreshPermissions() async {
    for (final p in AppPermission.values) {
      _permissionStates[p] = await _permissions.status(p);
    }
    if (_needsFix != null &&
        _permissionStates[_needsFix!] == PermissionState.granted) {
      _needsFix = null;
    }
    safeNotify();
  }

  /// Speaks the reason, then asks. If still not granted, explains the fix.
  Future<void> requestPermission(AppPermission permission) async {
    await say(reasonFor(permission));
    final state = await _permissions.request(permission);
    _permissionStates[permission] = state;
    if (state == PermissionState.granted) {
      _needsFix = null;
      safeNotify();
      unawaited(feedback.vibrate(FeedbackPattern.success));
    } else {
      _needsFix = permission;
      safeNotify();
      await say(
        ReplyTemplates.permissionDenied,
        pattern: FeedbackPattern.error,
      );
    }
  }

  Future<void> openPhoneSettings() => _permissions.openSettings();

  static String reasonFor(AppPermission permission) => switch (permission) {
    AppPermission.camera => ReplyTemplates.permissionCamera,
    AppPermission.microphone => ReplyTemplates.permissionMicrophone,
    AppPermission.notifications => ReplyTemplates.permissionNotifications,
    AppPermission.exactAlarms => ReplyTemplates.permissionExactAlarms,
    AppPermission.fullScreenAlerts => ReplyTemplates.permissionFullScreen,
    AppPermission.batteryExemption => ReplyTemplates.permissionBattery,
  };

  Future<bool> _ensurePermission(AppPermission permission) async {
    if (await _permissions.status(permission) == PermissionState.granted) {
      _permissionStates[permission] = PermissionState.granted;
      return true;
    }
    await requestPermission(permission);
    return _permissionStates[permission] == PermissionState.granted;
  }

  // ---- Finish ----
  /// Writes the schedules, the family number, the names to mask and the
  /// consent, and marks Setup done. Returns false if consent is missing.
  Future<bool> finish() async {
    if (!_consentAccepted) {
      await say(
        ReplyTemplates.setupConsentRequired,
        pattern: FeedbackPattern.error,
      );
      return false;
    }
    if (_finishing) return false;
    _finishing = true;
    safeNotify();
    try {
      final now = _clock.now();
      await _medicines.replaceSeniorSchedules(_schedules);
      final link = await _family.load();
      await _family.save(
        FamilyLink(
          memberName: _familyName,
          pairingId: link.pairingId,
          familyPhone: _familyPhone,
          seniorConsentDate: link.seniorConsentDate,
          familyConsentDate: link.familyConsentDate,
          sharedItems: link.sharedItems,
          urgentAlertEnabled:
              link.urgentAlertEnabled && _familyPhone.isNotEmpty,
          familyMayAddMedicine: link.familyMayAddMedicine,
        ),
      );
      final existingConsent = _settings.settings.consentDate;
      await _settings.update(
        (s) => s.copyWith(
          practiceHour: _practiceHour,
          practiceMinute: _practiceMinute,
          seniorName: _yourName.isEmpty ? s.seniorName : _yourName,
          namesToMask: {
            ...s.namesToMask,
            if (_yourName.isNotEmpty) _yourName,
            if (_familyName.isNotEmpty) _familyName,
          }.toList(),
          sharedPhone: _sharedPhone,
          lockMethod: _sharedPhone ? _lockMethod : LockMethod.none,
          consentDate: existingConsent ?? now,
          consentVersion: AppConfig.consentVersion,
          setupDone: true,
        ),
      );
      return true;
    } finally {
      _finishing = false;
      safeNotify();
    }
  }
}
