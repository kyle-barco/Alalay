import 'dart:async';

import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../utils/logger.dart';

/// The outcome of one push-to-talk turn. No audio is ever kept: the
/// recognizer returns text only.
class SpeechResult {
  const SpeechResult({this.text = '', this.errorCode});

  final String text;

  /// Android recognizer error such as `error_no_match`, or null.
  final String? errorCode;

  bool get hasText => text.trim().isNotEmpty;

  /// The offline Filipino language pack is missing (SU-08).
  bool get languageUnavailable =>
      errorCode == 'error_language_unavailable' ||
      errorCode == 'error_language_not_supported';

  /// Nothing was understood; the reply should be "Pakiulit po?".
  bool get noMatch =>
      errorCode == 'error_no_match' || errorCode == 'error_speech_timeout';
}

/// Speech-to-text. Abstract so controller tests can use a fake.
abstract class SpeechService {
  /// Prepares the recognizer. False if speech recognition is unavailable or
  /// the microphone permission is missing.
  Future<bool> init();

  /// Listens until a short silence (CH-01) and returns the final text.
  /// [onPartial] receives live text for "Narinig ko po: ...".
  Future<SpeechResult> listenOnce({
    required String localeId,
    bool onDevice = false,
    void Function(String partial)? onPartial,
  });

  Future<void> stop();

  /// True when the recognizer lists a Filipino locale.
  Future<bool> hasFilipinoLocale();
}

/// Uses the Android SpeechRecognizer through speech_to_text.
class SpeechToTextService implements SpeechService {
  SpeechToTextService([SpeechToText? speech])
    : _speech = speech ?? SpeechToText();

  /// Silence that ends a turn.
  static const Duration pauseFor = Duration(seconds: 8);

  /// Longest single turn.
  static const Duration listenFor = Duration(seconds: 30);

  /// How long after the mic stops to wait for the final words if "done"
  /// never comes: just over speech_to_text's own 2 s final-result wait.
  static const Duration finalWait = Duration(milliseconds: 2500);

  final SpeechToText _speech;
  Completer<SpeechResult>? _turn;
  String _lastWords = '';

  @override
  Future<bool> init() async {
    try {
      return await _speech.initialize(onError: _onError, onStatus: _onStatus);
    } catch (e, stack) {
      AppLogger.error('Speech init failed', e, stack);
      return false;
    }
  }

  @override
  Future<SpeechResult> listenOnce({
    required String localeId,
    bool onDevice = false,
    void Function(String partial)? onPartial,
  }) async {
    final result = await _listenSingle(
      localeId: localeId,
      onDevice: onDevice,
      onPartial: onPartial,
    );
    if (!onDevice && !result.hasText && _isNetworkError(result.errorCode)) {
      AppLogger.info(
        'Online STT unavailable (${result.errorCode}); falling back to on-device.',
      );
      return _listenSingle(
        localeId: localeId,
        onDevice: true,
        onPartial: onPartial,
      );
    }
    return result;
  }

  static bool _isNetworkError(String? code) =>
      code == 'error_network' ||
      code == 'error_network_timeout' ||
      code == 'error_server';

  Future<SpeechResult> _listenSingle({
    required String localeId,
    required bool onDevice,
    void Function(String partial)? onPartial,
  }) async {
    if (!await init()) {
      return const SpeechResult(errorCode: 'not_available');
    }
    await _finish(const SpeechResult(errorCode: 'cancelled'));
    final turn = Completer<SpeechResult>();
    _turn = turn;
    _lastWords = '';
    try {
      await _speech.listen(
        onResult: (SpeechRecognitionResult result) {
          _lastWords = result.recognizedWords;
          onPartial?.call(_lastWords);
          if (result.finalResult) {
            AppLogger.info('Speech final: words=${_lastWords.length}');
            _finish(SpeechResult(text: _lastWords));
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: localeId,
          onDevice: onDevice,
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
          pauseFor: pauseFor,
          listenFor: listenFor,
        ),
      );
    } catch (e, stack) {
      AppLogger.error('Speech listen failed', e, stack);
      await _finish(const SpeechResult(errorCode: 'listen_failed'));
    }
    return turn.future;
  }

  @override
  Future<void> stop() async {
    try {
      await _speech.stop();
    } catch (_) {}
  }

  @override
  Future<bool> hasFilipinoLocale() async {
    if (!await init()) return false;
    try {
      final locales = await _speech.locales();
      return locales.any((l) {
        final id = l.localeId.toLowerCase();
        return id.startsWith('fil') || id.startsWith('tl');
      });
    } catch (_) {
      return false;
    }
  }

  void _onError(SpeechRecognitionError error) {
    AppLogger.info(
      'Speech error: ${error.errorMsg} permanent=${error.permanent}',
    );
    final isTransientNoMatch =
        !error.permanent &&
        (error.errorMsg == 'error_no_match' ||
            error.errorMsg == 'error_speech_timeout');
    if (isTransientNoMatch) {
      // Allow partial/final results or doneStatus/finalWait to resolve cleanly.
      return;
    }
    _finish(SpeechResult(text: _lastWords, errorCode: error.errorMsg));
  }

  void _onStatus(String status) {
    AppLogger.info('Speech status: $status words=${_lastWords.length}');
    if (status == SpeechToText.doneStatus) {
      // Sent only after the final words (or none) have arrived.
      _finishWithLastWords(_turn);
    } else if (status == SpeechToText.notListeningStatus) {
      // The mic stopped but an online recognizer may still be sending the
      // words; ending here dropped real speech as "Pakiulit po?".
      // shortcut: fallback in case the plugin never sends done; drop it if
      // done proves reliable on the pilot phones.
      final turn = _turn;
      Future<void>.delayed(finalWait, () => _finishWithLastWords(turn));
    }
  }

  /// Ends [turn] with what was heard (the last partial if no final came).
  void _finishWithLastWords(Completer<SpeechResult>? turn) => _finish(
    SpeechResult(
      text: _lastWords,
      errorCode: _lastWords.isEmpty ? 'error_no_match' : null,
    ),
    turn,
  );

  /// Completes [turn] (default: the current one) unless it already ended.
  Future<void> _finish(
    SpeechResult result, [
    Completer<SpeechResult>? turn,
  ]) async {
    final t = turn ?? _turn;
    if (t != null && !t.isCompleted) t.complete(result);
  }
}
