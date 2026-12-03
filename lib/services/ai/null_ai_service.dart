import '../../config/prompts.dart';
import '../../models/document_answer.dart';
import '../../models/parsed_intent.dart';
import 'ai_service.dart';
import 'gemini_client.dart';

/// No-op fallback implementation of [AiService] when no Gemini API key is
/// set or online AI is disabled. Always returns null, cleanly directing
/// controllers to their offline rule-based paths.
class NullAiService implements AiService {
  const NullAiService();

  @override
  Future<bool> reachable() async => false;

  @override
  AiFailure? get lastFailure => AiFailure.notConfigured;

  @override
  Future<ParsedIntent?> extractIntent(IntentRequest req) async => null;

  @override
  Future<AiDocumentAnswer?> answerDocumentQuestion(
    String ocrText,
    String question,
  ) async => null;

  @override
  Future<String?> phraseEverydayReply(
    String question, {
    List<GeminiTurn> history = const [],
  }) async => null;
}
