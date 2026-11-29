import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../repositories/settings_repository.dart';
import '../services/feedback_service.dart';
import '../services/tts_service.dart';
import '../utils/logger.dart';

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
    this._feedback,
  ) : _settings = initial {
    unawaited(_apply());
  }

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
    final next = change(_settings);
    await _repository.save(next);
    _settings = next;
    await _apply();
    _notify();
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
