/// Supported local application-control intents executed offline by Lai.
///
/// Every intent here maps to a real controller or navigation action in
/// `LocalCommandRegistry`.
enum AppCommandIntent {
  navigateHome('NAVIGATE_HOME', CommandContextSubject.navigation),
  navigatePaalala('NAVIGATE_PAALALA', CommandContextSubject.navigation),
  navigateSanayin('NAVIGATE_SANAYIN', CommandContextSubject.navigation),
  navigateMagsalita('NAVIGATE_MAGSALITA', CommandContextSubject.navigation),
  navigateLai('NAVIGATE_LAI', CommandContextSubject.navigation),
  navigateSettings('NAVIGATE_SETTINGS', CommandContextSubject.navigation),
  navigateBack('NAVIGATE_BACK', CommandContextSubject.navigation),
  setLightMode('SET_LIGHT_MODE', CommandContextSubject.theme),
  setDarkMode('SET_DARK_MODE', CommandContextSubject.theme),
  increaseTextSize('INCREASE_TEXT_SIZE', CommandContextSubject.textSize),
  decreaseTextSize('DECREASE_TEXT_SIZE', CommandContextSubject.textSize),
  resetTextSize('RESET_TEXT_SIZE', CommandContextSubject.textSize),
  increaseTtsVolume('INCREASE_TTS_VOLUME', CommandContextSubject.ttsVolume),
  decreaseTtsVolume('DECREASE_TTS_VOLUME', CommandContextSubject.ttsVolume),
  resetTtsVolume('RESET_TTS_VOLUME', CommandContextSubject.ttsVolume),
  increaseTtsSpeed('INCREASE_TTS_SPEED', CommandContextSubject.ttsSpeed),
  decreaseTtsSpeed('DECREASE_TTS_SPEED', CommandContextSubject.ttsSpeed),
  resetTtsSpeed('RESET_TTS_SPEED', CommandContextSubject.ttsSpeed);

  const AppCommandIntent(this.wireName, this.subject);

  /// Canonical name used in logs and acceptance tests.
  final String wireName;

  /// Conversational subject established when this command runs.
  final CommandContextSubject subject;

  /// True for step-adjustable intents that can be repeated with "Isa pa".
  bool get isRepeatableStep => switch (this) {
    increaseTextSize ||
    decreaseTextSize ||
    increaseTtsVolume ||
    decreaseTtsVolume ||
    increaseTtsSpeed ||
    decreaseTtsSpeed => true,
    _ => false,
  };
}

/// Confidence tier returned by `OfflineCommandEngine`.
enum CommandConfidence {
  /// Execute the registered application action immediately.
  high,

  /// Ask the senior a brief clarifying question before changing anything.
  medium,

  /// Not an application command; treat as normal conversation or `pakiulit`.
  low,
}

/// The most recent command topic, used to resolve short follow-ups.
enum CommandContextSubject { navigation, theme, textSize, ttsVolume, ttsSpeed }

/// Why the engine asks the senior to clarify instead of executing.
enum CommandClarification {
  /// e.g. "Hindi ko makita nang maayos" (larger text vs. Light Mode).
  visibility,

  /// e.g. "Isa pa" or "Dagdagan pa" without an active adjustable subject.
  followUp,

  /// Medium-confidence match to a specific command.
  ambiguousCommand,
}

/// Short-lived conversational context from the last executed local command.
class CommandContext {
  const CommandContext({
    required this.subject,
    required this.lastIntent,
    required this.updatedAt,
  });

  /// Default window during which a follow-up ("Isa pa", "Balik tayo")
  /// applies to the previous command.
  static const Duration defaultMaxAge = Duration(minutes: 5);

  final CommandContextSubject subject;
  final AppCommandIntent lastIntent;
  final DateTime updatedAt;

  bool isFresh(DateTime now, {Duration maxAge = defaultMaxAge}) {
    final elapsed = now.difference(updatedAt);
    return !elapsed.isNegative && elapsed <= maxAge;
  }

  CommandContext copyWith({
    CommandContextSubject? subject,
    AppCommandIntent? lastIntent,
    DateTime? updatedAt,
  }) => CommandContext(
    subject: subject ?? this.subject,
    lastIntent: lastIntent ?? this.lastIntent,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

/// Outcome of evaluating one spoken or typed utterance locally.
class OfflineCommandMatch {
  const OfflineCommandMatch({
    required this.confidence,
    required this.score,
    required this.originalText,
    required this.normalizedText,
    this.intent,
    this.wakeWordDetected = false,
    this.remainderText = '',
    this.clarification,
    this.negated = false,
    this.isQuestion = false,
    this.usedContext = false,
  });

  final AppCommandIntent? intent;
  final CommandConfidence confidence;
  final double score;
  final String originalText;
  final String normalizedText;
  final bool wakeWordDetected;

  /// Utterance with any leading wake word removed.
  final String remainderText;
  final CommandClarification? clarification;
  final bool negated;
  final bool isQuestion;
  final bool usedContext;

  /// True only when the engine is confident enough to execute the action.
  bool get shouldExecute =>
      intent != null &&
      confidence == CommandConfidence.high &&
      !negated &&
      !isQuestion;

  /// True when Lai should ask a brief clarifying question instead of acting.
  bool get needsClarification =>
      !shouldExecute &&
      !negated &&
      !isQuestion &&
      (confidence == CommandConfidence.medium || clarification != null);

  @override
  String toString() =>
      'OfflineCommandMatch(intent: ${intent?.wireName}, '
      'confidence: ${confidence.name}, score: ${score.toStringAsFixed(2)}, '
      'wake: $wakeWordDetected, negated: $negated, question: $isQuestion, '
      'clarification: ${clarification?.name}, ctx: $usedContext)';
}
