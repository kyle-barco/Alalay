import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../repositories/settings_repository.dart';
import '../services/ai/local_llm_service.dart';
import '../services/ai/null_local_llm_service.dart';
import '../services/feedback_service.dart';
import '../services/tts_service.dart';
import '../utils/logger.dart';

/// Outcome of a step or reset adjustment on a persisted setting.
enum SettingAdjustment { changed, atMin, atMax, unchanged, failed }

/// App-wide settings (text size, voice, vibration, language). Provided at
/// the app root because every screen reads text size and voice speed.
///
/// Every change is saved and immediately applied to the TTS engine and the
/// vibration service, so "every spoken reply" uses it (SU-03).
class SettingsController extends ChangeNotifier {
  SettingsController(
    this._repository,
    AppSettings initial,
    this._tts,
    this._feedback, {
    this._local = const NullLocalLlmService(),
  }) : _settings = initial {
    unawaited(_apply());
    unawaited(refreshModel());
  }

  final LocalLlmService _local;
  final SettingsRepository _repository;
  final TtsService _tts;
  final FeedbackService _feedback;
  AppSettings _settings;
  bool _disposed = false;

  AppSettings get settings => _settings;
  double get textScale => _settings.textSize;
  bool get setupDone => _settings.setupDone;

  /// Reloads from the database (after Setup or a wipe).
  Future<void> reload() async {
    _settings = await _repository.load();
    await _apply();
    _notify();
  }

  /// Saves any change made with [AppSettings.copyWith].
  Future<void> update(AppSettings Function(AppSettings current) change) async {
    final prev = _settings;
    final next = change(_settings);
    _settings = next;
    _notify();
    try {
      await _repository.save(next);
    } catch (_) {
      _settings = prev;
      _notify();
      rethrow;
    }
    await _apply();
  }

  Future<void> setTextSize(double value) => update(
    (s) => s.copyWith(
      textSize: value.clamp(AppSettings.minTextSize, AppSettings.maxTextSize),
    ),
  );

  Future<void> setSpeechRate(double value) => update(
    (s) => s.copyWith(
      speechRate: value.clamp(
        AppSettings.minSpeechRate,
        AppSettings.maxSpeechRate,
      ),
    ),
  );

  Future<void> setPitch(double value) => update(
    (s) => s.copyWith(
      pitch: value.clamp(AppSettings.minPitch, AppSettings.maxPitch),
    ),
  );

  Future<void> setVolume(double value) =>
      update((s) => s.copyWith(volume: value.clamp(0.0, 1.0)));

  Future<void> setVibration(bool enabled) =>
      update((s) => s.copyWith(vibrationEnabled: enabled));

  Future<void> setLanguage(AppLanguage language) =>
      update((s) => s.copyWith(language: language));

  /// Save by default with "Mali", or ask first.
  Future<void> setAutoSave(bool enabled) =>
      update((s) => s.copyWith(autoSave: enabled));

  /// "Gamitin ang online AI".
  Future<void> setOnlineAi(bool enabled) =>
      update((s) => s.copyWith(onlineAi: enabled));

  Future<void> setPracticeTime(int hour, int minute) =>
      update((s) => s.copyWith(practiceHour: hour, practiceMinute: minute));

  /// "Itsura ng app". Returns false (and keeps the old look) when the
  /// setting cannot be saved.
  Future<bool> setThemeMode(AppThemeMode mode) async {
    try {
      await update((s) => s.copyWith(themeMode: mode));
      return true;
    } on Object catch (e, st) {
      AppLogger.error('Theme mode not saved', e, st);
      return false;
    }
  }

  /// Steps through [presets] by [delta] (+1 or -1) from the nearest preset.
  Future<SettingAdjustment> _stepPreset({
    required List<double> presets,
    required double current,
    required int delta,
    required Future<void> Function(double value) save,
    required String label,
  }) async {
    final index = AppSettings.nearestPreset(presets, current);
    final nextIndex = (index + delta).clamp(0, presets.length - 1);
    if (nextIndex == index) {
      return delta > 0 ? SettingAdjustment.atMax : SettingAdjustment.atMin;
    }
    try {
      await save(presets[nextIndex]);
      return SettingAdjustment.changed;
    } on Object catch (e, st) {
      AppLogger.error('$label not saved', e, st);
      return SettingAdjustment.failed;
    }
  }

  /// Resets a numeric setting to [target].
  Future<SettingAdjustment> _resetValue({
    required double current,
    required double target,
    required Future<void> Function(double value) save,
    required String label,
  }) async {
    if ((current - target).abs() < 0.001) return SettingAdjustment.unchanged;
    try {
      await save(target);
      return SettingAdjustment.changed;
    } on Object catch (e, st) {
      AppLogger.error('$label reset not saved', e, st);
      return SettingAdjustment.failed;
    }
  }

  /// Steps text size through [AppSettings.textPresets] (0.85 -> 1.0 -> 1.4).
  Future<SettingAdjustment> stepTextSize(int delta) => _stepPreset(
    presets: AppSettings.textPresets,
    current: _settings.textSize,
    delta: delta,
    save: setTextSize,
    label: 'Text size',
  );

  /// Restores text size to [AppSettings.defaultTextSize].
  Future<SettingAdjustment> resetTextSize() => _resetValue(
    current: _settings.textSize,
    target: AppSettings.defaultTextSize,
    save: setTextSize,
    label: 'Text size',
  );

  /// Steps TTS volume through [AppSettings.volumePresets] (0.4 -> 0.7 -> 1.0).
  Future<SettingAdjustment> stepVolume(int delta) => _stepPreset(
    presets: AppSettings.volumePresets,
    current: _settings.volume,
    delta: delta,
    save: setVolume,
    label: 'TTS volume',
  );

  /// Restores TTS volume to [AppSettings.defaultVolume].
  Future<SettingAdjustment> resetVolume() => _resetValue(
    current: _settings.volume,
    target: AppSettings.defaultVolume,
    save: setVolume,
    label: 'TTS volume',
  );

  /// Steps TTS speech rate through [AppSettings.speechRatePresets] (0.3 -> 0.45 -> 0.6).
  Future<SettingAdjustment> stepSpeechRate(int delta) => _stepPreset(
    presets: AppSettings.speechRatePresets,
    current: _settings.speechRate,
    delta: delta,
    save: setSpeechRate,
    label: 'TTS speech rate',
  );

  /// Restores TTS speech rate to [AppSettings.defaultSpeechRate].
  Future<SettingAdjustment> resetSpeechRate() => _resetValue(
    current: _settings.speechRate,
    target: AppSettings.defaultSpeechRate,
    save: setSpeechRate,
    label: 'TTS speech rate',
  );

  // ---- "Offline na Lai": the on-device model (CH-10) ----

  bool _modelInstalled = false;
  bool _modelBusy = false;
  double _modelProgress = 0;
  bool _modelFailed = false;

  /// False when this build has no model URL: the Settings row is hidden.
  bool get modelAvailable => _local.available;
  bool get modelInstalled => _modelInstalled;
  bool get modelDownloading => _modelBusy;

  /// 0.0 to 1.0 while [modelDownloading].
  double get modelProgress => _modelProgress;

  /// The last download or removal failed (cleared by the next try).
  bool get modelFailed => _modelFailed;

  Future<void> refreshModel() async {
    final installed = await _local.installed();
    if (installed == _modelInstalled) return;
    _modelInstalled = installed;
    _notify();
  }

  /// Downloads the model. Returns false (and sets [modelFailed]) on failure.
  Future<bool> downloadModel() async {
    if (_modelBusy || !_local.available) return false;
    _modelBusy = true;
    _modelFailed = false;
    _modelProgress = 0;
    _notify();
    var ok = false;
    try {
      ok = await _local.download(
        onProgress: (p) {
          _modelProgress = p;
          _notify();
        },
      );
    } catch (e, st) {
      AppLogger.error('Offline model download failed', e, st);
    }
    _modelBusy = false;
    _modelInstalled = ok;
    _modelFailed = !ok;
    _notify();
    return ok;
  }

  void cancelModelDownload() => _local.cancelDownload();

  Future<void> removeModel() async {
    if (_modelBusy) return;
    await _local.remove();
    _modelFailed = false;
    await refreshModel();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> _apply() async {
    _feedback.enabled = _settings.vibrationEnabled;
    await _tts.applySettings(_settings);
  }
}
