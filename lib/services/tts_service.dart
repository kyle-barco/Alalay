import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import '../models/app_settings.dart';
import '../utils/logger.dart';

/// Word being spoken, as offsets into the text (for caption highlighting).
class TtsProgress {
  const TtsProgress({
    required this.text,
    required this.start,
    required this.end,
  });

  final String text;
  final int start;
  final int end;
}

/// Text-to-speech. Abstract so controller tests can use a fake.
abstract class TtsService {
  /// Applies the language, rate, pitch and volume from Setup / Settings.
  Future<void> applySettings(AppSettings settings);

  /// Speaks [text] and completes when speech ends (or is stopped).
  /// [slower] plays it once at a reduced rate ("Mas mabagal").
  Future<void> speak(String text, {bool slower = false});

  Future<void> stop();

  /// Word-progress events while speaking. Some voices send none or uneven
  /// events; captions then fall back to sentence-level highlighting.
  Stream<TtsProgress> get progress;

  /// True when a Filipino voice is installed on the phone (SU-08).
  Future<bool> isFilipinoVoiceAvailable();
}

/// Uses the phone's own TTS engine (Google Speech Services on most phones).
class FlutterTtsService implements TtsService {
  FlutterTtsService([FlutterTts? tts]) : _injected = tts;

  /// Language tags tried in order for Filipino.
  static const List<String> filipinoTags = ['fil-PH', 'fil', 'tl-PH'];
  static const String englishTag = 'en-PH';
  static const String englishFallbackTag = 'en-US';

  final FlutterTts? _injected;
  FlutterTts? _tts;
  final StreamController<TtsProgress> _progress =
      StreamController<TtsProgress>.broadcast();

  double _rate = AppSettings.defaultSpeechRate;
  bool _ready = false;

  @override
  Stream<TtsProgress> get progress => _progress.stream;

  Future<FlutterTts> _engine() async {
    final existing = _tts;
    if (existing != null && _ready) return existing;
    final tts = existing ?? (_injected ?? FlutterTts());
    _tts = tts;
    await _guard(() async {
      await tts.awaitSpeakCompletion(true);
      tts.setProgressHandler((text, start, end, word) {
        _progress.add(TtsProgress(text: text, start: start, end: end));
      });
      tts.setErrorHandler((message) => AppLogger.warn('TTS error: $message'));
    });
    _ready = true;
    return tts;
  }

  @override
  Future<void> applySettings(AppSettings settings) async {
    final tts = await _engine();
    _rate = settings.speechRate;
    await _guard(() async {
      await tts.setSpeechRate(settings.speechRate);
      await tts.setPitch(settings.pitch);
      await tts.setVolume(settings.volume);
      await _setLanguage(tts, settings.language);
    });
  }

  Future<void> _setLanguage(FlutterTts tts, AppLanguage language) async {
    final tags = language == AppLanguage.filipino
        ? filipinoTags
        : const [englishTag, englishFallbackTag];
    for (final tag in tags) {
      if (await _isAvailable(tts, tag)) {
        await tts.setLanguage(tag);
        return;
      }
    }
    // No matching voice: keep the engine default rather than going silent.
    AppLogger.warn('No TTS voice for ${language.dbValue}; using default');
  }

  @override
  Future<void> speak(String text, {bool slower = false}) async {
    if (text.trim().isEmpty) return;
    final tts = await _engine();
    await _guard(() async {
      await tts.stop();
      if (slower) {
        await tts.setSpeechRate(_rate * AppSettings.slowerFactor);
      }
      await tts.speak(text);
      if (slower) await tts.setSpeechRate(_rate);
    });
  }

  @override
  Future<void> stop() async {
    final tts = _tts;
    if (tts == null) return;
    await _guard(tts.stop);
  }

  @override
  Future<bool> isFilipinoVoiceAvailable() async {
    final tts = await _engine();
    for (final tag in filipinoTags) {
      if (await _isAvailable(tts, tag, requireInstalled: true)) return true;
    }
    return false;
  }

  Future<bool> _isAvailable(
    FlutterTts tts,
    String tag, {
    bool requireInstalled = false,
  }) async {
    try {
      final available = _truthy(await tts.isLanguageAvailable(tag));
      if (!available || !requireInstalled) return available;
      return _truthy(await tts.isLanguageInstalled(tag));
    } catch (e) {
      return false;
    }
  }

  static bool _truthy(Object? value) =>
      value == true || value == 1 || (value is int && value > 0);

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e, stack) {
      AppLogger.error('TTS call failed', e, stack);
    }
  }
}
