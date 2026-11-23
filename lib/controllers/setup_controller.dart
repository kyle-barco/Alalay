import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/app_settings.dart';
import '../models/medicine_entry.dart';
import '../models/validation_exception.dart';
import '../repositories/reminder_repository.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/permission_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/reply_templates.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// The Setup steps, in order.
enum SetupStep {
  language, // SU-01
  consent, // SU-06
  reading, // SU-02
  listening, // SU-03
  voiceCheck, // SU-08
  medicines, // SU-04
  practiceFamily, // SU-05
  permissions, // SU-07
  done,
}

/// Result of the Filipino voice / speech pack check (SU-08).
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
/// (so the senior sees and hears the result at once); the medicine schedule
/// and consent are written together in [finish].
class SetupController extends ChangeNotifier with SpokenReplyMixin {
  SetupController({
    required SettingsController settings,
    required this._reminders,
    required this.tts,
    required this.feedback,
    required this._speech,
    required this._permissions,
    required this._clock,
  }) : _settings = settings {
    final s = settings.settings;
    _practiceHour = s.practiceHour;
    _practiceMinute = s.practiceMinute;
    _familyPhone = s.familyPhone ?? '';
    _consentAccepted = s.hasConsent;
  }

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;

  final SettingsController _settings;
  final ReminderRepository _reminders;
  final SpeechService _speech;
  final PermissionService _permissions;
  final Clock _clock;

  /// Text sizes offered by the reading check, largest first.
  static const List<double> readingOptions = [2.2, 1.9, 1.6, 1.3, 1.0];

  static const double volumeStep = 0.2;
  static const double rateStep = 0.05;
  static const double pitchStep = 0.1;

  SetupStep _step = SetupStep.language;
  bool _consentAccepted = false;
  double? _chosenTextSize;
  VoiceCheckResult _voice = const VoiceCheckResult();
  bool _testingSpeech = false;
  String _heard = '';
  final List<MedicineEntry> _medicines = [];
  MedicineEntry? _pendingMedicine;
  String? _medicineError;
  int _practiceHour = 9;
  int _practiceMinute = 0;
  String _familyPhone = '';
  String? _phoneError;
  final Map<AppPermission, PermissionState> _permissionStates = {};
  AppPermission? _needsFix;
  bool _finishing = false;
  bool _started = false;

  // ---- State read by the view ----
  SetupStep get step => _step;
  int get stepNumber => _step.index + 1;
  int get stepCount => SetupStep.values.length;
  bool get isFirstStep => _step == SetupStep.values.first;
  AppSettings get settings => _settings.settings;
  bool get consentAccepted => _consentAccepted;
  double? get chosenTextSize => _chosenTextSize;
  VoiceCheckResult get voice => _voice;
  bool get testingSpeech => _testingSpeech;
  String get heard => _heard;
  List<MedicineEntry> get medicines => List.unmodifiable(_medicines);
  MedicineEntry? get pendingMedicine => _pendingMedicine;
  String? get medicineError => _medicineError;
  int get practiceHour => _practiceHour;
  int get practiceMinute => _practiceMinute;
  String get familyPhone => _familyPhone;
  String? get phoneError => _phoneError;
  PermissionState? permissionState(AppPermission p) => _permissionStates[p];
  AppPermission? get needsFix => _needsFix;
  bool get finishing => _finishing;

  /// Whether "Ituloy" is allowed on the current step.
  bool get canProceed => switch (_step) {
    SetupStep.consent => _consentAccepted,
    SetupStep.medicines => _pendingMedicine == null,
    SetupStep.practiceFamily => AppSettings.isValidPhone(_familyPhone),
    SetupStep.done => false,
    _ => true,
  };

  /// Setup cannot finish without consent (SU-06).
  bool get canFinish => _consentAccepted && !_finishing;

  // ---- Navigation ----

  /// Loads any existing medicine schedule and speaks the first prompt.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    final existing = await _reminders.medicineSchedule();
    _medicines
      ..clear()
      ..addAll(MedicineEntry.fromReminders(existing));
    safeNotify();
    await _announceStep();
  }

  Future<void> next() async {
    if (!canProceed) {
      if (_step == SetupStep.consent) {
        await say(ReplyTemplates.setupConsentRequired,
            pattern: FeedbackPattern.error);
      } else if (_step == SetupStep.practiceFamily) {
        _phoneError = ReplyTemplates.invalidPhone;
        await say(ReplyTemplates.invalidPhone, pattern: FeedbackPattern.error);
      }
      return;
    }
    if (_step == SetupStep.practiceFamily) await _savePracticeAndPhone();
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
    SetupStep.reading => ReplyTemplates.setupReading,
    SetupStep.listening => ReplyTemplates.setupListening,
    SetupStep.voiceCheck => ReplyTemplates.setupVoiceCheck,
    SetupStep.medicines => ReplyTemplates.setupMedicines,
    SetupStep.practiceFamily => ReplyTemplates.setupPracticeFamily,
    SetupStep.permissions => ReplyTemplates.setupPermissions,
    SetupStep.done => ReplyTemplates.setupDone,
  });

  // ---- SU-01 language ----
  Future<void> chooseLanguage(AppLanguage language) async {
    await _settings.setLanguage(language);
    safeNotify();
  }

  // ---- SU-06 consent ----
  void setConsent(bool accepted) {
    _consentAccepted = accepted;
    safeNotify();
  }

  // ---- SU-02 reading check ----
  /// The senior taps the smallest line they can read.
  Future<void> chooseTextSize(double size) async {
    _chosenTextSize = size;
    await _settings.setTextSize(size);
    await say(ReplyTemplates.setupReadingChosen, pattern: FeedbackPattern.success);
  }

  // ---- SU-03 listening check ----
  Future<void> playSample() =>
      say(ReplyTemplates.listeningSample);

  Future<void> louder() => _adjust(
    (s) => _settings.setVolume(s.volume + volumeStep),
  );
  Future<void> softer() => _adjust(
    (s) => _settings.setVolume(s.volume - volumeStep),
  );
  Future<void> faster() => _adjust(
    (s) => _settings.setSpeechRate(s.speechRate + rateStep),
  );
  Future<void> slower() => _adjust(
    (s) => _settings.setSpeechRate(s.speechRate - rateStep),
  );
  Future<void> higherPitch() => _adjust(
    (s) => _settings.setPitch(s.pitch + pitchStep),
  );
  Future<void> lowerPitch() => _adjust(
    (s) => _settings.setPitch(s.pitch - pitchStep),
  );

  Future<void> _adjust(Future<void> Function(AppSettings s) change) async {
    await change(_settings.settings);
    safeNotify();
    await playSample();
  }

  // ---- SU-08 voice and speech pack check ----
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
  /// error means the offline Filipino pack is missing. This doubles as
  /// speaking practice during Setup.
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
      await say(ReplyTemplates.speechPackMissing, pattern: FeedbackPattern.error);
    } else if (result.hasText) {
      _heard = result.text;
      _voice = _voice.copyWith(offlinePack: true);
      safeNotify();
      await say(ReplyTemplates.speechTestHeard(result.text),
          pattern: FeedbackPattern.success);
    } else {
      safeNotify();
      await say(ReplyTemplates.speechNotHeard, pattern: FeedbackPattern.error);
    }
  }

  // ---- SU-04 medicines (names and times only, never doses) ----
  /// Validates a new medicine and asks the repeat-back question (CC-03).
  Future<bool> proposeMedicine(String name, List<DailyTime> times) async {
    final entry = MedicineEntry(name: name, times: times);
    try {
      entry.validate();
    } on ValidationException catch (e) {
      _medicineError = e.field == 'name' && dosePattern.hasMatch(name)
          ? ReplyTemplates.medicineDoseRejected
          : ReplyTemplates.medicineNeedsNameAndTime;
      safeNotify();
      await say(_medicineError!, pattern: FeedbackPattern.error);
      return false;
    }
    _medicineError = null;
    _pendingMedicine = entry;
    safeNotify();
    await say(pendingMedicineQuestion!, pattern: FeedbackPattern.confirm);
    return true;
  }

  /// "Itatala ko po: Losartan, tuwing 8:00 ng umaga. Tama po ba?"
  String? get pendingMedicineQuestion {
    final entry = _pendingMedicine;
    if (entry == null) return null;
    return ReplyTemplates.confirmMedicine(entry.name, [
      for (final t in entry.times)
        ReplyTemplates.clockPhrase(DateTime(2000, 1, 1, t.hour, t.minute)),
    ]);
  }

  /// "Oo": keep the medicine (written to the database in [finish]).
  Future<void> confirmMedicine() async {
    final entry = _pendingMedicine;
    if (entry == null) return;
    _medicines.removeWhere(
      (m) => m.name.toLowerCase() == entry.name.toLowerCase(),
    );
    _medicines.add(entry);
    _pendingMedicine = null;
    safeNotify();
    await say(ReplyTemplates.saved, pattern: FeedbackPattern.success);
  }

  /// "Hindi": discard the proposed medicine.
  Future<void> rejectMedicine() async {
    _pendingMedicine = null;
    safeNotify();
    await say(ReplyTemplates.cancelled);
  }

  void removeMedicine(MedicineEntry entry) {
    _medicines.remove(entry);
    safeNotify();
  }

  // ---- SU-05 practice time and family number ----
  void setPracticeTime(int hour, int minute) {
    _practiceHour = hour;
    _practiceMinute = minute;
    safeNotify();
  }

  void setFamilyPhone(String phone) {
    _familyPhone = phone.trim();
    if (AppSettings.isValidPhone(_familyPhone)) _phoneError = null;
    safeNotify();
  }

  Future<void> _savePracticeAndPhone() => _settings.update(
    (s) => s.copyWith(
      practiceHour: _practiceHour,
      practiceMinute: _practiceMinute,
      familyPhone: _familyPhone,
    ),
  );

  // ---- SU-07 permissions ----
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
      await say(ReplyTemplates.permissionDenied, pattern: FeedbackPattern.error);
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
  /// Writes the medicine schedule and consent, and marks Setup done.
  /// Returns false if consent is missing (SU-06).
  Future<bool> finish() async {
    if (!_consentAccepted) {
      await say(ReplyTemplates.setupConsentRequired,
          pattern: FeedbackPattern.error);
      return false;
    }
    if (_finishing) return false;
    _finishing = true;
    safeNotify();
    try {
      final now = _clock.now();
      await _reminders.replaceMedicineSchedule([
        for (final m in _medicines) ...m.toReminders(now),
      ]);
      final existingConsent = _settings.settings.consentDate;
      await _settings.update(
        (s) => s.copyWith(
          practiceHour: _practiceHour,
          practiceMinute: _practiceMinute,
          familyPhone: _familyPhone,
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
