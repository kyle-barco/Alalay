import '../../models/offline_command.dart';
import 'offline_command_dictionary.dart';
import 'text_matcher.dart';

/// Reusable local command-understanding pipeline for Lai.
///
/// Reuses [TextMatcher] for normalization, Filipino phonetic normalization,
/// fuzzy token matching, and keyword overlap. Evaluates confidence (high /
/// medium / low) and guards against negations, questions about settings, and
/// ambiguous complaints before any application action executes.
class OfflineCommandEngine {
  const OfflineCommandEngine([this._matcher = const TextMatcher()]);

  final TextMatcher _matcher;

  static const double _highThreshold = 0.75;
  static const double _mediumThreshold = 0.45;
  static const double _tieMargin = 0.08;

  /// Strips a leading wake word ("Lai", "Hey Lai", "Hello Lai") and returns
  /// whether it was detected along with the remaining command text.
  ({bool detected, String remainder}) stripWakeWord(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return (detected: false, remainder: '');
    final cleanedLead = trimmed.replaceFirst(RegExp(r'^[\s,.:;!?-]+'), '');
    final match = OfflineCommandDictionary.leadingWakeWord.firstMatch(
      cleanedLead,
    );
    if (match == null) return (detected: false, remainder: trimmed);
    final remainder = cleanedLead.substring(match.end).trim();
    return (detected: true, remainder: remainder);
  }

  /// True if [text] is only the wake word ("Lai", "Hey Lai", "Hello Lai").
  bool isStandaloneWakeWord(String text) {
    final normalized = _matcher.rawTokens(text).join(' ');
    return OfflineCommandDictionary.standaloneWakeWord.hasMatch(normalized);
  }

  /// Evaluates [rawText] locally and returns an [OfflineCommandMatch].
  OfflineCommandMatch evaluate(
    String rawText, {
    CommandContext? context,
    DateTime? now,
  }) {
    final wake = stripWakeWord(rawText);
    final effective = wake.detected ? wake.remainder : rawText.trim();
    final dehyphenated = effective.replaceAll('-', ' ');
    final rawNorm = _matcher.rawTokens(dehyphenated).join(' ');
    final contentTokens = _matcher.tokens(dehyphenated);
    final contentNorm = contentTokens.join(' ');

    OfflineCommandMatch result({
      AppCommandIntent? intent,
      required CommandConfidence confidence,
      required double score,
      CommandClarification? clarification,
      bool negated = false,
      bool isQuestion = false,
      bool usedContext = false,
    }) => OfflineCommandMatch(
      intent: intent,
      confidence: confidence,
      score: score,
      originalText: rawText,
      normalizedText: contentNorm,
      wakeWordDetected: wake.detected,
      remainderText: effective,
      clarification: clarification,
      negated: negated,
      isQuestion: isQuestion,
      usedContext: usedContext,
    );

    if (rawNorm.isEmpty) {
      return result(confidence: CommandConfidence.low, score: 0);
    }

    // 1. Negation / prohibition guard ("Huwag mong lakihan ang text").
    if (_isNegatedCommand(rawNorm)) {
      return result(confidence: CommandConfidence.low, score: 0, negated: true);
    }

    // 2. Question / explanation guard ("Ano ang ibig sabihin ng Light Mode?").
    if (_isExplanationQuestion(rawNorm)) {
      return result(
        confidence: CommandConfidence.low,
        score: 0,
        isQuestion: true,
      );
    }

    // 3. Ambiguous visibility complaint ("Hindi ko makita nang maayos").
    //    Only trigger if no explicit action verb is also present (so
    //    "Hindi ko mabasa, lakihan mo" still executes INCREASE_TEXT_SIZE).
    if (_isAmbiguousVisibility(rawNorm, contentTokens)) {
      return result(
        confidence: CommandConfidence.medium,
        score: 0.60,
        clarification: CommandClarification.visibility,
      );
    }

    // 4. Direct scoring across all intents (phrases + compositional rules).
    final scores = <AppCommandIntent, double>{};
    for (final entry in OfflineCommandDictionary.intentPhrases.entries) {
      final s = _bestPhraseScore(rawNorm, contentTokens, entry.value);
      if (s > 0) scores[entry.key] = s;
    }
    for (final rule in OfflineCommandDictionary.compositionalRules) {
      final s = _compositionalScore(rawNorm, contentTokens, rule);
      if (s > (scores[rule.intent] ?? 0)) {
        scores[rule.intent] = s;
      }
    }

    // Resolve "Paalala bukas ng 9 AM" (a reminder for tomorrow) vs "Buksan
    // ang Paalala": "bukas" as "tomorrow" is not a verb, so without another
    // navigation verb nothing is being opened.
    if (OfflineCommandDictionary.tomorrowPattern.hasMatch(rawNorm) &&
        !_matchesAnyInGroup(rawNorm, [
          for (final w in contentTokens)
            if (w != 'bukas') w,
        ], OfflineCommandDictionary.navVerbs)) {
      scores.removeWhere(
        (intent, _) => intent.subject == CommandContextSubject.navigation,
      );
    }

    // Resolve "balik sa home" vs generic "balik tayo": if a specific
    // navigation target matched alongside navigateBack, prefer the target.
    if (scores.containsKey(AppCommandIntent.navigateBack)) {
      final specificNav = scores.entries.where(
        (e) =>
            e.key != AppCommandIntent.navigateBack &&
            e.key.subject == CommandContextSubject.navigation &&
            e.value >= _highThreshold,
      );
      if (specificNav.isNotEmpty) {
        scores.remove(AppCommandIntent.navigateBack);
      }
    }

    // Resolve "alisin ang madilim na tema" / "tanggalin ang dark mode":
    // When a remove verb is paired with dark/light words, the opposite theme
    // is intended and the plain "<dark/light> + screen" rule must not tie it.
    if (_matchesAnyInGroup(
      rawNorm,
      contentTokens,
      OfflineCommandDictionary.removeVerbs,
    )) {
      if (scores.containsKey(AppCommandIntent.setLightMode) &&
          _matchesAnyInGroup(
            rawNorm,
            contentTokens,
            OfflineCommandDictionary.darkWords,
          )) {
        scores.remove(AppCommandIntent.setDarkMode);
      } else if (scores.containsKey(AppCommandIntent.setDarkMode) &&
          _matchesAnyInGroup(
            rawNorm,
            contentTokens,
            OfflineCommandDictionary.lightWords,
          )) {
        scores.remove(AppCommandIntent.setLightMode);
      }
    }

    // Resolve "masyadong malaki ang sulat" (decrease) vs "malaki" (increase):
    // When "masyado/masyadong" or "too" precedes "malaki"/"maliit"/"mabilis"/
    // "mabagal"/"malakas", the senior is complaining and wants the opposite.
    _applyComplaintPolarity(rawNorm, contentTokens, scores);

    // Pick best and runner-up.
    AppCommandIntent? bestIntent;
    var bestScore = 0.0;
    var secondScore = 0.0;
    for (final entry in scores.entries) {
      if (entry.value > bestScore) {
        secondScore = bestScore;
        bestScore = entry.value;
        bestIntent = entry.key;
      } else if (entry.value > secondScore) {
        secondScore = entry.value;
      }
    }

    if (bestIntent != null && bestScore >= _highThreshold) {
      final ambiguousTie =
          bestScore < 1.0 &&
          secondScore >= _highThreshold &&
          (bestScore - secondScore) < _tieMargin;
      if (ambiguousTie) {
        return result(
          intent: bestIntent,
          confidence: CommandConfidence.medium,
          score: bestScore,
          clarification: CommandClarification.ambiguousCommand,
        );
      }
      return result(
        intent: bestIntent,
        confidence: CommandConfidence.high,
        score: bestScore,
      );
    }

    // 5. Follow-up resolution using conversational context.
    final followUp = _resolveFollowUp(
      rawNorm,
      contentTokens,
      context: context,
      now: now,
    );
    if (followUp != null) {
      return result(
        intent: followUp.intent,
        confidence: followUp.confidence,
        score: followUp.score,
        clarification: followUp.clarification,
        usedContext: followUp.usedContext,
      );
    }

    // 6. Medium-confidence fallback (ask to clarify).
    if (bestIntent != null && bestScore >= _mediumThreshold) {
      return result(
        intent: bestIntent,
        confidence: CommandConfidence.medium,
        score: bestScore,
        clarification: CommandClarification.ambiguousCommand,
      );
    }

    return result(confidence: CommandConfidence.low, score: bestScore);
  }

  // ---- Scoring helpers ----

  static const Map<String, Set<String>> _oppositePairs = {
    'light': {'night'},
    'night': {'light'},
    'increase': {'decrease'},
    'decrease': {'increase'},
    'on': {'off'},
    'off': {'on'},
  };

  bool _wordMatches(String a, String b) {
    if (_oppositePairs[a]?.contains(b) == true) return false;
    return _matcher.wordsMatch(a, b);
  }

  double _bestPhraseScore(
    String rawNorm,
    List<String> contentTokens,
    List<String> phrases,
  ) {
    var best = 0.0;
    for (final phrase in phrases) {
      final pRaw = _matcher.rawTokens(phrase.replaceAll('-', ' ')).join(' ');
      if (rawNorm == pRaw) return 1.0;

      final pTokens = _matcher.tokens(phrase.replaceAll('-', ' '));
      if (pTokens.isEmpty || contentTokens.isEmpty) continue;

      // Recall: how many of the phrase's key words appear in the utterance.
      var matchedPhrase = 0;
      for (final pw in pTokens) {
        if (contentTokens.any((cw) => _wordMatches(pw, cw))) {
          matchedPhrase++;
        }
      }
      final recall = matchedPhrase / pTokens.length;
      if (recall == 0) continue;

      // Precision: how much of the utterance is explained by this phrase.
      var matchedInput = 0;
      for (final cw in contentTokens) {
        if (pTokens.any((pw) => _wordMatches(cw, pw))) {
          matchedInput++;
        }
      }
      final precision = matchedInput / contentTokens.length;

      // Full recall of a multi-word phrase is a strong signal even with extra
      // polite words ("paki", "sana", "naman").
      double score;
      if (recall == 1.0 && pTokens.length >= 2) {
        score = 0.80 + 0.18 * precision;
      } else if (recall == 1.0 && pTokens.length == 1) {
        // Single-word phrases only score high when the whole utterance is short.
        score = contentTokens.length <= 2 ? 0.85 : 0.45 * precision;
      } else {
        score = 0.65 * recall + 0.25 * precision;
      }
      if (score > best) best = score;
    }
    return best;
  }

  double _compositionalScore(
    String rawNorm,
    List<String> contentTokens,
    CompositionalRule rule,
  ) {
    for (final group in rule.requiredGroups) {
      if (!_matchesAnyInGroup(rawNorm, contentTokens, group)) {
        return 0;
      }
    }
    return rule.score;
  }

  bool _matchesAnyInGroup(
    String rawNorm,
    List<String> contentTokens,
    List<String> group,
  ) {
    for (final item in group) {
      final itemTokens = _matcher.tokens(item.replaceAll('-', ' '));
      if (itemTokens.isEmpty) continue;
      if (itemTokens.length == 1) {
        final target = itemTokens.single;
        if (contentTokens.any((cw) => _wordMatches(target, cw))) {
          return true;
        }
      } else {
        final allFound = itemTokens.every(
          (tw) => contentTokens.any((cw) => _wordMatches(tw, cw)),
        );
        if (allFound) return true;
      }
    }
    return false;
  }

  void _applyComplaintPolarity(
    String rawNorm,
    List<String> contentTokens,
    Map<AppCommandIntent, double> scores,
  ) {
    final hasToo =
        RegExp(r'\b(?:masyado|masyadong|sobra|sobrang|too)\b')
            .hasMatch(rawNorm) ||
        contentTokens.any((w) => _matcher.wordsMatch('masyadong', w));
    if (!hasToo) return;

    // "Masyadong malaki ang sulat" -> decrease text size, NOT increase.
    if (_matchesAnyInGroup(
          rawNorm,
          contentTokens,
          OfflineCommandDictionary.textTargets,
        ) &&
        _matchesAnyInGroup(rawNorm, contentTokens, const [
          'malaki',
          'big',
          'large',
        ])) {
      scores[AppCommandIntent.decreaseTextSize] = 0.92;
      scores.remove(AppCommandIntent.increaseTextSize);
    }

    // "Masyadong maliit ang sulat" -> increase text size, NOT decrease.
    if (_matchesAnyInGroup(
          rawNorm,
          contentTokens,
          OfflineCommandDictionary.textTargets,
        ) &&
        _matchesAnyInGroup(rawNorm, contentTokens, const ['maliit', 'small'])) {
      scores[AppCommandIntent.increaseTextSize] = 0.92;
      scores.remove(AppCommandIntent.decreaseTextSize);
    }

    // "Masyado kang mabilis magsalita" -> slower, NOT faster.
    if (_matchesAnyInGroup(
          rawNorm,
          contentTokens,
          OfflineCommandDictionary.speedTargets,
        ) &&
        _matchesAnyInGroup(rawNorm, contentTokens, const [
          'mabilis',
          'fast',
          'quick',
        ])) {
      scores[AppCommandIntent.decreaseTtsSpeed] = 0.92;
      scores.remove(AppCommandIntent.increaseTtsSpeed);
    }

    // "Masyadong mabagal magsalita" -> faster, NOT slower.
    if (_matchesAnyInGroup(
          rawNorm,
          contentTokens,
          OfflineCommandDictionary.speedTargets,
        ) &&
        _matchesAnyInGroup(rawNorm, contentTokens, const ['mabagal', 'slow'])) {
      scores[AppCommandIntent.increaseTtsSpeed] = 0.92;
      scores.remove(AppCommandIntent.decreaseTtsSpeed);
    }

    // "Masyadong malakas ang boses" -> softer, NOT louder.
    if (_matchesAnyInGroup(
          rawNorm,
          contentTokens,
          OfflineCommandDictionary.voiceTargets,
        ) &&
        _matchesAnyInGroup(rawNorm, contentTokens, const ['malakas', 'loud'])) {
      scores[AppCommandIntent.decreaseTtsVolume] = 0.92;
      scores.remove(AppCommandIntent.increaseTtsVolume);
    }
  }

  // ---- Guards ----

  bool _isNegatedCommand(String rawNorm) =>
      OfflineCommandDictionary.negationPattern.hasMatch(rawNorm);

  bool _isExplanationQuestion(String rawNorm) {
    if (OfflineCommandDictionary.explanationQuestionPattern.hasMatch(rawNorm)) {
      return true;
    }
    return OfflineCommandDictionary.explanationKeywords.hasMatch(rawNorm);
  }

  bool _isAmbiguousVisibility(String rawNorm, List<String> contentTokens) {
    // If an explicit action verb (lakihan, liwanagan, padilimin, etc.) is
    // present, it is not ambiguous.
    final hasExplicitAction =
        _matchesAnyInGroup(
          rawNorm,
          contentTokens,
          OfflineCommandDictionary.increaseSizeVerbs,
        ) ||
        _matchesAnyInGroup(
          rawNorm,
          contentTokens,
          OfflineCommandDictionary.decreaseSizeVerbs,
        ) ||
        _matchesAnyInGroup(
          rawNorm,
          contentTokens,
          OfflineCommandDictionary.lightWords,
        ) ||
        _matchesAnyInGroup(
          rawNorm,
          contentTokens,
          OfflineCommandDictionary.darkWords,
        );
    if (hasExplicitAction) return false;

    for (final phrase in OfflineCommandDictionary.visibilityAmbiguityPhrases) {
      final pRaw = _matcher.rawTokens(phrase).join(' ');
      if (rawNorm == pRaw) return true;
      if (_matcher.phraseMatches(phrase, rawNorm)) return true;
    }
    return false;
  }

  // ---- Follow-up resolution ----

  ({
    AppCommandIntent? intent,
    CommandConfidence confidence,
    double score,
    CommandClarification? clarification,
    bool usedContext,
  })?
  _resolveFollowUp(
    String rawNorm,
    List<String> contentTokens, {
    CommandContext? context,
    DateTime? now,
  }) {
    final freshContext =
        context != null && (now == null || context.isFresh(now))
        ? context
        : null;

    bool matchesFollowUp(List<String> phrases) {
      for (final p in phrases) {
        final pRaw = _matcher.rawTokens(p).join(' ');
        if (rawNorm == pRaw) return true;
        final pTokens = _matcher.tokens(p);
        if (pTokens.isEmpty || contentTokens.isEmpty) continue;
        if (contentTokens.length <= pTokens.length + 2 &&
            pTokens.every(
              (pw) => contentTokens.any((cw) => _matcher.wordsMatch(pw, cw)),
            )) {
          return true;
        }
      }
      return false;
    }

    // Directional follow-ups with clear verb meaning:
    if (matchesFollowUp(OfflineCommandDictionary.biggerMorePhrases)) {
      return (
        intent: AppCommandIntent.increaseTextSize,
        confidence: CommandConfidence.high,
        score: 0.88,
        clarification: null,
        usedContext: freshContext?.subject == CommandContextSubject.textSize,
      );
    }
    if (matchesFollowUp(OfflineCommandDictionary.smallerMorePhrases)) {
      return (
        intent: AppCommandIntent.decreaseTextSize,
        confidence: CommandConfidence.high,
        score: 0.88,
        clarification: null,
        usedContext: freshContext?.subject == CommandContextSubject.textSize,
      );
    }
    if (matchesFollowUp(OfflineCommandDictionary.louderMorePhrases)) {
      return (
        intent: AppCommandIntent.increaseTtsVolume,
        confidence: CommandConfidence.high,
        score: 0.88,
        clarification: null,
        usedContext: freshContext?.subject == CommandContextSubject.ttsVolume,
      );
    }
    if (matchesFollowUp(OfflineCommandDictionary.softerMorePhrases)) {
      return (
        intent: AppCommandIntent.decreaseTtsVolume,
        confidence: CommandConfidence.high,
        score: 0.88,
        clarification: null,
        usedContext: freshContext?.subject == CommandContextSubject.ttsVolume,
      );
    }
    if (matchesFollowUp(OfflineCommandDictionary.slowerMorePhrases)) {
      return (
        intent: AppCommandIntent.decreaseTtsSpeed,
        confidence: CommandConfidence.high,
        score: 0.88,
        clarification: null,
        usedContext: freshContext?.subject == CommandContextSubject.ttsSpeed,
      );
    }
    if (matchesFollowUp(OfflineCommandDictionary.fasterMorePhrases)) {
      return (
        intent: AppCommandIntent.increaseTtsSpeed,
        confidence: CommandConfidence.high,
        score: 0.88,
        clarification: null,
        usedContext: freshContext?.subject == CommandContextSubject.ttsSpeed,
      );
    }

    // Generic repeat follow-ups ("Isa pa", "Dagdagan pa", "One more"):
    if (matchesFollowUp(OfflineCommandDictionary.genericMorePhrases)) {
      if (freshContext != null && freshContext.lastIntent.isRepeatableStep) {
        return (
          intent: freshContext.lastIntent,
          confidence: CommandConfidence.high,
          score: 0.86,
          clarification: null,
          usedContext: true,
        );
      }
      // Only ask for clarification on multi-word/explicit follow-ups like
      // "isa pa" / "dagdagan pa", not a stray single word.
      if (rawNorm != 'pa') {
        return (
          intent: null,
          confidence: CommandConfidence.medium,
          score: 0.55,
          clarification: CommandClarification.followUp,
          usedContext: false,
        );
      }
    }

    // Generic decrease follow-ups ("Bawasan pa", "Less"):
    if (matchesFollowUp(OfflineCommandDictionary.genericLessPhrases)) {
      final inverse = switch (freshContext?.subject) {
        CommandContextSubject.textSize => AppCommandIntent.decreaseTextSize,
        CommandContextSubject.ttsVolume => AppCommandIntent.decreaseTtsVolume,
        CommandContextSubject.ttsSpeed => AppCommandIntent.decreaseTtsSpeed,
        _ => null,
      };
      if (inverse != null) {
        return (
          intent: inverse,
          confidence: CommandConfidence.high,
          score: 0.86,
          clarification: null,
          usedContext: true,
        );
      }
      return (
        intent: null,
        confidence: CommandConfidence.medium,
        score: 0.55,
        clarification: CommandClarification.followUp,
        usedContext: false,
      );
    }

    return null;
  }
}
