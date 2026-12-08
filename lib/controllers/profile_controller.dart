  import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/family_link.dart';
import '../models/validation_exception.dart';
import '../repositories/family_repository.dart';
import '../repositories/settings_repository.dart';
import '../services/feedback_service.dart';
import '../services/notification_service.dart';
import '../services/privacy/lock_service.dart';
import '../services/tts_service.dart';
import '../utils/reply_templates.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// Steps of "Burahin lahat", which needs two confirmations.
enum EraseStep { none, first, second }

/// Profile: comfort settings, the online-AI and auto-save switches, the
/// family number, the privacy text, "Burahin lahat", and the hidden
/// researcher gesture.
class ProfileController extends ChangeNotifier with SpokenReplyMixin {
  ProfileController({
    required this._settings,
    required this._settingsRepository,
    required this._family,
    required this._lock,
    required this._notifications,
    required this.tts,
    required this.feedback,
  });

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;
  final SettingsController _settings;
  final SettingsRepository _settingsRepository;
  final FamilyRepository _family;
  final LockService _lock;
  final NotificationService _notifications;

  /// Taps on the version label that open the researcher screen.
  static const int researcherTaps = 7;

  static const double textStep = 0.15;
  static const double rateStep = 0.05;
  static const double pitchStep = 0.1;

  FamilyLink _link = const FamilyLink();
  EraseStep _erase = EraseStep.none;
  String? _phoneError;
  int _versionTaps = 0;
  bool _unlocked = false;
  bool? _fingerprintAvailable;

  AppSettings get settings => _settings.settings;
  FamilyLink get family => _link;
  EraseStep get eraseStep => _erase;
  String? get phoneError => _phoneError;
  bool get locked => _settings.settings.needsLock && !_unlocked;
  bool get canUseFingerprint =>
      _settings.settings.lockMethod == LockMethod.fingerprint &&
      (_fingerprintAvailable ?? false);

  Future<void> load() async {
    if (locked) {
      _fingerprintAvailable ??= await _lock.canUseFingerprint();
      safeNotify();
      return;
    }
    _link = await _family.load();
    safeNotify();
  }

  Future<bool> unlockWithFingerprint() async {
    final ok = await _lock.authenticate(ReplyTemplates.locked);
    return _afterUnlock(ok);
  }

  Future<bool> unlockWithPin(String pin) async =>
      _afterUnlock(await _lock.checkPin(pin));

  Future<bool> _afterUnlock(bool ok) async {
    if (!ok) {
      await say(ReplyTemplates.unlockFailed, pattern: FeedbackPattern.error);
      return false;
    }
    _unlocked = true;
    await load();
    return true;
  }

  /// Locks again when the senior leaves Pamilya/Settings or the app.
  void relock({bool notify = true}) {
    if (!_settings.settings.needsLock || !_unlocked) return;
    _unlocked = false;
    _erase = EraseStep.none;
    _link = const FamilyLink();
    if (notify) safeNotify();
  }

  // ---- Comfort settings ----
  Future<void> biggerText() =>
      _settings.setTextSize(settings.textSize + textStep);
  Future<void> smallerText() =>
      _settings.setTextSize(settings.textSize - textStep);

  Future<void> fasterVoice() async {
    await _settings.setSpeechRate(settings.speechRate + rateStep);
    await say(ReplyTemplates.listeningSample);
  }

  Future<void> slowerVoice() async {
    await _settings.setSpeechRate(settings.speechRate - rateStep);
    await say(ReplyTemplates.listeningSample);
  }

  Future<void> higherPitch() async {
    await _settings.setPitch(settings.pitch + pitchStep);
    await say(ReplyTemplates.listeningSample);
  }

  Future<void> lowerPitch() async {
    await _settings.setPitch(settings.pitch - pitchStep);
    await say(ReplyTemplates.listeningSample);
  }

  // ---- Three-step presets (Settings) ----

  int get textPreset =>
      AppSettings.nearestPreset(AppSettings.textPresets, settings.textSize);
  int get ratePreset => AppSettings.nearestPreset(
    AppSettings.speechRatePresets,
    settings.speechRate,
  );
  int get pitchPreset =>
      AppSettings.nearestPreset(AppSettings.pitchPresets, settings.pitch);

  /// The emergency size stretches every screen, so it waits for an Oo.
  Future<void> setTextPreset(int i) async {
    final size = AppSettings.textPresets[i];
    if (size == AppSettings.emergencyTextSize) {
      _pendingEmergencyText = true;
      safeNotify();
      await say(
        ReplyTemplates.largestTextConfirm,
        // A yes/no question; the long urgent buzz stays for real alerts.
        pattern: FeedbackPattern.confirm,
      );
      return;
    }
    _pendingEmergencyText = false;
    safeNotify();
    await _settings.setTextSize(size);
  }

  bool _pendingEmergencyText = false;

  /// The emergency text size was tapped and waits for Oo / Hindi.
  bool get pendingEmergencyText => _pendingEmergencyText;

  Future<void> confirmEmergencyText() async {
    if (!_pendingEmergencyText) return;
    _pendingEmergencyText = false;
    safeNotify();
    await _settings.setTextSize(AppSettings.emergencyTextSize);
    await say(
      ReplyTemplates.setupReadingChosen,
      pattern: FeedbackPattern.success,
    );
  }

  void cancelEmergencyText() {
    _pendingEmergencyText = false;
    safeNotify();
  }

  Future<void> setRatePreset(int i) async {
    await _settings.setSpeechRate(AppSettings.speechRatePresets[i]);
    await say(ReplyTemplates.listeningSample);
  }

  Future<void> setPitchPreset(int i) async {
    await _settings.setPitch(AppSettings.pitchPresets[i]);
    await say(ReplyTemplates.listeningSample);
  }

  /// "Itsura ng app": Sistema, Maliwanag or Madilim.
  Future<void> setThemeMode(AppThemeMode mode) async {
    final saved = await _settings.setThemeMode(mode);
    if (!saved) {
      await say(ReplyTemplates.settingNotSaved, pattern: FeedbackPattern.error);
    }
  }

  Future<void> setVibration(bool on) => _settings.setVibration(on);
  Future<void> setAutoSave(bool on) => _settings.setAutoSave(on);
  Future<void> setOnlineAi(bool on) => _settings.setOnlineAi(on);
  Future<void> setPracticeTime(int hour, int minute) =>
      _settings.setPracticeTime(hour, minute);

  /// Saves the family number (empty removes it).
  Future<bool> saveFamilyPhone(String phone) async {
    if (locked) {
      await say(ReplyTemplates.locked, pattern: FeedbackPattern.error);
      return false;
    }
    final trimmed = phone.trim();
    if (trimmed.isNotEmpty && !AppSettings.isValidPhone(trimmed)) {
      _phoneError = ReplyTemplates.invalidPhone;
      safeNotify();
      await say(ReplyTemplates.invalidPhone, pattern: FeedbackPattern.error);
      return false;
    }
    try {
      _link = await _family.save(
        FamilyLink(
          memberName: _link.memberName,
          pairingId: _link.pairingId,
          familyPhone: trimmed,
          seniorConsentDate: _link.seniorConsentDate,
          familyConsentDate: _link.familyConsentDate,
          sharedItems: _link.sharedItems,
          urgentAlertEnabled: _link.urgentAlertEnabled && trimmed.isNotEmpty,
          familyMayAddMedicine: _link.familyMayAddMedicine,
        ),
      );
    } on ValidationException {
      _phoneError = ReplyTemplates.invalidPhone;
      safeNotify();
      return false;
    }
    _phoneError = null;
    safeNotify();
    await say(ReplyTemplates.saved, pattern: FeedbackPattern.success);
    return true;
  }

  /// "Tawagan ang pamilya" and the urgent alert need a saved number; this
  /// turns the urgent alert on or off (FamilyLink.urgentAlertEnabled).
  Future<void> setUrgentAlert(bool on) async {
    if (locked) {
      await say(ReplyTemplates.locked, pattern: FeedbackPattern.error);
      return;
    }
    final phone = _link.familyPhone ?? '';
    if (on && phone.isEmpty) {
      await say(
        ReplyTemplates.noFamilyPhoneYet,
        pattern: FeedbackPattern.error,
      );
      return;
    }
    try {
      _link = await _family.save(
        FamilyLink(
          memberName: _link.memberName,
          pairingId: _link.pairingId,
          familyPhone: _link.familyPhone,
          seniorConsentDate: _link.seniorConsentDate,
          familyConsentDate: _link.familyConsentDate,
          sharedItems: _link.sharedItems,
          urgentAlertEnabled: on,
          familyMayAddMedicine: _link.familyMayAddMedicine,
        ),
      );
    } on ValidationException {
      await say(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
      return;
    }
    safeNotify();
  }

  // ---- Burahin lahat (two confirmations) ----

  Future<void> startErase() async {
    if (locked) {
      await say(ReplyTemplates.locked, pattern: FeedbackPattern.error);
      return;
    }
    _erase = EraseStep.first;
    safeNotify();
    await say(ReplyTemplates.eraseConfirm1, pattern: FeedbackPattern.confirm);
  }

  /// "Oo" to the current question. Returns true once everything is erased;
  /// the view then opens Setup.
  Future<bool> confirmErase() async {
    if (locked) return false;
    switch (_erase) {
      case EraseStep.none:
        return false;
      case EraseStep.first:
        _erase = EraseStep.second;
        safeNotify();
        await say(
          ReplyTemplates.eraseConfirm2,
          pattern: FeedbackPattern.confirm,
        );
        return false;
      case EraseStep.second:
        await _settingsRepository.eraseAllData();
        // Scheduled alarms are not rows: without this they keep ringing
        // with the old medicine names until Setup is finished.
        await _notifications.cancel(await _notifications.pendingIds());
        await _lock.clearPin();
        await _settings.reload();
        _link = const FamilyLink();
        _erase = EraseStep.none;
        safeNotify();
        await say(ReplyTemplates.erased, pattern: FeedbackPattern.success);
        return true;
    }
  }

  Future<void> cancelErase() async {
    if (_erase == EraseStep.none) return;
    _erase = EraseStep.none;
    safeNotify();
    await say(ReplyTemplates.unchanged);
  }

  // ---- Hidden researcher screen ----

  /// Counts taps on the version label. True on the seventh tap.
  bool tapVersion() {
    _versionTaps++;
    if (_versionTaps >= researcherTaps) {
      _versionTaps = 0;
      return true;
    }
    return false;
  }
}
