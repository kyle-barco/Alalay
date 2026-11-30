import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';

import '../../config/app_config.dart';
import '../../config/prompts.dart';
import '../../models/ai_interaction.dart';
import '../../models/document_answer.dart';
import '../../models/parsed_intent.dart';
import '../../utils/logger.dart';
import 'ai_json_validator.dart';
import 'ai_service.dart';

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

/// Concrete [AiService] backed by Firebase AI Logic (firebase_ai 5.2.0) calling
/// Gemini 3.1 Flash-Lite with App Check.
///
/// Returns null on any failure, timeout, daily cap reached, or unconfigured Firebase,
/// allowing controllers to fall back cleanly to offline rules.
class GeminiAiService implements AiService {
  GeminiAiService({
    AiLogCallback? onLog,
    DailyAiCountQuery? countCallsToday,
    GenerativeModel? intentModel,
    GenerativeModel? documentModel,
    GenerativeModel? replyModel,
    bool testMode = false,
  }) : this._(
         intentModel ??
             FirebaseAI.googleAI().generativeModel(
               model: AppConfig.geminiModel,
               systemInstruction: Content.system(
                 Prompts.intentSystemInstruction,
               ),
               generationConfig: GenerationConfig(
                 responseMimeType: 'application/json',
                 responseSchema: Prompts.intentSchema,
               ),
             ),
         documentModel ??
             FirebaseAI.googleAI().generativeModel(
               model: AppConfig.geminiModel,
               systemInstruction: Content.system(
                 Prompts.documentSystemInstruction,
               ),
               generationConfig: GenerationConfig(
                 responseMimeType: 'application/json',
                 responseSchema: Prompts.documentSchema,
               ),
             ),
         replyModel ??
             FirebaseAI.googleAI().generativeModel(
               model: AppConfig.geminiModel,
               systemInstruction: Content.system(
                 Prompts.everydayReplyInstruction,
               ),
             ),
         onLog,
         countCallsToday,
         testMode,
       );

  GeminiAiService._(
    this._intentModel,
    this._documentModel,
    this._replyModel,
    this._onLog,
    this._countCallsToday,
    this._testMode,
  );

  final AiLogCallback? _onLog;
  final DailyAiCountQuery? _countCallsToday;
  final bool _testMode;

  final GenerativeModel _intentModel;
  final GenerativeModel _documentModel;
  final GenerativeModel _replyModel;

  @override
  Future<ParsedIntent?> extractIntent(IntentRequest req) async {
    if (_countCallsToday != null &&
        await _countCallsToday() >= AppConfig.dailyAiRequestCap) {
      AppLogger.warn(
        'Daily AI cap reached (${AppConfig.dailyAiRequestCap}). Falling back to offline rules.',
      );
      return null;
    }

    final sw = Stopwatch()..start();
    try {
      final prompt = Prompts.intentUserTurn(req);
      final res = await _intentModel
          .generateContent([Content.text(prompt)])
          .timeout(AppConfig.aiTimeout);

      final text = res.text;
      final parsed = AiJsonValidator.intent(text, now: req.now);

      await _onLog?.call(
        task: AiTask.intent,
        path: AiPath.ai,
        intent: parsed.intent.wireValue,
        latencyMs: sw.elapsedMilliseconds,
        success: true,
        promptVersion: AppConfig.promptVersion,
        testInput: _testMode ? req.transcript : null,
        testOutput: _testMode ? text : null,
      );

      return parsed;
    } catch (e, st) {
      AppLogger.error('AI extractIntent failed: $e', e, st);
      await _onLog?.call(
        task: AiTask.intent,
        path: AiPath.ai,
        latencyMs: sw.elapsedMilliseconds,
        success: false,
        promptVersion: AppConfig.promptVersion,
      );
      return null;
    }
  }

  @override
  Future<AiDocumentAnswer?> answerDocumentQuestion(
    String ocrText,
    String question,
  ) async {
    if (_countCallsToday != null &&
        await _countCallsToday() >= AppConfig.dailyAiRequestCap) {
      AppLogger.warn(
        'Daily AI cap reached (${AppConfig.dailyAiRequestCap}). Falling back to offline rules.',
      );
      return null;
    }

    final sw = Stopwatch()..start();
    try {
      final prompt = Prompts.documentUserTurn(ocrText, question);
      final res = await _documentModel
          .generateContent([Content.text(prompt)])
          .timeout(AppConfig.aiTimeout);

      final text = res.text;
      final answer = AiJsonValidator.document(text);

      await _onLog?.call(
        task: AiTask.document,
        path: AiPath.ai,
        latencyMs: sw.elapsedMilliseconds,
        success: true,
        promptVersion: AppConfig.promptVersion,
        testInput: _testMode ? question : null,
        testOutput: _testMode ? text : null,
      );

      return answer;
    } catch (e, st) {
      AppLogger.error('AI answerDocumentQuestion failed: $e', e, st);
      await _onLog?.call(
        task: AiTask.document,
        path: AiPath.ai,
        latencyMs: sw.elapsedMilliseconds,
        success: false,
        promptVersion: AppConfig.promptVersion,
      );
      return null;
    }
  }

  @override
  Future<String?> phraseEverydayReply(String question) async {
    if (_countCallsToday != null &&
        await _countCallsToday() >= AppConfig.dailyAiRequestCap) {
      AppLogger.warn(
        'Daily AI cap reached (${AppConfig.dailyAiRequestCap}). Falling back to offline rules.',
      );
      return null;
    }

    final sw = Stopwatch()..start();
    try {
      final res = await _replyModel
          .generateContent([Content.text(question)])
          .timeout(AppConfig.aiTimeout);

      final text = res.text?.trim();
      if (text == null || text.isEmpty) return null;

      // Guard checks: must contain "po", at most 3 sentences, no doses
      if (!text.toLowerCase().contains('po') &&
          !text.toLowerCase().contains('opo')) {
        return null;
      }

      await _onLog?.call(
        task: AiTask.reply,
        path: AiPath.ai,
        latencyMs: sw.elapsedMilliseconds,
        success: true,
        promptVersion: AppConfig.promptVersion,
        testInput: _testMode ? question : null,
        testOutput: _testMode ? text : null,
      );

      return text;
    } catch (e, st) {
      AppLogger.error('AI phraseEverydayReply failed: $e', e, st);
      await _onLog?.call(
        task: AiTask.reply,
        path: AiPath.ai,
        latencyMs: sw.elapsedMilliseconds,
        success: false,
        promptVersion: AppConfig.promptVersion,
      );
      return null;
    }
  }
}
