import 'dart:async';

import '../../config/app_config.dart';
import '../../config/prompts.dart';
import '../../models/ai_interaction.dart';
import '../../models/document_answer.dart';
import '../../models/parsed_intent.dart';
import '../../utils/logger.dart';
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
class GeminiAiService implements AiService {
  GeminiAiService({
    required this._client,
    this._onLog,
    this._countCallsToday,
    this._testMode = false,
  });

  final GeminiClient _client;
  final AiLogCallback? _onLog;
  final DailyAiCountQuery? _countCallsToday;
  final bool _testMode;

  @override
  Future<bool> reachable() => _client.reachable();

  @override
  Future<ParsedIntent?> extractIntent(IntentRequest req) => _call(
    AiTask.intent,
    input: req.transcript,
    request: () => _client.generate(
      system: Prompts.intentSystemInstruction,
      turns: [GeminiTurn(fromUser: true, text: Prompts.intentUserTurn(req))],
      schema: Prompts.intentSchema,
    ),
    parse: (text) => AiJsonValidator.intent(text, now: req.now),
    intentOf: (p) => p.intent.wireValue,
  );

  @override
  Future<AiDocumentAnswer?> answerDocumentQuestion(
    String ocrText,
    String question,
  ) => _call(
    AiTask.document,
    input: question,
    request: () => _client.generate(
      system: Prompts.documentSystemInstruction,
      turns: [
        GeminiTurn(
          fromUser: true,
          text: Prompts.documentUserTurn(ocrText, question),
        ),
      ],
      schema: Prompts.documentSchema,
    ),
    parse: AiJsonValidator.document,
  );

  @override
  Future<String?> phraseEverydayReply(
    String question, {
    List<GeminiTurn> history = const [],
  }) => _call(
    AiTask.reply,
    input: question,
    request: () => _client.generate(
      system: Prompts.everydayReplyInstruction,
      turns: _alternating([
        ...history,
        GeminiTurn(fromUser: true, text: question),
      ]),
    ),
    parse: (text) {
      final reply = AiJsonValidator.reply(text);
      if (reply == null) throw const FormatException('Unsafe or empty reply');
      return reply;
    },
  );

  /// Cap check, timeout, validation and logging shared by every call.
  Future<T?> _call<T>(
    AiTask task, {
    required String input,
    required Future<String> Function() request,
    required T Function(String text) parse,
    String? Function(T parsed)? intentOf,
  }) async {
    if (_countCallsToday != null &&
        await _countCallsToday() >= AppConfig.dailyAiRequestCap) {
      AppLogger.warn(
        'Daily AI cap reached (${AppConfig.dailyAiRequestCap}). Falling back to offline rules.',
      );
      return null;
    }
    final sw = Stopwatch()..start();
    try {
      final text = await request().timeout(AppConfig.aiTimeout);
      final parsed = parse(text);
      await _onLog?.call(
        task: task,
        path: AiPath.ai,
        intent: intentOf?.call(parsed),
        latencyMs: sw.elapsedMilliseconds,
        success: true,
        promptVersion: AppConfig.promptVersion,
        testInput: _testMode ? input : null,
        testOutput: _testMode ? text : null,
      );
      return parsed;
    } catch (e, st) {
      AppLogger.error('AI ${task.name} failed: $e', e, st);
      await _onLog?.call(
        task: task,
        path: AiPath.ai,
        latencyMs: sw.elapsedMilliseconds,
        success: false,
        promptVersion: AppConfig.promptVersion,
      );
      return null;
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
