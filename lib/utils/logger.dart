import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Minimal logger. Never pass transcripts, document text or personal data
/// here: lines also go to logcat (release builds too), readable over USB.
abstract final class AppLogger {
  static void info(String message) => _log('INFO', 800, message);

  static void warn(String message) => _log('WARN', 900, message);

  static void error(String message, [Object? error, StackTrace? stack]) =>
      _log('ERROR', 1000, message, error, stack);

  static void _log(
    String tag,
    int level,
    String message, [
    Object? error,
    StackTrace? stack,
  ]) {
    developer.log(
      message,
      name: 'alalay',
      level: level,
      error: error,
      stackTrace: stack,
    );
    // developer.log never reaches logcat; this line does. Only the error's
    // type: its text may echo what the senior said.
    debugPrint(
      '[alalay] $tag $message${error == null ? '' : ' (${error.runtimeType})'}',
    );
  }
}
