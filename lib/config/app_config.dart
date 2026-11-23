/// Values that change between builds or experiments. Record [geminiModel]
/// and [promptVersion] in the thesis so results can be reproduced.
abstract final class AppConfig {
  /// Exact, stable Gemini Flash-Lite model code. Never use a "-latest" alias
  /// or a preview model: they change without notice.
  ///
  // TODO(team): Confirm this exact code on Google's Gemini models page
  // (https://ai.google.dev/gemini-api/docs/models) before the pilot, and
  // record it in Chapter III.
  static const String geminiModel = 'gemini-3.1-flash-lite';

  /// Bump whenever a system instruction or response schema in prompts.dart
  /// changes. Logged with every AI call in ai_interactions.
  static const String promptVersion = 'p1';

  /// Every Gemini call gives up after this and falls back to offline rules.
  static const Duration aiTimeout = Duration(seconds: 8);

  /// Maximum Gemini requests per day on one phone (cost and abuse limit).
  static const int dailyAiRequestCap = 60;

  /// Lowest temperature for deterministic, testable output.
  static const double aiTemperature = 0;

  /// Version of the consent form shown in Setup (saved as consent_version).
  static const String consentVersion = 'v1-2026-11';

  /// Turns before the current one sent with intent extraction.
  static const int chatContextTurns = 3;
}
