import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/app_settings.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/permission_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/reply_templates.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// The short Setup, in order: only what the phone needs before Lai can see,
/// talk and listen. The personal tasks (medicines, family, practice time,
/// phone lock) are Home cards afterwards (SetupTaskController).
enum SetupStep {
  language,
  permissions,
  reading,
  listening,
  downloads,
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

/// Runs the short Setup. Settings such as text size and voice apply live
/// (so the senior sees and hears the result at once); consent is written in
/// [finish].
class SetupController extends ChangeNotifier with SpokenReplyMixin {
  SetupController({
    required SettingsController settings,
    required this.tts,
    required this.feedback,
    required this._speech,
    required this._permissions,
    required this._clock,
  }) : _settings = settings {
    _consentAccepted = settings.settings.hasConsent;
  }

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;

  final SettingsController _settings;
  final SpeechService _speech;
  final PermissionService _permissions;
  final Clock _clock;

  /// Text sizes offered by the reading check, smallest first.
  static const List<double> readingOptions = AppSettings.textPresets;

  static const double volumeStep = 0.2;
  static const double rateStep = 0.05;
  static const double pitchStep = 0.1;

  SetupStep _step = SetupStep.language;
  bool _consentAccepted = false;
  double? _chosenTextSize;
  VoiceCheckResult _voice = const VoiceCheckResult();
  bool _testingSpeech = false;
  String _heard = '';
  final Map<AppPermission, PermissionState> _permissionStates = {};
  AppPermission? _needsFix;
  AppPermission? _requesting;
  final List<AppPermission> _queued = [];
  bool _draining = false;
  bool _finishing = false;
  bool _started = false;

  // ---- State read by the view ----
  SetupStep get step => _step;

  /// The number shown as "Hakbang n sa 5"; the welcome and the last screen
  /// carry no number.
  static const Map<SetupStep, int> _numbers = {
    SetupStep.permissions: 1,
    SetupStep.reading: 2,
    SetupStep.listening: 3,
    SetupStep.downloads: 4,
    SetupStep.consent: 5,
  };

  int get stepNumber => _numbers[_step] ?? 0;
  int get stepCount => _numbers.length;
  bool get isNumbered => stepNumber > 0;
  bool get isFirstStep => _step == SetupStep.values.first;
  AppSettings get settings => _settings.settings;
  bool get consentAccepted => _consentAccepted;
  double? get chosenTextSize => _chosenTextSize;

  VoiceCheckResult get voice => _voice;
  bool get testingSpeech => _testingSpeech;
  String get heard => _heard;
  PermissionState? permissionState(AppPermission p) => _permissionStates[p];
  AppPermission? get needsFix => _needsFix;

  /// The permission being asked right now.
  AppPermission? get requesting => _requesting;

  /// Being asked now or waiting its turn; its checkbox shows a spinner.
  bool isPending(AppPermission p) => _requesting == p || _queued.contains(p);
  bool get finishing => _finishing;

  /// Whether "Ituloy" is allowed on the current step.
  bool get canProceed => switch (_step) {
    SetupStep.consent => _consentAccepted,
    SetupStep.permissions => requiredPermissionsGranted,
    SetupStep.done => false,
    _ => true,
  };

  /// Setup cannot finish without consent.
  bool get canFinish => _consentAccepted && !_finishing;

  /// Whether the yellow bottom button is enabled. On the permissions step it
  /// stays gray until every required permission is granted; on the consent
  /// step it stays tappable so a tap can speak why it cannot go on.
  bool get forwardEnabled => switch (_step) {
    SetupStep.done => canFinish,
    SetupStep.permissions => requiredPermissionsGranted && !_finishing,
    _ => !_finishing,
  };

  // ---- Navigation ----

  /// Clears every answer so Setup can run again (after "Burahin lahat").
  void reset() {
    final s = _settings.settings;
    _step = SetupStep.language;
    _consentAccepted = s.hasConsent;
    _chosenTextSize = null;
    _voice = const VoiceCheckResult();
    _heard = '';
    _permissionStates.clear();
    _needsFix = null;
    _requesting = null;
    _queued.clear();
    _started = false;
    safeNotify();
  }

  /// Speaks the first prompt.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    safeNotify();
    await _announceStep();
  }

  Future<void> next() async {
    if (!canProceed) {
      if (_step == SetupStep.consent) {
        await say(
          ReplyTemplates.setupConsentRequired,
          pattern: FeedbackPattern.error,
        );
      } else if (_step == SetupStep.permissions) {
        await say(
          ReplyTemplates.setupPermissionsRequired,
          pattern: FeedbackPattern.error,
        );
      }
      return;
    }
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
    SetupStep.downloads => ReplyTemplates.setupDownloads,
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

  // ---- Reading check ----
  /// The senior taps the smallest line they can read.
  Future<void> chooseTextSize(double size) async {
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
      final support = await _speech.checkFilipinoSupport();
      _voice = _voice.copyWith(
        filipinoRecognizer: support.supported,
        offlinePack: support.offlineInstalled,
      );
      safeNotify();
    }
  }

  /// Tests Filipino speech recognition. Uses on-device recognition when the
  /// offline pack is installed or unknown (to probe SU-08), and online
  /// recognition when the offline pack is known to be absent.
  Future<void> testSpeech() async {
    if (_testingSpeech) return;
    if (!await _ensurePermission(AppPermission.microphone)) return;
    _testingSpeech = true;
    _heard = '';
    safeNotify();
    try {
      if (_voice.offlinePack == null) {
        final support = await _speech.checkFilipinoSupport();
        _voice = _voice.copyWith(
          filipinoRecognizer: _voice.filipinoRecognizer ?? support.supported,
          offlinePack: support.offlineInstalled,
        );
        safeNotify();
      }
      final useOnDevice = _voice.offlinePack != false;
      await say(ReplyTemplates.speechTestPrompt);
      // Allow TTS audio HAL buffer and speaker echo to fully decay before
      // opening the microphone so the recognizer does not hear itself.
      await tts.stop();
      await Future<void>.delayed(const Duration(milliseconds: 800));
      final result = await _speech.listenOnce(
        localeId: settings.language.speechLocale,
        onDevice: useOnDevice,
        onPartial: (text) {
          _heard = text;
          safeNotify();
        },
      );
      _testingSpeech = false;
      final ranOnDevice = result.usedOnDevice || useOnDevice;
      if (result.languageUnavailable) {
        if (ranOnDevice) {
          _voice = _voice.copyWith(offlinePack: false);
          safeNotify();
          await say(
            ReplyTemplates.speechPackMissing,
            pattern: FeedbackPattern.error,
          );
        } else {
          safeNotify();
          await say(
            ReplyTemplates.speechNotHeard,
            pattern: FeedbackPattern.error,
          );
        }
      } else if (result.isNetworkError) {
        safeNotify();
        await say(
          ReplyTemplates.speechPackMissing,
          pattern: FeedbackPattern.error,
        );
      } else if (result.hasText) {
        _heard = result.text;
        _voice = _voice.copyWith(
          filipinoRecognizer: true,
          offlinePack: ranOnDevice ? true : _voice.offlinePack,
        );
        safeNotify();
        await say(
          ReplyTemplates.speechTestHeard(result.text),
          pattern: FeedbackPattern.success,
        );
      } else if (result.timedOut) {
        safeNotify();
        await say(
          ReplyTemplates.stillThere(settings.language),
          pattern: FeedbackPattern.error,
        );
      } else {
        safeNotify();
        await say(
          ReplyTemplates.speechNotHeard,
          pattern: FeedbackPattern.error,
        );
      }
    } finally {
      if (_testingSpeech) {
        _testingSpeech = false;
        safeNotify();
      }
    }
  }

  // ---- Permissions ----

  /// Without these, reminders do not ring and Lai cannot hear the senior,
  /// so the permissions step cannot be passed until all are granted.
  static const Set<AppPermission> requiredPermissions = {
    AppPermission.microphone,
    AppPermission.notifications,
    AppPermission.exactAlarms,
    AppPermission.batteryExemption,
  };

  /// The order shown on the permissions step: required ones first.
  static const List<AppPermission> permissionOrder = [
    AppPermission.microphone,
    AppPermission.notifications,
    AppPermission.exactAlarms,
    AppPermission.batteryExemption,
    AppPermission.camera,
    AppPermission.fullScreenAlerts,
  ];

  static bool isRequired(AppPermission p) => requiredPermissions.contains(p);

  /// The rows the permissions step shows: [permissionOrder] without the
  /// ones this phone does not have (on an iPhone: exact alarms, battery and
  /// full-screen alerts, which are Android-only).
  List<AppPermission> get shownPermissions =>
      permissionOrder.where(_permissions.appliesHere).toList();

  bool isGranted(AppPermission p) =>
      _permissionStates[p] == PermissionState.granted;

  bool get requiredPermissionsGranted =>
      requiredPermissions.where(_permissions.appliesHere).every(isGranted);

  /// A tap on a permission row. Rows can be tapped one after another
  /// without waiting: Android shows one permission popup at a time, so the
  /// taps queue and are asked in turn, each spinning until answered. A
  /// granted one cannot be taken back from inside the app; a blocked one
  /// can only be changed in the phone's Settings.
  Future<void> togglePermission(AppPermission p) async {
    if (isGranted(p) || isPending(p)) return;
    if (_permissionStates[p] == PermissionState.blocked) {
      if (!_draining) await openPhoneSettings();
      return;
    }
    _queued.add(p);
    safeNotify();
    if (_draining) return;
    _draining = true;
    try {
      while (_queued.isNotEmpty) {
        await requestPermission(_queued.removeAt(0));
      }
    } finally {
      _draining = false;
    }
  }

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

  /// Speaks the reason and asks at once (the reason keeps playing over the
  /// popup, so the popup is not held back). If still not granted, explains
  /// the fix.
  Future<void> requestPermission(AppPermission permission) async {
    _requesting = permission;
    safeNotify();
    final PermissionState state;
    try {
      unawaited(say(reasonFor(permission)));
      state = await _permissions.request(permission);
    } finally {
      _requesting = null;
    }
    _permissionStates[permission] = state;
    if (state == PermissionState.granted) {
      _needsFix = null;
      safeNotify();
      unawaited(feedback.vibrate(FeedbackPattern.success));
    } else if (state == PermissionState.blocked && _queued.isEmpty) {
      // Android no longer shows the popup for this permission ("Don't
      // allow" was chosen before), so a tap would do nothing visible. Say
      // so and open AlalAi's page in Settings; the box updates on return.
      _needsFix = permission;
      safeNotify();
      await say(
        ReplyTemplates.permissionBlocked,
        pattern: FeedbackPattern.error,
      );
      await openPhoneSettings();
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
  /// Writes the consent and marks Setup done. Returns false if consent is
  /// missing.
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
      final existingConsent = _settings.settings.consentDate;
      await _settings.update(
        (s) => s.copyWith(
          consentDate: existingConsent ?? now,
          consentVersion: AppConfig.consentVersion,
          setupDone: true,
        ),
      );
      return true;
    } catch (e) {
      await say(ReplyTemplates.settingNotSaved, pattern: FeedbackPattern.error);
      return false;
    } finally {
      _finishing = false;
      safeNotify();
    }
  }
}
