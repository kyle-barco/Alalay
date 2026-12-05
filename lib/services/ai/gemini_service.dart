import 'dart:async';
import 'dart:io';

import '../../config/app_config.dart';
import '../../config/prompts.dart';
import '../../models/ai_interaction.dart';
import '../../models/document_answer.dart';
import '../../models/parsed_intent.dart';
import '../../utils/logger.dart';
import '../nlp/name_mask.dart';
import 'ai_json_validator.dart';
import 'ai_service.dart';
import 'gemini_client.dart';

/// Callback type for logging AI interactions without importing repositories into services.
typedef AiLogCallback = Future<void> Function({
  required AiTask task,
  required AiPath path,
  String? intent,
  int? latencyMs,
  required bool success,
  String? promptVersion,
  String? testInput,
  String? testOutput,
});

/// Callback type to query today's AI calls count.
typedef DailyAiCountQuery = Future<int> Function();

/// Concrete [AiService] calling Gemini through a [GeminiClient].
///
/// Returns null on any failure, timeout or when the daily cap is reached,
/// so controllers fall back cleanly to the offline rules.
///
/// Owns privacy rule 2: [names] become `[PANGALAN]` tokens in everything
/// sent and are put back in every answer, so callers pass raw text. When
/// [enabled] is false (online AI switched off) nothing is sent and
/// [lastFailure] is [AiFailure.offline].
class GeminiAiService implements AiService {
  GeminiAiService({
    required this._client,
    this._onLog,
    this._countCallsToday,
    bool Function()? testMode,
    Iterable<String?> Function()? names,
    bool Function()? enabled,
  }) : _testMode = testMode ?? (() => false),
       _names = names ?? (() => const []),
       _enabled = enabled ?? (() => true);

  final GeminiClient _client;
  final AiLogCallback? _onLog;
  final DailyAiCountQuery? _countCallsToday;
  final bool Function() _testMode;
  final Iterable<String?> Function() _names;
  final bool Function() _enabled;

  AiFailure? _lastFailure;

  @override
  AiFailure? get lastFailure => _lastFailure;

  @override
  Future<bool> reachable() => _client.reachable();

  static AiFailure _classify(Object e) {
    if (e is TimeoutException) return AiFailure.timeout;
    if (e is GeminiHttpException) {
      if (e.statusCode == 401 ||
          e.statusCode == 403 ||
          e.reason == 'API_KEY_INVALID') {
        return AiFailure.rejected;
      }
      return e.statusCode == 429 ? AiFailure.limited : AiFailure.failed;
    }
    // SocketException, HandshakeException, dropped connections.
    if (e is IOException) return AiFailure.offline;
    return AiFailure.failed;
  }

  @override
  Future<ParsedIntent?> extractIntent(IntentRequest req) {
    final mask = NameMask(_names());
    final masked = IntentRequest(
      transcript: mask.mask(req.transcript),
      now: req.now,
      history: [for (final h in req.history) mask.mask(h)],
    );
    return _call(
      AiTask.intent,
      input: masked.transcript,
      request: () => _client.generate(
        system: Prompts.intentSystemInstruction,
        turns: [
          GeminiTurn(fromUser: true, text: Prompts.intentUserTurn(masked)),
        ],
        schema: Prompts.intentSchema,
      ),
      parse: (text) {
        final p = AiJsonValidator.intent(text, now: req.now);
        return p.copyWith(
          item: mask.unmaskOrNull(p.item),
          place: mask.unmaskOrNull(p.place),
          medicineName: mask.unmaskOrNull(p.medicineName),
          content: mask.unmaskOrNull(p.content),
        );
      },
      intentOf: (p) => p.intent.wireValue,
    );
  }

  @override
  Future<AiDocumentAnswer?> answerDocumentQuestion(
    String ocrText,
    String question,
  ) {
    final mask = NameMask(_names());
    final maskedQuestion = mask.mask(question);
    return _call(
      AiTask.document,
      input: maskedQuestion,
      request: () => _client.generate(
        system: Prompts.documentSystemInstruction,
        turns: [
          GeminiTurn(
            fromUser: true,
            text: Prompts.documentUserTurn(mask.mask(ocrText), maskedQuestion),
          ),
        ],
        schema: Prompts.documentSchema,
      ),
      parse: (text) {
        final a = AiJsonValidator.document(text);
        return a.copyWith(
          answer: mask.unmaskOrNull(a.answer),
          quotedLine: mask.unmaskOrNull(a.quotedLine),
        );
      },
    );
  }

  @override
  Future<String?> phraseEverydayReply(
    String question, {
    List<GeminiTurn> history = const [],
  }) {
    final mask = NameMask(_names());
    final maskedQuestion = mask.mask(question);
    return _call(
      AiTask.reply,
      input: maskedQuestion,
      request: () => _client.generate(
        system: Prompts.everydayReplyInstruction,
        turns: _alternating([
          for (final t in history)
            GeminiTurn(fromUser: t.fromUser, text: mask.mask(t.text)),
          GeminiTurn(fromUser: true, text: maskedQuestion),
        ]),
      ),
      parse: (text) {
        final reply = AiJsonValidator.reply(text);
        if (reply == null) throw const FormatException('Unsafe or empty reply');
        return mask.unmask(reply);
      },
    );
  }

  /// Cap check, timeout, validation and logging shared by every call.
  Future<T?> _call<T>(
    AiTask task, {
    required String input,
    required Future<String> Function() request,
    required T Function(String text) parse,
    String? Function(T parsed)? intentOf,
  }) async {
    if (!_enabled()) {
      _lastFailure = AiFailure.offline;
      return null;
    }
    if (_countCallsToday != null &&
        await _countCallsToday() >= AppConfig.dailyAiRequestCap) {
      AppLogger.warn(
        'Daily AI cap reached (${AppConfig.dailyAiRequestCap}). Falling back to offline rules.',
      );
      _lastFailure = AiFailure.limited;
      return null;
    }
    final sw = Stopwatch()..start();
    final String text;
    final T parsed;
    try {
      text = await request().timeout(AppConfig.aiTimeout);
      parsed = parse(text);
    } catch (e, st) {
      final failure = _lastFailure = _classify(e);
      // A 403 usually means the key is restricted (Android app / IP) in Google Cloud.
      // Network errors are safe to log in full; others (FormatException)
      // can echo the model's answer, so only their type.
      final detail =
          e is GeminiHttpException || e is IOException || e is TimeoutException
          ? '$e'
          : '${e.runtimeType}';
      AppLogger.error(
        'AI ${task.name} failed (${failure.name}) after ${sw.elapsedMilliseconds} ms: $detail',
        e,
        st,
      );
      await _record(
        () => _onLog?.call(
          task: task,
          path: AiPath.ai,
          latencyMs: sw.elapsedMilliseconds,
          success: false,
          promptVersion: AppConfig.promptVersion,
        ),
      );
      return null;
    }
    _lastFailure = null;
    AppLogger.info('AI ${task.name} ok in ${sw.elapsedMilliseconds} ms');
    final testMode = _testMode();
    await _record(
      () => _onLog?.call(
        task: task,
        path: AiPath.ai,
        intent: intentOf?.call(parsed),
        latencyMs: sw.elapsedMilliseconds,
        success: true,
        promptVersion: AppConfig.promptVersion,
        testInput: testMode ? input : null,
        testOutput: testMode ? text : null,
      ),
    );
    return parsed;
  }

  /// A log row that cannot be written must never cost the senior an answer.
  static Future<void> _record(Future<void>? Function() write) async {
    try {
      await write();
    } catch (e) {
      AppLogger.warn('AI log not saved (${e.runtimeType})');
    }
  }

  /// Gemini wants turns that start with the user and alternate roles; merge
  /// neighbours from the same side and drop a leading Lai turn.
  static List<GeminiTurn> _alternating(List<GeminiTurn> turns) {
    final out = <GeminiTurn>[];
    for (final t in turns) {
      if (out.isEmpty && !t.fromUser) continue;
      if (out.isNotEmpty && out.last.fromUser == t.fromUser) {
        out.last = GeminiTurn(
          fromUser: t.fromUser,
          text: '${out.last.text}\n${t.text}',
        );
      } else {
        out.add(t);
      }
    }
    return out;
  }
}
