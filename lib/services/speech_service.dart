import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../utils/logger.dart';

/// Result of checking Filipino speech recognition support on the device (SU-08).
class FilipinoSpeechSupport {
  const FilipinoSpeechSupport({
    required this.supported,
    this.offlineInstalled,
    this.preferredLocale,
  });

  /// True when Filipino speech recognition (online or on-device) is supported.
  final bool supported;

  /// True/false when on-device pack installation could be checked; null when
  /// the OS version does not report installed on-device packs directly.
  final bool? offlineInstalled;

  /// Best matching Filipino locale tag reported by the device (e.g. `fil-PH`).
  final String? preferredLocale;
}

/// The outcome of one push-to-talk turn. No audio is ever kept: the
/// recognizer returns text only.
class SpeechResult {
  const SpeechResult({
    this.text = '',
    this.errorCode,
    this.usedOnDevice = false,
  });

  final String text;

  /// Recognizer error such as `error_no_match`, or null. Android and iOS
  /// name their errors differently; the getters below accept both.
  final String? errorCode;

  /// True when this result came from on-device recognition (either requested
  /// directly or via automatic offline fallback after a network error).
  final bool usedOnDevice;

  bool get hasText => text.trim().isNotEmpty;

  /// The offline Filipino language pack is missing (SU-08). iOS:
  /// `error_assets_not_installed` (its on-device model is not downloaded).
  bool get languageUnavailable =>
      errorCode == 'error_language_unavailable' ||
      errorCode == 'error_language_not_supported' ||
      errorCode == 'error_assets_not_installed';

  /// Online recognition failed due to missing/unreachable network. iOS
  /// reports a lost link to Apple's recognizer as a connection error.
  bool get isNetworkError =>
      errorCode == 'error_network' ||
      errorCode == 'error_network_timeout' ||
      errorCode == 'error_server' ||
      (errorCode?.startsWith('error_speech_recognizer_connection_') ?? false);

  /// Silence / no speech detected before timeout. iOS: `error_retry`, sent
  /// when it heard no speech.
  bool get timedOut =>
      errorCode == 'error_speech_timeout' || errorCode == 'error_retry';

  /// Recognizer finished without matching intelligible words.
  bool get speechNotUnderstood => errorCode == 'error_no_match';

  /// Nothing was understood or heard; kept for callers that handle both alike.
  bool get noMatch => speechNotUnderstood || timedOut;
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

  /// Checks Filipino recognition support (online and on-device) without
  /// assuming support when unverified.
  Future<FilipinoSpeechSupport> checkFilipinoSupport();

  /// True when the recognizer supports a Filipino locale.
  Future<bool> hasFilipinoLocale();
}

/// Uses the Android SpeechRecognizer (or iOS SFSpeechRecognizer) through
/// speech_to_text, plus the app's `system` MethodChannel for Android 13+
/// online/on-device language queries. iOS has no such channel method, so
/// there [checkFilipinoSupport] reads speech_to_text's `locales()` (iOS's
/// supported recognition languages).
class SpeechToTextService implements SpeechService {
  SpeechToTextService([
    SpeechToText? speech,
    Future<Map<String, Object?>?> Function()? nativeSupportCheck,
    bool? isAndroid,
  ]) : _speech = speech ?? SpeechToText(),
       _nativeSupportCheck = nativeSupportCheck,
       _isAndroid =
           isAndroid ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  static const MethodChannel _system = MethodChannel(
    'com.alalayai.alalay/system',
  );

  /// Silence that ends a turn.
  static const Duration pauseFor = Duration(seconds: 8);

  /// Longest single turn.
  static const Duration listenFor = Duration(seconds: 30);

  /// How long after the mic stops (or a premature empty `done`) to wait for
  /// final words or a real error callback before concluding no-match.
  static const Duration finalWait = Duration(milliseconds: 2500);

  /// Maximum time to wait for `locales()` on older Android builds.
  static const Duration localesTimeout = Duration(seconds: 4);

  /// Safety cap so a listen turn never hangs if the platform drops callbacks.
  static const Duration safetyTimeout = Duration(seconds: 35);

  final SpeechToText _speech;
  final Future<Map<String, Object?>?> Function()? _nativeSupportCheck;
  final bool _isAndroid;

  Completer<SpeechResult>? _turn;
  Timer? _finalWaitTimer;
  Timer? _safetyTimer;
  String _lastWords = '';
  bool _turnOnDevice = false;
  String? _preferredFilipinoLocale;

  /// True for BCP-47 Filipino / Tagalog tags (`fil`, `fil-PH`, `tl`, `tl_PH`).
  static bool isFilipinoLocaleId(String localeId) {
    final normalized = localeId.trim().toLowerCase().replaceAll('_', '-');
    return normalized == 'fil' ||
        normalized.startsWith('fil-') ||
        normalized == 'tl' ||
        normalized.startsWith('tl-');
  }

  static String? _pickPreferredFilipinoLocale(Iterable<String> locales) {
    final filipino = locales
        .map((l) => l.trim().replaceAll('_', '-'))
        .where(isFilipinoLocaleId)
        .toList();
    if (filipino.isEmpty) return null;
    for (final tag in filipino) {
      if (tag.toLowerCase() == 'fil-ph') return tag;
    }
    for (final tag in filipino) {
      if (tag.toLowerCase().startsWith('fil')) return tag;
    }
    for (final tag in filipino) {
      if (tag.toLowerCase() == 'tl-ph') return tag;
    }
    return filipino.first;
  }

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
    if (!onDevice && !result.hasText && result.isNetworkError) {
      AppLogger.info(
        'Online STT unavailable (${result.errorCode}); falling back to on-device.',
      );
      await Future<void>.delayed(const Duration(milliseconds: 150));
      return _listenSingle(
        localeId: localeId,
        onDevice: true,
        onPartial: onPartial,
      );
    }
    return result;
  }

  String _resolveLocale(String localeId) {
    final normalized = localeId.trim().replaceAll('_', '-');
    if (isFilipinoLocaleId(normalized) && _preferredFilipinoLocale != null) {
      return _preferredFilipinoLocale!;
    }
    return normalized;
  }

  Future<SpeechResult> _listenSingle({
    required String localeId,
    required bool onDevice,
    void Function(String partial)? onPartial,
  }) async {
    if (!await init()) {
      return const SpeechResult(errorCode: 'not_available');
    }
    await _finish(const SpeechResult(errorCode: 'cancelled'));
    try {
      if (_speech.isListening) {
        await _speech.cancel();
      }
    } catch (_) {}

    final turn = Completer<SpeechResult>();
    _turn = turn;
    _lastWords = '';
    _turnOnDevice = onDevice;
    _cancelTimers();
    _safetyTimer = Timer(safetyTimeout, () {
      if (_lastWords.trim().isNotEmpty) {
        _finish(SpeechResult(text: _lastWords, usedOnDevice: onDevice), turn);
      } else {
        _finish(
          SpeechResult(
            errorCode: 'error_speech_timeout',
            usedOnDevice: onDevice,
          ),
          turn,
        );
      }
    });

    final effectiveLocale = _resolveLocale(localeId);
    try {
      await _speech.listen(
        onResult: (SpeechRecognitionResult result) {
          _lastWords = result.recognizedWords;
          onPartial?.call(_lastWords);
          if (result.finalResult) {
            AppLogger.info('Speech final: words=${_lastWords.length}');
            _finish(
              SpeechResult(text: _lastWords, usedOnDevice: onDevice),
              turn,
            );
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: effectiveLocale,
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
      await _finish(
        SpeechResult(errorCode: 'listen_failed', usedOnDevice: onDevice),
        turn,
      );
    }
    return turn.future;
  }

  @override
  Future<void> stop() async {
    try {
      await _speech.stop();
    } catch (_) {}
  }

  Future<Map<String, Object?>?> _queryNativeSpeechSupport() async {
    if (_nativeSupportCheck != null) {
      return _nativeSupportCheck();
    }
    if (!_isAndroid) return null;
    try {
      final raw = await _system.invokeMethod<Map<Object?, Object?>>(
        'checkSpeechSupport',
      );
      if (raw == null) return null;
      return raw.map((k, v) => MapEntry(k.toString(), v));
    } catch (e) {
      AppLogger.warn('Native speech support check failed: $e');
      return null;
    }
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return value.whereType<String>().toList();
  }

  @override
  Future<FilipinoSpeechSupport> checkFilipinoSupport() async {
    final native = await _queryNativeSpeechSupport();
    if (native != null && native['checkedSupport'] == true) {
      final online = _stringList(native['onlineLanguages']);
      final installed = _stringList(native['installedOnDeviceLanguages']);
      final supportedOnDevice = _stringList(
        native['supportedOnDeviceLanguages'],
      );
      final allTags = [...installed, ...online, ...supportedOnDevice];
      final preferred = _pickPreferredFilipinoLocale(allTags);
      final hasInstalled = installed.any(isFilipinoLocaleId);
      final hasAny = preferred != null;
      if (preferred != null) {
        _preferredFilipinoLocale = preferred;
      }
      AppLogger.info(
        'Speech support (native): filipino=$hasAny offline=$hasInstalled '
        'preferred=$preferred online=${online.length} '
        'installed=${installed.length} onDevice=${supportedOnDevice.length}',
      );
      return FilipinoSpeechSupport(
        supported: hasAny,
        offlineInstalled: hasInstalled,
        preferredLocale: preferred,
      );
    }

    if (!await init()) {
      return const FilipinoSpeechSupport(supported: false);
    }
    try {
      final locales = await _speech.locales().timeout(localesTimeout);
      final preferred = _pickPreferredFilipinoLocale(
        locales.map((l) => l.localeId),
      );
      if (preferred != null) {
        _preferredFilipinoLocale = preferred;
      }
      AppLogger.info(
        'Speech support (locales): filipino=${preferred != null} '
        'preferred=$preferred count=${locales.length}',
      );
      return FilipinoSpeechSupport(
        supported: preferred != null,
        preferredLocale: preferred,
      );
    } catch (e) {
      AppLogger.warn('Speech locales lookup failed: $e');
      return const FilipinoSpeechSupport(supported: false);
    }
  }

  @override
  Future<bool> hasFilipinoLocale() async =>
      (await checkFilipinoSupport()).supported;

  void _onError(SpeechRecognitionError error) {
    AppLogger.info(
      'Speech error: ${error.errorMsg} permanent=${error.permanent} '
      'words=${_lastWords.length} onDevice=$_turnOnDevice',
    );
    if (_lastWords.trim().isNotEmpty &&
        (error.errorMsg == 'error_no_match' ||
            error.errorMsg == 'error_speech_timeout' ||
            error.errorMsg == 'error_retry')) {
      _finish(SpeechResult(text: _lastWords, usedOnDevice: _turnOnDevice));
      return;
    }
    _finish(
      SpeechResult(
        text: _lastWords,
        errorCode: error.errorMsg,
        usedOnDevice: _turnOnDevice,
      ),
    );
  }

  void _onStatus(String status) {
    AppLogger.info('Speech status: $status words=${_lastWords.length}');
    if (status == SpeechToText.doneStatus) {
      if (_lastWords.trim().isNotEmpty) {
        _finish(SpeechResult(text: _lastWords, usedOnDevice: _turnOnDevice));
      } else {
        // Android's SpeechToTextPlugin emits `doneNoResult` (`doneStatus`)
        // synchronously inside `stopListening()` before `onResults` or
        // `onError` arrives. Wait briefly so real results or errors win.
        _scheduleFinalWait(_turn);
      }
    } else if (status == SpeechToText.notListeningStatus) {
      _scheduleFinalWait(_turn);
    }
  }

  void _scheduleFinalWait(Completer<SpeechResult>? turn) {
    if (turn == null || turn.isCompleted) return;
    if (_finalWaitTimer != null) return;
    _finalWaitTimer = Timer(finalWait, () => _finishWithLastWords(turn));
  }

  /// Ends [turn] with what was heard (the last partial if no final came).
  void _finishWithLastWords(Completer<SpeechResult>? turn) => _finish(
    SpeechResult(
      text: _lastWords,
      errorCode: _lastWords.trim().isEmpty ? 'error_no_match' : null,
      usedOnDevice: _turnOnDevice,
    ),
    turn,
  );

  void _cancelTimers() {
    _finalWaitTimer?.cancel();
    _finalWaitTimer = null;
    _safetyTimer?.cancel();
    _safetyTimer = null;
  }

  /// Completes [turn] (default: the current one) unless it already ended.
  Future<void> _finish(
    SpeechResult result, [
    Completer<SpeechResult>? turn,
  ]) async {
    final t = turn ?? _turn;
    if (t != null && !t.isCompleted) {
      if (identical(t, _turn)) _cancelTimers();
      t.complete(result);
    }
  }
}
