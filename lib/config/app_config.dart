/// Values that change between builds or experiments. Record [geminiModel]
/// and [promptVersion] in the thesis so results can be reproduced.
abstract final class AppConfig {
  /// Exact, stable Gemini Flash-Lite model code. Never use a "-latest" alias
  /// or a preview model: they change without notice.
  ///
  // Verified 2026-12-04 on Google's Gemini models page
  // (https://ai.google.dev/gemini-api/docs/models): "gemini-3.1-flash-lite"
  // is the Stable model code, with no shutdown date announced. Re-check
  // before the pilot and record it in Chapter III of the thesis.
  static const String geminiModel = 'gemini-2.5-flash-lite';

  /// Developer Gemini API key, passed at build time with
  /// `--dart-define-from-file=secrets.json` (gitignored). Empty means no
  /// online AI: Lai and Basahin use their offline rules only.
  static const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

  /// Bump whenever a system instruction or response schema in prompts.dart
  /// changes. Logged with every AI call in ai_interactions.
  static const String promptVersion = 'p2';

  /// Every Gemini call gives up after this and falls back to offline rules.
  static const Duration aiTimeout = Duration(seconds: 15);

  /// Time allowed to open the connection (and for the DNS status check),
  /// so a dead network fails fast instead of using the whole [aiTimeout].
  static const Duration aiConnectTimeout = Duration(seconds: 5);

  /// Maximum Gemini requests per day on one phone (cost and abuse limit).
  static const int dailyAiRequestCap = 60;

  /// Lowest temperature for deterministic, testable output.
  static const double aiTemperature = 0;

  /// Version of the consent form shown in Setup (saved as consent_version).
  static const String consentVersion = 'v1-2026-11';

  /// Turns before the current one sent to Gemini as context.
  static const int chatContextTurns = 3;

  /// Messages kept in each chat session; older ones are deleted.
  static const int chatHistoryLimit = 100;

  /// Where the offline Lai model (a Gemma `.litertlm` file) is downloaded
  /// from, its SHA-256 (hex) and its size in bytes, from secrets.json. Empty
  /// URL or checksum means no offline model: the Settings row is hidden.
  static const String localModelUrl = String.fromEnvironment('LOCAL_MODEL_URL');
  static const String localModelSha256 = String.fromEnvironment(
    'LOCAL_MODEL_SHA256',
  );
  static const int localModelBytes = int.fromEnvironment('LOCAL_MODEL_BYTES');

  /// The on-device model gives up after this and Lai says internet is needed.
  /// Measured on a Galaxy A12 (3.7 GB): the first answer after start loads
  /// the model and compiles GPU kernels, which is far slower than later ones.
  static const Duration localAiTimeout = Duration(seconds: 45);

  /// How long Lai's floating message stays after she stops speaking.
  static const Duration bubbleHold = Duration(seconds: 4);

  /// The "pull the Lai button up" hint after a tab switch: how long it
  /// shows, and the least time between two hints.
  static const Duration laiHintShow = Duration(seconds: 2);
  static const Duration laiHintCooldown = Duration(seconds: 10);

  /// Lai session history: a quiet spell this long starts a new session, and
  /// the phone keeps this many sessions of each kind (Usapan, Abiso).
  static const Duration sessionIdle = Duration(minutes: 30);
  static const int sessionKeep = 30;
}
