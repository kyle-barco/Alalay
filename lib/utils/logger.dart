import 'dart:developer' as developer;

/// Minimal logger. Never pass transcripts, document text or personal data
/// here: debug logs can be read over USB.
abstract final class AppLogger {
  static void info(String message) =>
      developer.log(message, name: 'alalay', level: 800);

  static void warn(String message) =>
      developer.log(message, name: 'alalay', level: 900);

  static void error(String message, [Object? error, StackTrace? stack]) =>
      developer.log(
        message,
        name: 'alalay',
        level: 1000,
        error: error,
        stackTrace: stack,
      );
}
